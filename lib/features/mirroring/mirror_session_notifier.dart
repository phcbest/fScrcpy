import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/adb/models/adb_device.dart';
import '../../core/scrcpy/mirror_driver.dart';
import '../../core/scrcpy/mirror_overlay_bridge.dart';
import '../../core/scrcpy/scrcpy_error_diagnoser.dart';
import '../../core/scrcpy/scrcpy_launch_config.dart';
import '../../core/scrcpy/window_bounds_tracker.dart';
import '../../core/storage/app_settings_store.dart';
import '../devices/device_registry_notifier.dart';
import 'screen_recording_notifier.dart';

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
    this.mouseBindPreset = ScrcpyMouseBindPreset.standard,
    this.isScreenOff = false,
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
  final ScrcpyMouseBindPreset mouseBindPreset;
  final bool isScreenOff;
  final int? pid;
  final int? exitCode;
  final List<String> logs;
  final ScrcpyDiagnosis? diagnosis;

  bool get isActive =>
      state == MirrorSessionState.starting ||
      state == MirrorSessionState.running ||
      state == MirrorSessionState.stopping;

  /// Returns true when the user has edited launch-time scrcpy parameters or
  /// global mouse-binding presets since this session was started, meaning a
  /// hot restart is needed for the changes to take effect.
  bool hasConfigDrift(
    ScrcpyLaunchConfig latest,
    ScrcpyMouseBindPreset latestMouseBind,
  ) {
    if (mouseBindPreset != latestMouseBind) return true;
    return config.maxSize != latest.maxSize ||
        config.videoBitRateMbps != latest.videoBitRateMbps ||
        config.maxFps != latest.maxFps ||
        config.videoCodec != latest.videoCodec ||
        config.enableAudio != latest.enableAudio ||
        config.turnScreenOff != latest.turnScreenOff ||
        config.stayAwake != latest.stayAwake ||
        config.showTouches != latest.showTouches ||
        config.alwaysOnTop != latest.alwaysOnTop ||
        config.windowBorderless != latest.windowBorderless ||
        config.powerOffOnClose != latest.powerOffOnClose ||
        config.forceAdbForward != latest.forceAdbForward ||
        config.noControl != latest.noControl ||
        config.useNewDisplay != latest.useNewDisplay ||
        config.newDisplaySpec.trim() != latest.newDisplaySpec.trim() ||
        config.startApp.trim() != latest.startApp.trim() ||
        config.showSideToolbar != latest.showSideToolbar;
  }

  MirrorSessionRecord copyWith({
    MirrorSessionState? state,
    bool? isScreenOff,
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
      mouseBindPreset: mouseBindPreset,
      isScreenOff: isScreenOff ?? this.isScreenOff,
      pid: pid ?? this.pid,
      exitCode: exitCode ?? this.exitCode,
      logs: logs ?? this.logs,
      diagnosis: clearDiagnosis ? null : (diagnosis ?? this.diagnosis),
    );
  }
}

class _PendingReconnect {
  const _PendingReconnect({
    required this.deviceUid,
    required this.preferredSerial,
    required this.config,
    required this.disconnectedAt,
  });

  final String deviceUid;
  final String preferredSerial;
  final ScrcpyLaunchConfig config;
  final DateTime disconnectedAt;
}

/// Manages concurrent scrcpy mirroring sessions across multiple devices.
class MirrorSessionNotifier extends Notifier<Map<String, MirrorSessionRecord>> {
  static const int _maxLogLinesPerSession = 150;
  static const Duration _autoReconnectWindow = Duration(seconds: 20);
  final Map<String, StreamSubscription<MirrorSessionEvent>> _subs =
      <String, StreamSubscription<MirrorSessionEvent>>{};
  final Map<String, Timer> _boundsTimers = <String, Timer>{};
  final Map<String, MirrorWindowBounds> _lastObservedBounds =
      <String, MirrorWindowBounds>{};
  final Map<String, MirrorWindowBounds> _lastPersistedBounds =
      <String, MirrorWindowBounds>{};
  final Set<String> _attachedOverlaySessions = <String>{};
  final Set<String> _userStoppedSessionIds = <String>{};
  final Map<String, _PendingReconnect> _pendingReconnects =
      <String, _PendingReconnect>{};
  final Map<String, Timer> _reconnectTimers = <String, Timer>{};
  StreamSubscription<MirrorToolbarActionEvent>? _overlayActionSub;
  int _seq = 0;

