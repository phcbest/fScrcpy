import 'dart:io';

import 'package:path/path.dart' as p;

/// Discovery status of an external iOS helper binary (`uxplay`, `iproxy`, etc.).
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

/// Snapshot of local iOS / iPadOS mirroring & control runtime dependencies.
class IosEnvironmentStatus {
  const IosEnvironmentStatus({
    required this.uxPlay,
    required this.bonjourStatus,
    required this.usbForwarder,
    this.usbForwarderKind,
    this.usbDeviceUdids = const <String>[],
  });

  final IosToolStatus uxPlay;
  final IosBonjourStatus bonjourStatus;
  final IosToolStatus usbForwarder;

  /// One of `'iproxy'`, `'pymobiledevice3'`, `'ios'` (`go-ios`), or `null`.
  final String? usbForwarderKind;

  /// UDIDs of USB-connected Apple devices discovered via helper CLI if present.
  final List<String> usbDeviceUdids;

  bool get isAirPlayReady =>
      uxPlay.isAvailable &&
      (bonjourStatus == IosBonjourStatus.nativeSupported ||
          bonjourStatus == IosBonjourStatus.running);
}

/// Cross-platform resolver for iOS / iPadOS AirPlay (`uxplay`), mDNS/Bonjour,
/// and optional USB port-forwarding bridges (`iproxy`, `pymobiledevice3`, `go-ios`).
///
/// Completely decoupled from Android ADB / `scrcpy` binary resolution.
class IosRuntimeResolver {
  const IosRuntimeResolver();

  Future<IosEnvironmentStatus> inspect({String? customUxPlayPath}) async {
    final uxPlay = await _resolveUxPlay(customUxPlayPath: customUxPlayPath);
    final bonjour = await _probeBonjour();
    final (forwarder, kind) = await _resolveUsbForwarder();
    final udids = await _probeUsbDevices(forwarder, kind);

    return IosEnvironmentStatus(
      uxPlay: uxPlay,
      bonjourStatus: bonjour,
      usbForwarder: forwarder,
      usbForwarderKind: kind,
      usbDeviceUdids: udids,
    );
  }

  Future<IosToolStatus> _resolveUxPlay({String? customUxPlayPath}) async {
    final custom = customUxPlayPath?.trim();
    if (custom != null && custom.isNotEmpty) {
      if (File(custom).existsSync()) {
        return IosToolStatus(
          name: 'uxplay',
          executablePath: custom,
          sourceLabel: 'custom',
        );
      }
      // Allow pointing at a folder containing uxplay(.exe).
      final candidate = p.join(
        custom,
        Platform.isWindows ? 'uxplay.exe' : 'uxplay',
      );
      if (File(candidate).existsSync()) {
        return IosToolStatus(
          name: 'uxplay',
          executablePath: candidate,
          sourceLabel: 'custom',
        );
      }
    }

    // Check executable-adjacent bundled folder (`runtime/uxplay/`).
    final exeDir = p.dirname(Platform.resolvedExecutable);
    final bundledCandidates = <String>[
      p.join(
        exeDir,
        'runtime',
        'uxplay',
        Platform.isWindows ? 'uxplay.exe' : 'uxplay',
      ),
      p.join(
        exeDir,
        'uxplay',
        Platform.isWindows ? 'uxplay.exe' : 'uxplay',
      ),
    ];
    for (final cand in bundledCandidates) {
      if (File(cand).existsSync()) {
        return IosToolStatus(
          name: 'uxplay',
          executablePath: cand,
          sourceLabel: 'bundled',
        );
      }
    }

    // Check PATH.
    final fromPath = await _findOnPath(
      Platform.isWindows ? 'uxplay.exe' : 'uxplay',
    );
    if (fromPath != null) {
      return IosToolStatus(
        name: 'uxplay',
        executablePath: fromPath,
        sourceLabel: 'PATH',
      );
    }

    // Check well-known platform installation directories.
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

  List<String> _knownUxPlayPaths() {
    if (Platform.isWindows) {
      final localAppData = Platform.environment['LOCALAPPDATA'] ?? '';
      final programFiles = Platform.environment['ProgramFiles'] ?? r'C:\Program Files';
      return <String>[
        if (localAppData.isNotEmpty)
          p.join(localAppData, 'Programs', 'uxplay', 'uxplay.exe'),
        if (localAppData.isNotEmpty)
          p.join(localAppData, 'Programs', 'UxPlay', 'uxplay.exe'),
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

  Future<IosBonjourStatus> _probeBonjour() async {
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

  Future<(IosToolStatus, String?)> _resolveUsbForwarder() async {
    final candidates = <(String, String)>[
      ('iproxy', Platform.isWindows ? 'iproxy.exe' : 'iproxy'),
      (
        'pymobiledevice3',
        Platform.isWindows ? 'pymobiledevice3.exe' : 'pymobiledevice3',
      ),
      ('ios', Platform.isWindows ? 'ios.exe' : 'ios'),
    ];

    for (final (kind, bin) in candidates) {
      final path = await _findOnPath(bin);
      if (path != null) {
        return (
          IosToolStatus(name: kind, executablePath: path, sourceLabel: 'PATH'),
          kind,
        );
      }
    }
    return (const IosToolStatus(name: 'usb-forwarder'), null);
  }

  Future<List<String>> _probeUsbDevices(
    IosToolStatus forwarder,
    String? kind,
  ) async {
    // Try idevice_id first if libimobiledevice is installed.
    final ideviceId = await _findOnPath(
      Platform.isWindows ? 'idevice_id.exe' : 'idevice_id',
    );
    if (ideviceId != null) {
      try {
        final res = await Process.run(
          ideviceId,
          const <String>['-l'],
          runInShell: false,
        ).timeout(const Duration(seconds: 3));
        if (res.exitCode == 0) {
          return res.stdout
              .toString()
              .split(RegExp(r'\r?\n'))
              .map((l) => l.trim())
              .where((l) => l.isNotEmpty)
              .toSet()
              .toList(growable: false);
        }
      } catch (_) {}
    }

    if (forwarder.isAvailable && kind == 'pymobiledevice3') {
      try {
        final res = await Process.run(
          forwarder.executablePath!,
          const <String>['usbmux', 'list', '--usb'],
          runInShell: false,
        ).timeout(const Duration(seconds: 4));
        if (res.exitCode == 0) {
          final matches = RegExp(r'"UniqueDeviceID"\s*:\s*"([^"]+)"')
              .allMatches(res.stdout.toString())
              .map((m) => m.group(1)!)
              .toSet()
              .toList(growable: false);
          return matches;
        }
      } catch (_) {}
    }

    return const <String>[];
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
