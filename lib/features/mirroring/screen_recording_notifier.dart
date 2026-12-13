import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../../app/providers.dart';
import '../../core/scrcpy/mirror_overlay_bridge.dart';
import '../../core/scrcpy/scrcpy_launch_config.dart';
import '../../core/storage/app_settings_store.dart';

enum ScreenRecordingStatus {
  recording,
  stopping,
  saved,
  failed,
}

class ScreenRecordingRecord {
  const ScreenRecordingRecord({
    required this.recordId,
    required this.deviceSerial,
    required this.deviceName,
    required this.outputPath,
    required this.status,
    required this.startedAt,
    this.elapsedSeconds = 0,
    this.fileSizeBytes,
    this.errorMessage,
  });

  final String recordId;
  final String deviceSerial;
  final String deviceName;
  final String outputPath;
  final ScreenRecordingStatus status;
  final DateTime startedAt;
  final int elapsedSeconds;
  final int? fileSizeBytes;
  final String? errorMessage;

  bool get isActive =>
      status == ScreenRecordingStatus.recording ||
      status == ScreenRecordingStatus.stopping;

  String get formattedDuration {
    final hours = elapsedSeconds ~/ 3600;
    final mins = (elapsedSeconds % 3600) ~/ 60;
    final secs = elapsedSeconds % 60;
    String two(int n) => n.toString().padLeft(2, '0');
    if (hours > 0) {
      return '${two(hours)}:${two(mins)}:${two(secs)}';
    }
    return '${two(mins)}:${two(secs)}';
  }

