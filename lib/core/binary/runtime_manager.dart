import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:archive/archive_io.dart';
import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;

import '../network/system_proxy_http_client.dart';
import '../storage/app_data_paths.dart';
import 'binary_info.dart';
import 'runtime_models.dart';

/// Top-level helper ensuring [Isolate.run] only captures two sendable [String]
/// arguments and never drags enclosing method closures (e.g. `onProgress`).
Future<void> _extractRuntimeArchiveInIsolate(String srcPath, String dstPath) {
  return Isolate.run<void>(() => extractFileToDisk(srcPath, dstPath));
}

/// Manages embedded standard scrcpy runtime and atomic online/offline hot-updates.
///
/// Resolution priority (highest to lowest):
/// 1. User custom path
/// 2. Managed hot-updated runtime (`<AppSupportDir>/runtime/scrcpy/versions/<active>`)
/// 3. Bundled release runtime (`<AppDir>/runtime/scrcpy/`)
/// 4. System PATH fallback (handled by [BinaryManager])
class RuntimeManager {
  const RuntimeManager({
    this.rootDirProvider,
    this.bundledDirProvider,
    this.githubLatestApiUrl = _defaultGithubLatestApi,
    this.smokeTester,
  });

  static const String _defaultGithubLatestApi =
      'https://api.github.com/repos/Genymobile/scrcpy/releases/latest';
  static const String _activeFileName = 'active.json';
  static const int _maxRetainedVersions = 3;

  final Future<Directory> Function()? rootDirProvider;
  final Future<String?> Function()? bundledDirProvider;
  final String githubLatestApiUrl;
  final Future<({int exitCode, String output})> Function(
    String scrcpyExecutablePath,
  )? smokeTester;

