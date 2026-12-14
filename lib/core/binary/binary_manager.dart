import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import 'binary_info.dart';
import 'runtime_manager.dart';

/// Discovers, validates, and probes local adb and scrcpy executables using
/// 4-tier resolution: Custom Path -> Managed Hot-Update -> Bundled -> System PATH.
class BinaryManager {
  const BinaryManager({this.runtimeManager = const RuntimeManager()});

  final RuntimeManager runtimeManager;

  static const Duration _probeTimeout = Duration(seconds: 5);

  Future<EnvironmentStatus> inspect({
    String? customAdbPath,
    String? customScrcpyPath,
  }) async {
    final adbFuture = probeBinary(
      baseName: 'adb',
      versionArgs: const ['version'],
      customPath: customAdbPath,
      fallbackCandidates: _adbFallbackCandidates(),
      versionParser: parseAdbVersion,
    );
    final scrcpyFuture = probeBinary(
      baseName: 'scrcpy',
      versionArgs: const ['--version'],
      customPath: customScrcpyPath,
      fallbackCandidates: _scrcpyFallbackCandidates(),
      versionParser: _parseScrcpyVersion,
    );
    final studioCandidateFuture = discoverAndroidStudioAdb();

    final (adbInfo, scrcpyInfo, studioCandidate) =
        await (adbFuture, scrcpyFuture, studioCandidateFuture).wait;

    final capability = scrcpyInfo.isAvailable
        ? ScrcpyCapability.parse(scrcpyInfo.rawOutput)
        : const ScrcpyCapability.unknown();

    final adbAlignment = await _evaluateAdbAlignment(
      activeAdb: adbInfo,
      studioCandidate: studioCandidate,
    );

    return EnvironmentStatus(
      adb: adbInfo,
      scrcpy: scrcpyInfo,
      scrcpyCapability: capability,
      checkedAt: DateTime.now(),
      adbAlignment: adbAlignment,
    );
  }

  Future<BinaryInfo> probeBinary({
    required String baseName,
    required List<String> versionArgs,
    String? customPath,
    List<String> fallbackCandidates = const [],
    required String? Function(String output) versionParser,
  }) async {
    final normalizedCustom = customPath?.trim();
    final isCustom = normalizedCustom != null && normalizedCustom.isNotEmpty;

    String? resolvedPath;
    BinarySource source = BinarySource.missing;

    if (isCustom) {
      final file = File(normalizedCustom);
      if (await file.exists()) {
        resolvedPath = file.path;
        source = BinarySource.custom;
      } else {
        return BinaryInfo.missing(
          name: baseName,
          source: BinarySource.custom,
          error: 'Custom path does not exist: $normalizedCustom',
        );
      }
    } else {
      // L2 & L3: Managed hot-updated runtime or bundled release runtime
      final managedOrBundled =
          await runtimeManager.resolveManagedOrBundled(baseName);
      if (managedOrBundled != null) {
        resolvedPath = managedOrBundled.path;
        source = managedOrBundled.source;
      } else {
        // L4: System PATH & common install locations
        resolvedPath = await _findExecutableInPath(
          baseName,
          fallbackCandidates: fallbackCandidates,
        );
        if (resolvedPath != null) {
          source = BinarySource.systemPath;
        }
      }

      if (resolvedPath == null) {
        return BinaryInfo.missing(
          name: baseName,
          error:
              '$baseName 未在内置运行时或系统 PATH 中找到，可通过“运行时升级”在线下载或导入离线包。',
        );
      }
    }

    try {
      final result = await Process.run(
        resolvedPath,
        versionArgs,
        stdoutEncoding: const Utf8Codec(allowMalformed: true),
        stderrEncoding: const Utf8Codec(allowMalformed: true),
      ).timeout(_probeTimeout);

      final combined = '${result.stdout ?? ''}\n${result.stderr ?? ''}'.trim();
      if (result.exitCode != 0) {
        return BinaryInfo(
          name: baseName,
          path: resolvedPath,
          version: null,
          rawOutput: combined,
          source: source,
          error: 'Exited with code ${result.exitCode}',
        );
      }

      return BinaryInfo(
        name: baseName,
        path: resolvedPath,
        version: versionParser(combined) ?? 'Detected',
        rawOutput: combined,
        source: source,
        protocolVersion: baseName == 'adb' ? parseAdbProtocolVersion(combined) : null,
        packageVersion: baseName == 'adb' ? parseAdbPackageVersion(combined) : null,
      );
    } on TimeoutException {
      return BinaryInfo(
        name: baseName,
        path: resolvedPath,
        version: null,
        rawOutput: '',
        source: source,
        error: 'Timed out while probing $baseName version.',
      );
    } on ProcessException catch (e) {
      return BinaryInfo(
        name: baseName,
        path: resolvedPath,
        version: null,
        rawOutput: '',
        source: source,
        error: e.message,
      );
    }
  }

