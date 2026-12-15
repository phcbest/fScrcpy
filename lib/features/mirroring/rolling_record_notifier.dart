import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../../app/providers.dart';
import '../../core/scrcpy/mirror_overlay_bridge.dart';
import '../../core/scrcpy/rolling_record_ring.dart';
import '../../core/scrcpy/scrcpy_launch_config.dart';
import '../../core/storage/app_settings_store.dart';

enum RollingRecordStatus {
  idle,
  buffering,
  saving,
  stopping,
}

class RollingRecordSessionState {
  const RollingRecordSessionState({
    required this.deviceSerial,
    required this.deviceName,
    required this.status,
    this.bufferedSeconds = 0,
    this.completedSegments = 0,
    this.lastExport,
    this.errorMessage,
  });

  final String deviceSerial;
  final String deviceName;
  final RollingRecordStatus status;
  final int bufferedSeconds;
  final int completedSegments;
  final RollingRecordExportResult? lastExport;
  final String? errorMessage;

  bool get isActive =>
      status == RollingRecordStatus.buffering ||
      status == RollingRecordStatus.saving;

  RollingRecordSessionState copyWith({
    RollingRecordStatus? status,
    int? bufferedSeconds,
    int? completedSegments,
    RollingRecordExportResult? lastExport,
    String? errorMessage,
    bool clearError = false,
  }) {
    return RollingRecordSessionState(
      deviceSerial: deviceSerial,
      deviceName: deviceName,
      status: status ?? this.status,
      bufferedSeconds: bufferedSeconds ?? this.bufferedSeconds,
      completedSegments: completedSegments ?? this.completedSegments,
      lastExport: lastExport ?? this.lastExport,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class _RollingDeviceRunner {
  _RollingDeviceRunner({
    required this.serial,
    required this.deviceUid,
    required this.deviceName,
    required this.ring,
  });

  final String serial;
  final String deviceUid;
  final String deviceName;
  final RollingRecordRing ring;

  String? activeRecordId;
  String? activeSegmentPath;
  int activeSegmentIndex = 0;
  DateTime? activeSegmentStartedAt;
  Process? activePosixProcess;
  Completer<void>? activeExitCompleter;
  Timer? rolloverTimer;
  bool stopping = false;
  bool rotating = false;
  bool saving = false;
}

/// Manages per-device low-overhead 30-second rolling buffer screen recordings
/// ("Time Machine Clip") using segmented headless `scrcpy --record` processes.
class RollingRecordNotifier
    extends Notifier<Map<String, RollingRecordSessionState>> {
  final Map<String, _RollingDeviceRunner> _runners =
      <String, _RollingDeviceRunner>{};
  final Map<String, String> _recordIdToSerial = <String, String>{};
  StreamSubscription<RecordingProcessExitEvent>? _nativeExitSub;
  Timer? _uiTickTimer;
  int _seq = 0;

  static const int _segmentDurationSeconds = 15;

  @override
  Map<String, RollingRecordSessionState> build() {
    final bridge = ref.read(mirrorOverlayBridgeProvider);
    _nativeExitSub = bridge.recordingExits.listen(_onNativeProcessExited);

    ref.onDispose(() {
      _uiTickTimer?.cancel();
      _uiTickTimer = null;
      unawaited(_nativeExitSub?.cancel());
      _nativeExitSub = null;
      unawaited(stopAll());
    });

    return const <String, RollingRecordSessionState>{};
  }

  bool isBufferingSerial(String serial) => state[serial]?.isActive ?? false;

  void _ensureTickTimer() {
    if (_uiTickTimer != null) return;
    _uiTickTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_runners.isEmpty) {
        _uiTickTimer?.cancel();
        _uiTickTimer = null;
        return;
      }
      final now = DateTime.now();
      final next = Map<String, RollingRecordSessionState>.of(state);
      var changed = false;
      for (final entry in _runners.entries) {
        final runner = entry.value;
        final cur = next[entry.key];
        if (cur == null || !cur.isActive) continue;
        final liveElapsed = runner.activeSegmentStartedAt != null
            ? now.difference(runner.activeSegmentStartedAt!).inSeconds.clamp(0, _segmentDurationSeconds)
            : 0;
        final total =
            (runner.ring.totalBufferedSeconds + liveElapsed).clamp(0, 45);
        if (total != cur.bufferedSeconds ||
            runner.ring.segments.length != cur.completedSegments) {
          next[entry.key] = cur.copyWith(
            bufferedSeconds: total,
            completedSegments: runner.ring.segments.length,
          );
          changed = true;
        }
      }
      if (changed) {
        state = Map<String, RollingRecordSessionState>.unmodifiable(next);
      }
    });
  }