  Future<Directory> _runtimeRoot() async {
    final overrideProvider = rootDirProvider;
    final dir = overrideProvider != null
        ? await overrideProvider()
        : Directory(
            p.join(
              (await AppDataPaths.resolveAppDataDir()).path,
              'runtime',
              'scrcpy',
            ),
          );
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  /// Finds the read-only bundled scrcpy directory shipped alongside the app.
  Future<String?> findBundledRuntimeDir() async {
    final overrideProvider = bundledDirProvider;
    if (overrideProvider != null) {
      return overrideProvider();
    }
    final exeDir = File(Platform.resolvedExecutable).parent.path;
    final platformFolder = Platform.isWindows
        ? 'windows'
        : (Platform.isMacOS ? 'macos' : 'linux');
    final scrcpyExeName = Platform.isWindows ? 'scrcpy.exe' : 'scrcpy';

    final candidates = <String>[
      if (Platform.isMacOS) ...[
        p.normalize(p.join(exeDir, '..', 'Resources', 'runtime', 'scrcpy')),
        p.normalize(p.join(exeDir, '..', 'Frameworks', 'runtime', 'scrcpy')),
      ],
      p.join(exeDir, 'runtime', 'scrcpy'),
      p.join(exeDir, 'data', 'runtime', 'scrcpy'),
      // Development fallback when running from source via `flutter run`
      p.join(Directory.current.path, 'third_party', 'scrcpy', platformFolder),
    ];

    for (final candidate in candidates) {
      if (await File(p.join(candidate, scrcpyExeName)).exists()) {
        return candidate;
      }
    }
    return null;
  }

  /// Loads current managed versions and active pointer.
  Future<RuntimeInventory> getInventory() async {
    final root = await _runtimeRoot();
    final state = await _readState(root);
    final bundled = await findBundledRuntimeDir();

    final validVersions = <InstalledRuntimeVersion>[];
    for (final item in state.versions) {
      final dir = Directory(p.join(root.path, 'versions', item.directoryName));
      if (await dir.exists()) {
        validVersions.add(item);
      }
    }

    final activeExists = state.activeVersion != null &&
        validVersions.any((v) => v.version == state.activeVersion);

    return RuntimeInventory(
      rootDir: root.path,
      activeVersion: activeExists ? state.activeVersion : null,
      installedVersions: List<InstalledRuntimeVersion>.unmodifiable(validVersions),
      bundledDir: bundled,
    );
  }

  /// Resolves managed or bundled executable path for `scrcpy` or `adb`.
  Future<({String path, BinarySource source})?> resolveManagedOrBundled(
    String baseName,
  ) async {
    final exeName = Platform.isWindows ? '$baseName.exe' : baseName;
    final inventory = await getInventory();

    // L2: Active managed hot-updated runtime
    if (inventory.activeVersion != null) {
      final activeItem = inventory.installedVersions
          .where((v) => v.version == inventory.activeVersion)
          .firstOrNull;
      if (activeItem != null) {
        final candidate = p.join(
          inventory.rootDir,
          'versions',
          activeItem.directoryName,
          exeName,
        );
        if (await File(candidate).exists()) {
          return (path: candidate, source: BinarySource.managed);
        }
      }
    }

    // L3: Bundled standard runtime shipped with the app
    if (inventory.bundledDir != null) {
      final candidate = p.join(inventory.bundledDir!, exeName);
      if (await File(candidate).exists()) {
        return (path: candidate, source: BinarySource.bundled);
      }
    }

    return null;
  }

  /// Queries latest scrcpy release from custom manifest or GitHub Releases API.
  Future<RuntimeReleaseInfo> checkLatestRelease({
    String? mirrorPrefix,
    String? customManifestUrl,
  }) async {
    final cleanManifest = customManifestUrl?.trim();
    if (cleanManifest != null && cleanManifest.isNotEmpty) {
      return _fetchFromCustomManifest(cleanManifest);
    }
    return _fetchFromGitHubApi(mirrorPrefix: mirrorPrefix);
  }

  /// Downloads, verifies SHA-256, extracts to an isolated version folder,
  /// smoke-tests `scrcpy --version`, and atomically activates the new runtime.
  Future<InstalledRuntimeVersion> installOnlineRelease(
    RuntimeReleaseInfo release, {
    String? mirrorPrefix,
    void Function(RuntimeUpdateProgress progress)? onProgress,
    RuntimeCancelToken? cancelToken,
  }) async {
    void emit(
      RuntimeUpdateStage stage,
      String message, {
      int received = 0,
      int total = 0,
    }) {
      onProgress?.call(
        RuntimeUpdateProgress(
          stage: stage,
          message: message,
          receivedBytes: received,
          totalBytes: total,
        ),
      );
    }

    final root = await _runtimeRoot();
    final downloadsDir = Directory(p.join(root.path, 'downloads'));
    if (!await downloadsDir.exists()) {
      await downloadsDir.create(recursive: true);
    }

    final downloadUrl = _applyMirrorPrefix(release.downloadUrl, mirrorPrefix);
    final partFile = File(p.join(downloadsDir.path, '${release.assetName}.part'));
    final archiveFile = File(p.join(downloadsDir.path, release.assetName));

    try {
      emit(RuntimeUpdateStage.downloading, '正在下载 ${release.assetName}...');
      await _downloadFile(
        url: downloadUrl,
        destination: partFile,
        cancelToken: cancelToken,
        onProgress: (received, total) {
          emit(
            RuntimeUpdateStage.downloading,
            '正在下载 ${release.assetName}...',
            received: received,
            total: total,
          );
        },
      );

      if (cancelToken?.isCancelled ?? false) {
        emit(RuntimeUpdateStage.cancelled, '已取消下载');
        throw const RuntimeUpdateException('用户已取消下载');
      }

      if (await archiveFile.exists()) {
        await archiveFile.delete();
      }
      await partFile.rename(archiveFile.path);

      // SHA-256 integrity verification
      emit(RuntimeUpdateStage.verifying, '正在校验 SHA-256 完整性...');
      final actualHash = await _computeFileSha256(archiveFile);
      String? expectedHash = release.expectedSha256?.trim().toLowerCase();

      if ((expectedHash == null || expectedHash.isEmpty) &&
          release.sha256SumsUrl != null &&
          release.sha256SumsUrl!.isNotEmpty) {
        try {
          final sumsUrl =
              _applyMirrorPrefix(release.sha256SumsUrl!, mirrorPrefix);
          final sumsBody = await _getString(sumsUrl);
          expectedHash = parseSha256ForAsset(sumsBody, release.assetName);
        } catch (_) {
          // Proceed if upstream SHA256SUMS.txt is temporarily unreachable;
          // smoking-testing the extracted binary still protects runtime safety.
        }
      }

      if (expectedHash != null &&
          expectedHash.isNotEmpty &&
          actualHash != expectedHash) {
        throw RuntimeUpdateException(
          'SHA-256 校验失败：期望 $expectedHash，实际 $actualHash',
        );
      }

      return await _installArchiveCore(
        root: root,
        archivePath: archiveFile.path,
        hintVersion: release.version,
        sha256Hash: actualHash,
        origin: 'online',
        onProgress: onProgress,
      );
    } catch (e) {
      if (cancelToken?.isCancelled ?? false) {
        emit(RuntimeUpdateStage.cancelled, '升级已取消');
      } else {
        emit(RuntimeUpdateStage.failed, e.toString());
      }
      rethrow;
    } finally {
      if (await partFile.exists()) {
        try {
          await partFile.delete();
        } catch (_) {}
      }
      if (await archiveFile.exists()) {
        try {
          await archiveFile.delete();
        } catch (_) {}
      }
    }
  }

  /// Installs and activates a local offline `scrcpy-*.zip` or `.tar.gz` bundle.
  Future<InstalledRuntimeVersion> installFromLocalArchive(
    String archivePath, {
    void Function(RuntimeUpdateProgress progress)? onProgress,
  }) async {
    final file = File(archivePath);
    if (!await file.exists()) {
      throw RuntimeUpdateException('离线压缩包不存在: $archivePath');
    }

    onProgress?.call(
      const RuntimeUpdateProgress(
        stage: RuntimeUpdateStage.verifying,
        message: '正在计算压缩包 SHA-256...',
      ),
    );
    final hash = await _computeFileSha256(file);
    final root = await _runtimeRoot();

    return _installArchiveCore(
      root: root,
      archivePath: archivePath,
      sha256Hash: hash,
      origin: 'offline',
      onProgress: onProgress,
    );
  }

  /// Switches active runtime to a previously installed isolated version.
  Future<void> switchToVersion(String version) async {
    final root = await _runtimeRoot();
    final state = await _readState(root);
    final target = state.versions.where((v) => v.version == version).firstOrNull;
    if (target == null) {
      throw RuntimeUpdateException('未找到已安装版本: $version');
    }
    final exeName = Platform.isWindows ? 'scrcpy.exe' : 'scrcpy';
    final exePath = p.join(root.path, 'versions', target.directoryName, exeName);
    if (!await File(exePath).exists()) {
      throw RuntimeUpdateException('版本目录损坏，缺少 $exeName');
    }
    await _writeStateAtomically(
      root,
      _RuntimeStateFile(activeVersion: version, versions: state.versions),
    );
  }

  /// Clears managed active pointer so app falls back to bundled or PATH runtime.
  Future<void> resetToBundledOrSystem() async {
    final root = await _runtimeRoot();
    final state = await _readState(root);
    await _writeStateAtomically(
      root,
      _RuntimeStateFile(activeVersion: null, versions: state.versions),
    );
  }

  /// Parses `SHA256SUMS.txt` lines formatted as `<hex>  <filename>`.
  static String? parseSha256ForAsset(String sha256SumsContent, String assetName) {
    for (final rawLine in sha256SumsContent.split(RegExp(r'\r?\n'))) {
      final line = rawLine.trim();
      if (line.isEmpty) continue;
      final parts = line.split(RegExp(r'\s+'));
      if (parts.length < 2) continue;
      final hash = parts[0].toLowerCase();
      final name = parts.last.replaceFirst('*', '').trim();
      if (name == assetName && RegExp(r'^[a-f0-9]{64}$').hasMatch(hash)) {
        return hash;
      }
    }
    return null;
  }

  /// Compares two semantic version strings (e.g. `3.2` vs `3.1.1`).
  static int compareVersions(String a, String b) {
    List<int> parseParts(String v) {
      final cleaned = v.trim().replaceFirst(RegExp(r'^v'), '');
      return cleaned
          .split('.')
          .map((part) => int.tryParse(part.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0)
          .toList();
    }

    final pa = parseParts(a);
    final pb = parseParts(b);
    final maxLen = pa.length > pb.length ? pa.length : pb.length;
    for (var i = 0; i < maxLen; i++) {
      final va = i < pa.length ? pa[i] : 0;
      final vb = i < pb.length ? pb[i] : 0;
      if (va != vb) return va.compareTo(vb);
    }
    return 0;
  }

  Future<InstalledRuntimeVersion> _installArchiveCore({
    required Directory root,
    required String archivePath,
    String? hintVersion,
    required String sha256Hash,
    required String origin,
    void Function(RuntimeUpdateProgress progress)? onProgress,
  }) async {
    final stageDir = Directory(
      p.join(root.path, 'staging_${DateTime.now().millisecondsSinceEpoch}'),
    );
    await stageDir.create(recursive: true);

    try {
      onProgress?.call(
        const RuntimeUpdateProgress(
          stage: RuntimeUpdateStage.extracting,
          message: '正在解压运行时文件（独立隔离目录）...',
        ),
      );

      await _extractRuntimeArchiveInIsolate(archivePath, stageDir.path);

      final scrcpyExeName = Platform.isWindows ? 'scrcpy.exe' : 'scrcpy';
      final scrcpyFile = await _findFileRecursively(stageDir, scrcpyExeName);
      if (scrcpyFile == null) {
        throw RuntimeUpdateException('压缩包内未找到 $scrcpyExeName，请确认是官方发行包。');
      }

      final bundleRoot = scrcpyFile.parent;
      final serverFile = File(p.join(bundleRoot.path, 'scrcpy-server'));
      if (!await serverFile.exists()) {
        throw const RuntimeUpdateException('压缩包缺少配套的 scrcpy-server 文件。');
      }

      // Ensure executable permission on POSIX platforms and clear macOS quarantine
      if (!Platform.isWindows) {
        await Process.run('chmod', ['+x', scrcpyFile.path]);
        final adbInBundle = File(p.join(bundleRoot.path, 'adb'));
        if (await adbInBundle.exists()) {
          await Process.run('chmod', ['+x', adbInBundle.path]);
        }
        if (Platform.isMacOS) {
          try {
            await Process.run(
              'xattr',
              ['-dr', 'com.apple.quarantine', bundleRoot.path],
            );
          } catch (_) {}
        }
      }

      // Smoke-test the extracted binary before switching active pointer
      onProgress?.call(
        const RuntimeUpdateProgress(
          stage: RuntimeUpdateStage.validating,
          message: '正在对新版本执行冒烟自检...',
        ),
      );

      final tester = smokeTester;
      final ({int exitCode, String output}) probeResult;
      if (tester != null) {
        probeResult = await tester(scrcpyFile.path);
      } else {
        final probe = await Process.run(
          scrcpyFile.path,
          const ['--version'],
          stdoutEncoding: const Utf8Codec(allowMalformed: true),
          stderrEncoding: const Utf8Codec(allowMalformed: true),
        ).timeout(const Duration(seconds: 8));
        probeResult = (
          exitCode: probe.exitCode,
          output: '${probe.stdout ?? ''}\n${probe.stderr ?? ''}'.trim(),
        );
      }

      final combined = probeResult.output;
      if (probeResult.exitCode != 0) {
        throw RuntimeUpdateException(
          '新版本冒烟自检失败（退出码 ${probeResult.exitCode}）：$combined',
        );
      }

      final detectedCap = ScrcpyCapability.parse(combined);
      final resolvedVersion = detectedCap.isKnown
          ? detectedCap.displayVersion
          : (hintVersion?.replaceFirst(RegExp(r'^v'), '') ??
              'custom-${DateTime.now().millisecondsSinceEpoch}');

      // Move into an isolated version directory so active older processes are never locked
      onProgress?.call(
        RuntimeUpdateProgress(
          stage: RuntimeUpdateStage.switching,
          message: '正在原子切换到 scrcpy v$resolvedVersion...',
        ),
      );

      final versionsRoot = Directory(p.join(root.path, 'versions'));
      if (!await versionsRoot.exists()) {
        await versionsRoot.create(recursive: true);
      }

      final safeFolderBase = resolvedVersion.replaceAll(RegExp(r'[^0-9a-zA-Z._-]'), '_');
      final uniqueDirName =
          'v${safeFolderBase}_${DateTime.now().millisecondsSinceEpoch}';
      final targetDir = Directory(p.join(versionsRoot.path, uniqueDirName));
      await _copyDirectory(bundleRoot, targetDir);

      final installed = InstalledRuntimeVersion(
        version: resolvedVersion,
        directoryName: uniqueDirName,
        installedAt: DateTime.now(),
        sha256: sha256Hash,
        origin: origin,
      );

      final prevState = await _readState(root);
      final replacedSameVersion = prevState.versions
          .where((v) => v.version == installed.version)
          .toList();
      final updatedList = <InstalledRuntimeVersion>[
        installed,
        ...prevState.versions.where((v) => v.version != installed.version),
      ];

      // Prune stale versions beyond retention limit (best-effort if unlocked)
      final kept = updatedList.take(_maxRetainedVersions).toList();
      final pruned = <InstalledRuntimeVersion>[
        ...replacedSameVersion,
        ...updatedList.skip(_maxRetainedVersions),
      ];

      await _writeStateAtomically(
        root,
        _RuntimeStateFile(
          activeVersion: installed.version,
          versions: kept,
        ),
      );

      for (final old in pruned) {
        final oldDir = Directory(p.join(versionsRoot.path, old.directoryName));
        if (await oldDir.exists()) {
          try {
            await oldDir.delete(recursive: true);
          } catch (_) {
            // Ignore locked folder from an active scrcpy session; cleaned on future update.
          }
        }
      }

      onProgress?.call(
        RuntimeUpdateProgress(
          stage: RuntimeUpdateStage.completed,
          message: '已成功升级并激活 scrcpy v${installed.version}',
        ),
      );
      return installed;
    } finally {
      if (await stageDir.exists()) {
        try {
          await stageDir.delete(recursive: true);
        } catch (_) {}
      }
    }
  }

  Future<RuntimeReleaseInfo> _fetchFromCustomManifest(String url) async {
    final raw = await _getString(url);
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) {
      throw const RuntimeUpdateException('自定义更新清单 JSON 格式无效');
    }

    final version = decoded['version']?.toString().trim() ?? '';
    final platformKey = _platformManifestKey();
    final platformObj = decoded[platformKey];
    if (version.isEmpty || platformObj is! Map<String, dynamic>) {
      throw RuntimeUpdateException('更新清单缺少当前平台字段 ($platformKey)');
    }

    final downloadUrl = platformObj['url']?.toString().trim() ?? '';
    if (downloadUrl.isEmpty) {
      throw RuntimeUpdateException('更新清单中 $platformKey.url 为空');
    }

    final assetName = platformObj['assetName']?.toString().trim().isNotEmpty == true
        ? platformObj['assetName'].toString().trim()
        : Uri.parse(downloadUrl).pathSegments.last;

    return RuntimeReleaseInfo(
      version: version.replaceFirst(RegExp(r'^v'), ''),
      tagName: 'v${version.replaceFirst(RegExp(r'^v'), '')}',
      assetName: assetName,
      downloadUrl: downloadUrl,
      expectedSha256: platformObj['sha256']?.toString(),
      sizeBytes: platformObj['size'] is int ? platformObj['size'] as int : null,
      releaseNotes: decoded['notes']?.toString(),
    );
  }

  Future<RuntimeReleaseInfo> _fetchFromGitHubApi({String? mirrorPrefix}) async {
    final apiUrl = _applyMirrorPrefix(githubLatestApiUrl, mirrorPrefix);
    final raw = await _getString(apiUrl);
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) {
      throw const RuntimeUpdateException('GitHub Releases API 返回格式异常');
    }

    final tagName = decoded['tag_name']?.toString().trim() ?? '';
    final version = tagName.replaceFirst(RegExp(r'^v'), '');
    final assets = decoded['assets'];
    if (version.isEmpty || assets is! List) {
      throw const RuntimeUpdateException('未在 Release 响应中解析到资产列表');
    }

    Map<String, dynamic>? matchedAsset;
    String? sha256Url;

    for (final item in assets) {
      if (item is! Map<String, dynamic>) continue;
      final name = item['name']?.toString() ?? '';
      if (name == 'SHA256SUMS.txt') {
        sha256Url = item['browser_download_url']?.toString();
      }
      if (_matchesCurrentPlatformAsset(name)) {
        matchedAsset = item;
      }
    }

    if (matchedAsset == null) {
      throw RuntimeUpdateException(
        'Release $tagName 中未找到适配当前平台的 scrcpy 发行包。',
      );
    }

    return RuntimeReleaseInfo(
      version: version,
      tagName: tagName,
      assetName: matchedAsset['name'].toString(),
      downloadUrl: matchedAsset['browser_download_url'].toString(),
      sha256SumsUrl: sha256Url,
      sizeBytes:
          matchedAsset['size'] is int ? matchedAsset['size'] as int : null,
      publishedAt: DateTime.tryParse(decoded['published_at']?.toString() ?? ''),
      releaseNotes: decoded['body']?.toString(),
    );
  }

