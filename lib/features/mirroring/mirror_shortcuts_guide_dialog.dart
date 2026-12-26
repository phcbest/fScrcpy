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
    final colorScheme = Theme.of(context).colorScheme;

    final mouseBindings = switch (_preset) {
      ScrcpyMouseBindPreset.standard => <(String, String, IconData)>[
          (
            s.t.settingsRightClick,
            s.t.settingsBackOrWakeScreen,
            Icons.arrow_back_rounded,
          ),
          (
            s.t.settingsMiddleClick,
            s.t.settingsHome,
            Icons.home_outlined,
          ),
          (
            s.t.settingsShiftRightSide4,
            s.t.settingsRecentsAppSwitch,
            Icons.crop_square_rounded,
          ),
          (
            s.t.settingsShiftMiddleSide5,
            s.t.settingsExpandNotifications,
            Icons.notifications_none_rounded,
          ),
        ],
      ScrcpyMouseBindPreset.recentsOnMiddle => <(String, String, IconData)>[
          (
            s.t.settingsRightClick,
            s.t.settingsBackOrWakeScreen,
            Icons.arrow_back_rounded,
          ),
          (
            s.t.settingsMiddleClick,
            s.t.mirrorGuideRecentsAppSwitch,
            Icons.crop_square_rounded,
          ),
          (
            s.t.settingsShiftRightSide4,
            s.t.settingsHome,
            Icons.home_outlined,
          ),
          (
            s.t.settingsShiftMiddleSide5,
            s.t.settingsExpandNotifications,
            Icons.notifications_none_rounded,
          ),
        ],
      ScrcpyMouseBindPreset.passthrough => <(String, String, IconData)>[
          (
            s.t.settingsRightMiddleClick,
            s.t.settingsForwardDirectlyToAndroidApp,
            Icons.sports_esports_outlined,
          ),
          (
            s.t.settingsShiftRightClick,
            s.t.settingsBack,
            Icons.arrow_back_rounded,
          ),
          (
            s.t.settingsShiftMiddleClick,
            s.t.settingsHome,
            Icons.home_outlined,
          ),
          (
            s.t.settingsShiftSide4,
            s.t.settingsRecentsAppSwitch,
            Icons.crop_square_rounded,
          ),
        ],
    };

    final keyboardItems = <(String, String)>[
      ('Alt + B', s.t.coreBack),
      ('Alt + H', s.t.coreHome),
      ('Alt + S', s.t.settingsRecents),
      ('Alt + O', s.t.settingsPhoneScreenOff),
      ('Alt + Shift + O', s.t.settingsWakePhoneScreen),
      ('Alt + F', s.t.settingsToggleFullscreen),
      ('Alt + R', s.t.coreRotateScreen),
      ('Alt + ↑ / ↓', s.t.settingsVolume),
      ('Alt + N', s.t.settingsNotifications),
      ('Alt + K', s.t.mirrorGuidePhysicalKeyboardSettings),
      ('Ctrl + C / V', s.t.settingsSyncClipboard),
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
                          s.t.mirrorGuideNativeScrcpyMouseKeyboardShortcuts,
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
                              s.t.mirrorGuideStandard,
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                          ButtonSegment(
                            value: ScrcpyMouseBindPreset.recentsOnMiddle,
                            label: Text(
                              s.t.mirrorGuide3ButtonMRecents,
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                          ButtonSegment(
                            value: ScrcpyMouseBindPreset.passthrough,
                            label: Text(
                              s.t.mirrorGuideGamePassthrough,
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
                          title: s.t.mirrorGuideTopEdgeAutoHide,
                          subtitle: s.t.mirrorGuidePushWindowToScreenTop,
                        ),
                        _TrickCard(
                          icon: Icons.bedtime_outlined,
                          title: s.t.mirrorGuideScreenOffMirroring,
                          subtitle: s.t.mirrorGuideClickTheMoonButtonOr,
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
                              s.t.mirrorGuideChineseCjkTypingTipUhid,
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
                      s.t.mirrorGuideChangesToMouseMappingApply,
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
