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
    final results = await Future.wait<BinaryInfo>([
      probeBinary(
        baseName: 'adb',
        versionArgs: const ['version'],
        customPath: customAdbPath,
        fallbackCandidates: _adbFallbackCandidates(),
        versionParser: _parseAdbVersion,
      ),
      probeBinary(
        baseName: 'scrcpy',
        versionArgs: const ['--version'],
        customPath: customScrcpyPath,
        fallbackCandidates: _scrcpyFallbackCandidates(),
        versionParser: _parseScrcpyVersion,
      ),
    ]);

    final adbInfo = results[0];
    final scrcpyInfo = results[1];
    final capability = scrcpyInfo.isAvailable
        ? ScrcpyCapability.parse(scrcpyInfo.rawOutput)
        : const ScrcpyCapability.unknown();

    return EnvironmentStatus(
      adb: adbInfo,
      scrcpy: scrcpyInfo,
      scrcpyCapability: capability,
      checkedAt: DateTime.now(),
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

  static String? _parseAdbVersion(String output) {
    final match = RegExp(
      r'Android Debug Bridge version\s+([0-9.]+)',
    ).firstMatch(output);
    if (match != null) return match.group(1);

    final fallback = RegExp(r'Version\s+([0-9.a-zA-Z-]+)').firstMatch(output);
    return fallback?.group(1);
  }

  static String? _parseScrcpyVersion(String output) {
    final match = RegExp(r'scrcpy\s+([0-9.]+)').firstMatch(output);
    return match?.group(1);
  }
}
