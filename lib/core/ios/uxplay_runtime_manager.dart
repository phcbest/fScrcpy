import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:archive/archive_io.dart';
import 'package:path/path.dart' as p;

import '../network/system_proxy_http_client.dart';
import '../storage/app_data_paths.dart';

/// Progress stages for downloading / installing the managed `UxPlay` runtime.
enum UxPlayInstallStage {
  idle,
  fetchingMetadata,
  downloading,
  extracting,
  completed,
  failed,
}

class UxPlayInstallProgress {
  const UxPlayInstallProgress({
    required this.stage,
    required this.message,
    this.fraction,
    this.version,
  });

  final UxPlayInstallStage stage;
  final String message;
  final double? fraction;
  final String? version;
}

/// Manages the `<AppDataDir>/runtime/uxplay/` directory with:
/// - 1-click online download on Windows (`leapbtw/uxplay-windows` GitHub Releases)
///   with system proxy detection & optional mirror prefix;
/// - Offline ZIP archive import with Zip-Slip protection;
/// - macOS Homebrew `brew install uxplay` helper.
class UxPlayRuntimeManager {
  const UxPlayRuntimeManager();

  static const String windowsReleaseApi =
      'https://api.github.com/repos/leapbtw/uxplay-windows/releases/latest';

  Future<Directory> managedDir() async {
    final root = await AppDataPaths.resolveAppDataDir();
    return Directory(p.join(root.path, 'runtime', 'uxplay'));
  }

  /// Searches `<AppDataDir>/runtime/uxplay/` (recursively up to 2 levels) for
  /// `uxplay.exe` / `uxplay`.
  Future<String?> findManagedExecutable() async {
    final dir = await managedDir();
    if (!await dir.exists()) return null;
    return _findUxPlayInDir(dir.path);
  }

  static const List<String> _windowsExeNames = <String>[
    'uxplay.exe',
    'uxplay-windows.exe',
  ];

  static String? _findUxPlayInDir(String rootDir) {
    final targetNames =
        Platform.isWindows ? _windowsExeNames : const <String>['uxplay'];
    final root = Directory(rootDir);
    if (!root.existsSync()) return null;

    for (final name in targetNames) {
      final direct = File(p.join(rootDir, name));
      if (direct.existsSync()) return direct.path;
    }

    final lowerSet = targetNames.map((n) => n.toLowerCase()).toSet();
    try {
      String? fallback;
      for (final entity in root.listSync(recursive: true, followLinks: false)) {
        if (entity is File) {
          final base = p.basename(entity.path).toLowerCase();
          if (base == targetNames.first.toLowerCase()) {
            return entity.path;
          }
          if (lowerSet.contains(base)) {
            fallback ??= entity.path;
          }
        }
      }
      if (fallback != null) return fallback;
    } catch (_) {}
    return null;
  }

  /// Selects the matching portable `.zip` release asset for [isArm64].
  static Map<String, dynamic>? selectWindowsZipAsset(
    List<Map<String, dynamic>> assets, {
    required bool isArm64,
  }) {
    final zips = assets.where((a) {
      final n = (a['name']?.toString() ?? '').toLowerCase();
      return n.endsWith('.zip');
    }).toList(growable: false);
    if (zips.isEmpty) return null;

    if (isArm64) {
      return zips.where((a) {
            final n = (a['name']?.toString() ?? '').toLowerCase();
            return n.contains('arm64') || n.contains('aarch64');
          }).firstOrNull ??
          zips.first;
    }

    // x64: prefer explicit x64/amd64/win64 tag, else any non-arm64 zip (e.g. uxplay-windows.zip).
    return zips.where((a) {
          final n = (a['name']?.toString() ?? '').toLowerCase();
          return n.contains('x64') || n.contains('amd64') || n.contains('win64');
        }).firstOrNull ??
        zips.where((a) {
          final n = (a['name']?.toString() ?? '').toLowerCase();
          return !n.contains('arm64') && !n.contains('aarch64');
        }).firstOrNull ??
        zips.first;
  }