  bool _matchesCurrentPlatformAsset(String assetName) {
    final lower = assetName.toLowerCase();
    if (Platform.isWindows) {
      return lower.startsWith('scrcpy-win64-') && lower.endsWith('.zip');
    }
    if (Platform.isMacOS) {
      final lowerVer = Platform.version.toLowerCase();
      final isArm = lowerVer.contains('arm64') || lowerVer.contains('aarch64');
      final arch = isArm ? 'aarch64' : 'x86_64';
      return lower.startsWith('scrcpy-macos-$arch-') &&
          lower.endsWith('.tar.gz');
    }
    if (Platform.isLinux) {
      return lower.startsWith('scrcpy-linux-x86_64-') &&
          lower.endsWith('.tar.gz');
    }
    return false;
  }

  String _platformManifestKey() {
    if (Platform.isWindows) return 'windows_x64';
    if (Platform.isMacOS) {
      final lowerVer = Platform.version.toLowerCase();
      final isArm = lowerVer.contains('arm64') || lowerVer.contains('aarch64');
      return isArm ? 'macos_arm64' : 'macos_x64';
    }
    return 'linux_x64';
  }

  String _applyMirrorPrefix(String url, String? mirrorPrefix) {
    final prefix = mirrorPrefix?.trim();
    if (prefix == null || prefix.isEmpty) return url;
    final normalized = prefix.endsWith('/') ? prefix : '$prefix/';
    if (url.startsWith(normalized)) return url;
    return '$normalized$url';
  }