  @override
  Map<String, MirrorSessionRecord> build() {
    final bridge = ref.read(mirrorOverlayBridgeProvider);
    _overlayActionSub = bridge.actions.listen(_handleOverlayToolbarAction);

    ref.listen<DeviceRegistryState>(
      deviceRegistryProvider,
      _onDeviceRegistryUpdated,
    );

    ref.onDispose(() {
      unawaited(_overlayActionSub?.cancel());
      _overlayActionSub = null;
      for (final timer in _boundsTimers.values) {
        timer.cancel();
      }
      _boundsTimers.clear();
      _clearAllPendingReconnects();
      for (final sub in _subs.values) {
        unawaited(sub.cancel());
      }
      _subs.clear();
      _lastObservedBounds.clear();
      _lastPersistedBounds.clear();
      _attachedOverlaySessions.clear();
      _userStoppedSessionIds.clear();
    });
    return const <String, MirrorSessionRecord>{};
  }

  bool get _isEnglishUi {
    final lang =
        ref.read(appSettingsProvider).value?.language ?? AppLanguage.system;
    return switch (lang) {
      AppLanguage.en => true,
      AppLanguage.zh => false,
      AppLanguage.system => Platform.localeName.toLowerCase().startsWith('en'),
    };
  }

  bool _resolveCurrentIsDark() {
    final mode = ref.read(appSettingsProvider).value?.themeMode ?? ThemeMode.system;
    if (mode == ThemeMode.dark) return true;
    if (mode == ThemeMode.light) return false;
    return WidgetsBinding.instance.platformDispatcher.platformBrightness ==
        Brightness.dark;
  }

  void _appendSessionLog(String sessionId, String message) {
    final current = state[sessionId];
    if (current == null) return;
    final nextLogs = List<String>.of(current.logs)..add(message);
    if (nextLogs.length > _maxLogLinesPerSession) {
      nextLogs.removeRange(0, nextLogs.length - _maxLogLinesPerSession);
    }
    state = Map<String, MirrorSessionRecord>.unmodifiable({
      ...state,
      sessionId: current.copyWith(logs: List<String>.unmodifiable(nextLogs)),
    });
  }

