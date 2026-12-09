import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/adb/models/adb_device.dart';
import '../../core/scrcpy/mirror_driver.dart';
import '../../core/scrcpy/scrcpy_error_diagnoser.dart';
import '../../core/scrcpy/scrcpy_launch_config.dart';

/// Immutable record tracking one managed mirroring session and its rolling logs.
class MirrorSessionRecord {
  const MirrorSessionRecord({
    required this.sessionId,
    required this.deviceUid,
    required this.deviceSerial,
    required this.deviceName,
    required this.config,
    required this.state,
    required this.startedAt,
    this.pid,
    this.exitCode,
    this.logs = const [],
    this.diagnosis,
  });

  final String sessionId;
  final String deviceUid;
  final String deviceSerial;
  final String deviceName;
  final ScrcpyLaunchConfig config;
  final MirrorSessionState state;
  final DateTime startedAt;
  final int? pid;
  final int? exitCode;
  final List<String> logs;
  final ScrcpyDiagnosis? diagnosis;

  bool get isActive =>
      state == MirrorSessionState.starting ||
      state == MirrorSessionState.running ||
      state == MirrorSessionState.stopping;

  MirrorSessionRecord copyWith({
    MirrorSessionState? state,
    int? pid,
    int? exitCode,
    List<String>? logs,
    ScrcpyDiagnosis? diagnosis,
    bool clearDiagnosis = false,
  }) {
    return MirrorSessionRecord(
      sessionId: sessionId,
      deviceUid: deviceUid,
      deviceSerial: deviceSerial,
      deviceName: deviceName,
      config: config,
      state: state ?? this.state,
      startedAt: startedAt,
      pid: pid ?? this.pid,
      exitCode: exitCode ?? this.exitCode,
      logs: logs ?? this.logs,
      diagnosis: clearDiagnosis ? null : (diagnosis ?? this.diagnosis),
    );
  }
}

/// Manages concurrent scrcpy mirroring sessions across multiple devices.
class MirrorSessionNotifier extends Notifier<Map<String, MirrorSessionRecord>> {
  static const int _maxLogLinesPerSession = 150;
  final Map<String, StreamSubscription<MirrorSessionEvent>> _subs =
      <String, StreamSubscription<MirrorSessionEvent>>{};
  int _seq = 0;

  @override
  Map<String, MirrorSessionRecord> build() {
    ref.onDispose(() {
      for (final sub in _subs.values) {
        unawaited(sub.cancel());
      }
      _subs.clear();
    });
    return const <String, MirrorSessionRecord>{};
  }

  List<MirrorSessionRecord> get activeSessions =>
      state.values.where((s) => s.isActive).toList(growable: false);

  MirrorSessionRecord? activeSessionForSerial(String serial) {
    for (final session in state.values) {
      if (session.deviceSerial == serial && session.isActive) {
        return session;
      }
    }
    return null;
  }

  MirrorSessionRecord? latestFailedSessionForSerial(String serial) {
    MirrorSessionRecord? latest;
    for (final session in state.values) {
      if (session.deviceSerial == serial &&
          session.state == MirrorSessionState.failed) {
        if (latest == null || session.startedAt.isAfter(latest.startedAt)) {
          latest = session;
        }
      }
    }
    return latest;
  }