  Future<String?> _findExecutableInPath(
    String baseName, {
    List<String> fallbackCandidates = const [],
  }) async {
    final executableNames = Platform.isWindows
        ? <String>['$baseName.exe', baseName]
        : <String>[baseName];

    final pathEnv = Platform.environment['PATH'] ?? '';
    final separator = Platform.isWindows ? ';' : ':';
    for (final rawDir in pathEnv.split(separator)) {
      final dir = rawDir.trim().replaceAll('"', '');
      if (dir.isEmpty) continue;
      for (final fileName in executableNames) {
        final candidate = p.join(dir, fileName);
        if (await File(candidate).exists()) {
          return candidate;
        }
      }
    }

    for (final candidate in fallbackCandidates) {
      if (candidate.isEmpty) continue;
      if (await File(candidate).exists()) {
        return candidate;
      }
    }

    return null;
  }

  List<String> _adbFallbackCandidates() {
    final env = Platform.environment;
    final exe = Platform.isWindows ? 'adb.exe' : 'adb';
    final candidates = <String>[];

    final androidHome = env['ANDROID_HOME'] ?? env['ANDROID_SDK_ROOT'];
    if (androidHome != null && androidHome.isNotEmpty) {
      candidates.add(p.join(androidHome, 'platform-tools', exe));
    }

    if (Platform.isWindows) {
      final localAppData = env['LOCALAPPDATA'];
      if (localAppData != null && localAppData.isNotEmpty) {
        candidates.add(
          p.join(localAppData, 'Android', 'Sdk', 'platform-tools', exe),
        );
      }
    } else if (Platform.isMacOS) {
      final home = env['HOME'];
      if (home != null && home.isNotEmpty) {
        candidates.add(
          p.join(home, 'Library', 'Android', 'sdk', 'platform-tools', exe),
        );
      }
      candidates.add('/opt/homebrew/bin/adb');
      candidates.add('/usr/local/bin/adb');
    } else {
      final home = env['HOME'];
      if (home != null && home.isNotEmpty) {
        candidates.add(p.join(home, 'Android', 'Sdk', 'platform-tools', exe));
      }
    }

    return candidates;
  }

  List<String> _scrcpyFallbackCandidates() {
    final env = Platform.environment;
    final exe = Platform.isWindows ? 'scrcpy.exe' : 'scrcpy';
    final candidates = <String>[];

    if (Platform.isWindows) {
      final userProfile = env['USERPROFILE'];
      if (userProfile != null && userProfile.isNotEmpty) {
        candidates.add(p.join(userProfile, 'scoop', 'shims', exe));
      }
      candidates.add(r'C:\scrcpy\scrcpy.exe');
    } else if (Platform.isMacOS) {
      candidates.add('/opt/homebrew/bin/scrcpy');
      candidates.add('/usr/local/bin/scrcpy');
    }

    return candidates;
  }

  static String? parseAdbVersion(String output) {
    final match = RegExp(
      r'Android Debug Bridge version\s+([0-9.]+)',
    ).firstMatch(output);
    if (match != null) return match.group(1);

    final fallback = RegExp(r'Version\s+([0-9.a-zA-Z-]+)').firstMatch(output);
    return fallback?.group(1);
  }

  /// Extracts the numeric ADB server/client protocol version (e.g. `41` from
  /// `Android Debug Bridge version 1.0.41`).
  static int? parseAdbProtocolVersion(String output) {
    final match = RegExp(
      r'Android Debug Bridge version\s+\d+\.\d+\.(\d+)',
    ).firstMatch(output);
    return match != null ? int.tryParse(match.group(1) ?? '') : null;
  }

  /// Extracts the platform-tools package version (e.g. `37.0.1-15733141` from
  /// `Version 37.0.1-15733141`).
  static String? parseAdbPackageVersion(String output) {
    final match = RegExp(
      r'^Version\s+([0-9.a-zA-Z-]+)',
      multiLine: true,
    ).firstMatch(output);
    return match?.group(1)?.trim();
  }