  Future<void> _handleOverlayToolbarAction(
    MirrorToolbarActionEvent event,
  ) async {
    final session = state[event.sessionId];
    if (session == null) return;

    final actions = ref.read(deviceQuickActionsProvider);
    final serial = session.deviceSerial;

    try {
      switch (event.action) {
        case 'back':
          await actions.pressBack(serial);
        case 'home':
          await actions.pressHome(serial);
        case 'recent':
          await actions.pressRecent(serial);
        case 'notifications':
          await actions.expandNotifications(serial);
        case 'volume_up':
          await actions.volumeUp(serial);
        case 'volume_down':
          await actions.volumeDown(serial);
        case 'power':
          await actions.pressPower(serial);
        case 'rotate':
          await actions.toggleRotation(serial);
          _appendSessionLog(session.sessionId, '[toolbar] 已切换屏幕方向');
        case 'screenshot':
          final settings =
              ref.read(appSettingsProvider).value ?? const AppSettings();
          final result = await actions.captureScreenshot(
            serial,
            session.deviceName,
            customDir: settings.captureSaveDir,
            copyToClipboard: settings.copyScreenshotToClipboard,
          );
          final clipNote =
              result.copiedToClipboard ? '（已复制到剪贴板）' : '';
          _appendSessionLog(
            session.sessionId,
            '[toolbar] 截图已保存$clipNote: ${result.filePath}',
          );
          final isEn = _isEnglishUi;
          unawaited(
            ref.read(mirrorOverlayBridgeProvider).showSessionToast(
                  sessionId: session.sessionId,
                  message: result.copiedToClipboard
                      ? (isEn
                          ? 'Screenshot saved & copied'
                          : '截图已保存并复制到剪贴板')
                      : (isEn ? 'Screenshot saved' : '截图已保存'),
                ),
          );
        case 'record':
          final recNotifier = ref.read(screenRecordingProvider.notifier);
          final wasRecording = recNotifier.isRecordingSerial(serial);
          final rec = await recNotifier.toggleRecording(
            deviceSerial: serial,
            deviceUid: session.deviceUid,
            deviceName: session.deviceName,
          );
          if (rec != null) {
            if (!wasRecording && rec.isActive) {
              _appendSessionLog(
                session.sessionId,
                '[toolbar] 开始录屏: ${rec.outputPath}',
              );
              unawaited(
                ref.read(mirrorOverlayBridgeProvider).showSessionToast(
                      sessionId: session.sessionId,
                      message:
                          _isEnglishUi ? 'Recording started...' : '开始录屏...',
                    ),
              );
            } else if (rec.status == ScreenRecordingStatus.saved) {
              _appendSessionLog(
                session.sessionId,
                '[toolbar] 录屏已保存: ${rec.outputPath}',
              );
            } else if (rec.status == ScreenRecordingStatus.failed) {
              _appendSessionLog(
                session.sessionId,
                '[toolbar] 录屏失败: ${rec.errorMessage ?? "unknown error"}',
              );
            }
          }
        case 'focus_main':
          ref.read(deviceRegistryProvider.notifier).selectDevice(serial);
        case 'stop':
          await stopSession(session.sessionId);
        case 'toggle_topmost':
          _appendSessionLog(session.sessionId, '[toolbar] 已切换窗口置顶状态');
        case 'toggle_screen_off':
          final nextOff = !session.isScreenOff;
          state = Map<String, MirrorSessionRecord>.unmodifiable({
            ...state,
            session.sessionId: session.copyWith(isScreenOff: nextOff),
          });
          _appendSessionLog(
            session.sessionId,
            nextOff ? '[toolbar] 已切换为熄屏投屏（关闭手机屏幕）' : '[toolbar] 已点亮手机物理屏幕',
          );
          final isEn = _isEnglishUi;
          unawaited(
            ref.read(mirrorOverlayBridgeProvider).showSessionToast(
                  sessionId: session.sessionId,
                  message: nextOff
                      ? (isEn
                          ? 'Screen off (Alt+Shift+O to wake)'
                          : '已熄屏投屏（Alt+Shift+O 亮屏）')
                      : (isEn ? 'Phone screen turned on' : '已点亮手机屏幕'),
                ),
          );
      }
    } catch (e) {
      _appendSessionLog(
        session.sessionId,
        '[toolbar] 快捷操作 (${event.action}) 失败: $e',
      );
      unawaited(
        ref.read(mirrorOverlayBridgeProvider).showSessionToast(
              sessionId: session.sessionId,
              message: _isEnglishUi
                  ? 'Action failed: $e'
                  : '操作失败: $e',
              isError: true,
            ),
      );
    }
  }