  /// Starts rolling 30s buffer recording for [deviceSerial].
  Future<void> startBuffering({
    required String deviceSerial,
    required String deviceUid,
    required String deviceName,
  }) async {
    if (_runners.containsKey(deviceSerial)) return;

    final env = ref.read(environmentStatusProvider).value;
    if (env == null || !env.scrcpy.isAvailable || env.scrcpy.path == null) {
      throw StateError('scrcpy 运行时未就绪，请先在设置中下载或导入运行时。');
    }

    // Prevent concurrent conflict with manual full recording on the same device.
    if (ref.read(screenRecordingProvider.notifier).isRecordingSerial(deviceSerial)) {
      throw StateError('该设备正在进行手动录屏，请先停止手动录屏后再开启 30s 环形缓存。');
    }

    final safeSerial = deviceSerial.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    final tempDir = Directory(
      p.join(
        Directory.systemTemp.path,
        'fscrcpy_ring_record',
        '${safeSerial}_${DateTime.now().millisecondsSinceEpoch}',
      ),
    );
    final ring = RollingRecordRing(
      tempDir: tempDir,
      segmentSeconds: _segmentDurationSeconds,
      maxWindowSeconds: 30,
      maxRetainedSegments: 3,
    );
    final runner = _RollingDeviceRunner(
      serial: deviceSerial,
      deviceUid: deviceUid,
      deviceName: deviceName,
      ring: ring,
    );
    _runners[deviceSerial] = runner;

    state = Map<String, RollingRecordSessionState>.unmodifiable({
      ...state,
      deviceSerial: RollingRecordSessionState(
        deviceSerial: deviceSerial,
        deviceName: deviceName,
        status: RollingRecordStatus.buffering,
      ),
    });

    try {
      await _startNextSegment(runner);
      _scheduleRollover(runner);
      _ensureTickTimer();
    } catch (e) {
      _runners.remove(deviceSerial);
      await ring.clearAndDispose();
      final next = Map<String, RollingRecordSessionState>.of(state)
        ..remove(deviceSerial);
      state = Map<String, RollingRecordSessionState>.unmodifiable(next);
      rethrow;
    }
  }

  /// Finalizes the active segment, exports the last ~30s clip + logcat into
  /// the user's capture directory, and seamlessly resumes rolling buffering.
  Future<RollingRecordExportResult> captureLast30Seconds(
    String deviceSerial,
  ) async {
    final runner = _runners[deviceSerial];
    if (runner == null || runner.stopping) {
      throw StateError('该设备尚未开启 30s 环形缓存录屏。');
    }
    if (runner.saving) {
      throw StateError('正在保存最近的 30s 录像片段，请稍候...');
    }

    runner.saving = true;
    runner.rolloverTimer?.cancel();
    runner.rolloverTimer = null;

    _updateState(
      deviceSerial,
      (s) => s.copyWith(status: RollingRecordStatus.saving, clearError: true),
    );

    try {
      // Wait if a scheduled rollover is currently mid-flight.
      while (runner.rotating) {
        await Future<void>.delayed(const Duration(milliseconds: 80));
      }

      // Gracefully finalize current live segment so the very last seconds are included.
      await _finalizeActiveSegment(runner);

      // Capture synchronized recent logcat window (best effort).
      String? recentLogcat;
      try {
        recentLogcat = await ref.read(adbSocketClientProvider).shell(
              deviceSerial,
              'logcat -d -v threadtime -t 350',
              timeout: const Duration(seconds: 6),
            );
      } catch (_) {}

      final settings =
          ref.read(appSettingsProvider).value ?? const AppSettings();
      final captureRoot = await ref
          .read(deviceQuickActionsProvider)
          .resolveCaptureDir(customDir: settings.captureSaveDir);
      final safeName = runner.deviceName
          .replaceAll(RegExp(r'[^a-zA-Z0-9._\-\u4e00-\u9fa5]'), '_');
      final now = DateTime.now();
      String two(int v) => v.toString().padLeft(2, '0');
      final stamp =
          '${now.year}${two(now.month)}${two(now.day)}_${two(now.hour)}${two(now.minute)}${two(now.second)}';
      final exportDir = Directory(
        p.join(captureRoot.path, 'TimeMachineClip_${safeName}_$stamp'),
      );

      final ideProj = ref.read(companionBridgeProvider).focusedProject;
      final ideMetaLines = <String>[
        if (ideProj != null) ...[
          'IDE Project: ${ideProj.name}',
          if (ideProj.activeVariant != null)
            'Build Variant: ${ideProj.activeVariant}',
          if (ideProj.gitBranch != null) 'Git Branch: ${ideProj.gitBranch}',
          if (ideProj.gitCommit != null) 'Git Commit: ${ideProj.gitCommit}',
          if (ideProj.primaryApplicationId != null)
            'ApplicationId: ${ideProj.primaryApplicationId}',
        ],
      ];

      final result = await runner.ring.exportSnapshot(
        outputDir: exportDir,
        logcatContent: recentLogcat,
        extraMetadataLines: ideMetaLines,
        tryConcatMp4: _tryFfmpegLosslessConcat,
      );

      if (!runner.stopping) {
        await _startNextSegment(runner);
        _scheduleRollover(runner);
        _updateState(
          deviceSerial,
          (s) => s.copyWith(
            status: RollingRecordStatus.buffering,
            lastExport: result,
            completedSegments: runner.ring.segments.length,
          ),
        );
      }
      return result;
    } catch (e) {
      if (!runner.stopping) {
        try {
          await _startNextSegment(runner);
          _scheduleRollover(runner);
        } catch (_) {}
        _updateState(
          deviceSerial,
          (s) => s.copyWith(
            status: RollingRecordStatus.buffering,
            errorMessage: e.toString(),
          ),
        );
      }
      rethrow;
    } finally {
      runner.saving = false;
    }
  }

