import 'package:flutter/material.dart';

import '../../app/app_localizations.dart';
import '../../core/scrcpy/scrcpy_launch_config.dart';

/// Interactive visual onboarding & reference guide explaining native mouse
/// navigation bindings (Back / Home / Recents), QQ-style top-edge auto-hide,
/// and keyboard shortcuts for scrcpy mirroring windows.
class MirrorShortcutsGuideDialog extends StatefulWidget {
  const MirrorShortcutsGuideDialog({
    super.key,
    required this.initialPreset,
    this.isFirstTime = false,
    this.onSelectPreset,
  });

  final ScrcpyMouseBindPreset initialPreset;
  final bool isFirstTime;
  final ValueChanged<ScrcpyMouseBindPreset>? onSelectPreset;

  @override
  State<MirrorShortcutsGuideDialog> createState() =>
      _MirrorShortcutsGuideDialogState();
}

class _MirrorShortcutsGuideDialogState
    extends State<MirrorShortcutsGuideDialog> {
  late ScrcpyMouseBindPreset _preset;

  @override
  void initState() {
    super.initState();
    _preset = widget.initialPreset;
  }

  void _changePreset(ScrcpyMouseBindPreset next) {
    if (_preset == next) return;
    setState(() => _preset = next);
    widget.onSelectPreset?.call(next);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final isEn = s.isEn;
    final colorScheme = Theme.of(context).colorScheme;

    final mouseBindings = switch (_preset) {
      ScrcpyMouseBindPreset.standard => <(String, String, IconData)>[
          (
            isEn ? 'Right Click' : '鼠标右键',
            isEn ? 'Back (or wake screen)' : '返回上一页（熄屏时亮屏）',
            Icons.arrow_back_rounded,
          ),
          (
            isEn ? 'Middle Click' : '滚轮按下 (中键)',
            isEn ? 'Home' : '回到桌面 (Home)',
            Icons.home_outlined,
          ),
          (
            isEn ? 'Shift + Right / Side 4' : 'Shift + 右键 / 侧键 4',
            isEn ? 'Recents / App Switch' : '多任务切换 (最近应用)',
            Icons.crop_square_rounded,
          ),
          (
            isEn ? 'Shift + Middle / Side 5' : 'Shift + 中键 / 侧键 5',
            isEn ? 'Expand Notifications' : '下拉展开通知栏',
            Icons.notifications_none_rounded,
          ),
        ],
      ScrcpyMouseBindPreset.recentsOnMiddle => <(String, String, IconData)>[
          (
            isEn ? 'Right Click' : '鼠标右键',
            isEn ? 'Back (or wake screen)' : '返回上一页（熄屏时亮屏）',
            Icons.arrow_back_rounded,
          ),
          (
            isEn ? 'Middle Click' : '滚轮按下 (中键)',
            isEn ? 'Recents / App Switch' : '多任务切换（无侧键单手神器）',
            Icons.crop_square_rounded,
          ),
          (
            isEn ? 'Shift + Right / Side 4' : 'Shift + 右键 / 侧键 4',
            isEn ? 'Home' : '回到桌面 (Home)',
            Icons.home_outlined,
          ),
          (
            isEn ? 'Shift + Middle / Side 5' : 'Shift + 中键 / 侧键 5',
            isEn ? 'Expand Notifications' : '下拉展开通知栏',
            Icons.notifications_none_rounded,
          ),
        ],
      ScrcpyMouseBindPreset.passthrough => <(String, String, IconData)>[
          (
            isEn ? 'Right / Middle Click' : '右键 / 中键直接点击',
            isEn ? 'Forward directly to Android app/game' : '原样透传给手机游戏或远程 App',
            Icons.sports_esports_outlined,
          ),
          (
            isEn ? 'Shift + Right Click' : 'Shift + 鼠标右键',
            isEn ? 'Back' : '返回上一页 (Back)',
            Icons.arrow_back_rounded,
          ),
          (
            isEn ? 'Shift + Middle Click' : 'Shift + 滚轮中键',
            isEn ? 'Home' : '回到桌面 (Home)',
            Icons.home_outlined,
          ),
          (
            isEn ? 'Shift + Side 4' : 'Shift + 侧键 4',
            isEn ? 'Recents / App Switch' : '多任务切换 (最近应用)',
            Icons.crop_square_rounded,
          ),
        ],
    };

    final keyboardItems = <(String, String)>[
      ('Alt + B', isEn ? 'Back' : '返回'),
      ('Alt + H', isEn ? 'Home' : '主页'),
      ('Alt + S', isEn ? 'Recents' : '多任务'),
      ('Alt + O', isEn ? 'Phone Screen Off' : '熄屏投屏'),
      ('Alt + Shift + O', isEn ? 'Wake Phone Screen' : '点亮手机屏幕'),
      ('Alt + F', isEn ? 'Toggle Fullscreen' : '全屏切换'),
      ('Alt + R', isEn ? 'Rotate Screen' : '旋转屏幕'),
      ('Alt + ↑ / ↓', isEn ? 'Volume + / -' : '音量加 / 减'),
      ('Alt + N', isEn ? 'Notifications' : '展开通知栏'),
      ('Alt + K', isEn ? 'Physical Keyboard Settings' : '手机实体键盘设置'),
      ('Ctrl + C / V', isEn ? 'Sync Clipboard' : '电脑手机双向剪贴板'),
    ];

    return Dialog(
      insetPadding: const EdgeInsets.all(24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 660, maxHeight: 680),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 12, 12),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.mouse_outlined,
                      size: 20,
                      color: colorScheme.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.shortcutsGuideTitle,
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          isEn
                              ? 'Native scrcpy mouse & keyboard shortcuts with zero latency'
                              : '原生 scrcpy 键鼠映射 + 窗口交互技巧，零延迟更跟手',
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded, size: 18),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: colorScheme.outlineVariant),
            // Body
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (widget.isFirstTime) ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: colorScheme.primaryContainer
                              .withValues(alpha: 0.45),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: colorScheme.primary.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.tips_and_updates_outlined,
                              size: 18,
                              color: colorScheme.primary,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                s.shortcutsFirstTimeBanner,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: colorScheme.onSurface,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],
                    // Section 1: Mouse bindings + live scheme switcher
                    Text(
                      s.shortcutsMouseSection,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 8),
                    if (widget.onSelectPreset != null) ...[
                      SegmentedButton<ScrcpyMouseBindPreset>(
                        showSelectedIcon: false,
                        segments: [
                          ButtonSegment(
                            value: ScrcpyMouseBindPreset.standard,
                            label: Text(
                              isEn ? 'Standard' : '标准模式',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                          ButtonSegment(
                            value: ScrcpyMouseBindPreset.recentsOnMiddle,
                            label: Text(
                              isEn ? '3-Button (M=Recents)' : '三键（中键多任务）',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                          ButtonSegment(
                            value: ScrcpyMouseBindPreset.passthrough,
                            label: Text(
                              isEn ? 'Game Passthrough' : '游戏透传',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                        ],
                        selected: <ScrcpyMouseBindPreset>{_preset},
                        onSelectionChanged: (sel) {
                          if (sel.isNotEmpty) _changePreset(sel.first);
                        },
                      ),
                      const SizedBox(height: 10),
                    ],
                    Container(
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color:
                              colorScheme.outlineVariant.withValues(alpha: 0.7),
                        ),
                      ),
                      child: Column(
                        children: [
                          for (var i = 0; i < mouseBindings.length; i++) ...[
                            if (i > 0)
                              Divider(
                                height: 1,
                                color: colorScheme.outlineVariant
                                    .withValues(alpha: 0.45),
                              ),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 9,
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    mouseBindings[i].$3,
                                    size: 16,
                                    color: colorScheme.primary,
                                  ),
                                  const SizedBox(width: 10),
                                  _KeycapBadge(text: mouseBindings[i].$1),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      mouseBindings[i].$2,
                                      style: const TextStyle(fontSize: 12.5),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Section 2: Window & toolbar tricks
                    Text(
                      s.shortcutsWindowSection,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _TrickCard(
                          icon: Icons.vertical_align_top_rounded,
                          title: isEn ? 'Top-Edge Auto-Hide' : '拖至屏幕顶边自动隐藏',
                          subtitle: isEn
                              ? 'Push window to screen top to tuck away like classic QQ; touch top edge to slide out.'
                              : '把投屏窗口推到屏幕最上方松手即可自动收起，鼠标碰顶边丝滑滑出，往下拖解除。',
                        ),
                        _TrickCard(
                          icon: Icons.bedtime_outlined,
                          title: isEn ? 'Screen-Off Mirroring' : '一键熄屏省电投屏',
                          subtitle: isEn
                              ? 'Click the Moon button or press Alt+O to turn off only the phone backlight while keeping mirroring live.'
                              : '点右侧栏月亮按钮或按 Alt+O 只关手机物理屏幕，电脑画面继续流畅操控，按 Alt+Shift+O 点亮。',
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    // Section 3: Keyboard shortcuts
                    Text(
                      s.shortcutsKeyboardSection,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final item in keyboardItems)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: colorScheme.surfaceContainerLow,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: colorScheme.outlineVariant
                                    .withValues(alpha: 0.6),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _KeycapBadge(text: item.$1, compact: true),
                                const SizedBox(width: 6),
                                Text(
                                  item.$2,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: colorScheme.secondaryContainer
                            .withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: colorScheme.outlineVariant
                              .withValues(alpha: 0.65),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.keyboard_alt_outlined,
                            size: 17,
                            color: colorScheme.primary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              isEn
                                  ? 'Chinese/CJK Typing Tip: UHID Physical Keyboard mode is enabled by default. On Windows, focusing the mirror window automatically switches the host IME to English so external IMEs will not hijack keys — type directly with your phone IME (press Alt+K to configure layout). Need the on-screen soft keyboard for adjustResize / imePadding layout testing? Toggle "Keep Soft Keyboard" live in the Mirroring panel without restarting.'
                                  : '中文打字与布局测试提示：默认已启用「UHID 实体键盘」模式。Windows 下点击投屏窗口会自动把电脑输入法切为英文防止外部中文输入法抢键，按键直达手机由手机输入法打中/英文（按 Alt+K 可设置手机实体键盘布局）；如需弹出手机屏幕虚拟键盘测试 adjustResize / imePadding 布局变化，直接在投屏配置面板打开「保留手机虚拟键盘」即可实时生效，无需重启投屏。',
                              style: TextStyle(
                                fontSize: 11.5,
                                height: 1.45,
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Divider(height: 1, color: colorScheme.outlineVariant),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      isEn
                          ? 'Changes to mouse mapping apply to the next mirror session.'
                          : '修改鼠标映射模式将在下次启动投屏时生效。',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                    ),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(s.gotItBtn),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _KeycapBadge extends StatelessWidget {
  const _KeycapBadge({required this.text, this.compact = false});

  final String text;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 6 : 8,
        vertical: compact ? 2 : 3,
      ),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: colorScheme.outlineVariant),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            offset: const Offset(0, 1),
            blurRadius: 0,
          ),
        ],
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: compact ? 11 : 11.5,
          fontWeight: FontWeight.w700,
          color: colorScheme.onSurface,
        ),
      ),
    );
  }
}

class _TrickCard extends StatelessWidget {
  const _TrickCard({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return SizedBox(
      width: 302,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: colorScheme.outlineVariant.withValues(alpha: 0.65),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 18, color: colorScheme.primary),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: colorScheme.onSurfaceVariant,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
