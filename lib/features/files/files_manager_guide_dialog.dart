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
                          ? (s.isEn
                              ? 'Welcome to MT Dual-Pane Files'
                              : '欢迎使用 MT 双栏文件管理')
                          : (s.isEn
                              ? 'File Manager Quick Guide'
                              : '文件管理操作引导'),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      s.isEn
                          ? '4 quick tips to master dual-pane transfers & editing'
                          : '4 个实用小技巧，10 秒上手双栏高效互传与编辑',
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
                    ? (s.isEn ? 'Skip' : '跳过引导')
                    : s.close,
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_step > 0) ...[
                  FilledButton.tonal(
                    onPressed: () => _go(_step - 1),
                    child: Text(s.isEn ? 'Previous' : '上一步'),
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
                        ? (s.isEn ? 'Got It' : '开始使用')
                        : (s.isEn ? 'Next' : '下一步'),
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
        tabLabel: s.isEn ? 'Dual Pane' : '双栏目录',
        tabIcon: Icons.vertical_split_rounded,
        title: s.isEn
            ? 'Two independent Android folders side by side'
            : 'MT 经典双栏：左右均为独立手机目录',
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
                badge: s.isEn ? 'Left · Active' : '左栏 · 当前激活',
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
                    s.isEn ? 'Drag' : '可拖分栏',
                    style: TextStyle(fontSize: 9.5, color: cs.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            // Mini Right Pane
            Expanded(
              child: _MiniPanePreview(
                badge: s.isEn ? 'Right' : '右栏',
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
            s.isEn
                ? 'Click either pane to make it Active (highlighted border). Bookmarks in the left Places Rail navigate the active pane.'
                : '点击左栏或右栏即可切换「当前激活栏」（高亮边框提示），点击最左侧常用位置轨会自动跳转当前激活栏。',
          ),
          _GuideTip(
            Icons.sync_alt_rounded,
            s.isEn
                ? 'Use each pane\'s Sync button to mirror its folder to the other pane, or click Swap Panes on the top bar.'
                : '点各栏顶部的「同步」可将对侧栏快速切到同一目录，点全局栏「交换左右栏」可一键对调。',
          ),
          _GuideTip(
            Icons.account_tree_outlined,
            s.isEn
                ? 'Click any breadcrumb segment to jump up, or click the ">" separator next to it to drop down sibling/subfolders.'
                : '点地址栏里的任意路径段可快速返回上级，点旁边的「>」箭头可下拉切换同级或下级文件夹。',
          ),
          _GuideTip(
            Icons.drag_indicator_rounded,
            s.isEn
                ? 'Drag the left rail edge to expand/collapse icons, or drag the center handle to resize Left/Right panes.'
                : '最左侧常用位置栏和中间分栏手柄均支持鼠标拖动调节宽度，双击手柄可快速复位。',
          ),
        ],
        shortcuts: [
          _ShortcutHint(
            s.isEn ? 'Double-click' : '双击条目',
            s.isEn ? 'Open / preview' : '进入 / 预览',
          ),
          _ShortcutHint(
            'Backspace',
            s.isEn ? 'Back / Up' : '返回 / 上级',
          ),
          _ShortcutHint(
            'F2',
            s.isEn ? 'Rename' : '重命名',
          ),
          _ShortcutHint(
            'F5',
            s.isEn ? 'Refresh' : '刷新',
          ),
        ],
      ),

      // Step 2: Multi-Select & Marquee Box
      _GuideStepData(
        tabLabel: s.isEn ? 'Select' : '框选多选',
        tabIcon: Icons.select_all_rounded,
        title: s.isEn
            ? 'Desktop-native multi-select & marquee box selection'
            : '原生桌面多选习惯 + 鼠标拉框选择',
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
                    s.isEn ? 'Marquee Box' : '拖拽框选器',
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
            s.isEn
                ? 'Press and drag anywhere over unselected rows or empty space to draw a marquee box (never triggers accidental drag; auto-scrolls at edges).'
                : '在未选中的列表区域或空白处直接按住鼠标左键拖动即可拉框多选（不会误触发文件拖拽，拖到边缘自动滚动）。',
          ),
          _GuideTip(
            Icons.select_all_rounded,
            s.isEn
                ? 'Selected items show a clean highlight and grab handle; the fixed bottom footer switches in-place to batch actions so double-clicking any row never shifts or overlaps.'
                : '选中条目以高亮底色和边框清晰展示；底部常驻固定高度状态栏会原地切换为批量操作栏，无论双击顶部还是最底部条目都零跳动、零遮挡。',
          ),
          _GuideTip(
            Icons.keyboard_outlined,
            s.isEn
                ? 'Supports $_mod+Click toggle, Shift+Click range, $_mod+A select all, Delete (${Platform.isMacOS ? "or Cmd+Backspace" : "with confirmation"}), and Esc to clear.'
                : '支持 $_mod+单击 离散加选、Shift+单击 范围多选、$_mod+A 全选、Delete${Platform.isMacOS ? "（或 Cmd+Backspace）" : ""} 安全二次确认删除及 Esc 取消。',
          ),
        ],
        shortcuts: [
          _ShortcutHint('$_mod+Click', s.isEn ? 'Toggle' : '加选'),
          _ShortcutHint('Shift+Click', s.isEn ? 'Range' : '范围多选'),
          _ShortcutHint(
            Platform.isMacOS ? 'Del / ⌘⌫' : 'Delete',
            s.isEn ? 'Delete (confirm)' : '确认删除',
          ),
          _ShortcutHint('Esc', s.isEn ? 'Clear' : '取消'),
        ],
      ),

      // Step 3: Drag Copy / Cut & External PC Upload + Highlight
      _GuideStepData(
        tabLabel: s.isEn ? 'Drag & Drop' : '拖拽互传',
        tabIcon: Icons.drive_file_move_outlined,
        title: s.isEn
            ? 'Drag between panes to Copy/Cut, or drop PC files directly'
            : '左右拖拽复制/剪切 & 外部电脑文件精准拖入',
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
                      s.isEn ? 'Drop PC files\nto Left or Right' : '电脑文件拖入\n左栏或右栏直传',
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
                        s.isEn ? 'NEW · Auto-scroll' : '新增高亮 · 自动定位',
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
                          s.isEn
                              ? 'Upper Zone: COPY\n(Hold Shift = Move)'
                              : '上方主区：松手复制\n（按住 Shift = 剪切）',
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
                        s.isEn ? 'Bottom Strip: CUT & MOVE' : '底部热区：剪切移动',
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
            s.isEn
                ? 'Select items first (click or marquee box), then drag highlighted items to the opposite pane: upper zone to Copy, bottom strip (or hold Shift) to Cut & Move on-device.'
                : '先单击或拉框选中文件，再将高亮项目水平拖到对侧栏：松手在上方主区直接「复制」，拖到底部热区（或按住 Shift）直接「剪切移动」（手机原地执行，零电脑中转）。',
          ),
          _GuideTip(
            Icons.file_upload_outlined,
            s.isEn
                ? 'Drag files from Windows/macOS/Linux Explorer directly over the Left or Right pane to upload straight into that exact folder.'
                : '直接把电脑里的文件拖到左栏或右栏任意一侧，松手即可通过 ADB sync 高速上传到对应目录。',
          ),
          _GuideTip(
            Icons.new_releases_outlined,
            s.isEn
                ? 'Newly uploaded, copied, moved, or created files glow in emerald with a NEW badge and auto-scroll into view.'
                : '新增、上传或跨栏传输后的文件会以翠绿重点色 + 「新增」徽章标出，并自动滚动到当前列表可见区域。',
          ),
        ],
        shortcuts: [
          _ShortcutHint('$_mod+C', s.isEn ? 'Copy' : '复制'),
          _ShortcutHint('$_mod+X', s.isEn ? 'Cut' : '剪切'),
          _ShortcutHint('$_mod+V', s.isEn ? 'Paste' : '粘贴'),
          _ShortcutHint('Shift+Drag', s.isEn ? 'Move' : '拖拽剪切'),
        ],
      ),

      // Step 4: Syntax Highlighting Editor & Media Preview
      _GuideStepData(
        tabLabel: s.isEn ? 'Preview & Edit' : '预览编辑',
        tabIcon: Icons.code_rounded,
        title: s.isEn
            ? 'Syntax-highlighted code editor & rich media preview'
            : '190+ 语言彩色预览编辑 & 图片视频秒开',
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
                              s.isEn ? 'Gallery ← →' : '相册缩放翻页',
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
                              s.isEn ? 'Video Cache' : '视频缓存硬解',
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
            s.isEn
                ? 'Double-click JSON, XML, YAML, Kotlin, Dart, logs, or config files for syntax-colored preview with line numbers, JSON pretty-format, and live editing saved directly back to the phone.'
                : '双击 JSON / XML / YAML / Kotlin / 代码 / 配置文件，支持 190+ 语言高亮与行号预览、一键格式化 JSON，并可切换在线编辑直写回手机（含 Debug 应用 run-as 沙盒）。',
          ),
          _GuideTip(
            Icons.photo_library_outlined,
            s.isEn
                ? 'Photos render lazy thumbnails; double-click to zoom & flip with ← / → keys (HEIC/AVIF/SVG can open in your system viewer).'
                : '照片自动展示缩略图，双击大图支持滚轮缩放与 ← / → 键翻页（HEIC / AVIF / SVG 支持一键调用系统看图器）。',
          ),
          _GuideTip(
            Icons.movie_outlined,
            s.isEn
                ? 'Videos stream into a local cache via high-speed ADB sync and auto-launch your system hardware video player.'
                : '视频通过 ADB sync 高速缓存到本地并自动唤起系统默认硬件播放器，再次打开命中缓存秒播。',
          ),
        ],
        shortcuts: [
          _ShortcutHint('$_mod+S', s.isEn ? 'Save edit to phone' : '保存到手机'),
          _ShortcutHint('← / →', s.isEn ? 'Prev / next photo' : '图片上下翻页'),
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
