import 'dart:io';

import 'package:path/path.dart' as p;

import 'uxplay_runtime_manager.dart';

/// Discovery status of an external iOS helper binary (`uxplay`).
class IosToolStatus {
  const IosToolStatus({
    required this.name,
    this.executablePath,
    this.sourceLabel,
  });

  final String name;
  final String? executablePath;
  final String? sourceLabel;

  bool get isAvailable =>
      executablePath != null && executablePath!.trim().isNotEmpty;
}

/// Discovery status of platform mDNS / Bonjour service needed by AirPlay 2.
enum IosBonjourStatus {
  nativeSupported,
  running,
  installedStopped,
  missing,
  unknown,
}

/// Snapshot of local iOS / iPadOS AirPlay mirroring runtime dependencies.
class IosEnvironmentStatus {
  const IosEnvironmentStatus({
    required this.uxPlay,
    required this.bonjourStatus,
  });

  final IosToolStatus uxPlay;
  final IosBonjourStatus bonjourStatus;

  bool get isAirPlayReady =>
      uxPlay.isAvailable &&
      (bonjourStatus == IosBonjourStatus.nativeSupported ||
          bonjourStatus == IosBonjourStatus.running);
}

/// Cross-platform resolver for iOS / iPadOS AirPlay (`uxplay`) and mDNS/Bonjour.
///
/// Completely decoupled from Android ADB / `scrcpy` binary resolution.
class IosRuntimeResolver {
  const IosRuntimeResolver();

  Future<IosEnvironmentStatus> inspect({String? customUxPlayPath}) async {
    final uxPlay = await _resolveUxPlay(customUxPlayPath: customUxPlayPath);
    final bonjour = await _probeBonjour(uxPlayPath: uxPlay.executablePath);

    return IosEnvironmentStatus(
      uxPlay: uxPlay,
      bonjourStatus: bonjour,
    );
  }

  Future<IosToolStatus> _resolveUxPlay({String? customUxPlayPath}) async {
    final targetNames = Platform.isWindows
        ? const <String>['uxplay.exe', 'uxplay-windows.exe']
        : const <String>['uxplay'];

    // L1: Custom user-configured path.
    final custom = customUxPlayPath?.trim();
    if (custom != null && custom.isNotEmpty) {
      if (File(custom).existsSync()) {
        return IosToolStatus(
          name: 'uxplay',
          executablePath: custom,
          sourceLabel: 'custom',
        );
      }
      final candidate = _findExecutableRecursively(custom, targetNames);
      if (candidate != null) {
        return IosToolStatus(
          name: 'uxplay',
          executablePath: candidate,
          sourceLabel: 'custom',
        );
      }
    }

    // L2: App-managed hot-downloaded runtime (`<AppDataDir>/runtime/uxplay/`).
    final managed = await const UxPlayRuntimeManager().findManagedExecutable();
    if (managed != null) {
      return IosToolStatus(
        name: 'uxplay',
        executablePath: managed,
        sourceLabel: 'managed',
      );
    }

    // L3: Release-bundled runtime (`<exeDir>/runtime/uxplay/` + dev fallback).
    final exeDir = p.dirname(Platform.resolvedExecutable);
    final platformSubdir = Platform.isWindows
        ? 'windows'
        : (Platform.isMacOS ? 'macos' : 'linux');
    final bundledDirs = <String>[
      p.join(exeDir, 'runtime', 'uxplay'),
      p.join(exeDir, 'uxplay'),
      if (Platform.isMacOS)
        p.normalize(
          p.join(exeDir, '..', 'Resources', 'runtime', 'uxplay'),
        ),
      p.join(Directory.current.path, 'third_party', 'uxplay', platformSubdir),
    ];
    for (final dir in bundledDirs) {
      final found = _findExecutableRecursively(dir, targetNames);
      if (found != null) {
        return IosToolStatus(
          name: 'uxplay',
          executablePath: found,
          sourceLabel: 'bundled',
        );
      }
    }

    // L4: System PATH & well-known installation locations.
    for (final binName in targetNames) {
      final fromPath = await _findOnPath(binName);
      if (fromPath != null) {
        return IosToolStatus(
          name: 'uxplay',
          executablePath: fromPath,
          sourceLabel: 'PATH',
        );
      }
    }

    final known = _knownUxPlayPaths();
    for (final cand in known) {
      if (File(cand).existsSync()) {
        return IosToolStatus(
          name: 'uxplay',
          executablePath: cand,
          sourceLabel: 'system',
        );
      }
    }

    return const IosToolStatus(name: 'uxplay');
  }

