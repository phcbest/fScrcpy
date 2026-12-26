import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_localizations.dart';
import '../../app/app_typography.dart';
import '../../app/providers.dart';
import '../../core/scrcpy/mirror_driver.dart';
import 'mirror_session_notifier.dart';

/// Docked IDE-style bottom console panel for live scrcpy sessions and logs.
class MirrorConsolePanel extends ConsumerStatefulWidget {
  const MirrorConsolePanel({
    super.key,
    required this.height,
    required this.onHeightChanged,
    required this.onClose,
    this.preferredSessionId,
  });

  final double height;
  final ValueChanged<double> onHeightChanged;
  final VoidCallback onClose;
  final String? preferredSessionId;

  @override
  ConsumerState<MirrorConsolePanel> createState() => _MirrorConsolePanelState();
}

class _MirrorConsolePanelState extends ConsumerState<MirrorConsolePanel> {
  final ScrollController _logScrollController = ScrollController();
  String? _selectedSessionId;
  bool _autoScroll = true;
  bool _isHoveringDivider = false;
  int _lastRenderedLogCount = 0;
  String? _lastRenderedSessionId;

  @override
  void didUpdateWidget(covariant MirrorConsolePanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.preferredSessionId != null &&
        widget.preferredSessionId != oldWidget.preferredSessionId) {
      _selectedSessionId = widget.preferredSessionId;
    }
  }

  @override
  void dispose() {
    _logScrollController.dispose();
    super.dispose();
  }

  void _scheduleScrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_logScrollController.hasClients) return;
      _logScrollController.jumpTo(_logScrollController.position.maxScrollExtent);
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final sessionsMap = ref.watch(mirrorSessionsProvider);
    final notifier = ref.read(mirrorSessionsProvider.notifier);
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final sessions = sessionsMap.values.toList()
      ..sort((a, b) {
        if (a.isActive != b.isActive) return a.isActive ? -1 : 1;
        return b.startedAt.compareTo(a.startedAt);
      });

    MirrorSessionRecord? selected;
    if (sessions.isNotEmpty) {
      if (_selectedSessionId != null) {
        selected = sessions
            .where((s) => s.sessionId == _selectedSessionId)
            .firstOrNull;
      }
      selected ??= sessions.first;
      _selectedSessionId = selected.sessionId;
    } else {
      _selectedSessionId = null;
    }

    final currentLogCount = selected?.logs.length ?? 0;
    if (_autoScroll &&
        selected != null &&
        (currentLogCount != _lastRenderedLogCount ||
            selected.sessionId != _lastRenderedSessionId)) {
      _lastRenderedLogCount = currentLogCount;
      _lastRenderedSessionId = selected.sessionId;
      _scheduleScrollToBottom();
    }

    final hasActive = sessions.any((s) => s.isActive);
    final hasFinished = sessions.any((s) => !s.isActive);

    return SizedBox(
      height: widget.height,
      child: Material(
        color: colorScheme.surfaceContainerLow,
        child: Column(
          children: [
            // Draggable top resize handle
            MouseRegion(
              cursor: SystemMouseCursors.resizeRow,
              onEnter: (_) => setState(() => _isHoveringDivider = true),
              onExit: (_) => setState(() => _isHoveringDivider = false),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onVerticalDragUpdate: (details) {
                  widget.onHeightChanged(widget.height - details.delta.dy);
                },
                child: SizedBox(
                  height: 6,
                  width: double.infinity,
                  child: Center(
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 120),
                      height: _isHoveringDivider ? 2.5 : 1,
                      color: _isHoveringDivider
                          ? colorScheme.primary
                          : colorScheme.outlineVariant,
                    ),
                  ),
                ),
              ),
            ),
            // Console header & session selector tabs
            Container(
              height: 36,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: colorScheme.outlineVariant),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.terminal_rounded,
                    size: 16,
                    color: colorScheme.primary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    s.mirrorLogs,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: sessions.isEmpty
                        ? Text(
                            s.consoleEmptyHint,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: colorScheme.onSurfaceVariant,
                            ),
                          )
                        : ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: sessions.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(width: 6),
                            itemBuilder: (context, index) {
                              final item = sessions[index];
                              final isCurrent =
                                  item.sessionId == selected?.sessionId;
                              return _SessionTabChip(
                                session: item,
                                selected: isCurrent,
                                onTap: () {
                                  setState(() {
                                    _selectedSessionId = item.sessionId;
                                  });
                                },
                                onClose: item.isActive
                                    ? null
                                    : () =>
                                        notifier.dismissSession(item.sessionId),
                              );
                            },
                          ),
                  ),
                  const SizedBox(width: 8),
                  if (selected != null && selected.isActive)
                    TextButton.icon(
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                      onPressed: () =>
                          notifier.stopSession(selected!.sessionId),
                      icon: const Icon(Icons.stop_circle_outlined, size: 15),
                      label:
                          Text(s.stopCurrent, style: const TextStyle(fontSize: 12)),
                    ),
                  if (hasActive && sessions.where((item) => item.isActive).length > 1)
                    TextButton(
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                      onPressed: () => notifier.stopAllSessions(),
                      child:
                          Text(s.stopAll, style: const TextStyle(fontSize: 12)),
                    ),
                  IconButton(
                    tooltip: _autoScroll ? s.autoScrollOnTip : s.autoScrollOffTip,
                    visualDensity: VisualDensity.compact,
                    iconSize: 16,
                    color: _autoScroll
                        ? colorScheme.primary
                        : colorScheme.onSurfaceVariant,
                    icon: const Icon(Icons.vertical_align_bottom_rounded),
                    onPressed: () {
                      setState(() => _autoScroll = !_autoScroll);
                      if (_autoScroll) _scheduleScrollToBottom();
                    },
                  ),
                  IconButton(
                    tooltip: s.copySessionLogsTip,
                    visualDensity: VisualDensity.compact,
                    iconSize: 15,
                    onPressed: selected == null || selected.logs.isEmpty
                        ? null
                        : () {
                            Clipboard.setData(
                              ClipboardData(text: selected!.logs.join('\n')),
                            );
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(s.copiedSessionLogs),
                                duration: const Duration(seconds: 1),
                              ),
                            );
                          },
                    icon: const Icon(Icons.copy_rounded),
                  ),
                  if (hasFinished)
                    IconButton(
                      tooltip: s.clearFinishedTip,
                      visualDensity: VisualDensity.compact,
                      iconSize: 16,
                      onPressed: () => notifier.clearFinishedSessions(),
                      icon: const Icon(Icons.cleaning_services_outlined),
                    ),
                  IconButton(
                    tooltip: s.collapseConsoleTip,
                    visualDensity: VisualDensity.compact,
                    iconSize: 18,
                    onPressed: widget.onClose,
                    icon: const Icon(Icons.keyboard_arrow_down_rounded),
                  ),
                ],
              ),
            ),
            // Optional inline diagnosis bar when selected session failed
            if (selected != null && selected.diagnosis != null)
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                color: colorScheme.errorContainer.withValues(alpha: 0.55),
                child: Row(
                  children: [
                    Icon(
                      Icons.error_outline_rounded,
                      size: 15,
                      color: colorScheme.onErrorContainer,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        '${s.scrcpyDiagnosisTitle(selected.diagnosis!)} — ${s.scrcpyDiagnosisSuggestion(selected.diagnosis!)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: colorScheme.onErrorContainer,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            // Live scrollable monospace terminal area
            Expanded(
              child: Container(
                width: double.infinity,
                color: isDark
                    ? const Color(0xFF0E1117)
                    : colorScheme.surfaceContainerLowest,
                child: selected == null || selected.logs.isEmpty
                    ? Center(
                        child: Text(
                          s.waitingScrcpyOutput,
                          style: AppTypography.mono(
                            context,
                            fontSize: 12,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      )
                    : SelectionArea(
                        child: ListView.builder(
                          controller: _logScrollController,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          itemCount: selected.logs.length,
                          itemBuilder: (context, index) {
                            final line = selected!.logs[index];
                            return _LogLineRow(
                              lineNumber: index + 1,
                              text: line,
                            );
                          },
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

class _SessionTabChip extends StatelessWidget {
  const _SessionTabChip({
    required this.session,
    required this.selected,
    required this.onTap,
    this.onClose,
  });

  final MirrorSessionRecord session;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final dotColor = switch (session.state) {
      MirrorSessionState.running => Colors.green,
      MirrorSessionState.starting => Colors.orange,
      MirrorSessionState.failed => colorScheme.error,
      _ => colorScheme.onSurfaceVariant,
    };

    return Center(
      child: Material(
        color: selected
            ? colorScheme.primaryContainer.withValues(alpha: 0.7)
            : colorScheme.surfaceContainerHighest.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(6),
        child: InkWell(
          borderRadius: BorderRadius.circular(6),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: dotColor,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  session.pid != null
                      ? '${session.deviceName} · ${session.pid}'
                      : session.deviceName,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    color: selected
                        ? colorScheme.onPrimaryContainer
                        : colorScheme.onSurface,
                  ),
                ),
                if (onClose != null) ...[
                  const SizedBox(width: 4),
                  InkWell(
                    borderRadius: BorderRadius.circular(999),
                    onTap: onClose,
                    child: Icon(
                      Icons.close_rounded,
                      size: 13,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LogLineRow extends StatelessWidget {
  const _LogLineRow({
    required this.lineNumber,
    required this.text,
  });

  final int lineNumber;
  final String text;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final lower = text.toLowerCase();

    Color lineColor = colorScheme.onSurface;
    FontWeight weight = FontWeight.w400;

    if (text.startsWith(r'$ scrcpy')) {
      lineColor = colorScheme.primary;
      weight = FontWeight.w600;
    } else if (lower.contains('error') ||
        lower.contains('failed') ||
        lower.contains('exception')) {
      lineColor = isDark ? const Color(0xFFF87171) : colorScheme.error;
    } else if (lower.contains('warn')) {
      lineColor = isDark ? const Color(0xFFFBBF24) : const Color(0xFFB45309);
    } else if (text.startsWith('[stderr]')) {
      lineColor = colorScheme.onSurface.withValues(alpha: 0.88);
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1.5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SelectionContainer.disabled(
            child: SizedBox(
              width: 34,
              child: Text(
                '$lineNumber',
                textAlign: TextAlign.right,
                style: AppTypography.mono(
                  context,
                  fontSize: 11,
                  color: colorScheme.onSurfaceVariant.withValues(alpha: 0.55),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: AppTypography.mono(
                context,
                fontSize: 12,
                color: lineColor,
                fontWeight: weight,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
