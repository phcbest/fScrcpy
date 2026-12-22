import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_localizations.dart';
import '../../app/providers.dart';
import '../../core/adb/models/adb_device.dart';
import '../../core/binary/binary_info.dart';
import '../../core/scrcpy/scrcpy_error_diagnoser.dart';
import '../../core/scrcpy/scrcpy_launch_config.dart';
import '../../core/storage/app_settings_store.dart';
import 'mirror_session_notifier.dart';
import 'mirror_shortcuts_guide_dialog.dart';
import 'rolling_record_notifier.dart';
import 'screen_recording_notifier.dart';

class MirrorConfigPanel extends ConsumerStatefulWidget {
  const MirrorConfigPanel({
    super.key,
    required this.device,
    required this.env,
    required this.onOpenSettings,
    this.onInspectSessionLogs,
  });

  final ManagedDevice device;
  final EnvironmentStatus? env;
  final VoidCallback onOpenSettings;
  final ValueChanged<String>? onInspectSessionLogs;

  @override
  ConsumerState<MirrorConfigPanel> createState() => _MirrorConfigPanelState();
}

class _MirrorConfigPanelState extends ConsumerState<MirrorConfigPanel> {
  late final TextEditingController _displaySpecController;
  late final TextEditingController _startAppController;
  late final FocusNode _displaySpecFocus;
  late final FocusNode _startAppFocus;
  bool _capturingScreenshot = false;
  bool _restartingSession = false;
  bool _togglingSoftKeyboard = false;

  @override
  void initState() {
    super.initState();
    _displaySpecController = TextEditingController();
    _startAppController = TextEditingController();
    _displaySpecFocus = FocusNode();
    _startAppFocus = FocusNode();
  }

