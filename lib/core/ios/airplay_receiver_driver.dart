import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import 'ios_mirror_config.dart';

/// Lifecycle states for the decoupled AirPlay 2 receiver process (`uxplay`).
enum AirPlayReceiverState {
  stopped,
  starting,
  listening,
  mirroring,
  error,
}

/// Structured event parsed from a single `uxplay` stdout/stderr log line.
class AirPlayLogUpdate {
  const AirPlayLogUpdate({
    this.nextState,
    this.clientName,
    this.activePin,
    this.resolutionLabel,
    this.clearClient = false,
  });

  final AirPlayReceiverState? nextState;
  final String? clientName;
  final String? activePin;
  final String? resolutionLabel;
  final bool clearClient;
}

/// Parses `uxplay` console output into high-level AirPlay receiver telemetry.
class AirPlayLogParser {
  const AirPlayLogParser._();

  static final RegExp _pinRegex = RegExp(
    r'(?:AirPlay\s+PIN|PIN\s*(?:code)?\s*[:=]|using\s+PIN)\s*(\d{4})',
    caseSensitive: false,
  );
  static final RegExp _clientRegex = RegExp(
    r'(?:Client\s+name|client\s+device|connection\s+from|raop_rtp_mirror\s+from)\s*[:=]?\s*([^\r\n(]+)',
    caseSensitive: false,
  );
  static final RegExp _resRegex = RegExp(
    r'(?:display|video|mirror)\s*(?:size|resolution)?\s*[:=]?\s*(\d{3,4})\s*[xX×]\s*(\d{3,4})',
    caseSensitive: false,
  );

  static AirPlayLogUpdate parseLine(String rawLine) {
    final line = rawLine.trim();
    if (line.isEmpty) return const AirPlayLogUpdate();
    final lower = line.toLowerCase();

    final pinMatch = _pinRegex.firstMatch(line);
    final pin = pinMatch?.group(1);

    final resMatch = _resRegex.firstMatch(line);
    final res = resMatch != null ? '${resMatch.group(1)}×${resMatch.group(2)}' : null;

    if (lower.contains('raop_rtp_mirror starting') ||
        lower.contains('begin video stream') ||
        lower.contains('video stream started') ||
        lower.contains('h264') && lower.contains('stream')) {
      return AirPlayLogUpdate(
        nextState: AirPlayReceiverState.mirroring,
        activePin: pin,
        resolutionLabel: res,
      );
    }

    if (lower.contains('connection closed') ||
        lower.contains('teardown') ||
        lower.contains('raop_rtp_mirror stopping') ||
        lower.contains('video stream stopped')) {
      return const AirPlayLogUpdate(
        nextState: AirPlayReceiverState.listening,
        clearClient: true,
      );
    }

    if (lower.contains('initialized server') ||
        lower.contains('listening') ||
        lower.contains('waiting for') ||
        lower.contains('airplay server started')) {
      return AirPlayLogUpdate(
        nextState: AirPlayReceiverState.listening,
        activePin: pin,
      );
    }

    String? client;
    if (lower.contains('client name') ||
        lower.contains('accepted') && lower.contains('client')) {
      final m = _clientRegex.firstMatch(line);
      final raw = m?.group(1)?.trim();
      if (raw != null && raw.isNotEmpty) {
        client = raw;
      }
    }

    if (pin != null || client != null || res != null) {
      return AirPlayLogUpdate(
        activePin: pin,
        clientName: client,
        resolutionLabel: res,
      );
    }

    return const AirPlayLogUpdate();
  }
}

/// Manages a standalone `uxplay` AirPlay 2 receiver process for iOS & iPadOS.
class AirPlayReceiverDriver {
  Process? _process;
  StreamSubscription<String>? _stdoutSub;
  StreamSubscription<String>? _stderrSub;

  bool get isRunning => _process != null;
  int? get pid => _process?.pid;

  Future<void> start({
    required String executablePath,
    required IosAirPlayConfig config,
    required void Function(String line) onLog,
    required void Function(AirPlayLogUpdate update) onParsedUpdate,
    required void Function(int exitCode) onExit,
  }) async {
    await stop();

    final args = config.toUxPlayArgs();
    final exeDir = p.dirname(executablePath);
    final isUxPlayWindowsWrapper =
        p.basename(executablePath).toLowerCase() == 'uxplay-windows.exe';

    List<String> launchArgs = args;
    if (isUxPlayWindowsWrapper) {
      // `leapbtw/uxplay-windows` reads UxPlay flags from
      // `%APPDATA%\leapbtw\uxplay-windows\arguments.txt` rather than argv.
      final appData = Platform.environment['APPDATA'];
      if (appData != null && appData.isNotEmpty) {
        final cfgFile = File(
          p.join(appData, 'leapbtw', 'uxplay-windows', 'arguments.txt'),
        );
        await cfgFile.parent.create(recursive: true);
        final serialized = args
            .map((a) => a.contains(' ') ? '"$a"' : a)
            .join(' ');
        await cfgFile.writeAsString('$serialized\n', flush: true);
        onLog('[airplay] wrote ${cfgFile.path}: $serialized');
      }
      launchArgs = const <String>[];
    }

    onLog('[airplay] $executablePath ${launchArgs.join(' ')}');

    final process = await Process.start(
      executablePath,
      launchArgs,
      workingDirectory: Directory(exeDir).existsSync() ? exeDir : null,
      runInShell: false,
    );
    _process = process;

    void handleLine(String line) {
      onLog(line);
      final update = AirPlayLogParser.parseLine(line);
      if (update.nextState != null ||
          update.clientName != null ||
          update.activePin != null ||
          update.resolutionLabel != null ||
          update.clearClient) {
        onParsedUpdate(update);
      }
    }

    _stdoutSub = process.stdout
        .transform(const Utf8Decoder(allowMalformed: true))
        .transform(const LineSplitter())
        .listen(handleLine);

    _stderrSub = process.stderr
        .transform(const Utf8Decoder(allowMalformed: true))
        .transform(const LineSplitter())
        .listen(handleLine);

    unawaited(
      process.exitCode.then((code) {
        if (identical(_process, process)) {
          _process = null;
          unawaited(_stdoutSub?.cancel());
          unawaited(_stderrSub?.cancel());
          _stdoutSub = null;
          _stderrSub = null;
          onExit(code);
        }
      }),
    );
  }

  Future<void> stop() async {
    final proc = _process;
    _process = null;
    await _stdoutSub?.cancel();
    await _stderrSub?.cancel();
    _stdoutSub = null;
    _stderrSub = null;
    if (proc == null) return;

    try {
      if (Platform.isWindows) {
        await Process.run(
          'taskkill',
          <String>['/PID', '${proc.pid}', '/T', '/F'],
          runInShell: false,
        ).timeout(const Duration(seconds: 3));
      } else {
        proc.kill(ProcessSignal.sigterm);
        await proc.exitCode.timeout(
          const Duration(seconds: 2),
          onTimeout: () {
            proc.kill(ProcessSignal.sigkill);
            return -1;
          },
        );
      }
    } catch (_) {
      try {
        proc.kill(ProcessSignal.sigkill);
      } catch (_) {}
    }
  }
}
