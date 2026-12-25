import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/app_localizations.dart';
import '../../app/app_typography.dart';

/// Interactive 4-step Material Design 3 onboarding walkthrough for the MT-style
/// dual-pane Android file manager. Shown automatically once on first visit and
/// always re-openable via the top help button.
class FilesManagerGuideDialog extends StatefulWidget {
  const FilesManagerGuideDialog({
    super.key,
    this.isFirstTime = false,
  });

  final bool isFirstTime;

  @override
  State<FilesManagerGuideDialog> createState() =>
      _FilesManagerGuideDialogState();
}

class _FilesManagerGuideDialogState extends State<FilesManagerGuideDialog> {
  int _step = 0;

  static const int _totalSteps = 4;

  String get _mod => Platform.isMacOS ? 'Cmd' : 'Ctrl';

  void _go(int next) {
    if (next < 0 || next >= _totalSteps) return;
    setState(() => _step = next);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final steps = _buildSteps(s, cs, isDark);
    final current = steps[_step];
    final isLast = _step == _totalSteps - 1;

    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.arrowLeft): () =>
            _go(_step - 1),
        const SingleActivator(LogicalKeyboardKey.arrowRight): () =>
            _go(_step + 1),
      },
      child: Focus(
        autofocus: true,
        child: AlertDialog(
          titlePadding: const EdgeInsets.fromLTRB(22, 20, 22, 8),
          contentPadding: const EdgeInsets.fromLTRB(22, 8, 22, 12),
          actionsPadding: const EdgeInsets.fromLTRB(22, 4, 22, 16),
          actionsAlignment: MainAxisAlignment.spaceBetween,
          title: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: cs.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.auto_awesome_rounded,
                  size: 20,
                  color: cs.onPrimaryContainer,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      widget.isFirstTime
                          ? (s.t.filesGuideWelcomeToMtDualPane)
                          : (s.t.filesGuideFileManagerQuickGuide),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      s.t.filesGuide4QuickTipsToMaster,
                      style: TextStyle(
                        fontSize: 12,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: cs.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  '${_step + 1} / $_totalSteps',
                  style: AppTypography.mono(
                    context,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: cs.primary,
                  ),
                ),
              ),
            ],
          ),
          content: SizedBox(
            width: 560,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Interactive step tabs
                Row(
                  children: [
                    for (var i = 0; i < _totalSteps; i++) ...[
                      if (i > 0) const SizedBox(width: 6),
                      Expanded(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: () => _go(i),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 160),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: i == _step
                                  ? cs.primaryContainer
                                  : cs.surfaceContainerLow,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: i == _step
                                    ? cs.primary.withValues(alpha: 0.6)
                                    : cs.outlineVariant.withValues(alpha: 0.45),
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  steps[i].tabIcon,
                                  size: 14,
                                  color: i == _step
                                      ? cs.onPrimaryContainer
                                      : cs.onSurfaceVariant,
                                ),
                                const SizedBox(width: 5),
                                Flexible(
                                  child: Text(
                                    steps[i].tabLabel,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: i == _step
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                      color: i == _step
                                          ? cs.onPrimaryContainer
                                          : cs.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 14),
                // Visual mini illustration card
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 180),
                  child: Container(
                    key: ValueKey(_step),
                    height: 158,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: cs.surfaceContainerLowest,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: cs.outlineVariant.withValues(alpha: 0.5),
                      ),
                    ),
                    child: current.visual,
                  ),
                ),
                const SizedBox(height: 14),
                // Step title + bullet points
                Text(
                  current.title,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                for (final tip in current.tips)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Icon(
                            tip.icon,
                            size: 15,
                            color: cs.primary,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            tip.text,
                            style: TextStyle(
                              fontSize: 12.5,
                              height: 1.4,
                              color: cs.onSurface,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 6),
                // Compact shortcut keycaps strip
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  decoration: BoxDecoration(
                    color: cs.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Wrap(
                    spacing: 10,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      for (final sc in current.shortcuts)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _KeyCap(label: sc.keys),
                            const SizedBox(width: 5),
                            Text(
                              sc.desc,
                              style: TextStyle(
                                fontSize: 11,
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(
                widget.isFirstTime
                    ? (s.t.filesGuideSkip)
                    : s.close,
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_step > 0) ...[
                  FilledButton.tonal(
                    onPressed: () => _go(_step - 1),
                    child: Text(s.t.filesGuidePrevious),
                  ),
                  const SizedBox(width: 8),
                ],
                FilledButton.icon(
                  onPressed: isLast
                      ? () => Navigator.of(context).pop()
                      : () => _go(_step + 1),
                  icon: Icon(
                    isLast ? Icons.check_rounded : Icons.arrow_forward_rounded,
                    size: 16,
                  ),
                  label: Text(
                    isLast
                        ? (s.t.filesGuideGotIt)
                        : (s.t.filesGuideNext),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  List<_GuideStepData> _buildSteps(
    AppStrings s,
    ColorScheme cs,
    bool isDark,
  ) {
    final emerald = isDark ? const Color(0xFF34D399) : const Color(0xFF059669);
    return <_GuideStepData>[
      // Step 1: Dual Device Panes
      _GuideStepData(
        tabLabel: s.t.filesGuideDualPane,
        tabIcon: Icons.vertical_split_rounded,
        title: s.t.filesGuideTwoIndependentAndroidFoldersSide,
        visual: Row(
          children: [
            // Mini compact rail
            Container(
              width: 34,
              decoration: BoxDecoration(
                color: cs.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.smartphone_rounded, size: 15, color: cs.primary),
                  const SizedBox(height: 8),
                  Icon(Icons.download_rounded,
                      size: 14, color: cs.onSurfaceVariant),
                  const SizedBox(height: 8),
                  Icon(Icons.photo_library_outlined,
                      size: 14, color: cs.onSurfaceVariant),
                ],
              ),
            ),
            const SizedBox(width: 8),
            // Mini Left Pane (Active)
            Expanded(
              child: _MiniPanePreview(
                badge: s.t.filesGuideLeftActive,
                path: '/sdcard',
                active: true,
                items: const ['DCIM', 'Download', 'config.json'],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.swap_horiz_rounded, size: 18, color: cs.primary),
                  const SizedBox(height: 2),
                  Text(
                    s.t.filesGuideDrag,
                    style: TextStyle(fontSize: 9.5, color: cs.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            // Mini Right Pane
            Expanded(
              child: _MiniPanePreview(
                badge: s.t.filesPaneRight,
                path: '/sdcard/Download',
                active: false,
                items: const ['release.apk', 'demo.mp4'],
              ),
            ),
          ],
        ),
        tips: [
          _GuideTip(
            Icons.touch_app_outlined,
            s.t.filesGuideClickEitherPaneToMake,
          ),
          _GuideTip(
            Icons.sync_alt_rounded,
            s.t.filesGuideUseEachPaneSSync,
          ),
          _GuideTip(
            Icons.account_tree_outlined,
            s.t.filesGuideClickAnyBreadcrumbSegmentTo,
          ),
          _GuideTip(
            Icons.drag_indicator_rounded,
            s.t.filesGuideDragTheLeftRailEdge,
          ),
        ],
        shortcuts: [
          _ShortcutHint(
            s.t.filesGuideDoubleClick,
            s.t.filesGuideOpenPreview,
          ),
          _ShortcutHint(
            'Backspace',
            s.t.filesGuideBackUp,
          ),
          _ShortcutHint(
            'F2',
            s.t.filesPaneRename,
          ),
          _ShortcutHint(
            'F5',
            s.t.filesPaneRefresh,
          ),
        ],
      ),

      // Step 2: Multi-Select & Marquee Box
      _GuideStepData(
        tabLabel: s.t.filesGuideSelect,
        tabIcon: Icons.select_all_rounded,
        title: s.t.filesGuideDesktopNativeMultiSelectMarquee,
        visual: Stack(
          children: [
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _MiniSelectRow(
                  name: 'IMG_2026_01.jpg',
                  checked: true,
                  cs: cs,
                ),
                const SizedBox(height: 5),
                _MiniSelectRow(
                  name: 'IMG_2026_02.jpg',
                  checked: true,
                  cs: cs,
                ),
                const SizedBox(height: 5),
                _MiniSelectRow(
                  name: 'notes.txt',
                  checked: false,
                  cs: cs,
                ),
              ],
            ),
            Positioned(
              left: 34,
              top: 6,
              right: 26,
              bottom: 42,
              child: Container(
                decoration: BoxDecoration(
                  color: cs.primary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: cs.primary, width: 1.4),
                ),
                alignment: Alignment.topRight,
                padding: const EdgeInsets.all(4),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: cs.primary,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    s.t.filesGuideMarqueeBox,
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                      color: cs.onPrimary,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        tips: [
          _GuideTip(
            Icons.highlight_alt_rounded,
            s.t.filesGuidePressAndDragAnywhereOver,
          ),
          _GuideTip(
            Icons.select_all_rounded,
            s.t.filesGuideSelectedItemsShowAClean,
          ),
          _GuideTip(
            Icons.keyboard_outlined,
            Platform.isMacOS
                ? s.t.filesGuideShortcutsFullMac(_mod)
                : s.t.filesGuideShortcutsFull(_mod),
          ),
        ],
        shortcuts: [
          _ShortcutHint('$_mod+Click', s.t.filesGuideToggle),
          _ShortcutHint('Shift+Click', s.t.filesGuideRange),
          _ShortcutHint(
            Platform.isMacOS ? 'Del / ⌘⌫' : 'Delete',
            s.t.filesGuideDeleteConfirm,
          ),
          _ShortcutHint('Esc', s.t.filesGuideClear),
        ],
      ),

      // Step 3: Drag Copy / Cut & External PC Upload + Highlight
      _GuideStepData(
        tabLabel: s.t.filesGuideDragDrop,
        tabIcon: Icons.drive_file_move_outlined,
        title: s.t.filesGuideDragBetweenPanesToCopy,
        visual: Row(
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: cs.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: cs.outlineVariant.withValues(alpha: 0.5),
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.cloud_upload_outlined,
                        size: 22, color: cs.primary),
                    const SizedBox(height: 4),
                    Text(
                      s.t.filesGuideDropPcFilesToLeft,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: emerald.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(color: emerald),
                      ),
                      child: Text(
                        s.t.filesGuideNewAutoScroll,
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          color: emerald,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Icon(
                Icons.arrow_forward_rounded,
                size: 20,
                color: cs.primary,
              ),
            ),
            Expanded(
              child: Column(
                children: [
                  Expanded(
                    child: Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: cs.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: cs.primary, width: 1.4),
                      ),
                      child: Center(
                        child: Text(
                          s.t.filesGuideUpperZoneCopyHoldShift,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: cs.primary,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    height: 36,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: cs.tertiary.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: cs.tertiary, width: 1.4),
                    ),
                    child: Center(
                      child: Text(
                        s.t.filesGuideBottomStripCutMove,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: cs.tertiary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        tips: [
          _GuideTip(
            Icons.swipe_rounded,
            s.t.filesGuideSelectItemsFirstClickOr,
          ),
          _GuideTip(
            Icons.file_upload_outlined,
            s.t.filesGuideDragFilesFromWindowsMacos,
          ),
          _GuideTip(
            Icons.new_releases_outlined,
            s.t.filesGuideNewlyUploadedCopiedMovedOr,
          ),
        ],
        shortcuts: [
          _ShortcutHint('$_mod+C', s.t.coreCopy),
          _ShortcutHint('$_mod+X', s.t.filesGuideCut),
          _ShortcutHint('$_mod+V', s.t.filesGuidePaste),
          _ShortcutHint('Shift+Drag', s.t.filesGuideMove),
        ],
      ),

      // Step 4: Syntax Highlighting Editor & Media Preview
      _GuideStepData(
        tabLabel: s.t.filesGuidePreviewEdit,
        tabIcon: Icons.code_rounded,
        title: s.t.filesGuideSyntaxHighlightedCodeEditorRich,
        visual: Row(
          children: [
            // Mini syntax highlighted code preview
            Expanded(
              flex: 3,
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF1E222A)
                      : const Color(0xFFFAFAFA),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: cs.outlineVariant.withValues(alpha: 0.6),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '1  {',
                      style: AppTypography.mono(
                        context,
                        fontSize: 11,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                    RichText(
                      text: TextSpan(
                        style: AppTypography.mono(context, fontSize: 11),
                        children: [
                          TextSpan(
                            text: '2    "app"',
                            style: TextStyle(
                              color: isDark
                                  ? const Color(0xFFE06C75)
                                  : const Color(0xFFE45649),
                            ),
                          ),
                          TextSpan(
                            text: ': ',
                            style: TextStyle(color: cs.onSurface),
                          ),
                          TextSpan(
                            text: '"fScrcpy"',
                            style: TextStyle(
                              color: isDark
                                  ? const Color(0xFF98C379)
                                  : const Color(0xFF50A14F),
                            ),
                          ),
                          TextSpan(
                            text: ',',
                            style: TextStyle(color: cs.onSurface),
                          ),
                        ],
                      ),
                    ),
                    RichText(
                      text: TextSpan(
                        style: AppTypography.mono(context, fontSize: 11),
                        children: [
                          TextSpan(
                            text: '3    "syntax"',
                            style: TextStyle(
                              color: isDark
                                  ? const Color(0xFFE06C75)
                                  : const Color(0xFFE45649),
                            ),
                          ),
                          TextSpan(
                            text: ': ',
                            style: TextStyle(color: cs.onSurface),
                          ),
                          TextSpan(
                            text: 'true',
                            style: TextStyle(
                              color: isDark
                                  ? const Color(0xFFD19A66)
                                  : const Color(0xFF986801),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '4  }',
                      style: AppTypography.mono(
                        context,
                        fontSize: 11,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            // Mini media cards
            Expanded(
              flex: 2,
              child: Column(
                children: [
                  Expanded(
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF43F5E).withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.image_outlined,
                            size: 18,
                            color: Color(0xFFE11D48),
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              s.t.filesGuideGallery,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Expanded(
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF8B5CF6).withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.play_circle_outline_rounded,
                            size: 18,
                            color: Color(0xFF7C3AED),
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              s.t.filesGuideVideoCache,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        tips: [
          _GuideTip(
            Icons.edit_note_rounded,
            s.t.filesGuideDoubleClickJsonXmlYaml,
          ),
          _GuideTip(
            Icons.photo_library_outlined,
            s.t.filesGuidePhotosRenderLazyThumbnailsDouble,
          ),
          _GuideTip(
            Icons.movie_outlined,
            s.t.filesGuideVideosStreamIntoALocal,
          ),
        ],
        shortcuts: [
          _ShortcutHint('$_mod+S', s.t.filesGuideSaveEditToPhone),
          _ShortcutHint('← / →', s.t.filesGuidePrevNextPhoto),
        ],
      ),
    ];
  }
}

class _GuideStepData {
  const _GuideStepData({
    required this.tabLabel,
    required this.tabIcon,
    required this.title,
    required this.visual,
    required this.tips,
    required this.shortcuts,
  });

  final String tabLabel;
  final IconData tabIcon;
  final String title;
  final Widget visual;
  final List<_GuideTip> tips;
  final List<_ShortcutHint> shortcuts;
}

class _GuideTip {
  const _GuideTip(this.icon, this.text);

  final IconData icon;
  final String text;
}

class _ShortcutHint {
  const _ShortcutHint(this.keys, this.desc);

  final String keys;
  final String desc;
}

class _KeyCap extends StatelessWidget {
  const _KeyCap({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(
          color: cs.outlineVariant.withValues(alpha: 0.8),
        ),
      ),
      child: Text(
        label,
        style: AppTypography.mono(
          context,
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: cs.onSurface,
        ),
      ),
    );
  }
}

class _MiniPanePreview extends StatelessWidget {
  const _MiniPanePreview({
    required this.badge,
    required this.path,
    required this.active,
    required this.items,
  });

  final String badge;
  final String path;
  final bool active;
  final List<String> items;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(7),
      decoration: BoxDecoration(
        color: active ? cs.surface : cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: active
              ? cs.primary
              : cs.outlineVariant.withValues(alpha: 0.55),
          width: active ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                  color: active ? cs.primaryContainer : cs.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  badge,
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    color: active
                        ? cs.onPrimaryContainer
                        : cs.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  path,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.mono(
                    context,
                    fontSize: 9.5,
                    color: cs.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          for (final name in items)
            Padding(
              padding: const EdgeInsets.only(bottom: 3),
              child: Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                decoration: BoxDecoration(
                  color: cs.surfaceContainerHigh.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 10),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _MiniSelectRow extends StatelessWidget {
  const _MiniSelectRow({
    required this.name,
    required this.checked,
    required this.cs,
  });

  final String name;
  final bool checked;
  final ColorScheme cs;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: checked
            ? cs.primaryContainer.withValues(alpha: 0.6)
            : cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(8),
        border: checked
            ? Border.all(color: cs.primary.withValues(alpha: 0.7))
            : null,
      ),
      child: Row(
        children: [
          Icon(Icons.image_outlined, size: 15, color: checked ? cs.primary : cs.onSurfaceVariant),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}