  int _computeAutoWindowHeight() {
    final views = WidgetsBinding.instance.platformDispatcher.views;
    if (views.isEmpty) return 760;
    final displayHeight = views.first.display.size.height;
    if (displayHeight <= 0) return 760;
    return (displayHeight * 0.72).round().clamp(520, 1400);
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
    final env = ref.read(environmentStatusProvider).value;
    final capability = env?.scrcpyCapability;
    if (env == null || !env.scrcpy.isAvailable || capability == null) {
      throw StateError('scrcpy 运行时未就绪，请先在设置中下载或导入运行时。');
    }

    // Cancel any pending auto-reconnect once a fresh session is explicitly launched.
    _cancelPendingReconnect(device.deviceUid);

    // Persist the device's launch config automatically under its normalized UID.
    await ref
        .read(appSettingsProvider.notifier)
        .setDeviceMirrorConfig(device.deviceUid, config);

    final sessionId =
        'session_${DateTime.now().millisecondsSinceEpoch}_${++_seq}';
    final windowTitle = config.useNewDisplay && config.startApp.trim().isNotEmpty
        ? '${device.displayName} · ${config.startApp.trim()}'
        : '${device.displayName} (${device.transportType.label})';

    final mouseBindPreset =
        ref.read(appSettingsProvider).value?.mouseBindPreset ??
            ScrcpyMouseBindPreset.standard;
    final args = ScrcpyArgsBuilder.build(
      config: config,
      serial: device.serial,
      windowTitle: windowTitle,
      capability: capability,
      mouseBindPreset: mouseBindPreset,
      suggestedAutoWindowHeight: _computeAutoWindowHeight(),
    );

    final initialRecord = MirrorSessionRecord(
      sessionId: sessionId,
      deviceUid: device.deviceUid,
      deviceSerial: device.serial,
      deviceName: device.displayName,
      config: config,
      state: MirrorSessionState.starting,
      startedAt: DateTime.now(),
      mouseBindPreset: mouseBindPreset,
      isScreenOff: config.turnScreenOff,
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
        scrcpyExecutablePath: env.scrcpy.path,
        adbExecutablePath: env.adb.path,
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

  /// Hot-restarts an active mirroring session with updated settings while
  /// preserving its current window bounds.
  Future<String> restartSession(
    ManagedDevice device,
    String sessionId,
    ScrcpyLaunchConfig nextConfig,
  ) async {
    await stopSession(sessionId);
    // Give scrcpy & ADB forward socket a brief moment to release cleanly.
    await Future<void>.delayed(const Duration(milliseconds: 160));
    final latestPersisted = ref
        .read(appSettingsProvider)
        .value
        ?.mirrorConfigFor(device.deviceUid);
    final mergedConfig =
        (nextConfig.rememberWindowBounds &&
                latestPersisted != null &&
                latestPersisted.hasSavedWindowBounds)
            ? nextConfig.copyWith(
                savedWindowX: latestPersisted.savedWindowX,
                savedWindowY: latestPersisted.savedWindowY,
                savedWindowWidth: latestPersisted.savedWindowWidth,
                savedWindowHeight: latestPersisted.savedWindowHeight,
              )
            : nextConfig;
    return startMirroring(device, mergedConfig);
  }

  /// Tiles all active mirroring windows side-by-side on Windows without overlap.
  Future<int> tileActiveWindows() {
    return ref.read(mirrorOverlayBridgeProvider).tileActiveWindows();
  }

  Future<void> toggleScreenOffForSession(String sessionId) async {
    final existing = state[sessionId];
    if (existing == null || !existing.isActive) return;
    final nextOff = !existing.isScreenOff;
    state = Map<String, MirrorSessionRecord>.unmodifiable({
      ...state,
      sessionId: existing.copyWith(isScreenOff: nextOff),
    });
    await ref
        .read(mirrorOverlayBridgeProvider)
        .toggleScreenOff(sessionId: sessionId);
    _appendSessionLog(
      sessionId,
      nextOff ? '[remote] 已切换为熄屏投屏（关闭手机屏幕）' : '[remote] 已点亮手机物理屏幕',
    );
    final isEn = _isEnglishUi;
    unawaited(
      ref.read(mirrorOverlayBridgeProvider).showSessionToast(
            sessionId: sessionId,
            message: nextOff
                ? (isEn
                    ? 'Screen off (Alt+Shift+O to wake)'
                    : '已熄屏投屏（Alt+Shift+O 亮屏）')
                : (isEn ? 'Phone screen turned on' : '已点亮手机屏幕'),
          ),
    );
  }

  Future<void> stopSession(String sessionId) async {
    final existing = state[sessionId];
    if (existing == null || !existing.isActive) return;

    _userStoppedSessionIds.add(sessionId);
    _cancelPendingReconnect(existing.deviceUid);
    await _captureAndPersistBounds(sessionId, forcePersist: true);
    _stopBoundsTracking(sessionId);
    _attachedOverlaySessions.remove(sessionId);
    unawaited(ref.read(mirrorOverlayBridgeProvider).detachSession(sessionId));

    state = Map<String, MirrorSessionRecord>.unmodifiable({
      ...state,
      sessionId: existing.copyWith(state: MirrorSessionState.stopping),
    });
    await ref.read(mirrorDriverProvider).stop(sessionId);
  }

  Future<void> stopAllSessions() async {
    _userStoppedSessionIds.addAll(state.keys);
    _clearAllPendingReconnects();
    for (final sessionId in state.keys.toList()) {
      await _captureAndPersistBounds(sessionId, forcePersist: true);
      _stopBoundsTracking(sessionId);
    }
    _attachedOverlaySessions.clear();
    await ref.read(mirrorOverlayBridgeProvider).detachAll();
    await ref.read(mirrorDriverProvider).stopAll();
  }

  void dismissSession(String sessionId) {
    final target = state[sessionId];
    if (target == null || target.isActive) return;
    _cancelPendingReconnect(target.deviceUid);
    final next = Map<String, MirrorSessionRecord>.of(state)..remove(sessionId);
    state = Map<String, MirrorSessionRecord>.unmodifiable(next);
  }

  void clearFinishedSessions() {
    final next = <String, MirrorSessionRecord>{
      for (final entry in state.entries)
        if (entry.value.isActive) entry.key: entry.value,
    };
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

    if (event.state == MirrorSessionState.running && event.pid != null) {
      if (_attachedOverlaySessions.add(event.sessionId)) {
        final recRecord =
            ref.read(screenRecordingProvider)[current.deviceSerial];
        final isRec = recRecord?.isActive ?? false;
        unawaited(
          ref.read(mirrorOverlayBridgeProvider).attachSession(
                sessionId: event.sessionId,
                pid: event.pid!,
                alwaysOnTop: current.config.alwaysOnTop,
                isDark: _resolveCurrentIsDark(),
                showToolbar: current.config.showSideToolbar,
                isRecording: isRec,
                isScreenOff: current.isScreenOff,
                autoHideOnTopEdge: current.config.autoHideOnTopEdge,
              ),
        );
        if (isRec && recRecord != null) {
          unawaited(
            ref.read(mirrorOverlayBridgeProvider).setRecordingState(
                  sessionId: event.sessionId,
                  isRecording: true,
                  duration: recRecord.formattedDuration,
                ),
          );
        }
      }
      if (current.config.rememberWindowBounds) {
        _startBoundsTracking(event.sessionId, event.pid!);
      }
    } else if (event.state == MirrorSessionState.stopped ||
        event.state == MirrorSessionState.failed) {
      final wasUserStopped = _userStoppedSessionIds.remove(event.sessionId);
      if (_attachedOverlaySessions.remove(event.sessionId)) {
        unawaited(
          ref.read(mirrorOverlayBridgeProvider).detachSession(event.sessionId),
        );
      }
      unawaited(_finalizeBoundsOnExit(event.sessionId));
      if (!wasUserStopped) {
        _maybeScheduleAutoReconnect(current, event.state, nextLogs);
      }
    }
  }

  bool _hasActiveSessionForUid(String deviceUid) {
    return state.values.any((s) => s.deviceUid == deviceUid && s.isActive);
  }

  bool _looksLikeTransportDisconnect(List<String> logs) {
    final joined = logs.join('\n').toLowerCase();
    return joined.contains('device disconnected') ||
        joined.contains('device offline') ||
        joined.contains('device not found') ||
        joined.contains('connection reset') ||
        joined.contains('broken pipe') ||
        joined.contains('could not read') ||
        joined.contains('error: closed');
  }

  void _maybeScheduleAutoReconnect(
    MirrorSessionRecord endedSession,
    MirrorSessionState terminalState,
    List<String> logs,
  ) {
    final autoReconnect =
        ref.read(appSettingsProvider).value?.autoReconnectMirror ?? false;
    if (!autoReconnect) return;
    if (_hasActiveSessionForUid(endedSession.deviceUid)) return;

    final registry = ref.read(deviceRegistryProvider);
    final deviceStillReady = registry.devices.any(
      (d) => d.serial == endedSession.deviceSerial && d.state.isReady,
    );
    final transportDrop = _looksLikeTransportDisconnect(logs);

    // Do NOT auto-reconnect if the user manually closed the scrcpy window
    // while the device stayed connected, or if a ready device failed due to
    // a non-transport config error (which would otherwise loop).
    if (deviceStillReady && !transportDrop) return;
    if (terminalState == MirrorSessionState.stopped &&
        deviceStillReady &&
        !transportDrop) {
      return;
    }

    final uid = endedSession.deviceUid;
    _cancelPendingReconnect(uid);
    _pendingReconnects[uid] = _PendingReconnect(
      deviceUid: uid,
      preferredSerial: endedSession.deviceSerial,
      config: endedSession.config,
      disconnectedAt: DateTime.now(),
    );
    _appendSessionLog(
      endedSession.sessionId,
      '[auto-reconnect] 检测到意外断连，20 秒内设备恢复后将自动重连...',
    );

    // If the transport hiccupped briefly and another/same link is already ready,
    // wait a short grace period before triggering one automatic reconnect.
    if (transportDrop) {
      _scheduleReconnectCheckIfReady(uid, delay: const Duration(milliseconds: 1400));
    }
  }

  void _onDeviceRegistryUpdated(
    DeviceRegistryState? previous,
    DeviceRegistryState next,
  ) {
    if (_pendingReconnects.isEmpty) return;
    final now = DateTime.now();
    final expiredUids = <String>[];
    for (final entry in _pendingReconnects.entries) {
      if (now.difference(entry.value.disconnectedAt) > _autoReconnectWindow) {
        expiredUids.add(entry.key);
      }
    }
    for (final uid in expiredUids) {
      _cancelPendingReconnect(uid);
    }

    for (final uid in _pendingReconnects.keys.toList(growable: false)) {
      final hasReady = next.devices.any(
        (d) => d.deviceUid == uid && d.state.isReady,
      );
      if (hasReady && !_reconnectTimers.containsKey(uid)) {
        _scheduleReconnectCheckIfReady(uid, delay: const Duration(milliseconds: 650));
      }
    }
  }

  void _scheduleReconnectCheckIfReady(String uid, {required Duration delay}) {
    _reconnectTimers.remove(uid)?.cancel();
    _reconnectTimers[uid] = Timer(delay, () {
      _reconnectTimers.remove(uid);
      final pending = _pendingReconnects[uid];
      if (pending == null) return;
      if (DateTime.now().difference(pending.disconnectedAt) >
          _autoReconnectWindow) {
        _pendingReconnects.remove(uid);
        return;
      }
      if (!(ref.read(appSettingsProvider).value?.autoReconnectMirror ?? false)) {
        _pendingReconnects.remove(uid);
        return;
      }
      if (_hasActiveSessionForUid(uid)) {
        _pendingReconnects.remove(uid);
        return;
      }

      final registry = ref.read(deviceRegistryProvider);
      ManagedDevice? target;
      for (final d in registry.devices) {
        if (d.serial == pending.preferredSerial && d.state.isReady) {
          target = d;
          break;
        }
      }
      if (target == null) {
        for (final group in registry.deviceGroups) {
          if (group.deviceUid == uid && group.primaryDevice.state.isReady) {
            target = group.primaryDevice;
            break;
          }
        }
      }
      if (target == null) return;

      // Consume pending entry before launching to prevent duplicate loops.
      _pendingReconnects.remove(uid);
      final latestConfig = ref
              .read(appSettingsProvider)
              .value
              ?.mirrorConfigFor(uid) ??
          pending.config;
      unawaited(startMirroring(target, latestConfig));
    });
  }

  void _cancelPendingReconnect(String deviceUid) {
    _pendingReconnects.remove(deviceUid);
    _reconnectTimers.remove(deviceUid)?.cancel();
  }

  void _clearAllPendingReconnects() {
    _pendingReconnects.clear();
    for (final timer in _reconnectTimers.values) {
      timer.cancel();
    }
    _reconnectTimers.clear();
  }

  void _startBoundsTracking(String sessionId, int pid) {
    if (_boundsTimers.containsKey(sessionId)) return;
    _boundsTimers[sessionId] = Timer.periodic(
      const Duration(milliseconds: 1200),
      (_) => unawaited(_captureAndPersistBounds(sessionId)),
    );
  }

  void _stopBoundsTracking(String sessionId) {
    _boundsTimers.remove(sessionId)?.cancel();
  }

  Future<void> _finalizeBoundsOnExit(String sessionId) async {
    _stopBoundsTracking(sessionId);
    final last = _lastObservedBounds.remove(sessionId);
    final persisted = _lastPersistedBounds.remove(sessionId);
    final session = state[sessionId];
    if (session == null || !session.config.rememberWindowBounds) return;
    if (last != null && last != persisted) {
      await _persistBoundsForDevice(session.deviceUid, last);
    }
  }

  Future<void> _captureAndPersistBounds(
    String sessionId, {
    bool forcePersist = false,
  }) async {
    final session = state[sessionId];
    if (session == null ||
        !session.config.rememberWindowBounds ||
        session.pid == null) {
      return;
    }

    final bounds =
        WindowBoundsTracker.instance.queryWindowBoundsForPid(session.pid!);
    if (bounds == null || !bounds.isValid) return;

    // Never persist offscreen coordinates while the window is tucked away
    // via QQ-style top-edge auto-hide.
    if (bounds.y < -40) return;

    _lastObservedBounds[sessionId] = bounds;
    final prevPersisted = _lastPersistedBounds[sessionId];
    final changedSignificantly = prevPersisted == null ||
        (bounds.width - prevPersisted.width).abs() >= 4 ||
        (bounds.height - prevPersisted.height).abs() >= 4 ||
        (bounds.x - prevPersisted.x).abs() >= 4 ||
        (bounds.y - prevPersisted.y).abs() >= 4;

    if (forcePersist || changedSignificantly) {
      _lastPersistedBounds[sessionId] = bounds;
      await _persistBoundsForDevice(session.deviceUid, bounds);
    }
  }

  Future<void> _persistBoundsForDevice(
    String deviceUid,
    MirrorWindowBounds bounds,
  ) async {
    final settings = ref.read(appSettingsProvider).value;
    if (settings == null) return;
    final latestConfig = settings.mirrorConfigFor(deviceUid);
    if (!latestConfig.rememberWindowBounds) return;

    final updated = latestConfig.copyWith(
      savedWindowX: bounds.x,
      savedWindowY: bounds.y,
      savedWindowWidth: bounds.width,
      savedWindowHeight: bounds.height,
    );
    await ref
        .read(appSettingsProvider.notifier)
        .setDeviceMirrorConfig(deviceUid, updated);
  }
}