  static String? _findExecutableRecursively(
    String dirPath,
    List<String> fileNames,
  ) {
    final dir = Directory(dirPath);
    if (!dir.existsSync()) return null;
    for (final fileName in fileNames) {
      final direct = File(p.join(dirPath, fileName));
      if (direct.existsSync()) return direct.path;
    }
    final lowerSet = fileNames.map((f) => f.toLowerCase()).toSet();
    final preferred = fileNames.first.toLowerCase();
    try {
      String? fallback;
      for (final entity in dir.listSync(recursive: true, followLinks: false)) {
        if (entity is File) {
          final base = p.basename(entity.path).toLowerCase();
          if (base == preferred) return entity.path;
          if (lowerSet.contains(base)) fallback ??= entity.path;
        }
      }
      if (fallback != null) return fallback;
    } catch (_) {}
    return null;
  }

  List<String> _knownUxPlayPaths() {
    if (Platform.isWindows) {
      final localAppData = Platform.environment['LOCALAPPDATA'] ?? '';
      final programFiles = Platform.environment['ProgramFiles'] ?? r'C:\Program Files';
      return <String>[
        if (localAppData.isNotEmpty)
          p.join(localAppData, 'Programs', 'uxplay', 'uxplay.exe'),
        if (localAppData.isNotEmpty)
          p.join(localAppData, 'Programs', 'uxplay-windows', 'uxplay-windows.exe'),
        if (localAppData.isNotEmpty)
          p.join(localAppData, 'Programs', 'UxPlay', 'uxplay.exe'),
        p.join(programFiles, 'uxplay-windows', 'uxplay-windows.exe'),
        p.join(programFiles, 'UxPlay', 'uxplay.exe'),
        r'C:\msys64\ucrt64\bin\uxplay.exe',
        r'C:\msys64\mingw64\bin\uxplay.exe',
      ];
    }
    if (Platform.isMacOS) {
      return const <String>[
        '/opt/homebrew/bin/uxplay',
        '/usr/local/bin/uxplay',
      ];
    }
    return const <String>[
      '/usr/bin/uxplay',
      '/usr/local/bin/uxplay',
    ];
  }

  Future<IosBonjourStatus> _probeBonjour({String? uxPlayPath}) async {
    if (Platform.isMacOS) {
      return IosBonjourStatus.nativeSupported;
    }

    if (Platform.isWindows) {
      try {
        final result = await Process.run(
          'sc',
          const <String>['query', 'Bonjour Service'],
          runInShell: false,
        ).timeout(const Duration(seconds: 3));
        final out = '${result.stdout}\n${result.stderr}'.toUpperCase();
        if (result.exitCode == 0 && out.contains('RUNNING')) {
          return IosBonjourStatus.running;
        }
        if (result.exitCode == 0 && out.contains('STOPPED')) {
          return IosBonjourStatus.installedStopped;
        }
      } catch (_) {}

      // `uxplay-windows` bundles its own `mDNSResponder.exe` + `dnssd.dll`.
      if (uxPlayPath != null && uxPlayPath.isNotEmpty) {
        final dir = p.dirname(uxPlayPath);
        if (File(p.join(dir, 'mDNSResponder.exe')).existsSync() ||
            File(p.join(dir, 'dnssd.dll')).existsSync()) {
          return IosBonjourStatus.running;
        }
      }

      // Fallback check for Bonjour dnssd.dll installation.
      final systemRoot = Platform.environment['SystemRoot'] ?? r'C:\Windows';
      final dnssd = File(p.join(systemRoot, 'System32', 'dnssd.dll'));
      if (dnssd.existsSync()) {
        return IosBonjourStatus.installedStopped;
      }
      return IosBonjourStatus.missing;
    }

    if (Platform.isLinux) {
      try {
        final result = await Process.run(
          'systemctl',
          const <String>['is-active', 'avahi-daemon'],
          runInShell: false,
        ).timeout(const Duration(seconds: 3));
        if (result.exitCode == 0 &&
            result.stdout.toString().trim() == 'active') {
          return IosBonjourStatus.running;
        }
        return IosBonjourStatus.installedStopped;
      } catch (_) {
        return IosBonjourStatus.unknown;
      }
    }

    return IosBonjourStatus.unknown;
  }

  Future<String?> _findOnPath(String executableName) async {
    try {
      final locator = Platform.isWindows ? 'where' : 'which';
      final result = await Process.run(
        locator,
        <String>[executableName],
        runInShell: false,
      ).timeout(const Duration(seconds: 3));
      if (result.exitCode != 0) return null;
      final first = result.stdout
          .toString()
          .split(RegExp(r'\r?\n'))
          .map((l) => l.trim())
          .where((l) => l.isNotEmpty)
          .firstOrNull;
      if (first != null && File(first).existsSync()) {
        return first;
      }
    } catch (_) {}
    return null;
  }
}