  /// Downloads the latest Windows portable `uxplay-windows` release ZIP and
  /// extracts it into `<AppDataDir>/runtime/uxplay/`.
  Future<String> downloadLatestWindows({
    String? mirrorPrefix,
    required void Function(UxPlayInstallProgress progress) onProgress,
  }) async {
    if (!Platform.isWindows) {
      throw UnsupportedError(
        'Direct ZIP download is for Windows. On macOS run `brew install uxplay`; on Linux run `sudo apt install uxplay`.',
      );
    }

    onProgress(
      const UxPlayInstallProgress(
        stage: UxPlayInstallStage.fetchingMetadata,
        message: 'Querying latest uxplay-windows release...',
      ),
    );

    final http = await SystemProxyHttpClient.create(
      connectionTimeout: const Duration(seconds: 15),
    );
    try {
      final metaReq = await http.getUrl(Uri.parse(windowsReleaseApi));
      metaReq.headers.set(HttpHeaders.userAgentHeader, 'fScrcpy');
      metaReq.headers.set(HttpHeaders.acceptHeader, 'application/vnd.github+json');
      final metaRes = await metaReq.close().timeout(const Duration(seconds: 20));
      final metaBody = await metaRes.transform(utf8.decoder).join();
      if (metaRes.statusCode < 200 || metaRes.statusCode >= 300) {
        throw HttpException(
          'GitHub Releases API returned HTTP ${metaRes.statusCode}',
        );
      }

      final json = jsonDecode(metaBody) as Map<String, dynamic>;
      final tag = json['tag_name']?.toString() ?? 'latest';
      final assets = (json['assets'] as List?)?.cast<Map<String, dynamic>>() ??
          const <Map<String, dynamic>>[];

      final isArm64 = (Platform.environment['PROCESSOR_ARCHITECTURE'] ?? '')
          .toUpperCase()
          .contains('ARM64');

      final chosen = selectWindowsZipAsset(assets, isArm64: isArm64);

      if (chosen == null) {
        throw StateError('No portable .zip asset found in uxplay-windows $tag.');
      }

      final assetName = chosen['name']?.toString() ?? 'uxplay-windows.zip';
      var downloadUrl = chosen['browser_download_url']?.toString() ?? '';
      if (downloadUrl.isEmpty) {
        throw StateError('Missing download URL for $assetName');
      }

      final prefix = mirrorPrefix?.trim() ?? '';
      if (prefix.isNotEmpty) {
        final cleanPrefix = prefix.endsWith('/') ? prefix : '$prefix/';
        downloadUrl = '$cleanPrefix$downloadUrl';
      }

      final targetDir = await managedDir();
      await targetDir.create(recursive: true);
      final tmpZip = File(p.join(targetDir.path, '.uxplay_download.zip'));

      onProgress(
        UxPlayInstallProgress(
          stage: UxPlayInstallStage.downloading,
          message: 'Downloading $assetName ($tag)...',
          fraction: 0.0,
          version: tag,
        ),
      );

      final req = await http.getUrl(Uri.parse(downloadUrl));
      req.headers.set(HttpHeaders.userAgentHeader, 'fScrcpy');
      final res = await req.close().timeout(const Duration(seconds: 30));
      if (res.statusCode < 200 || res.statusCode >= 300) {
        throw HttpException('Download failed (HTTP ${res.statusCode})');
      }

      final total = res.contentLength;
      var received = 0;
      final sink = tmpZip.openWrite();
      var lastEmitMs = 0;
      try {
        await for (final chunk in res) {
          sink.add(chunk);
          received += chunk.length;
          final now = DateTime.now().millisecondsSinceEpoch;
          if (now - lastEmitMs >= 140) {
            lastEmitMs = now;
            final frac = total > 0 ? (received / total).clamp(0.0, 1.0) : null;
            onProgress(
              UxPlayInstallProgress(
                stage: UxPlayInstallStage.downloading,
                message: 'Downloading $assetName ($tag)...',
                fraction: frac,
                version: tag,
              ),
            );
          }
        }
      } finally {
        await sink.flush();
        await sink.close();
      }

      try {
        return await importOfflineZip(
          tmpZip.path,
          versionHint: tag,
          onProgress: onProgress,
        );
      } finally {
        if (await tmpZip.exists()) {
          try {
            await tmpZip.delete();
          } catch (_) {}
        }
      }
    } finally {
      http.close(force: true);
    }
  }