  /// Parses Android SDK `<homePath value="..."/>` entries from Android Studio's
  /// `options/jdk.table.xml`, expanding `$USER_HOME$` against [userHome].
  static List<String> parseAndroidStudioSdkPathsFromJdkTable(
    String xmlContent, {
    String? userHome,
  }) {
    final results = <String>[];
    final jdkBlockPattern = RegExp(
      r'<jdk\b[^>]*>([\s\S]*?)</jdk>',
      caseSensitive: false,
    );
    final typePattern = RegExp(
      r'<type\s+value="Android SDK"\s*/?>',
      caseSensitive: false,
    );
    final homePathPattern = RegExp(
      r'<homePath\s+value="([^"]+)"\s*/?>',
      caseSensitive: false,
    );

    for (final block in jdkBlockPattern.allMatches(xmlContent)) {
      final body = block.group(1) ?? '';
      if (!typePattern.hasMatch(body)) continue;
      final homeMatch = homePathPattern.firstMatch(body);
      if (homeMatch == null) continue;
      var rawPath = homeMatch.group(1)!.trim();
      if (rawPath.isEmpty) continue;
      if (userHome != null && userHome.isNotEmpty) {
        final normalizedHome = userHome.replaceAll('\\', '/');
        rawPath = rawPath.replaceAll(r'$USER_HOME$', normalizedHome);
      }
      final normalized = p.normalize(rawPath);
      if (!results.contains(normalized)) {
        results.add(normalized);
      }
    }
    return results;
  }

  /// Discovers the Android Studio / Android SDK `platform-tools/adb` binary.
  Future<({String path, String source})?> discoverAndroidStudioAdb() async {
    final env = Platform.environment;
    final exe = Platform.isWindows ? 'adb.exe' : 'adb';
    final candidates = <({String path, String source})>[];
    final seen = <String>{};

    void addSdkRoot(String? sdkDir, String source) {
      final cleaned = sdkDir?.trim().replaceAll('"', '');
      if (cleaned == null || cleaned.isEmpty) return;
      final adbPath = p.normalize(p.join(cleaned, 'platform-tools', exe));
      final key = Platform.isWindows ? adbPath.toLowerCase() : adbPath;
      if (seen.add(key)) {
        candidates.add((path: adbPath, source: source));
      }
    }

    // 1. Explicit environment variables.
    addSdkRoot(env['ANDROID_HOME'], 'ANDROID_HOME');
    addSdkRoot(env['ANDROID_SDK_ROOT'], 'ANDROID_SDK_ROOT');

    // 2. Android Studio config directories (newest version first).
    final studioSdkPaths = await _discoverSdkPathsFromAndroidStudioConfigs(env);
    for (final sdkDir in studioSdkPaths) {
      addSdkRoot(sdkDir, 'Android Studio');
    }

    // 3. Platform default Android SDK installation paths.
    if (Platform.isWindows) {
      final localAppData = env['LOCALAPPDATA'];
      if (localAppData != null && localAppData.isNotEmpty) {
        addSdkRoot(p.join(localAppData, 'Android', 'Sdk'), 'Default SDK');
      }
      addSdkRoot(r'C:\Android\Sdk', 'Default SDK');
      addSdkRoot(r'D:\Android\Sdk', 'Default SDK');
    } else if (Platform.isMacOS) {
      final home = env['HOME'];
      if (home != null && home.isNotEmpty) {
        addSdkRoot(p.join(home, 'Library', 'Android', 'sdk'), 'Default SDK');
      }
    } else {
      final home = env['HOME'];
      if (home != null && home.isNotEmpty) {
        addSdkRoot(p.join(home, 'Android', 'Sdk'), 'Default SDK');
      }
    }

    for (final candidate in candidates) {
      if (await File(candidate.path).exists()) {
        return candidate;
      }
    }
    return null;
  }

  Future<List<String>> _discoverSdkPathsFromAndroidStudioConfigs(
    Map<String, String> env,
  ) async {
    final userHome = Platform.isWindows ? env['USERPROFILE'] : env['HOME'];
    final configRoots = <Directory>[];

    if (Platform.isWindows) {
      final appData = env['APPDATA'];
      if (appData != null && appData.isNotEmpty) {
        configRoots.add(Directory(p.join(appData, 'Google')));
      }
    } else if (Platform.isMacOS) {
      if (userHome != null && userHome.isNotEmpty) {
        configRoots.add(
          Directory(p.join(userHome, 'Library', 'Application Support', 'Google')),
        );
      }
    } else {
      final xdgConfig = env['XDG_CONFIG_HOME'];
      if (xdgConfig != null && xdgConfig.isNotEmpty) {
        configRoots.add(Directory(p.join(xdgConfig, 'Google')));
      } else if (userHome != null && userHome.isNotEmpty) {
        configRoots.add(Directory(p.join(userHome, '.config', 'Google')));
      }
    }

    final studioDirs = <Directory>[];
    for (final root in configRoots) {
      try {
        if (!await root.exists()) continue;
        await for (final entity in root.list(followLinks: false)) {
          if (entity is Directory) {
            final name = p.basename(entity.path);
            if (name.startsWith('AndroidStudio')) {
              studioDirs.add(entity);
            }
          }
        }
      } catch (_) {}
    }

    // Sort descending so newest AndroidStudio version (e.g. 2026.2 > 2025.3) wins.
    studioDirs.sort((a, b) => p.basename(b.path).compareTo(p.basename(a.path)));

    final sdkPaths = <String>[];
    for (final dir in studioDirs.take(5)) {
      final jdkTable = File(p.join(dir.path, 'options', 'jdk.table.xml'));
      try {
        if (!await jdkTable.exists()) continue;
        final content = await jdkTable.readAsString();
        for (final sdk in parseAndroidStudioSdkPathsFromJdkTable(
          content,
          userHome: userHome,
        )) {
          if (!sdkPaths.contains(sdk)) {
            sdkPaths.add(sdk);
          }
        }
      } catch (_) {}
    }
    return sdkPaths;
  }