  /// Stops rolling buffer recording for [deviceSerial] and cleans temporary files.
  Future<void> stopBuffering(String deviceSerial) async {
    final runner = _runners.remove(deviceSerial);
    if (runner == null) return;
    runner.stopping = true;
    runner.rolloverTimer?.cancel();
    runner.rolloverTimer = null;

    _updateState(
      deviceSerial,
      (s) => s.copyWith(status: RollingRecordStatus.stopping),
    );

    try {
      await _finalizeActiveSegment(runner);
    } catch (_) {}
    await runner.ring.clearAndDispose();

    final next = Map<String, RollingRecordSessionState>.of(state)
      ..remove(deviceSerial);
    state = Map<String, RollingRecordSessionState>.unmodifiable(next);
  }

  /// Stops all active rolling buffer recorders cleanly (e.g. on app exit).
  Future<void> stopAll() async {
    final serials = _runners.keys.toList(growable: false);
    for (final s in serials) {
      await stopBuffering(s);
    }
  }

  void _scheduleRollover(_RollingDeviceRunner runner) {
    runner.rolloverTimer?.cancel();
    runner.rolloverTimer = Timer(
      const Duration(seconds: _segmentDurationSeconds),
      () => unawaited(_rolloverSegment(runner)),
    );
  }

  Future<void> _rolloverSegment(_RollingDeviceRunner runner) async {
    if (runner.stopping || runner.saving || runner.rotating) return;
    runner.rotating = true;
    try {
      await _finalizeActiveSegment(runner);
      if (runner.stopping || runner.saving) return;
      await _startNextSegment(runner);
      if (!runner.stopping && !runner.saving) {
        _scheduleRollover(runner);
      }
    } catch (e) {
      _updateState(
        runner.serial,
        (s) => s.copyWith(errorMessage: e.toString()),
      );
      await stopBuffering(runner.serial);
    } finally {
      runner.rotating = false;
    }
  }

