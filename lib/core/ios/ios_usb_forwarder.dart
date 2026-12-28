import 'dart:async';
import 'dart:io';

/// Manages optional USB port-forwarding child processes (`iproxy`,
/// `pymobiledevice3`, or `go-ios`) to expose iOS / iPadOS WebDriverAgent ports
/// (`8100` control + `9100` MJPEG) on `127.0.0.1`.
class IosUsbForwarder {
  final List<Process> _processes = <Process>[];

  bool get isActive => _processes.isNotEmpty;

  /// Builds CLI arguments for forwarding [localPort] -> [remotePort] for a
  /// supported helper tool kind (`iproxy`, `pymobiledevice3`, `ios`).
  static List<String> buildForwardArgs({
    required String kind,
    required int localPort,
    required int remotePort,
    String? udid,
  }) {
    final hasUdid = udid != null && udid.trim().isNotEmpty;
    return switch (kind) {
      'iproxy' => <String>[
          '$localPort:$remotePort',
          if (hasUdid) ...<String>['-u', udid.trim()],
        ],
      'pymobiledevice3' => <String>[
          'usbmux',
          'forward',
          '$localPort',
          '$remotePort',
          if (hasUdid) ...<String>['--udid', udid.trim()],
        ],
      'ios' => <String>[
          'forward',
          '$localPort',
          '$remotePort',
          if (hasUdid) ...<String>['--udid=${udid.trim()}'],
        ],
      _ => throw ArgumentError('Unsupported USB forwarder kind: $kind'),
    };
  }

  Future<void> startForwarding({
    required String executablePath,
    required String kind,
    required int controlPort,
    required int mjpegPort,
    String? udid,
  }) async {
    await stopAll();

    for (final port in <int>{controlPort, mjpegPort}) {
      final args = buildForwardArgs(
        kind: kind,
        localPort: port,
        remotePort: port,
        udid: udid,
      );
      final proc = await Process.start(
        executablePath,
        args,
        runInShell: false,
      );
      _processes.add(proc);
      // Drain streams so subprocess buffers never stall.
      unawaited(proc.stdout.drain<void>().catchError((_) {}));
      unawaited(proc.stderr.drain<void>().catchError((_) {}));
    }
    // Brief settle window so the loopback listener binds before HTTP connect.
    await Future<void>.delayed(const Duration(milliseconds: 350));
  }

  Future<void> stopAll() async {
    final copy = List<Process>.of(_processes);
    _processes.clear();
    for (final proc in copy) {
      try {
        proc.kill(ProcessSignal.sigterm);
      } catch (_) {}
      try {
        proc.kill(ProcessSignal.sigkill);
      } catch (_) {}
    }
  }
}