  /// Compares [activeAdb] against [studioAdb] to detect ADB server conflicts.
  static AdbAlignmentReport compareAdbAlignment({
    required BinaryInfo activeAdb,
    required BinaryInfo? studioAdb,
    String? discoverySource,
  }) {
    if (studioAdb == null || !studioAdb.isAvailable) {
      return AdbAlignmentReport.sdkNotFound(activeAdb);
    }

    if (activeAdb.isAvailable &&
        _pathsEqual(activeAdb.path!, studioAdb.path!)) {
      return AdbAlignmentReport(
        status: AdbAlignmentStatus.aligned,
        activeAdb: activeAdb,
        studioAdb: studioAdb,
        discoverySource: discoverySource,
      );
    }

    final activeProto = activeAdb.protocolVersion;
    final studioProto = studioAdb.protocolVersion;
    if (activeProto != null &&
        studioProto != null &&
        activeProto != studioProto) {
      return AdbAlignmentReport(
        status: AdbAlignmentStatus.protocolConflict,
        activeAdb: activeAdb,
        studioAdb: studioAdb,
        discoverySource: discoverySource,
      );
    }

    final activePkg = activeAdb.shortPackageVersion;
    final studioPkg = studioAdb.shortPackageVersion;
    if (activePkg != null && studioPkg != null && activePkg != studioPkg) {
      return AdbAlignmentReport(
        status: AdbAlignmentStatus.revisionMismatch,
        activeAdb: activeAdb,
        studioAdb: studioAdb,
        discoverySource: discoverySource,
      );
    }

    if (!activeAdb.isAvailable) {
      return AdbAlignmentReport(
        status: AdbAlignmentStatus.protocolConflict,
        activeAdb: activeAdb,
        studioAdb: studioAdb,
        discoverySource: discoverySource,
      );
    }

    return AdbAlignmentReport(
      status: AdbAlignmentStatus.sameVersionDifferentPath,
      activeAdb: activeAdb,
      studioAdb: studioAdb,
      discoverySource: discoverySource,
    );
  }

  Future<AdbAlignmentReport> _evaluateAdbAlignment({
    required BinaryInfo activeAdb,
    required ({String path, String source})? studioCandidate,
  }) async {
    if (studioCandidate == null) {
      return AdbAlignmentReport.sdkNotFound(activeAdb);
    }

    // Fast path: if active ADB already points to the exact same path, skip extra subprocess.
    if (activeAdb.isAvailable &&
        _pathsEqual(activeAdb.path!, studioCandidate.path)) {
      return AdbAlignmentReport(
        status: AdbAlignmentStatus.aligned,
        activeAdb: activeAdb,
        studioAdb: activeAdb,
        discoverySource: studioCandidate.source,
      );
    }

    final studioInfo = await probeBinary(
      baseName: 'adb',
      versionArgs: const ['version'],
      customPath: studioCandidate.path,
      versionParser: parseAdbVersion,
    );

    return compareAdbAlignment(
      activeAdb: activeAdb,
      studioAdb: studioInfo,
      discoverySource: studioCandidate.source,
    );
  }

  static bool _pathsEqual(String a, String b) {
    final na = p.normalize(a);
    final nb = p.normalize(b);
    return Platform.isWindows
        ? na.toLowerCase() == nb.toLowerCase()
        : na == nb;
  }

  static String? _parseScrcpyVersion(String output) {
    final match = RegExp(r'scrcpy\s+([0-9.]+)').firstMatch(output);
    return match?.group(1);
  }
}