  Future<void> _startNextSegment(_RollingDeviceRunner runner) async {
    final env = ref.read(environmentStatusProvider).value;
    final scrcpyPath = env?.scrcpy.path;
    final capability = env?.scrcpyCapability;
    if (env == null ||
        !env.scrcpy.isAvailable ||
        scrcpyPath == null ||
        capability == null) {
      throw StateError('scrcpy 运行时未就绪');
    }

    final settings = ref.read(appSettingsProvider).value ?? const AppSettings();
    final mirrorCfg = settings.mirrorConfigFor(runner.deviceUid);
    final alloc = await runner.ring.allocateNextSegmentPath();
    final recordId =
        'ring_${DateTime.now().millisecondsSinceEpoch}_${++_seq}';

    // Lightweight encoding profile tuned for continuous rolling buffer.
    final args = <String>[
      '-s',
      runner.serial,
      if (capability.supportsNoWindow || !capability.isKnown) '--no-window',
      if (capability.supportsNoPlayback || !capability.isKnown)
        '--no-playback'
      else
        '--no-display',
      '--no-control',
      '--record=${alloc.path}',
      '--max-size',
      '1280',
      '--video-bit-rate',
      '4M',
      '--max-fps',
      '30',
    ];
    if (capability.supportsAudio) {
      args.addAll(['--video-codec', ScrcpyVideoCodec.h264.cliValue]);
      if (!settings.recordWithAudio) {
        args.add('--no-audio');
      } else {
        args.addAll(['--audio-codec', 'aac']);
      }
    }
    if (mirrorCfg.forceAdbForward) {
      args.add('--force-adb-forward');
    }

    final completer = Completer<void>();
    runner.activeRecordId = recordId;
    runner.activeSegmentPath = alloc.path;
    runner.activeSegmentIndex = alloc.index;
    runner.activeSegmentStartedAt = DateTime.now();
    runner.activeExitCompleter = completer;
    _recordIdToSerial[recordId] = runner.serial;

    final workingDir = File(scrcpyPath).parent.path;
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
              adbPath: env.adb.path,
              adbServerHost: endpoint.host,
              adbServerPort: endpoint.port,
            );
        if (pid == null) {
          throw StateError('无法启动 Windows 环形缓冲录屏进程');
        }
      } else {
        final procEnv = endpoint.buildProcessEnvironment(
          adbExecutablePath: env.adb.path,
        );
        final proc = await Process.start(
          scrcpyPath,
          args,
          workingDirectory: p.isAbsolute(workingDir) ? workingDir : null,
          environment: procEnv,
          runInShell: false,
        );
        runner.activePosixProcess = proc;
        unawaited(_watchPosixProcess(recordId, proc));
      }
    } catch (_) {
      _recordIdToSerial.remove(recordId);
      runner.activeRecordId = null;
      runner.activeSegmentPath = null;
      runner.activeSegmentStartedAt = null;
      runner.activeExitCompleter = null;
      rethrow;
    }
  }

  Future<void> _finalizeActiveSegment(_RollingDeviceRunner runner) async {
    final recordId = runner.activeRecordId;
    final segPath = runner.activeSegmentPath;
    final segIndex = runner.activeSegmentIndex;
    final startedAt = runner.activeSegmentStartedAt ?? DateTime.now();
    final exitCompleter = runner.activeExitCompleter;

    if (recordId == null) return;

    if (Platform.isWindows) {
      await ref
          .read(mirrorOverlayBridgeProvider)
          .stopRecordingProcess(recordId);
    } else {
      final proc = runner.activePosixProcess;
      if (proc != null) {
        proc.kill(ProcessSignal.sigint);
      }
    }

    if (exitCompleter != null && !exitCompleter.isCompleted) {
      try {
        await exitCompleter.future.timeout(const Duration(seconds: 4));
      } catch (_) {}
    }

    _recordIdToSerial.remove(recordId);
    runner.activeRecordId = null;
    runner.activeSegmentPath = null;
    runner.activeSegmentStartedAt = null;
    runner.activePosixProcess = null;
    runner.activeExitCompleter = null;

    if (segPath != null) {
      final file = File(segPath);
      if (await file.exists()) {
        final size = await file.length();
        if (size > 0) {
          await runner.ring.addFinalizedSegment(
            RollingRecordSegment(
              index: segIndex,
              filePath: segPath,
              startedAt: startedAt,
              endedAt: DateTime.now(),
              sizeBytes: size,
            ),
          );
        }
      }
    }
  }

  Future<void> _watchPosixProcess(String recordId, Process proc) async {
    try {
      await proc.exitCode;
    } catch (_) {}
    _completeSegmentExit(recordId);
  }

  void _onNativeProcessExited(RecordingProcessExitEvent event) {
    if (!_recordIdToSerial.containsKey(event.recordId)) return;
    _completeSegmentExit(event.recordId);
  }

  void _completeSegmentExit(String recordId) {
    final serial = _recordIdToSerial[recordId];
    if (serial == null) return;
    final runner = _runners[serial];
    if (runner == null || runner.activeRecordId != recordId) return;
    final completer = runner.activeExitCompleter;
    if (completer != null && !completer.isCompleted) {
      completer.complete();
    }
  }

  void _updateState(
    String serial,
    RollingRecordSessionState Function(RollingRecordSessionState) transform,
  ) {
    final current = state[serial];
    if (current == null) return;
    state = Map<String, RollingRecordSessionState>.unmodifiable({
      ...state,
      serial: transform(current),
    });
  }

  /// Attempts lossless MP4 concatenation via `ffmpeg` if installed on PATH.
  /// Falls back cleanly (returns `false`) when `ffmpeg` is not installed.
  static Future<bool> _tryFfmpegLosslessConcat(
    List<String> inputPaths,
    String outputPath,
  ) async {
    if (inputPaths.length < 2) return false;
    final listFile = File('${outputPath}_concat.txt');
    try {
      final buf = StringBuffer();
      for (final path in inputPaths) {
        final escaped = path.replaceAll('\\', '/').replaceAll("'", "'\\''");
        buf.writeln("file '$escaped'");
      }
      await listFile.writeAsString(buf.toString(), flush: true);

      final result = await Process.run(
        Platform.isWindows ? 'ffmpeg.exe' : 'ffmpeg',
        [
          '-y',
          '-f',
          'concat',
          '-safe',
          '0',
          '-i',
          listFile.path,
          '-c',
          'copy',
          outputPath,
        ],
      ).timeout(const Duration(seconds: 15));
      return result.exitCode == 0;
    } catch (_) {
      return false;
    } finally {
      try {
        if (await listFile.exists()) {
          await listFile.delete();
        }
      } catch (_) {}
    }
  }
}
