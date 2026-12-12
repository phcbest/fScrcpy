import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/adb/models/adb_device.dart';
import '../../core/binary/binary_info.dart';
import '../../core/scrcpy/scrcpy_error_diagnoser.dart';
import '../../core/scrcpy/scrcpy_launch_config.dart';
import 'mirror_session_notifier.dart';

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
  String? _boundUid;

  @override
  void initState() {
    super.initState();
    _displaySpecController = TextEditingController();
    _startAppController = TextEditingController();
  }

  @override
  void dispose() {
    _displaySpecController.dispose();
    _startAppController.dispose();
    super.dispose();
  }

  void _syncControllers(String uid, ScrcpyLaunchConfig config) {
    if (_boundUid != uid) {
      _boundUid = uid;
      _displaySpecController.text = config.newDisplaySpec;
      _startAppController.text = config.startApp;
    }
  }

  Future<void> _updateConfig(ScrcpyLaunchConfig next) async {
    await ref
        .read(appSettingsProvider.notifier)
        .setDeviceMirrorConfig(widget.device.deviceUid, next);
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
        SnackBar(content: Text('$label 失败: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider).asData?.value;
    final config =
        settings?.mirrorConfigFor(widget.device.deviceUid) ??
            ScrcpyLaunchConfig.dailyDev();
    _syncControllers(widget.device.deviceUid, config);

    final sessions = ref.watch(mirrorSessionsProvider);
    final notifier = ref.read(mirrorSessionsProvider.notifier);
    final activeSession = notifier.activeSessionForSerial(widget.device.serial);
    final failedSession =
        notifier.latestFailedSessionForSerial(widget.device.serial);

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
              children: [
                Icon(Icons.cast_connected_rounded,
                    size: 18, color: colorScheme.primary),
                const SizedBox(width: 8),
                Text(
                  '投屏参数与设备级预设',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(width: 8),
                Text(
                  '自动绑定到 UID (${widget.device.deviceUid})',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                ),
                const Spacer(),
                if (activeSession != null)
                  FilledButton.tonalIcon(
                    onPressed: () =>
                        notifier.stopSession(activeSession.sessionId),
                    icon: const Icon(Icons.stop_circle_outlined, size: 17),
                    label: Text('停止投屏 (PID ${activeSession.pid ?? "..."})'),
                  )
                else
                  FilledButton.icon(
                    onPressed: !widget.device.state.isReady
                        ? null
                        : () {
                            if (!scrcpyReady) {
                              widget.onOpenSettings();
                              return;
                            }
                            notifier.startMirroring(widget.device, config);
                          },
                    icon: const Icon(Icons.play_arrow_rounded, size: 18),
                    label: Text(scrcpyReady ? '按当前参数投屏' : '先安装 scrcpy'),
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
              onBack: () => _runQuickAction('返回', () async {
                await ref
                    .read(deviceQuickActionsProvider)
                    .pressBack(widget.device.serial);
                return null;
              }),
              onHome: () => _runQuickAction('主页', () async {
                await ref
                    .read(deviceQuickActionsProvider)
                    .pressHome(widget.device.serial);
                return null;
              }),
              onRecent: () => _runQuickAction('最近应用', () async {
                await ref
                    .read(deviceQuickActionsProvider)
                    .pressRecent(widget.device.serial);
                return null;
              }),
              onVolumeUp: () => _runQuickAction('音量 +', () async {
                await ref
                    .read(deviceQuickActionsProvider)
                    .volumeUp(widget.device.serial);
                return null;
              }),
              onVolumeDown: () => _runQuickAction('音量 -', () async {
                await ref
                    .read(deviceQuickActionsProvider)
                    .volumeDown(widget.device.serial);
                return null;
              }),
              onPower: () => _runQuickAction('电源', () async {
                await ref
                    .read(deviceQuickActionsProvider)
                    .pressPower(widget.device.serial);
                return null;
              }),
              onRotate: () => _runQuickAction('旋转屏幕', () async {
                await ref
                    .read(deviceQuickActionsProvider)
                    .toggleRotation(widget.device.serial);
                return null;
              }),
              onScreenshot: () => _runQuickAction('截图', () async {
                final savedPath = await ref
                    .read(deviceQuickActionsProvider)
                    .captureScreenshot(
                      widget.device.serial,
                      widget.device.displayName,
                    );
                return '截图已保存: $savedPath';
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
                  '快捷预设:',
                  style: TextStyle(
                    fontSize: 12,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                _PresetChip(
                  label: '日常开发 (1280 · 8M)',
                  selected: config.presetName == '日常开发',
                  onTap: () => _updateConfig(
                    config.applyPresetPreservingWindow(
                      ScrcpyLaunchConfig.dailyDev(),
                    ),
                  ),
                ),
                _PresetChip(
                  label: '高画质演示 (原画 · 16M · H.265)',
                  selected: config.presetName == '高画质演示',
                  onTap: () => _updateConfig(
                    config.applyPresetPreservingWindow(
                      ScrcpyLaunchConfig.highQuality(),
                    ),
                  ),
                ),
                _PresetChip(
                  label: '息屏省电 (1024 · 4M · 息屏)',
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
                  label: '最大尺寸',
                  value: config.maxSize,
                  items: const [
                    DropdownMenuItem(value: 0, child: Text('原始分辨率')),
                    DropdownMenuItem(value: 1024, child: Text('1024 px')),
                    DropdownMenuItem(value: 1280, child: Text('1280 px')),
                    DropdownMenuItem(value: 1600, child: Text('1600 px')),
                    DropdownMenuItem(value: 1920, child: Text('1920 px')),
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
                  label: '视频码率',
                  value: config.videoBitRateMbps,
                  items: const [
                    DropdownMenuItem(value: 4, child: Text('4 Mbps')),
                    DropdownMenuItem(value: 8, child: Text('8 Mbps')),
                    DropdownMenuItem(value: 12, child: Text('12 Mbps')),
                    DropdownMenuItem(value: 16, child: Text('16 Mbps')),
                    DropdownMenuItem(value: 24, child: Text('24 Mbps')),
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
                  label: '帧率上限',
                  value: config.maxFps,
                  items: const [
                    DropdownMenuItem(value: 30, child: Text('30 FPS')),
                    DropdownMenuItem(value: 60, child: Text('60 FPS')),
                    DropdownMenuItem(value: 90, child: Text('90 FPS')),
                    DropdownMenuItem(value: 120, child: Text('120 FPS')),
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
                  label: '视频编码器',
                  width: 210,
                  value: config.videoCodec,
                  items: ScrcpyVideoCodec.values
                      .map(
                        (c) => DropdownMenuItem(
                          value: c,
                          child: Text(
                            c.label,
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
                  label: '初始窗口尺寸',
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
                  items: const [
                    DropdownMenuItem(
                      value: ScrcpyLaunchConfig.autoWindowHeight,
                      child: Text(
                        '自适应屏幕 (~72% 屏高)',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    DropdownMenuItem(value: 640, child: Text('紧凑 (640 px)')),
                    DropdownMenuItem(value: 800, child: Text('标准 (800 px)')),
                    DropdownMenuItem(value: 1000, child: Text('大屏 (1000 px)')),
                    DropdownMenuItem(value: 0, child: Text('不限制 (跟随原画)')),
                  ],
                  onChanged: (v) {
                    if (v != null) {
                      _updateConfig(
                        config.copyWith(initialWindowHeight: v),
                      );
                    }
                  },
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
                  label: const Text('右侧快捷工具栏'),
                  selected: config.showSideToolbar,
                  onSelected: (v) => _updateConfig(
                    config.copyWith(showSideToolbar: v),
                  ),
                ),
                FilterChip(
                  label: const Text('记忆窗口尺寸与位置'),
                  selected: config.rememberWindowBounds,
                  onSelected: (v) => _updateConfig(
                    config.copyWith(rememberWindowBounds: v),
                  ),
                ),
                if (config.hasSavedWindowBounds)
                  InputChip(
                    avatar: const Icon(Icons.aspect_ratio_rounded, size: 15),
                    label: Text(
                      '已记忆 ${config.savedWindowWidth}×${config.savedWindowHeight}',
                      style: const TextStyle(fontSize: 11.5),
                    ),
                    deleteButtonTooltipMessage: '重置已记忆的窗口尺寸与位置',
                    onDeleted: () => _updateConfig(
                      config.copyWith(clearSavedWindowBounds: true),
                    ),
                  ),
                FilterChip(
                  label: const Text('音频转发'),
                  selected: config.enableAudio,
                  onSelected: cap.supportsAudio || !scrcpyReady
                      ? (v) => _updateConfig(
                            config.copyWith(presetName: '自定义', enableAudio: v),
                          )
                      : null,
                ),
                FilterChip(
                  label: const Text('息屏投屏 (-S)'),
                  selected: config.turnScreenOff,
                  onSelected: (v) => _updateConfig(
                    config.copyWith(presetName: '自定义', turnScreenOff: v),
                  ),
                ),
                FilterChip(
                  label: const Text('保持唤醒 (-w)'),
                  selected: config.stayAwake,
                  onSelected: (v) => _updateConfig(
                    config.copyWith(presetName: '自定义', stayAwake: v),
                  ),
                ),
                FilterChip(
                  label: const Text('显示触摸点 (-t)'),
                  selected: config.showTouches,
                  onSelected: (v) => _updateConfig(
                    config.copyWith(presetName: '自定义', showTouches: v),
                  ),
                ),
                FilterChip(
                  label: const Text('窗口置顶'),
                  selected: config.alwaysOnTop,
                  onSelected: (v) => _updateConfig(
                    config.copyWith(presetName: '自定义', alwaysOnTop: v),
                  ),
                ),
                FilterChip(
                  label: const Text('无边框窗口'),
                  selected: config.windowBorderless,
                  onSelected: (v) => _updateConfig(
                    config.copyWith(presetName: '自定义', windowBorderless: v),
                  ),
                ),
                FilterChip(
                  label: const Text('关闭时息屏'),
                  selected: config.powerOffOnClose,
                  onSelected: (v) => _updateConfig(
                    config.copyWith(presetName: '自定义', powerOffOnClose: v),
                  ),
                ),
                FilterChip(
                  label: const Text('强制 adb forward'),
                  selected: config.forceAdbForward,
                  onSelected: (v) => _updateConfig(
                    config.copyWith(presetName: '自定义', forceAdbForward: v),
                  ),
                ),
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
                        '虚拟屏 / 独立应用窗口模式 (scrcpy 3.x)',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                      Text(
                        cap.supportsNewDisplay
                            ? '开启后将在独立虚拟屏运行指定应用，不干扰手机当前主屏。'
                            : '当前运行时版本低于 3.0，可在“环境与运行时管理”一键热升级至最新 3.x。',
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
                      decoration: const InputDecoration(
                        labelText: '虚拟屏规格（可选）',
                        hintText: '留空自适应，或如 1080x2400/420',
                        border: OutlineInputBorder(),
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
                      decoration: const InputDecoration(
                        labelText: '启动应用包名（可选）',
                        hintText: '例如 +com.android.settings',
                        border: OutlineInputBorder(),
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
              Align(
                alignment: Alignment.centerRight,
                child: Text(
                  '当前全部活跃投屏数: ${sessions.values.where((s) => s.isActive).length}',
                  style: TextStyle(
                    fontSize: 11,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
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
    required this.onVolumeUp,
    required this.onVolumeDown,
    required this.onPower,
    required this.onRotate,
    required this.onScreenshot,
  });

  final bool enabled;
  final VoidCallback onBack;
  final VoidCallback onHome;
  final VoidCallback onRecent;
  final VoidCallback onVolumeUp;
  final VoidCallback onVolumeDown;
  final VoidCallback onPower;
  final VoidCallback onRotate;
  final VoidCallback onScreenshot;

  @override
  Widget build(BuildContext context) {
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
            '快捷遥控:',
            style: TextStyle(
              fontSize: 12,
              color: colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(width: 4),
          _RemoteBtn(
            icon: Icons.arrow_back_rounded,
            tooltip: '返回',
            onPressed: enabled ? onBack : null,
          ),
          _RemoteBtn(
            icon: Icons.home_outlined,
            tooltip: '主页',
            onPressed: enabled ? onHome : null,
          ),
          _RemoteBtn(
            icon: Icons.crop_square_rounded,
            tooltip: '最近应用',
            onPressed: enabled ? onRecent : null,
          ),
          const SizedBox(width: 6),
          _RemoteBtn(
            icon: Icons.volume_up_outlined,
            tooltip: '音量 +',
            onPressed: enabled ? onVolumeUp : null,
          ),
          _RemoteBtn(
            icon: Icons.volume_down_outlined,
            tooltip: '音量 -',
            onPressed: enabled ? onVolumeDown : null,
          ),
          _RemoteBtn(
            icon: Icons.power_settings_new_rounded,
            tooltip: '电源 / 亮息屏',
            onPressed: enabled ? onPower : null,
          ),
          const SizedBox(width: 6),
          _RemoteBtn(
            icon: Icons.screen_rotation_outlined,
            tooltip: '旋转屏幕',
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
            label: const Text('一键截图', style: TextStyle(fontSize: 12)),
          ),
        ],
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
              child: const Text('查看日志'),
            ),
            const SizedBox(width: 4),
          ],
          if (hasFix)
            FilledButton.tonal(
              onPressed: onQuickFix,
              child: const Text('一键修复重试'),
            ),
          IconButton(
            tooltip: '忽略',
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