  Future<void> _toggleSoftKeyboardWithHardKeyboard(
    ScrcpyLaunchConfig config,
    bool enabled,
  ) async {
    if (_togglingSoftKeyboard) return;
    final s = AppStrings.of(context);
    setState(() => _togglingSoftKeyboard = true);
    try {
      await _updateConfig(config.copyWith(keepSoftKeyboard: enabled));
      if (widget.device.state.isReady) {
        await ref
            .read(deviceShortcutsServiceProvider)
            .setShowImeWithHardKeyboard(widget.device.serial, enabled);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            enabled
                ? (s.isEn
                    ? 'On-screen soft keyboard forced ON (full keyboard height preserved for layout testing, applied live).'
                    : '已开启：强制保留手机完整虚拟键盘高度（方便测试布局，实时生效）。')
                : (s.isEn
                    ? 'On-screen soft keyboard hidden while UHID/AOA keyboard is active (applied live).'
                    : '已关闭：实体键盘模式下收起手机虚拟键盘以腾出画面空间（实时生效）。'),
          ),
          duration: const Duration(seconds: 3),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            s.actionFailedMsg(
              s.isEn ? 'Soft Keyboard Toggle' : '切换手机虚拟键盘',
              e,
            ),
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _togglingSoftKeyboard = false);
      }
    }
  }

  @override
  void dispose() {
    _displaySpecController.dispose();
    _startAppController.dispose();
    _displaySpecFocus.dispose();
    _startAppFocus.dispose();
    super.dispose();
  }

  Future<void> _handleInAppScreenshot() async {
    if (_capturingScreenshot) return;
    _capturingScreenshot = true;

    final activeMirror = ref
        .read(mirrorSessionsProvider.notifier)
        .activeSessionForSerial(widget.device.serial);
    if (activeMirror != null) {
      unawaited(
        ref.read(mirrorOverlayBridgeProvider).triggerScreenshotFeedback(
              sessionId: activeMirror.sessionId,
              phase: 'start',
            ),
      );
    }

    final s = AppStrings.of(context);
    try {
      final curSettings =
          ref.read(appSettingsProvider).value ?? const AppSettings();
      final result = await ref
          .read(deviceQuickActionsProvider)
          .captureScreenshot(
            widget.device.serial,
            widget.device.displayName,
            customDir: curSettings.captureSaveDir,
            copyToClipboard: curSettings.copyScreenshotToClipboard,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            s.screenshotSavedMsg(
              result.filePath,
              copied: result.copiedToClipboard,
            ),
          ),
          duration: const Duration(seconds: 3),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(s.actionFailedMsg(s.actScreenshot, e)),
        ),
      );
    } finally {
      _capturingScreenshot = false;
    }
  }

  void _syncControllers(ScrcpyLaunchConfig config) {
    if (!_displaySpecFocus.hasFocus &&
        _displaySpecController.text != config.newDisplaySpec) {
      _displaySpecController.text = config.newDisplaySpec;
    }
    if (!_startAppFocus.hasFocus &&
        _startAppController.text != config.startApp) {
      _startAppController.text = config.startApp;
    }
  }

  Future<void> _openFirstTimeGuide() async {
    final settings = ref.read(appSettingsProvider).value ?? const AppSettings();
    unawaited(ref.read(appSettingsProvider.notifier).markMirrorGuideSeen());
    await showDialog<void>(
      context: context,
      builder: (_) => MirrorShortcutsGuideDialog(
        initialPreset: settings.mouseBindPreset,
        isFirstTime: true,
        onSelectPreset: (nextPreset) {
          ref.read(appSettingsProvider.notifier).setMouseBindPreset(nextPreset);
        },
      ),
    );
  }

  Future<void> _startMirroringWithGuide(ScrcpyLaunchConfig config) async {
    final notifier = ref.read(mirrorSessionsProvider.notifier);
    final hasSeen =
        ref.read(appSettingsProvider).value?.hasSeenMirrorGuide ?? false;
    await notifier.startMirroring(widget.device, config);
    if (!hasSeen && mounted) {
      unawaited(_openFirstTimeGuide());
    }
  }

  Future<void> _updateConfig(ScrcpyLaunchConfig next) async {
    await ref.read(appSettingsProvider.notifier).setGlobalMirrorConfig(next);
  }

  Future<void> _runQuickAction(
    String label,
    Future<String?> Function() action,
  ) async {
    try {
      final info = await action();
      if (!mounted) return;
      if (info != null && info.isNotEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(info), duration: const Duration(seconds: 3)),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppStrings.of(context).actionFailedMsg(label, e)),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final settings = ref.watch(appSettingsProvider).value;
    final config =
        settings?.mirrorConfigFor(widget.device.deviceUid) ??
            ScrcpyLaunchConfig.dailyDev();
    _syncControllers(config);

    final sessions = ref.watch(mirrorSessionsProvider);
    final notifier = ref.read(mirrorSessionsProvider.notifier);
    final activeSession = notifier.activeSessionForSerial(widget.device.serial);
    final failedSession =
        notifier.latestFailedSessionForSerial(widget.device.serial);
    final recordings = ref.watch(screenRecordingProvider);
    final activeRecording = recordings[widget.device.serial];
    final rollingMap = ref.watch(rollingRecordProvider);
    final rollingState = rollingMap[widget.device.serial];
    final copyToClipboard = settings?.copyScreenshotToClipboard ?? true;
    final latestMouseBind =
        settings?.mouseBindPreset ?? ScrcpyMouseBindPreset.standard;
    final hasConfigDrift = activeSession != null &&
        activeSession.hasConfigDrift(config, latestMouseBind);
    final activeMirrorCount =
        sessions.values.where((item) => item.isActive).length;

    final cap = widget.env?.scrcpyCapability ?? const ScrcpyCapability.unknown();
    final scrcpyReady = widget.env?.scrcpy.isAvailable ?? false;
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 10,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.cast_connected_rounded,
                              size: 18, color: colorScheme.primary),
                          const SizedBox(width: 8),
                          Text(
                            s.mirrorPanelTitle,
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        ],
                      ),
                      Text(
                        s.mirrorGlobalScopeHint,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                if (activeSession != null) ...[
                  if (hasConfigDrift) ...[
                    Tooltip(
                      message: s.applyAndRestartTip,
                      child: FilledButton.icon(
                        onPressed: _restartingSession
                            ? null
                            : () async {
                                setState(() => _restartingSession = true);
                                try {
                                  await notifier.restartSession(
                                    widget.device,
                                    activeSession.sessionId,
                                    config,
                                  );
                                } finally {
                                  if (mounted) {
                                    setState(() => _restartingSession = false);
                                  }
                                }
                              },
                        icon: const Icon(Icons.restart_alt_rounded, size: 17),
                        label: Text(s.applyAndRestartMirror),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  FilledButton.tonalIcon(
                    onPressed: _restartingSession
                        ? null
                        : () => notifier.stopSession(activeSession.sessionId),
                    icon: const Icon(Icons.stop_circle_outlined, size: 17),
                    label: Text(s.stopMirrorPid(activeSession.pid)),
                  ),
                ] else
                  FilledButton.icon(
                    onPressed: !widget.device.state.isReady
                        ? null
                        : () {
                            if (!scrcpyReady) {
                              widget.onOpenSettings();
                              return;
                            }
                            _startMirroringWithGuide(config);
                          },
                    icon: const Icon(Icons.play_arrow_rounded, size: 18),
                    label: Text(
                      scrcpyReady
                          ? s.startWithCurrentConfig
                          : s.installScrcpyFirst,
                    ),
                  ),
              ],
            ),
            if (failedSession != null && failedSession.diagnosis != null) ...[
              const SizedBox(height: 12),
              _DiagnosisBanner(
                record: failedSession,
                onDismiss: () => notifier.dismissSession(failedSession.sessionId),
                onViewLogs: widget.onInspectSessionLogs == null
                    ? null
                    : () => widget.onInspectSessionLogs!(failedSession.sessionId),
                onQuickFix: () =>
                    notifier.applyQuickFixAndRetry(widget.device, failedSession),
              ),
            ],
            const SizedBox(height: 12),
            // Quick remote control & screenshot bar (works across all desktop OS)
            _QuickRemoteBar(
              enabled: widget.device.state.isReady,
              onBack: () => _runQuickAction(s.actBack, () async {
                await ref
                    .read(deviceQuickActionsProvider)
                    .pressBack(widget.device.serial);
                return null;
              }),
              onHome: () => _runQuickAction(s.actHome, () async {
                await ref
                    .read(deviceQuickActionsProvider)
                    .pressHome(widget.device.serial);
                return null;
              }),
              onRecent: () => _runQuickAction(s.actRecent, () async {
                await ref
                    .read(deviceQuickActionsProvider)
                    .pressRecent(widget.device.serial);
                return null;
              }),
              onNotifications: () =>
                  _runQuickAction(s.actNotifications, () async {
                await ref
                    .read(deviceQuickActionsProvider)
                    .expandNotifications(widget.device.serial);
                return null;
              }),
              onVolumeUp: () => _runQuickAction(s.actVolUp, () async {
                await ref
                    .read(deviceQuickActionsProvider)
                    .volumeUp(widget.device.serial);
                return null;
              }),
              onVolumeDown: () => _runQuickAction(s.actVolDown, () async {
                await ref
                    .read(deviceQuickActionsProvider)
                    .volumeDown(widget.device.serial);
                return null;
              }),
              onPower: () => _runQuickAction(s.actPower, () async {
                await ref
                    .read(deviceQuickActionsProvider)
                    .pressPower(widget.device.serial);
                return null;
              }),
              isScreenOffActive: activeSession?.isScreenOff ?? false,
              onToggleScreenOff: () => _runQuickAction(s.actScreenOff, () async {
                if (activeSession != null) {
                  await notifier.toggleScreenOffForSession(
                    activeSession.sessionId,
                  );
                  return null;
                }
                if (!scrcpyReady) {
                  widget.onOpenSettings();
                  return null;
                }
                await notifier.startMirroring(
                  widget.device,
                  config.copyWith(turnScreenOff: true),
                );
                return null;
              }),
              onRotate: () => _runQuickAction(s.actRotate, () async {
                await ref
                    .read(deviceQuickActionsProvider)
                    .toggleRotation(widget.device.serial);
                return null;
              }),
              onScreenshot: _handleInAppScreenshot,
              recordingRecord: activeRecording,
              rollingRecordState: rollingState,
              onToggleRollingBuffer: () => _runQuickAction(
                s.isEn ? '30s Time Machine Buffer' : '30s 环形缓存录屏',
                () async {
                  final rollingNotifier =
                      ref.read(rollingRecordProvider.notifier);
                  if (rollingNotifier.isBufferingSerial(widget.device.serial)) {
                    await rollingNotifier.stopBuffering(widget.device.serial);
                    return s.isEn
                        ? 'Stopped 30s rolling buffer and cleaned temp clips'
                        : '已停止 30s 环形缓存录屏并清理临时切片';
                  }
                  if (!scrcpyReady) {
                    widget.onOpenSettings();
                    return null;
                  }
                  await rollingNotifier.startBuffering(
                    deviceSerial: widget.device.serial,
                    deviceUid: widget.device.deviceUid,
                    deviceName: widget.device.displayName,
                  );
                  return s.isEn
                      ? '30s Time Machine rolling buffer started (15s rolling segments)'
                      : '已开启 30s 时光机环形缓存录屏，随时点击「保存近 30s」即可回溯导出';
                },
              ),
              onSaveRollingBuffer: () => _runQuickAction(
                s.isEn ? 'Save Last 30s' : '保存近 30s',
                () async {
                  final exported = await ref
                      .read(rollingRecordProvider.notifier)
                      .captureLast30Seconds(widget.device.serial);
                  return s.isEn
                      ? 'Saved ~${exported.estimatedDurationSeconds}s clip + logcat: ${exported.outputDir}'
                      : '已导出最近约 ${exported.estimatedDurationSeconds}s 操作视频与同步日志：${exported.outputDir}';
                },
              ),
              onToggleRecord: () => _runQuickAction(s.actRecordStart, () async {
                final recNotifier = ref.read(screenRecordingProvider.notifier);
                if (!recNotifier.isRecordingSerial(widget.device.serial)) {
                  if (!scrcpyReady) {
                    widget.onOpenSettings();
                    return null;
                  }
                  if (ref
                      .read(rollingRecordProvider.notifier)
                      .isBufferingSerial(widget.device.serial)) {
                    await ref
                        .read(rollingRecordProvider.notifier)
                        .stopBuffering(widget.device.serial);
                  }
                  final started = await recNotifier.startRecording(
                    deviceSerial: widget.device.serial,
                    deviceUid: widget.device.deviceUid,
                    deviceName: widget.device.displayName,
                  );
                  return s.recordingStartedMsg(started.outputPath);
                } else {
                  final stopped =
                      await recNotifier.stopRecording(widget.device.serial);
                  if (stopped == null) return null;
                  if (stopped.status == ScreenRecordingStatus.saved) {
                    return s.recordingSavedMsg(stopped.outputPath);
                  }
                  if (stopped.status == ScreenRecordingStatus.failed) {
                    return s.recordingFailedMsg(
                      stopped.errorMessage ?? 'unknown error',
                    );
                  }
                  return null;
                }
              }),
              copyScreenshotToClipboard: copyToClipboard,
              onToggleCopyClipboard: (val) => ref
                  .read(appSettingsProvider.notifier)
                  .setCopyScreenshotToClipboard(val),
              onOpenCaptureDir: () => _runQuickAction(s.openFolderBtn, () async {
                final curSettings =
                    ref.read(appSettingsProvider).value ?? const AppSettings();
                await ref
                    .read(deviceQuickActionsProvider)
                    .openCaptureDir(customDir: curSettings.captureSaveDir);
                return null;
              }),
            ),
            const SizedBox(height: 12),
            // Built-in quick presets
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  s.quickPresetsLabel,
                  style: TextStyle(
                    fontSize: 12,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                _PresetChip(
                  label: s.presetDaily,
                  selected: config.presetName == '日常开发',
                  onTap: () => _updateConfig(
                    config.applyPresetPreservingWindow(
                      ScrcpyLaunchConfig.dailyDev(),
                    ),
                  ),
                ),
                _PresetChip(
                  label: s.presetHighQuality,
                  selected: config.presetName == '高画质演示',
                  onTap: () => _updateConfig(
                    config.applyPresetPreservingWindow(
                      ScrcpyLaunchConfig.highQuality(),
                    ),
                  ),
                ),
                _PresetChip(
                  label: s.presetBattery,
                  selected: config.presetName == '息屏省电',
                  onTap: () => _updateConfig(
                    config.applyPresetPreservingWindow(
                      ScrcpyLaunchConfig.lowLatencyScreenOff(),
                    ),
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            Wrap(
              spacing: 14,
              runSpacing: 12,
              children: [
                _LabeledDropdown<int>(
                  label: s.maxSizeLabel,
                  value: config.maxSize,
                  items: [
                    DropdownMenuItem(value: 0, child: Text(s.nativeResolution)),
                    const DropdownMenuItem(value: 1024, child: Text('1024 px')),
                    const DropdownMenuItem(value: 1280, child: Text('1280 px')),
                    const DropdownMenuItem(value: 1600, child: Text('1600 px')),
                    const DropdownMenuItem(value: 1920, child: Text('1920 px')),
                    if (!const [0, 1024, 1280, 1600, 1920]
                        .contains(config.maxSize))
                      DropdownMenuItem(
                        value: config.maxSize,
                        child: Text('${config.maxSize} px'),
                      ),
                  ],
                  onChanged: (v) {
                    if (v != null) {
                      _updateConfig(
                        config.copyWith(presetName: '自定义', maxSize: v),
                      );
                    }
                  },
                ),
                _LabeledDropdown<int>(
                  label: s.bitrateLabel,
                  value: config.videoBitRateMbps,
                  items: [
                    const DropdownMenuItem(value: 4, child: Text('4 Mbps')),
                    const DropdownMenuItem(value: 8, child: Text('8 Mbps')),
                    const DropdownMenuItem(value: 12, child: Text('12 Mbps')),
                    const DropdownMenuItem(value: 16, child: Text('16 Mbps')),
                    const DropdownMenuItem(value: 24, child: Text('24 Mbps')),
                    if (!const [4, 8, 12, 16, 24]
                        .contains(config.videoBitRateMbps))
                      DropdownMenuItem(
                        value: config.videoBitRateMbps,
                        child: Text('${config.videoBitRateMbps} Mbps'),
                      ),
                  ],
                  onChanged: (v) {
                    if (v != null) {
                      _updateConfig(
                        config.copyWith(
                          presetName: '自定义',
                          videoBitRateMbps: v,
                        ),
                      );
                    }
                  },
                ),
                _LabeledDropdown<int>(
                  label: s.maxFpsLabel,
                  value: config.maxFps,
                  items: [
                    const DropdownMenuItem(value: 30, child: Text('30 FPS')),
                    const DropdownMenuItem(value: 60, child: Text('60 FPS')),
                    const DropdownMenuItem(value: 90, child: Text('90 FPS')),
                    const DropdownMenuItem(value: 120, child: Text('120 FPS')),
                    if (!const [30, 60, 90, 120].contains(config.maxFps))
                      DropdownMenuItem(
                        value: config.maxFps,
                        child: Text('${config.maxFps} FPS'),
                      ),
                  ],
                  onChanged: (v) {
                    if (v != null) {
                      _updateConfig(
                        config.copyWith(presetName: '自定义', maxFps: v),
                      );
                    }
                  },
                ),
                _LabeledDropdown<ScrcpyVideoCodec>(
                  label: s.codecFieldLabel,
                  width: 210,
                  value: config.videoCodec,
                  items: ScrcpyVideoCodec.values
                      .map(
                        (c) => DropdownMenuItem(
                          value: c,
                          child: Text(
                            s.codecLabel(c),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: cap.supportsAudio || !scrcpyReady
                      ? (v) {
                          if (v != null) {
                            _updateConfig(
                              config.copyWith(
                                presetName: '自定义',
                                videoCodec: v,
                              ),
                            );
                          }
                        }
                      : null,
                ),
                _LabeledDropdown<int>(
                  label: s.initialWindowSizeLabel,
                  width: 210,
                  value: const [
                    ScrcpyLaunchConfig.autoWindowHeight,
                    640,
                    800,
                    1000,
                    0,
                  ].contains(config.initialWindowHeight)
                      ? config.initialWindowHeight
                      : ScrcpyLaunchConfig.autoWindowHeight,
                  items: [
                    DropdownMenuItem(
                      value: ScrcpyLaunchConfig.autoWindowHeight,
                      child: Text(
                        s.autoFitDisplay,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    DropdownMenuItem(value: 640, child: Text(s.compactWindow)),
                    DropdownMenuItem(value: 800, child: Text(s.standardWindow)),
                    DropdownMenuItem(value: 1000, child: Text(s.largeWindow)),
                    DropdownMenuItem(value: 0, child: Text(s.nativeWindow)),
                  ],
                  onChanged: (v) {
                    if (v != null) {
                      _updateConfig(
                        config.copyWith(initialWindowHeight: v),
                      );
                    }
                  },
                ),
                _LabeledDropdown<ScrcpyKeyboardMode>(
                  label: s.isEn ? 'Keyboard Input' : '键盘输入模式',
                  width: 215,
                  value: config.keyboardMode,
                  items: [
                    DropdownMenuItem(
                      value: ScrcpyKeyboardMode.uhid,
                      child: Text(
                        s.isEn
                            ? 'UHID Physical (Recommended)'
                            : 'UHID 实体键盘（推荐）',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    DropdownMenuItem(
                      value: ScrcpyKeyboardMode.sdk,
                      child: Text(
                        s.isEn
                            ? 'SDK Inject (Compat)'
                            : 'SDK 注入（兼容模式）',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    DropdownMenuItem(
                      value: ScrcpyKeyboardMode.aoa,
                      child: Text(
                        s.isEn
                            ? 'AOA Hardware (USB)'
                            : 'AOA 硬件键盘（仅 USB）',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                  onChanged: cap.supportsUhidKeyboard || !scrcpyReady
                      ? (v) {
                          if (v != null) {
                            _updateConfig(
                              config.copyWith(keyboardMode: v),
                            );
                          }
                        }
                      : null,
                ),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                FilterChip(
                  label: Text(s.chipSideToolbar),
                  selected: config.showSideToolbar,
                  onSelected: (v) => _updateConfig(
                    config.copyWith(showSideToolbar: v),
                  ),
                ),
                FilterChip(
                  label: Text(s.chipAutoHideTop),
                  selected: config.autoHideOnTopEdge,
                  onSelected: (v) {
                    _updateConfig(config.copyWith(autoHideOnTopEdge: v));
                    if (activeSession != null) {
                      ref.read(mirrorOverlayBridgeProvider).setAutoHideTopEdge(
                            sessionId: activeSession.sessionId,
                            enabled: v,
                          );
                    }
                  },
                ),
                FilterChip(
                  label: Text(s.chipRememberWindow),
                  selected: config.rememberWindowBounds,
                  onSelected: (v) => _updateConfig(
                    config.copyWith(rememberWindowBounds: v),
                  ),
                ),
                if (config.hasSavedWindowBounds)
                  InputChip(
                    avatar: const Icon(Icons.aspect_ratio_rounded, size: 15),
                    label: Text(
                      s.savedBoundsChip(
                        config.savedWindowWidth!,
                        config.savedWindowHeight!,
                      ),
                      style: const TextStyle(fontSize: 11.5),
                    ),
                    deleteButtonTooltipMessage: s.resetSavedBoundsTip,
                    onDeleted: () => ref
                        .read(appSettingsProvider.notifier)
                        .setDeviceWindowBounds(widget.device.deviceUid, null),
                  ),
                FilterChip(
                  label: Text(s.chipAudio),
                  selected: config.enableAudio,
                  onSelected: cap.supportsAudio || !scrcpyReady
                      ? (v) => _updateConfig(
                            config.copyWith(presetName: '自定义', enableAudio: v),
                          )
                      : null,
                ),
                FilterChip(
                  label: Text(s.chipTurnScreenOff),
                  selected: config.turnScreenOff,
                  onSelected: (v) => _updateConfig(
                    config.copyWith(presetName: '自定义', turnScreenOff: v),
                  ),
                ),
                FilterChip(
                  label: Text(s.chipStayAwake),
                  selected: config.stayAwake,
                  onSelected: (v) => _updateConfig(
                    config.copyWith(presetName: '自定义', stayAwake: v),
                  ),
                ),
                FilterChip(
                  label: Text(s.chipShowTouches),
                  selected: config.showTouches,
                  onSelected: (v) => _updateConfig(
                    config.copyWith(presetName: '自定义', showTouches: v),
                  ),
                ),
                FilterChip(
                  label: Text(s.chipAlwaysOnTop),
                  selected: config.alwaysOnTop,
                  onSelected: (v) => _updateConfig(
                    config.copyWith(presetName: '自定义', alwaysOnTop: v),
                  ),
                ),
                FilterChip(
                  label: Text(s.chipBorderless),
                  selected: config.windowBorderless,
                  onSelected: (v) => _updateConfig(
                    config.copyWith(presetName: '自定义', windowBorderless: v),
                  ),
                ),
                FilterChip(
                  label: Text(s.chipPowerOffOnClose),
                  selected: config.powerOffOnClose,
                  onSelected: (v) => _updateConfig(
                    config.copyWith(presetName: '自定义', powerOffOnClose: v),
                  ),
                ),
                FilterChip(
                  label: Text(s.chipForceForward),
                  selected: config.forceAdbForward,
                  onSelected: (v) => _updateConfig(
                    config.copyWith(presetName: '自定义', forceAdbForward: v),
                  ),
                ),
                if (config.keyboardMode == ScrcpyKeyboardMode.sdk)
                  FilterChip(
                    label: Text(
                      s.isEn ? 'Prefer Text Input' : '优先文本注入',
                    ),
                    selected: config.preferText,
                    onSelected: (v) => _updateConfig(
                      config.copyWith(preferText: v),
                    ),
                  ),
                if (config.keyboardMode != ScrcpyKeyboardMode.sdk) ...[
                  Tooltip(
                    message: s.isEn
                        ? 'Force Android to show the full on-screen virtual keyboard (preserving real keyboard height for adjustResize / imePadding layout testing) instead of collapsing to a floating Pinyin bar. Auto-restores phone setting on disconnect.'
                        : '强制开启手机屏幕完整虚拟键盘（保留真实键盘高度，避免变成小条浮动拼音，方便测试 adjustResize / imePadding 布局变化）；退出投屏自动还原手机原设置。',
                    child: FilterChip(
                      avatar: const Icon(Icons.keyboard_outlined, size: 15),
                      label: Text(
                        s.isEn ? 'Force Soft Keyboard' : '强制保留手机虚拟键盘',
                      ),
                      selected: config.keepSoftKeyboard,
                      onSelected: _togglingSoftKeyboard
                          ? null
                          : (v) => _toggleSoftKeyboardWithHardKeyboard(
                                config,
                                v,
                              ),
                    ),
                  ),
                  if (widget.device.state.isReady)
                    Tooltip(
                      message: s.isEn
                          ? 'Open Android Physical Keyboard settings to configure phone IME for UHID typing (or press Alt+K in mirror window).'
                          : '打开手机「实体键盘」设置，配置 UHID 实体键盘的中文/英文输入法（投屏窗口内按 Alt+K 也可直达）。',
                      child: ActionChip(
                        avatar: const Icon(Icons.keyboard_alt_outlined, size: 15),
                        label: Text(
                          s.isEn ? 'Phone Keyboard Settings' : '手机实体键盘设置',
                          style: const TextStyle(fontSize: 12),
                        ),
                        onPressed: () => _runQuickAction(
                          s.isEn ? 'Phone Keyboard Settings' : '打开实体键盘设置',
                          () async {
                            await ref
                                .read(deviceShortcutsServiceProvider)
                                .runShellCommand(
                                  widget.device.serial,
                                  'am start -a android.settings.HARD_KEYBOARD_SETTINGS',
                                );
                            return s.isEn
                                ? 'Opened Physical Keyboard settings on ${widget.device.displayName}.'
                                : '已在 ${widget.device.displayName} 打开「实体键盘」设置。';
                          },
                        ),
                      ),
                    ),
                ],
              ],
            ),
            const Divider(height: 24),
            Row(
              children: [
                Switch(
                  value: config.useNewDisplay,
                  onChanged: cap.supportsNewDisplay
                      ? (v) => _updateConfig(
                            config.copyWith(
                              presetName: '自定义',
                              useNewDisplay: v,
                            ),
                          )
                      : null,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.virtualDisplayTitle,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                      Text(
                        cap.supportsNewDisplay
                            ? s.virtualDisplayEnabledDesc
                            : s.virtualDisplayDisabledDesc,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (config.useNewDisplay && cap.supportsNewDisplay) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _displaySpecController,
                      focusNode: _displaySpecFocus,
                      decoration: InputDecoration(
                        labelText: s.vdSpecLabel,
                        hintText: s.vdSpecHint,
                        border: const OutlineInputBorder(),
                        isDense: true,
                      ),
                      onChanged: (v) => _updateConfig(
                        config.copyWith(
                          presetName: '自定义',
                          newDisplaySpec: v,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: _startAppController,
                      focusNode: _startAppFocus,
                      decoration: InputDecoration(
                        labelText: s.startAppLabel,
                        hintText: s.startAppHint,
                        border: const OutlineInputBorder(),
                        isDense: true,
                      ),
                      onChanged: (v) => _updateConfig(
                        config.copyWith(presetName: '自定义', startApp: v),
                      ),
                    ),
                  ),
                ],
              ),
            ],
            if (sessions.isNotEmpty) ...[
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (Platform.isWindows && activeMirrorCount >= 2) ...[
                    Tooltip(
                      message: s.tileWindowsTip,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          textStyle: const TextStyle(fontSize: 12),
                        ),
                        onPressed: () => unawaited(notifier.tileActiveWindows()),
                        icon: const Icon(Icons.view_column_outlined, size: 15),
                        label: Text(s.tileWindowsBtn),
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Text(
                    s.totalActiveMirrors(activeMirrorCount),
                    style: TextStyle(
                      fontSize: 11,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _QuickRemoteBar extends StatelessWidget {
  const _QuickRemoteBar({
    required this.enabled,
    required this.onBack,
    required this.onHome,
    required this.onRecent,
    required this.onNotifications,
    required this.onVolumeUp,
    required this.onVolumeDown,
    required this.onPower,
    required this.isScreenOffActive,
    required this.onToggleScreenOff,
    required this.onRotate,
    required this.onScreenshot,
    required this.recordingRecord,
    required this.onToggleRecord,
    required this.rollingRecordState,
    required this.onToggleRollingBuffer,
    required this.onSaveRollingBuffer,
    required this.copyScreenshotToClipboard,
    required this.onToggleCopyClipboard,
    required this.onOpenCaptureDir,
  });

  final bool enabled;
  final VoidCallback onBack;
  final VoidCallback onHome;
  final VoidCallback onRecent;
  final VoidCallback onNotifications;
  final VoidCallback onVolumeUp;
  final VoidCallback onVolumeDown;
  final VoidCallback onPower;
  final bool isScreenOffActive;
  final VoidCallback onToggleScreenOff;
  final VoidCallback onRotate;
  final VoidCallback onScreenshot;
  final ScreenRecordingRecord? recordingRecord;
  final VoidCallback onToggleRecord;
  final RollingRecordSessionState? rollingRecordState;
  final VoidCallback onToggleRollingBuffer;
  final VoidCallback onSaveRollingBuffer;
  final bool copyScreenshotToClipboard;
  final ValueChanged<bool> onToggleCopyClipboard;
  final VoidCallback onOpenCaptureDir;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.7),
        ),
      ),
      child: Wrap(
        spacing: 4,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            s.quickRemoteLabel,
            style: TextStyle(
              fontSize: 12,
              color: colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(width: 4),
          _RemoteBtn(
            icon: Icons.arrow_back_rounded,
            tooltip: s.actBack,
            onPressed: enabled ? onBack : null,
          ),
          _RemoteBtn(
            icon: Icons.home_outlined,
            tooltip: s.actHome,
            onPressed: enabled ? onHome : null,
          ),
          _RemoteBtn(
            icon: Icons.crop_square_rounded,
            tooltip: s.actRecent,
            onPressed: enabled ? onRecent : null,
          ),
          _RemoteBtn(
            icon: Icons.notifications_none_rounded,
            tooltip: s.actNotifications,
            onPressed: enabled ? onNotifications : null,
          ),
          const SizedBox(width: 6),
          _VolumeRockerControl(
            enabled: enabled,
            decreaseTooltip: s.actVolDown,
            increaseTooltip: s.actVolUp,
            onVolumeDown: onVolumeDown,
            onVolumeUp: onVolumeUp,
          ),
          const SizedBox(width: 2),
          _RemoteBtn(
            icon: Icons.power_settings_new_rounded,
            tooltip: s.actPower,
            onPressed: enabled ? onPower : null,
          ),
          Tooltip(
            message: isScreenOffActive ? s.actScreenOnTip : s.actScreenOffTip,
            child: IconButton(
              visualDensity: VisualDensity.compact,
              iconSize: 17,
              style: isScreenOffActive
                  ? IconButton.styleFrom(
                      backgroundColor: const Color(0xFF4F46E5),
                      foregroundColor: Colors.white,
                    )
                  : null,
              onPressed: enabled ? onToggleScreenOff : null,
              icon: Icon(
                isScreenOffActive
                    ? Icons.wb_sunny_outlined
                    : Icons.bedtime_outlined,
              ),
            ),
          ),
          const SizedBox(width: 6),
          _RemoteBtn(
            icon: Icons.screen_rotation_outlined,
            tooltip: s.actRotate,
            onPressed: enabled ? onRotate : null,
          ),
          const SizedBox(width: 6),
          FilledButton.tonalIcon(
            style: FilledButton.styleFrom(
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            ),
            onPressed: enabled ? onScreenshot : null,
            icon: const Icon(Icons.camera_alt_outlined, size: 15),
            label: Text(s.actScreenshot, style: const TextStyle(fontSize: 12)),
          ),
          const SizedBox(width: 4),
          _buildRecordButton(context, s, colorScheme),
          const SizedBox(width: 4),
          _buildRollingRecordControls(context, s, colorScheme),
          const SizedBox(width: 4),
          FilterChip(
            visualDensity: VisualDensity.compact,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            avatar: Icon(
              Icons.content_paste_rounded,
              size: 14,
              color: copyScreenshotToClipboard
                  ? colorScheme.onSecondaryContainer
                  : colorScheme.onSurfaceVariant,
            ),
            label: Text(
              s.actCopyClipboardToggle,
              style: const TextStyle(fontSize: 11.5),
            ),
            selected: copyScreenshotToClipboard,
            onSelected: onToggleCopyClipboard,
          ),
          _RemoteBtn(
            icon: Icons.folder_open_outlined,
            tooltip: s.actOpenCaptureDir,
            onPressed: onOpenCaptureDir,
          ),
        ],
      ),
    );
  }

  Widget _buildRecordButton(
    BuildContext context,
    AppStrings s,
    ColorScheme colorScheme,
  ) {
    final rec = recordingRecord;
    final isRecording = rec?.status == ScreenRecordingStatus.recording;
    final isStopping = rec?.status == ScreenRecordingStatus.stopping;

    if (isRecording || isStopping) {
      return FilledButton.icon(
        style: FilledButton.styleFrom(
          backgroundColor: colorScheme.error,
          foregroundColor: colorScheme.onError,
          visualDensity: VisualDensity.compact,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        ),
        onPressed: isStopping ? null : onToggleRecord,
        icon: Icon(
          isStopping ? Icons.hourglass_top_rounded : Icons.stop_circle_outlined,
          size: 15,
        ),
        label: Text(
          isStopping
              ? s.actRecordStopping
              : s.actRecordStop(rec!.formattedDuration),
          style: const TextStyle(fontSize: 12),
        ),
      );
    }

    return FilledButton.tonalIcon(
      style: FilledButton.styleFrom(
        visualDensity: VisualDensity.compact,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      ),
      onPressed: enabled ? onToggleRecord : null,
      icon: Icon(
        Icons.fiber_manual_record_rounded,
        size: 14,
        color: enabled ? colorScheme.error : null,
      ),
      label: Text(s.actRecordStart, style: const TextStyle(fontSize: 12)),
    );
  }

  Widget _buildRollingRecordControls(
    BuildContext context,
    AppStrings s,
    ColorScheme colorScheme,
  ) {
    final rolling = rollingRecordState;
    final isBuffering = rolling?.status == RollingRecordStatus.buffering;
    final isSaving = rolling?.status == RollingRecordStatus.saving;
    final isStopping = rolling?.status == RollingRecordStatus.stopping;

    if (isBuffering || isSaving || isStopping) {
      final secs = rolling?.bufferedSeconds ?? 0;
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Tooltip(
            message: s.isEn
                ? 'Save the last ~30s rolling clip + synchronized logcat'
                : '立即导出最近约 30s 的操作视频与同步 Logcat 日志',
            child: FilledButton.tonalIcon(
              style: FilledButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              ),
              onPressed: (isSaving || isStopping) ? null : onSaveRollingBuffer,
              icon: isSaving
                  ? const SizedBox(
                      width: 13,
                      height: 13,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(
                      Icons.replay_30_rounded,
                      size: 16,
                      color: colorScheme.primary,
                    ),
              label: Text(
                isSaving
                    ? (s.isEn ? 'Saving 30s...' : '导出近 30s...')
                    : (s.isEn ? 'Save 30s (${secs}s)' : '保存近 30s (${secs}s)'),
                style: const TextStyle(fontSize: 12),
              ),
            ),
          ),
          const SizedBox(width: 2),
          IconButton(
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
            tooltip: s.isEn
                ? 'Stop 30s Time Machine rolling buffer'
                : '关闭 30s 环形缓存录屏',
            icon: const Icon(Icons.stop_circle_outlined, size: 16),
            onPressed: (isSaving || isStopping) ? null : onToggleRollingBuffer,
          ),
        ],
      );
    }

    return Tooltip(
      message: s.isEn
          ? 'Keep a low-overhead 30s rolling video buffer so you can retroactively save sporadic bugs'
          : '开启低开销 30s 环形缓存录屏（分段循环仅留近 30 秒），遇到偶现 Bug 一键回溯导出视频与日志',
      child: OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          visualDensity: VisualDensity.compact,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        ),
        onPressed: enabled ? onToggleRollingBuffer : null,
        icon: const Icon(Icons.replay_30_rounded, size: 16),
        label: Text(
          s.isEn ? '30s Buffer' : '30s 回放缓存',
          style: const TextStyle(fontSize: 12),
        ),
      ),
    );
  }
}

class _VolumeRockerControl extends StatelessWidget {
  const _VolumeRockerControl({
    required this.enabled,
    required this.decreaseTooltip,
    required this.increaseTooltip,
    required this.onVolumeDown,
    required this.onVolumeUp,
  });

  final bool enabled;
  final String decreaseTooltip;
  final String increaseTooltip;
  final VoidCallback onVolumeDown;
  final VoidCallback onVolumeUp;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final fg = enabled
        ? colorScheme.onSurface
        : colorScheme.onSurface.withValues(alpha: 0.38);
    final mutedFg = enabled
        ? colorScheme.onSurfaceVariant
        : colorScheme.onSurface.withValues(alpha: 0.32);

    return SizedBox(
      height: 32,
      child: Material(
        color: colorScheme.surface.withValues(alpha: 0.72),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(
            color: colorScheme.outlineVariant.withValues(alpha: 0.85),
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Tooltip(
              message: decreaseTooltip,
              child: InkWell(
                onTap: enabled ? onVolumeDown : null,
                child: SizedBox(
                  width: 30,
                  child: Center(
                    child: Icon(Icons.remove_rounded, size: 16, color: fg),
                  ),
                ),
              ),
            ),
            Center(
              child: Container(
                width: 1,
                height: 16,
                color: colorScheme.outlineVariant.withValues(alpha: 0.65),
              ),
            ),
            SizedBox(
              width: 24,
              child: Center(
                child: Icon(Icons.volume_mute_rounded, size: 15, color: mutedFg),
              ),
            ),
            Center(
              child: Container(
                width: 1,
                height: 16,
                color: colorScheme.outlineVariant.withValues(alpha: 0.65),
              ),
            ),
            Tooltip(
              message: increaseTooltip,
              child: InkWell(
                onTap: enabled ? onVolumeUp : null,
                child: SizedBox(
                  width: 30,
                  child: Center(
                    child: Icon(Icons.add_rounded, size: 16, color: fg),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RemoteBtn extends StatelessWidget {
  const _RemoteBtn({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      visualDensity: VisualDensity.compact,
      iconSize: 17,
      onPressed: onPressed,
      icon: Icon(icon),
    );
  }
}

class _DiagnosisBanner extends StatelessWidget {
  const _DiagnosisBanner({
    required this.record,
    required this.onDismiss,
    required this.onQuickFix,
    this.onViewLogs,
  });

  final MirrorSessionRecord record;
  final VoidCallback onDismiss;
  final VoidCallback onQuickFix;
  final VoidCallback? onViewLogs;

  @override
  Widget build(BuildContext context) {
    final diagnosis = record.diagnosis!;
    final colorScheme = Theme.of(context).colorScheme;
    final hasFix = diagnosis.quickFix != ScrcpyQuickFixAction.none;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colorScheme.errorContainer.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.error_outline_rounded,
              color: colorScheme.onErrorContainer, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  diagnosis.title,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: colorScheme.onErrorContainer,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  diagnosis.suggestion,
                  style: TextStyle(
                    fontSize: 12,
                    color: colorScheme.onErrorContainer,
                  ),
                ),
              ],
            ),
          ),
          if (onViewLogs != null) ...[
            TextButton(
              onPressed: onViewLogs,
              child: Text(AppStrings.of(context).viewLogsBtn),
            ),
            const SizedBox(width: 4),
          ],
          if (hasFix)
            FilledButton.tonal(
              onPressed: onQuickFix,
              child: Text(AppStrings.of(context).quickFixRetryBtn),
            ),
          IconButton(
            tooltip: AppStrings.of(context).dismiss,
            icon: Icon(Icons.close,
                size: 16, color: colorScheme.onErrorContainer),
            onPressed: onDismiss,
          ),
        ],
      ),
    );
  }
}

class _PresetChip extends StatelessWidget {
  const _PresetChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label, style: const TextStyle(fontSize: 12)),
      selected: selected,
      onSelected: (_) => onTap(),
    );
  }
}

class _LabeledDropdown<T> extends StatelessWidget {
  const _LabeledDropdown({
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
    this.width = 180,
  });

  final String label;
  final T value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?>? onChanged;
  final double width;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: DropdownButtonFormField<T>(
        initialValue: value,
        items: items,
        onChanged: onChanged,
        isDense: true,
        isExpanded: true,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        ),
      ),
    );
  }
}
