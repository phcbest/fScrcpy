import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'adb_server_endpoint.dart';

/// Parsed mDNS service record from `adb mdns services`.
class AdbMdnsService {
  const AdbMdnsService({
    required this.serviceName,
    required this.regType,
    required this.address,
  });

  final String serviceName;
  final String regType;
  final String address;

  bool get isPairing => regType.contains('_adb-tls-pairing._tcp');
  bool get isConnect => regType.contains('_adb-tls-connect._tcp');
}

/// Controlled CLI wrapper for ADB operations that reuse official crypto/streaming
/// protocols (Android 11+ SPAKE2 pairing, tcpip switch, and mDNS discovery).
class AdbCliRunner {
  const AdbCliRunner({
    required this.adbPathProvider,
    this.endpointProvider,
  });

  final String? Function() adbPathProvider;
  final AdbServerEndpoint Function()? endpointProvider;

  Future<String> pairWireless(String address, String pairingCode) async {
    final result = await _run(
      ['pair', address.trim(), pairingCode.trim()],
      timeout: const Duration(seconds: 20),
    );
    return _combined(result);
  }

  Future<String> enableTcpIp(String serial, {int port = 5555}) async {
    final result = await _run(
      ['-s', serial, 'tcpip', '$port'],
      timeout: const Duration(seconds: 10),
    );
    return _combined(result);
  }

  Future<List<AdbMdnsService>> listMdnsServices() async {
    final result = await _run(
      const ['mdns', 'services'],
      timeout: const Duration(seconds: 5),
    );
    if (result.exitCode != 0) return const [];
    return parseMdnsServices(result.stdout?.toString() ?? '');
  }

  /// Installs a single `.apk` (`adb install -r -d`) or Split APKs
  /// (`adb install-multiple -r -d`) onto [serial].
  Future<String> installApks(String serial, List<String> apkPaths) async {
    final paths =
        apkPaths.map((p) => p.trim()).where((p) => p.isNotEmpty).toList();
    if (paths.isEmpty) {
      throw ArgumentError('At least one APK file path is required.');
    }
    final args = paths.length == 1
        ? ['-s', serial, 'install', '-r', '-d', paths.first]
        : ['-s', serial, 'install-multiple', '-r', '-d', ...paths];
    final result = await _run(
      args,
      timeout: const Duration(minutes: 3),
    );
    final out = _combined(result);
    if (result.exitCode != 0 || out.contains('Failure [')) {
      throw StateError(
        out.isNotEmpty ? out : 'APK install failed (exit ${result.exitCode})',
      );
    }
    return out.isNotEmpty ? out : 'Success';
  }

  static List<AdbMdnsService> parseMdnsServices(String output) {
    final services = <AdbMdnsService>[];
    for (final rawLine in output.split(RegExp(r'\r?\n'))) {
      final line = rawLine.trim();
      if (line.isEmpty || line.toLowerCase().startsWith('list of')) {
        continue;
      }
      final parts = line.split(RegExp(r'\s+'));
      if (parts.length < 3) continue;
      services.add(
        AdbMdnsService(
          serviceName: parts[0],
          regType: parts[1],
          address: parts[2],
        ),
      );
    }
    return services;
  }

  Future<ProcessResult> _run(
    List<String> args, {
    required Duration timeout,
  }) async {
    final adbPath = adbPathProvider();
    if (adbPath == null || adbPath.isEmpty) {
      throw StateError('未检测到 adb 可执行文件');
    }
    final endpoint = endpointProvider?.call() ?? const AdbServerEndpoint();
    return Process.run(
      adbPath,
      [...endpoint.toAdbCliPrefixArgs(), ...args],
      environment: endpoint.buildProcessEnvironment(adbExecutablePath: adbPath),
      stdoutEncoding: const Utf8Codec(allowMalformed: true),
      stderrEncoding: const Utf8Codec(allowMalformed: true),
    ).timeout(timeout);
  }

  static String _combined(ProcessResult result) {
    final out = (result.stdout ?? '').toString().trim();
    final err = (result.stderr ?? '').toString().trim();
    if (out.isNotEmpty && err.isNotEmpty) return '$out\n$err';
    return out.isNotEmpty ? out : err;
  }
}