  /// Extracts a local portable UxPlay `.zip` archive into `<AppDataDir>/runtime/uxplay/`
  /// in a background Isolate with Zip-Slip path sanitization.
  Future<String> importOfflineZip(
    String zipPath, {
    String? versionHint,
    required void Function(UxPlayInstallProgress progress) onProgress,
  }) async {
    final zipFile = File(zipPath);
    if (!await zipFile.exists()) {
      throw StateError('Archive does not exist: $zipPath');
    }

    onProgress(
      UxPlayInstallProgress(
        stage: UxPlayInstallStage.extracting,
        message: 'Extracting UxPlay runtime...',
        version: versionHint,
      ),
    );

    final destDir = await managedDir();
    final stagingDir = Directory('${destDir.path}_staging');
    if (await stagingDir.exists()) {
      await stagingDir.delete(recursive: true);
    }
    await stagingDir.create(recursive: true);

    await Isolate.run(() {
      final bytes = File(zipPath).readAsBytesSync();
      final archive = ZipDecoder().decodeBytes(bytes);
      final canonicalRoot = p.canonicalize(stagingDir.path);
      for (final file in archive) {
        final rawName = file.name.replaceAll('\\', '/');
        if (rawName.isEmpty || rawName.contains('..')) continue;
        final outPath = p.canonicalize(p.join(canonicalRoot, rawName));
        if (!p.isWithin(canonicalRoot, outPath) && outPath != canonicalRoot) {
          continue;
        }
        if (file.isFile) {
          final outFile = File(outPath);
          outFile.parent.createSync(recursive: true);
          outFile.writeAsBytesSync(file.content as List<int>, flush: true);
        } else {
          Directory(outPath).createSync(recursive: true);
        }
      }
    });

    final foundInStaging = _findUxPlayInDir(stagingDir.path);
    if (foundInStaging == null) {
      await stagingDir.delete(recursive: true);
      throw StateError(
        'Could not find uxplay executable inside archive: ${p.basename(zipPath)}',
      );
    }

    // Swap staging into destDir atomically.
    if (await destDir.exists()) {
      await destDir.delete(recursive: true);
    }
    await stagingDir.rename(destDir.path);

    final finalExe = _findUxPlayInDir(destDir.path)!;
    onProgress(
      UxPlayInstallProgress(
        stage: UxPlayInstallStage.completed,
        message: 'UxPlay ready (${versionHint ?? "local"})',
        fraction: 1.0,
        version: versionHint,
      ),
    );
    return finalExe;
  }

  /// Convenience installer for macOS when Homebrew is present.
  Future<void> installViaHomebrew({
    required void Function(UxPlayInstallProgress progress) onProgress,
  }) async {
    final brew = File('/opt/homebrew/bin/brew').existsSync()
        ? '/opt/homebrew/bin/brew'
        : (File('/usr/local/bin/brew').existsSync()
            ? '/usr/local/bin/brew'
            : 'brew');

    onProgress(
      const UxPlayInstallProgress(
        stage: UxPlayInstallStage.downloading,
        message: 'Running brew install uxplay...',
      ),
    );
    final res = await Process.run(brew, const <String>['install', 'uxplay']);
    if (res.exitCode != 0) {
      throw StateError(
        'brew install uxplay failed (code=${res.exitCode}): ${res.stderr}',
      );
    }
    onProgress(
      const UxPlayInstallProgress(
        stage: UxPlayInstallStage.completed,
        message: 'UxPlay installed via Homebrew',
        fraction: 1.0,
      ),
    );
  }
}