  Future<String> startMirroring(
    ManagedDevice device,
    ScrcpyLaunchConfig config,
  ) async {
    final env = ref.read(environmentStatusProvider).asData?.value;
    final capability = env?.scrcpyCapability;
    if (env == null || !env.scrcpy.isAvailable || capability == null) {
      throw StateError('scrcpy 运行时未就绪，请先在设置中下载或导入运行时。');
    }

    // Persist the device's launch config automatically under its normalized UID.
    await ref
        .read(appSettingsProvider.notifier)
        .setDeviceMirrorConfig(device.deviceUid, config);

    final sessionId =
        'session_${DateTime.now().millisecondsSinceEpoch}_${++_seq}';
    final windowTitle = config.useNewDisplay && config.startApp.trim().isNotEmpty
        ? '${device.displayName} · ${config.startApp.trim()}'
        : '${device.displayName} (${device.transportType.label})';

    final args = ScrcpyArgsBuilder.build(
      config: config,
      serial: device.serial,
      windowTitle: windowTitle,
      capability: capability,
    );

    final initialRecord = MirrorSessionRecord(
      sessionId: sessionId,
      deviceUid: device.deviceUid,
      deviceSerial: device.serial,
      deviceName: device.displayName,
      config: config,
      state: MirrorSessionState.starting,
      startedAt: DateTime.now(),
      logs: List<String>.unmodifiable(['\$ scrcpy ${args.join(' ')}']),
    );

    state = Map<String, MirrorSessionRecord>.unmodifiable({
      ...state,
      sessionId: initialRecord,
    });

    final driver = ref.read(mirrorDriverProvider);
    final stream = driver.start(
      MirrorSessionRequest(
        sessionId: sessionId,
        deviceSerial: device.serial,
        deviceDisplayName: device.displayName,
        extraArgs: args,
      ),
    );

    _subs[sessionId] = stream.listen(
      (event) => _handleEvent(event),
      onDone: () {
        _subs.remove(sessionId);
      },
    );

    return sessionId;
  }

  Future<void> stopSession(String sessionId) async {
    final existing = state[sessionId];
    if (existing == null || !existing.isActive) return;

    state = Map<String, MirrorSessionRecord>.unmodifiable({
      ...state,
      sessionId: existing.copyWith(state: MirrorSessionState.stopping),
    });
    await ref.read(mirrorDriverProvider).stop(sessionId);
  }

  Future<void> stopAllSessions() async {
    await ref.read(mirrorDriverProvider).stopAll();
  }

  void dismissSession(String sessionId) {
    final target = state[sessionId];
    if (target == null || target.isActive) return;
    final next = Map<String, MirrorSessionRecord>.of(state)..remove(sessionId);
    state = Map<String, MirrorSessionRecord>.unmodifiable(next);
  }

  Future<void> applyQuickFixAndRetry(
    ManagedDevice device,
    MirrorSessionRecord failedRecord,
  ) async {
    final fix = failedRecord.diagnosis?.quickFix ?? ScrcpyQuickFixAction.none;
    var nextConfig = failedRecord.config;
    switch (fix) {
      case ScrcpyQuickFixAction.fallbackToH264:
        nextConfig = nextConfig.copyWith(
          videoCodec: ScrcpyVideoCodec.h264,
          maxSize: nextConfig.maxSize == 0 || nextConfig.maxSize > 1280
              ? 1080
              : nextConfig.maxSize,
        );
      case ScrcpyQuickFixAction.disableAudio:
        nextConfig = nextConfig.copyWith(enableAudio: false);
      case ScrcpyQuickFixAction.enableAdbForward:
        nextConfig = nextConfig.copyWith(forceAdbForward: true);
      case ScrcpyQuickFixAction.none:
        break;
    }
    dismissSession(failedRecord.sessionId);
    await startMirroring(device, nextConfig);
  }

  void _handleEvent(MirrorSessionEvent event) {
    final current = state[event.sessionId];
    if (current == null) return;

    final nextLogs = List<String>.of(current.logs);
    if (event.message != null && event.message!.trim().isNotEmpty) {
      nextLogs.add(event.message!);
      if (nextLogs.length > _maxLogLinesPerSession) {
        nextLogs.removeRange(0, nextLogs.length - _maxLogLinesPerSession);
      }
    }

    ScrcpyDiagnosis? diagnosis = current.diagnosis;
    if (event.state == MirrorSessionState.failed) {
      diagnosis = ScrcpyErrorDiagnoser.diagnose(nextLogs) ??
          ScrcpyDiagnosis(
            title: 'scrcpy 异常退出 (exit ${event.exitCode ?? "?"})',
            suggestion: '可点击下方状态栏查看完整 stderr 日志排查具体原因。',
          );
    }

    state = Map<String, MirrorSessionRecord>.unmodifiable({
      ...state,
      event.sessionId: current.copyWith(
        state: event.state,
        pid: event.pid,
        exitCode: event.exitCode,
        logs: List<String>.unmodifiable(nextLogs),
        diagnosis: diagnosis,
      ),
    });
  }
}