  Future<String> _getString(String url) async {
    final client = await SystemProxyHttpClient.create(
      connectionTimeout: const Duration(seconds: 15),
    );
    try {
      final request = await client
          .getUrl(Uri.parse(url))
          .timeout(const Duration(seconds: 15));
      request.headers.set(HttpHeaders.userAgentHeader, 'fScrcpy-Desktop/1.0');
      request.headers.set(HttpHeaders.acceptHeader, 'application/vnd.github+json');

      final response =
          await request.close().timeout(const Duration(seconds: 20));
      final body = await response
          .transform(const Utf8Decoder(allowMalformed: true))
          .join()
          .timeout(const Duration(seconds: 20));

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw RuntimeUpdateException(
          'HTTP ${response.statusCode} 请求失败 ($url)',
        );
      }
      return body;
    } on TimeoutException {
      throw RuntimeUpdateException('请求超时，请检查网络或配置镜像加速地址 ($url)');
    } on SocketException catch (e) {
      throw RuntimeUpdateException('网络连接失败，请检查代理或使用离线 zip 导入', e);
    } finally {
      client.close(force: true);
    }
  }

  Future<void> _downloadFile({
    required String url,
    required File destination,
    RuntimeCancelToken? cancelToken,
    void Function(int received, int total)? onProgress,
  }) async {
    final client = await SystemProxyHttpClient.create(
      connectionTimeout: const Duration(seconds: 20),
    );
    IOSink? sink;
    try {
      final request = await client
          .getUrl(Uri.parse(url))
          .timeout(const Duration(seconds: 20));
      request.headers.set(HttpHeaders.userAgentHeader, 'fScrcpy-Desktop/1.0');

      final response =
          await request.close().timeout(const Duration(seconds: 30));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw RuntimeUpdateException('下载失败：HTTP ${response.statusCode}');
      }

      final total = response.contentLength;
      var received = 0;
      sink = destination.openWrite();

      await for (final chunk in response) {
        if (cancelToken?.isCancelled ?? false) {
          throw const RuntimeUpdateException('下载已取消');
        }
        sink.add(chunk);
        received += chunk.length;
        onProgress?.call(received, total > 0 ? total : 0);
      }
      await sink.flush();
    } on TimeoutException {
      throw const RuntimeUpdateException('下载超时，可尝试配置镜像前缀或导入本地离线包');
    } finally {
      await sink?.close();
      client.close(force: true);
    }
  }

  Future<String> _computeFileSha256(File file) async {
    final digest = await sha256.bind(file.openRead()).first;
    return digest.toString().toLowerCase();
  }

  Future<File?> _findFileRecursively(Directory root, String fileName) async {
    final targetLower = fileName.toLowerCase();
    await for (final entity in root.list(recursive: true, followLinks: false)) {
      if (entity is File && p.basename(entity.path).toLowerCase() == targetLower) {
        return entity;
      }
    }
    return null;
  }

  Future<void> _copyDirectory(Directory source, Directory destination) async {
    if (!await destination.exists()) {
      await destination.create(recursive: true);
    }
    await for (final entity in source.list(recursive: false, followLinks: false)) {
      final targetPath = p.join(destination.path, p.basename(entity.path));
      if (entity is File) {
        await entity.copy(targetPath);
      } else if (entity is Directory) {
        await _copyDirectory(entity, Directory(targetPath));
      }
    }
  }

  Future<_RuntimeStateFile> _readState(Directory root) async {
    final file = File(p.join(root.path, _activeFileName));
    if (!await file.exists()) {
      return const _RuntimeStateFile(activeVersion: null, versions: []);
    }
    try {
      final decoded = jsonDecode(await file.readAsString());
      if (decoded is Map<String, dynamic>) {
        return _RuntimeStateFile.fromJson(decoded);
      }
    } catch (_) {}
    return const _RuntimeStateFile(activeVersion: null, versions: []);
  }

  Future<void> _writeStateAtomically(
    Directory root,
    _RuntimeStateFile state,
  ) async {
    final target = File(p.join(root.path, _activeFileName));
    final tmp = File(p.join(root.path, '$_activeFileName.tmp'));
    const encoder = JsonEncoder.withIndent('  ');
    await tmp.writeAsString(encoder.convert(state.toJson()), flush: true);
    if (await target.exists()) {
      await target.delete();
    }
    await tmp.rename(target.path);
  }
}

class _RuntimeStateFile {
  const _RuntimeStateFile({
    required this.activeVersion,
    required this.versions,
  });

  final String? activeVersion;
  final List<InstalledRuntimeVersion> versions;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'activeVersion': activeVersion,
        'versions': versions.map((v) => v.toJson()).toList(),
      };

  factory _RuntimeStateFile.fromJson(Map<String, dynamic> json) {
    final rawList = json['versions'];
    final list = <InstalledRuntimeVersion>[];
    if (rawList is List) {
      for (final item in rawList) {
        if (item is Map<String, dynamic>) {
          list.add(InstalledRuntimeVersion.fromJson(item));
        }
      }
    }
    final active = json['activeVersion']?.toString().trim();
    return _RuntimeStateFile(
      activeVersion: (active == null || active.isEmpty) ? null : active,
      versions: list,
    );
  }
}