  ScreenRecordingRecord copyWith({
    ScreenRecordingStatus? status,
    int? elapsedSeconds,
    int? fileSizeBytes,
    String? errorMessage,
    bool clearError = false,
  }) {
    return ScreenRecordingRecord(
      recordId: recordId,
      deviceSerial: deviceSerial,
      deviceName: deviceName,
      outputPath: outputPath,
      status: status ?? this.status,
      startedAt: startedAt,
      elapsedSeconds: elapsedSeconds ?? this.elapsedSeconds,
      fileSizeBytes: fileSizeBytes ?? this.fileSizeBytes,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

/// Manages per-device headless scrcpy screen recording sessions with graceful
/// SIGINT/CTRL_C_EVENT finalization so MP4/MKV files are never corrupted.
class ScreenRecordingNotifier extends Notifier<Map<String, ScreenRecordingRecord>> {
  final Map<String, Process> _posixProcesses = <String, Process>{};
  final Map<String, String> _recordIdToSerial = <String, String>{};
  final Map<String, Completer<ScreenRecordingRecord>> _exitCompleters =
      <String, Completer<ScreenRecordingRecord>>{};
  StreamSubscription<RecordingProcessExitEvent>? _nativeExitSub;
  Timer? _tickTimer;
  int _seq = 0;

  @override
  Map<String, ScreenRecordingRecord> build() {
    final bridge = ref.read(mirrorOverlayBridgeProvider);
    _nativeExitSub = bridge.recordingExits.listen(_onNativeProcessExited);

    ref.onDispose(() {
      _tickTimer?.cancel();
      _tickTimer = null;
      unawaited(_nativeExitSub?.cancel());
      _nativeExitSub = null;
      _posixProcesses.clear();
      _recordIdToSerial.clear();
      _exitCompleters.clear();
    });

    return const <String, ScreenRecordingRecord>{};
  }

  bool isRecordingSerial(String serial) => state[serial]?.isActive ?? false;

  bool get _isEnglishUi {
    final lang = ref.read(appSettingsProvider).value?.language ?? AppLanguage.system;
    return switch (lang) {
      AppLanguage.en => true,
      AppLanguage.zh => false,
      AppLanguage.system => Platform.localeName.toLowerCase().startsWith('en'),
    };
  }

  void _ensureTickTimer() {
    if (_tickTimer != null) return;
    _tickTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      final hasActive = state.values.any((r) => r.isActive);
      if (!hasActive) {
        _tickTimer?.cancel();
        _tickTimer = null;
        return;
      }
      final now = DateTime.now();
      final next = <String, ScreenRecordingRecord>{};
      for (final entry in state.entries) {
        final rec = entry.value;
        if (rec.isActive) {
          final elapsed = now.difference(rec.startedAt).inSeconds;
          final updated = rec.copyWith(
            elapsedSeconds: elapsed < 0 ? 0 : elapsed,
          );
          next[entry.key] = updated;
          _syncOverlayRecordingIndicator(
            entry.key,
            true,
            duration: updated.formattedDuration,
          );
        } else {
          next[entry.key] = rec;
        }
      }
      state = Map<String, ScreenRecordingRecord>.unmodifiable(next);
    });
  }

  void _syncOverlayRecordingIndicator(
    String deviceSerial,
    bool isRecording, {
    String duration = '',
  }) {
    final sessions = ref.read(mirrorSessionsProvider);
    final bridge = ref.read(mirrorOverlayBridgeProvider);
    for (final session in sessions.values) {
      if (session.deviceSerial == deviceSerial && session.isActive) {
        unawaited(
          bridge.setRecordingState(
            sessionId: session.sessionId,
            isRecording: isRecording,
            duration: duration,
          ),
        );
      }
    }
  }

  void _showOverlayToastForSerial(
    String deviceSerial,
    String message, {
    bool isError = false,
  }) {
    final sessions = ref.read(mirrorSessionsProvider);
    final bridge = ref.read(mirrorOverlayBridgeProvider);
    for (final session in sessions.values) {
      if (session.deviceSerial == deviceSerial && session.isActive) {
        unawaited(
          bridge.showSessionToast(
            sessionId: session.sessionId,
            message: message,
            isError: isError,
          ),
        );
      }
    }
  }

  Future<ScreenRecordingRecord> startRecording({
    required String deviceSerial,
    required String deviceUid,
    required String deviceName,
  }) async {
    final existing = state[deviceSerial];
    if (existing != null && existing.isActive) {
      return existing;
    }

    final env = ref.read(environmentStatusProvider).value;
    final scrcpyPath = env?.scrcpy.path;
    final capability = env?.scrcpyCapability;
    if (env == null ||
        !env.scrcpy.isAvailable ||
        scrcpyPath == null ||
        capability == null) {
      throw StateError('scrcpy 运行时未就绪，请先在设置中下载或导入运行时。');
    }

    final settings = ref.read(appSettingsProvider).value ?? const AppSettings();
    final mirrorCfg = settings.mirrorConfigFor(deviceUid);
    final outputPath = await ref
        .read(deviceQuickActionsProvider)
        .buildRecordingOutputPath(
          deviceName,
          customDir: settings.captureSaveDir,
          format: settings.recordFormat,
        );

    final args = <String>[
      '-s',
      deviceSerial,
      if (capability.supportsNoWindow || !capability.isKnown) '--no-window',
      if (capability.supportsNoPlayback || !capability.isKnown)
        '--no-playback'
      else
        '--no-display',
      '--no-control',
      '--record=$outputPath',
    ];

    if (mirrorCfg.maxSize > 0) {
      args.addAll(['--max-size', '${mirrorCfg.maxSize}']);
    }
    if (mirrorCfg.videoBitRateMbps > 0) {
      args.addAll(['--video-bit-rate', '${mirrorCfg.videoBitRateMbps}M']);
    }
    if (mirrorCfg.maxFps > 0) {
      args.addAll(['--max-fps', '${mirrorCfg.maxFps}']);
    }
    if (capability.supportsAudio) {
      // Always use H.264 + AAC for recorded MP4 files so Windows Media Player,
      // WeChat, browsers, and QuickTime play them natively without needing
      // paid HEVC or Opus-in-MP4 codecs.
      args.addAll(['--video-codec', ScrcpyVideoCodec.h264.cliValue]);
      if (!settings.recordWithAudio) {
        args.add('--no-audio');
      } else if (settings.recordFormat.toLowerCase() != 'mkv') {
        args.addAll(['--audio-codec', 'aac']);
      }
    }
    if (mirrorCfg.forceAdbForward) {
      args.add('--force-adb-forward');
    }

    final recordId =
        'rec_${DateTime.now().millisecondsSinceEpoch}_${++_seq}';
    final workingDir = File(scrcpyPath).parent.path;
    final adbPath = env.adb.path;
    final completer = Completer<ScreenRecordingRecord>();
    _exitCompleters[recordId] = completer;
    _recordIdToSerial[recordId] = deviceSerial;

    final record = ScreenRecordingRecord(
      recordId: recordId,
      deviceSerial: deviceSerial,
      deviceName: deviceName,
      outputPath: outputPath,
      status: ScreenRecordingStatus.recording,
      startedAt: DateTime.now(),
    );

    final endpoint = ref.read(activeAdbEndpointProvider);
    try {
      if (Platform.isWindows) {
        final pid = await ref
            .read(mirrorOverlayBridgeProvider)
            .startRecordingProcess(
              recordId: recordId,
              executable: scrcpyPath,
              args: args,
              workingDir: p.isAbsolute(workingDir) ? workingDir : '',
              adbPath: adbPath,
              adbServerHost: endpoint.host,
              adbServerPort: endpoint.port,
            );
        if (pid == null) {
          throw StateError('无法启动 Windows 原生录屏进程');
        }
      } else {
        final procEnv = endpoint.buildProcessEnvironment(
          adbExecutablePath: adbPath,
        );
        final process = await Process.start(
          scrcpyPath,
          args,
          workingDirectory: p.isAbsolute(workingDir) ? workingDir : null,
          environment: procEnv,
          runInShell: false,
        );
        _posixProcesses[recordId] = process;
        unawaited(_watchPosixProcess(recordId, process));
      }
    } catch (e) {
      _exitCompleters.remove(recordId);
      _recordIdToSerial.remove(recordId);
      rethrow;
    }

    state = Map<String, ScreenRecordingRecord>.unmodifiable({
      ...state,
      deviceSerial: record,
    });
    _ensureTickTimer();
    _syncOverlayRecordingIndicator(
      deviceSerial,
      true,
      duration: record.formattedDuration,
    );
    return record;
  }

  Future<void> _watchPosixProcess(String recordId, Process process) async {
    final buffer = StringBuffer();
    final outSub = process.stdout
        .transform(const Utf8Decoder(allowMalformed: true))
        .listen((chunk) {
      buffer.write(chunk);
    });
    final errSub = process.stderr
        .transform(const Utf8Decoder(allowMalformed: true))
        .listen((chunk) {
      buffer.write(chunk);
    });
    final exitCode = await process.exitCode;
    await outSub.cancel();
    await errSub.cancel();
    _posixProcesses.remove(recordId);

    final serial = _recordIdToSerial[recordId];
    final current = serial != null ? state[serial] : null;
    final stopRequested = current?.status == ScreenRecordingStatus.stopping;
    await _finalizeRecordingExit(
      recordId: recordId,
      exitCode: exitCode,
      stopRequested: stopRequested,
      output: buffer.toString(),
    );
  }

  void _onNativeProcessExited(RecordingProcessExitEvent event) {
    unawaited(
      _finalizeRecordingExit(
        recordId: event.recordId,
        exitCode: event.exitCode,
        stopRequested: event.stopRequested,
        output: event.output,
      ),
    );
  }

  Future<void> _finalizeRecordingExit({
    required String recordId,
    required int exitCode,
    required bool stopRequested,
    required String output,
  }) async {
    final serial = _recordIdToSerial.remove(recordId);
    final completer = _exitCompleters.remove(recordId);
    if (serial == null) return;

    final current = state[serial];
    if (current == null || current.recordId != recordId) return;

    final file = File(current.outputPath);
    final exists = await file.exists();
    final size = exists ? await file.length() : 0;

    if (exists && size == 0) {
      try {
        await file.delete();
      } catch (_) {}
    }

    final succeeded = exists && size > 0 && (exitCode == 0 || stopRequested);
    final trimmedErr = (exists && size == 0 && stopRequested)
        ? '录屏时间过短，尚未捕获到视频帧'
        : _extractUsefulError(output, exitCode);
    final finalized = current.copyWith(
      status: succeeded
          ? ScreenRecordingStatus.saved
          : ScreenRecordingStatus.failed,
      fileSizeBytes: exists ? size : null,
      errorMessage: succeeded ? null : trimmedErr,
      clearError: succeeded,
    );

    state = Map<String, ScreenRecordingRecord>.unmodifiable({
      ...state,
      serial: finalized,
    });
    _syncOverlayRecordingIndicator(serial, false);
    final isEn = _isEnglishUi;
    if (succeeded) {
      final fileName = p.basename(finalized.outputPath);
      _showOverlayToastForSerial(
        serial,
        isEn ? 'Recording saved: $fileName' : '录屏已保存: $fileName',
      );
    } else {
      final err = finalized.errorMessage ?? 'unknown error';
      _showOverlayToastForSerial(
        serial,
        isEn ? 'Recording failed: $err' : '录屏失败: $err',
        isError: true,
      );
    }

    if (completer != null && !completer.isCompleted) {
      completer.complete(finalized);
    }
  }

  String _extractUsefulError(String output, int exitCode) {
    final lines = output
        .split(RegExp(r'\r?\n'))
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();
    for (var i = lines.length - 1; i >= 0; i--) {
      if (lines[i].toUpperCase().contains('ERROR')) {
        return lines[i];
      }
    }
    if (lines.isNotEmpty) return lines.last;
    return 'scrcpy 录屏异常退出 (exitCode=$exitCode)';
  }

  /// Gracefully stops an active screen recording and waits for trailer flush.
  Future<ScreenRecordingRecord?> stopRecording(String deviceSerial) async {
    final current = state[deviceSerial];
    if (current == null || !current.isActive) return current;

    final stopping = current.copyWith(status: ScreenRecordingStatus.stopping);
    state = Map<String, ScreenRecordingRecord>.unmodifiable({
      ...state,
      deviceSerial: stopping,
    });

    final completer = _exitCompleters[current.recordId];
    if (Platform.isWindows) {
      await ref
          .read(mirrorOverlayBridgeProvider)
          .stopRecordingProcess(current.recordId);
    } else {
      final proc = _posixProcesses[current.recordId];
      if (proc != null) {
        proc.kill(ProcessSignal.sigint);
      }
    }

    if (completer != null) {
      try {
        return await completer.future.timeout(const Duration(seconds: 8));
      } on TimeoutException {
        final proc = _posixProcesses.remove(current.recordId);
        proc?.kill(ProcessSignal.sigkill);
      }
    }
    return state[deviceSerial];
  }

  Future<ScreenRecordingRecord?> toggleRecording({
    required String deviceSerial,
    required String deviceUid,
    required String deviceName,
  }) async {
    if (isRecordingSerial(deviceSerial)) {
      return stopRecording(deviceSerial);
    }
    return startRecording(
      deviceSerial: deviceSerial,
      deviceUid: deviceUid,
      deviceName: deviceName,
    );
  }

  Future<void> stopAllRecordings() async {
    final activeSerials = state.entries
        .where((e) => e.value.isActive)
        .map((e) => e.key)
        .toList(growable: false);
    if (activeSerials.isEmpty) return;
    await Future.wait(activeSerials.map(stopRecording));
  }
}
