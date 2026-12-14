import 'dart:async';
import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_localizations.dart';
import '../../app/app_typography.dart';
import '../../app/providers.dart';
import '../../core/adb/device_apps_service.dart';
import '../../core/adb/device_shortcuts_service.dart';
import '../../core/adb/logcat_parser.dart';
import '../../core/adb/models/adb_device.dart';
import 'logcat_app_picker_dialog.dart';

/// High-performance real-time Android Logcat viewer backed by pure ADB TCP
/// streaming, a live-resizable O(1) indexed ring buffer, O(batch) incremental
/// filtering, regex search, automatic package-to-PID tracking, and smart
/// auto-scroll.
class DeviceLogcatTab extends ConsumerStatefulWidget {
  const DeviceLogcatTab({
    super.key,
    required this.device,
  });

  final ManagedDevice device;

  @override
  ConsumerState<DeviceLogcatTab> createState() => _DeviceLogcatTabState();
}

class _DeviceLogcatTabState extends ConsumerState<DeviceLogcatTab>
    with AutomaticKeepAliveClientMixin {
  static const List<int> _capacityPresets = <int>[
    20000,
    50000,
    100000,
    200000,
    500000,
  ];
  static const int _initialTailLines = 2000;

  final TextEditingController _searchCtrl = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  final FocusNode _logListFocusNode = FocusNode();
  final ScrollController _scrollCtrl = ScrollController();
  final ScrollController _hScrollCtrl = ScrollController();
  final GlobalKey _listViewportKey = GlobalKey();

  late final LogcatRingBuffer _ringBuffer;
  late final IndexedRingBuffer<LogcatEntry> _visibleEntries;
  final List<String> _pendingLines = <String>[];

  // Deterministic RenderParagraph-backed text selection state (avoids both
  // Flutter's SelectionArea+SliverList drift/stuck-drag bugs and per-row
  // SelectableText's inability to drag across multiple lines).
  final Map<int, GlobalKey> _rowTextKeys = <int, GlobalKey>{};
  final ValueNotifier<_LogSelectionRange?> _selectionNotifier =
      ValueNotifier<_LogSelectionRange?>(null);
  _LogSelectionPoint? _selAnchor;
  _LogSelectionPoint? _selFocus;
  bool _isDraggingSelection = false;
  bool _pointerOnRowAction = false;
  Offset? _lastDragGlobalPos;
  Timer? _dragAutoScrollTimer;
  int _lastClickMs = 0;
  Offset _lastClickPos = Offset.zero;
  int _clickStreak = 0;

  StreamSubscription<String>? _logcatSub;
  Timer? _flushTimer;
  Timer? _pidPollTimer;
  Timer? _searchDebounce;

  LogcatLevel _minLevel = LogcatLevel.verbose;
  bool _useRegex = false;
  bool _paused = false;
  bool _autoScroll = true;
  bool _softWrap = true;
  int _maxVisibleLineChars = 120;
  bool _programmaticScroll = false;
  bool _streaming = false;
  String? _streamError;
  LogcatAppSelection? _selectedApp;
  List<InstalledAppInfo>? _cachedDevicePackages;
  Set<int>? _trackedPids;
  int _unseenWhileScrolledUp = 0;
  late LogcatFilterMatcher _activeMatcher;

  bool get _hasTextSelection => _selectionNotifier.value != null;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    final savedSettings = ref.read(appSettingsProvider).asData?.value;
    final savedMax =
        savedSettings?.logcatMaxLines ?? LogcatRingBuffer.defaultMaxCapacity;
    _softWrap = savedSettings?.logcatSoftWrap ?? true;
    _ringBuffer = LogcatRingBuffer(maxCapacity: savedMax);
    _visibleEntries = IndexedRingBuffer<LogcatEntry>(maxCapacity: savedMax);
    _activeMatcher = _buildMatcher();

    _flushTimer = Timer.periodic(
      const Duration(milliseconds: 120),
      (_) => _flushPendingLines(),
    );
    _pidPollTimer = Timer.periodic(
      const Duration(milliseconds: 2500),
      (_) => unawaited(_refreshTrackedPackagePids()),
    );
    _startStream();
  }

  @override
  void didUpdateWidget(covariant DeviceLogcatTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.device.serial != widget.device.serial) {
      _clearSelection();
      _rowTextKeys.clear();
      _ringBuffer.clear();
      _visibleEntries.clear();
      _pendingLines.clear();
      _maxVisibleLineChars = 120;
      _selectedApp = null;
      _cachedDevicePackages = null;
      _trackedPids = null;
      _unseenWhileScrolledUp = 0;
      _activeMatcher = _buildMatcher();
      _startStream();
    }
  }

  @override
  void dispose() {
    _flushTimer?.cancel();
    _pidPollTimer?.cancel();
    _searchDebounce?.cancel();
    _dragAutoScrollTimer?.cancel();
    unawaited(_logcatSub?.cancel());
    _selectionNotifier.dispose();
    _searchCtrl.dispose();
    _searchFocusNode.dispose();
    _logListFocusNode.dispose();
    _scrollCtrl.dispose();
    _hScrollCtrl.dispose();
    super.dispose();
  }

  LogcatFilterMatcher _buildMatcher() {
    final pkg = _selectedApp?.packageName.trim() ?? '';
    return LogcatFilterMatcher(
      minLevel: _minLevel,
      query: _searchCtrl.text,
      useRegex: _useRegex,
      trackedPids: pkg.isEmpty ? null : (_trackedPids ?? const <int>{}),
    );
  }

  void _applyCapacity(int nextMax, {bool persist = true}) {
    final clamped = nextMax.clamp(5000, 500000);
    if (_ringBuffer.maxCapacity == clamped) return;
    _ringBuffer.setMaxCapacity(clamped);
    _visibleEntries.setMaxCapacity(clamped);
    final minSeq = _ringBuffer.firstSeq;
    while (_visibleEntries.isNotEmpty && _visibleEntries.first.seq < minSeq) {
      _visibleEntries.removeFirst();
    }
    if (mounted) {
      setState(() {});
    }
    if (persist) {
      unawaited(
        ref.read(appSettingsProvider.notifier).setLogcatMaxLines(clamped),
      );
    }
  }

  void _startStream() {
    unawaited(_logcatSub?.cancel());
    _logcatSub = null;
    if (!widget.device.state.isReady) {
      setState(() => _streaming = false);
      return;
    }

    setState(() {
      _streaming = true;
      _streamError = null;
    });

    final stream = ref.read(adbSocketClientProvider).watchShellLines(
          widget.device.serial,
          'logcat -v threadtime -T $_initialTailLines',
        );
    _logcatSub = stream.listen(
      (line) {
        if (!_paused) {
          _pendingLines.add(line);
        }
      },
      onError: (Object error) {
        if (!mounted) return;
        setState(() {
          _streaming = false;
          _streamError = error.toString();
        });
      },
      onDone: () {
        if (!mounted) return;
        setState(() => _streaming = false);
      },
    );
  }

  /// O(batch) incremental ingestion: parses only newly received lines, evicts
  /// expired visible head entries by sequence number, and appends matching
  /// entries without rescanning the entire ring buffer.
  void _flushPendingLines() {
    // Never mutate or rebuild the ListView while the user is actively holding
    // the mouse button to drag-select text (prevents mid-drag selection shifts).
    if (!mounted || _pendingLines.isEmpty || _isDraggingSelection) return;

    final maxCap = _ringBuffer.maxCapacity;
    final List<String> batch;
    if (_pendingLines.length > maxCap) {
      batch = _pendingLines.sublist(_pendingLines.length - maxCap);
    } else {
      batch = List<String>.of(_pendingLines);
    }
    _pendingLines.clear();

    final prevRingLen = _ringBuffer.length;
    final added = _ringBuffer.addRawLines(batch);
    if (added.isEmpty) return;

    final minSeq = _ringBuffer.firstSeq;
    var evictedVisible = false;
    while (_visibleEntries.isNotEmpty && _visibleEntries.first.seq < minSeq) {
      _visibleEntries.removeFirst();
      evictedVisible = true;
    }

    var matchedNew = 0;
    final matcher = _activeMatcher;
    if (!matcher.hasInvalidRegex) {
      for (var i = 0; i < added.length; i++) {
        final entry = added[i];
        if (matcher.matches(entry)) {
          _visibleEntries.addLast(entry);
          final len = _LogcatLogRow.formatPlainText(entry).length;
          if (len > _maxVisibleLineChars) {
            _maxVisibleLineChars = len;
          }
          matchedNew++;
        }
      }
    }

    if (!evictedVisible &&
        matchedNew == 0 &&
        _ringBuffer.length == prevRingLen) {
      return;
    }

    setState(() {
      if (!_autoScroll && matchedNew > 0) {
        _unseenWhileScrolledUp += matchedNew;
      }
    });

    if (_autoScroll &&
        !_isDraggingSelection &&
        !_hasTextSelection &&
        matchedNew > 0 &&
        _scrollCtrl.hasClients) {
      _scheduleJumpToBottom();
    }
  }

  void _scheduleJumpToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted ||
          !_autoScroll ||
          _isDraggingSelection ||
          _hasTextSelection ||
          !_scrollCtrl.hasClients) {
        return;
      }
      _programmaticScroll = true;
      try {
        _scrollCtrl.jumpTo(_scrollCtrl.position.maxScrollExtent);
      } finally {
        _programmaticScroll = false;
      }
    });
  }

  void _clearSelection() {
    _selAnchor = null;
    _selFocus = null;
    _isDraggingSelection = false;
    _dragAutoScrollTimer?.cancel();
    _dragAutoScrollTimer = null;
    if (_selectionNotifier.value != null) {
      _selectionNotifier.value = null;
    }
  }

  _LogSelectionRange? _computeNormalizedRange() {
    final a = _selAnchor;
    final b = _selFocus;
    if (a == null || b == null) return null;
    if (a.seq == b.seq && a.charOffset == b.charOffset) return null;
    final forward =
        a.seq < b.seq || (a.seq == b.seq && a.charOffset <= b.charOffset);
    return forward
        ? _LogSelectionRange(start: a, end: b)
        : _LogSelectionRange(start: b, end: a);
  }

  /// Binary-searches [_visibleEntries] (monotonically ordered by `seq`) for
  /// [seq], returning its index or `-1` if not present.
  int _indexOfSeq(int seq) {
    var lo = 0;
    var hi = _visibleEntries.length - 1;
    while (lo <= hi) {
      final mid = (lo + hi) >> 1;
      final midSeq = _visibleEntries[mid].seq;
      if (midSeq == seq) return mid;
      if (midSeq < seq) {
        lo = mid + 1;
      } else {
        hi = mid - 1;
      }
    }
    return -1;
  }

  /// Resolves a global pointer position to the exact `(entry.seq, charOffset)`
  /// using SkParagraph's `RenderParagraph.getPositionForOffset`.
  _LogSelectionPoint? _hitTestLogPosition(Offset globalPos) {
    if (_rowTextKeys.isEmpty) return null;

    int? bestSeq;
    RenderParagraph? bestParagraph;
    Offset bestLocal = Offset.zero;
    var bestDyDist = double.infinity;

    for (final mapEntry in _rowTextKeys.entries) {
      final ctx = mapEntry.value.currentContext;
      if (ctx == null || !ctx.mounted) continue;
      final ro = ctx.findRenderObject();
      if (ro is! RenderParagraph || !ro.hasSize) continue;

      final local = ro.globalToLocal(globalPos);
      final h = ro.size.height;
      if (local.dy >= 0 && local.dy <= h) {
        final pos = ro.getPositionForOffset(local);
        return _LogSelectionPoint(seq: mapEntry.key, charOffset: pos.offset);
      }
      final dist = local.dy < 0 ? -local.dy : (local.dy - h);
      if (dist < bestDyDist) {
        bestDyDist = dist;
        bestSeq = mapEntry.key;
        bestParagraph = ro;
        bestLocal = local;
      }
    }

    if (bestSeq == null || bestParagraph == null) return null;
    final clampedDy = bestLocal.dy.clamp(0.0, bestParagraph.size.height);
    // If cursor is strictly above the top mounted row or below the bottom row,
    // snap cleanly to line start/end when dragged past the viewport edge.
    final clampedDx = bestLocal.dy < -6
        ? 0.0
        : (bestLocal.dy > bestParagraph.size.height + 6
            ? bestParagraph.size.width
            : bestLocal.dx.clamp(0.0, bestParagraph.size.width));
    final pos = bestParagraph.getPositionForOffset(Offset(clampedDx, clampedDy));
    return _LogSelectionPoint(seq: bestSeq, charOffset: pos.offset);
  }

  static ({int start, int end}) _wordBoundsAt(String text, int offset) {
    if (text.isEmpty) return (start: 0, end: 0);
    final idx = offset.clamp(0, text.length - 1);
    final isWord = RegExp(r'[\w.\-/:$]');
    if (!isWord.hasMatch(text[idx])) {
      return (start: idx, end: idx + 1);
    }
    var start = idx;
    while (start > 0 && isWord.hasMatch(text[start - 1])) {
      start--;
    }
    var end = idx + 1;
    while (end < text.length && isWord.hasMatch(text[end])) {
      end++;
    }
    return (start: start, end: end);
  }

  void _handleLogPointerDown(PointerDownEvent e) {
    if (_pointerOnRowAction) {
      _pointerOnRowAction = false;
      return;
    }
    if ((e.buttons & kSecondaryMouseButton) != 0) {
      unawaited(_showLogContextMenu(e.position));
      return;
    }
    if ((e.buttons & kPrimaryMouseButton) == 0) return;

    _logListFocusNode.requestFocus();
    final hit = _hitTestLogPosition(e.position);
    if (hit == null) {
      _clearSelection();
      return;
    }

    final hw = HardwareKeyboard.instance;
    if (hw.isShiftPressed && _selAnchor != null) {
      _selFocus = hit;
      _isDraggingSelection = true;
      _lastDragGlobalPos = e.position;
      _selectionNotifier.value = _computeNormalizedRange();
      return;
    }

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    if (nowMs - _lastClickMs <= 400 &&
        (e.position - _lastClickPos).distance <= 12.0) {
      _clickStreak = (_clickStreak % 3) + 1;
    } else {
      _clickStreak = 1;
    }
    _lastClickMs = nowMs;
    _lastClickPos = e.position;

    final idx = _indexOfSeq(hit.seq);
    if (_clickStreak == 2 && idx >= 0) {
      final plain = _LogcatLogRow.formatPlainText(_visibleEntries[idx]);
      final wb = _wordBoundsAt(plain, hit.charOffset);
      _selAnchor = _LogSelectionPoint(seq: hit.seq, charOffset: wb.start);
      _selFocus = _LogSelectionPoint(seq: hit.seq, charOffset: wb.end);
      _isDraggingSelection = false;
      _selectionNotifier.value = _computeNormalizedRange();
      if (_autoScroll && _hasTextSelection) {
        setState(() => _autoScroll = false);
      }
      return;
    }
    if (_clickStreak == 3 && idx >= 0) {
      final plain = _LogcatLogRow.formatPlainText(_visibleEntries[idx]);
      _selAnchor = _LogSelectionPoint(seq: hit.seq, charOffset: 0);
      _selFocus = _LogSelectionPoint(seq: hit.seq, charOffset: plain.length);
      _isDraggingSelection = false;
      _selectionNotifier.value = _computeNormalizedRange();
      if (_autoScroll && _hasTextSelection) {
        setState(() => _autoScroll = false);
      }
      return;
    }

    _selAnchor = hit;
    _selFocus = hit;
    _isDraggingSelection = true;
    _lastDragGlobalPos = e.position;
    _selectionNotifier.value = null;
  }

  void _handleLogPointerMove(PointerMoveEvent e) {
    if (!_isDraggingSelection) return;
    // Hard safety net: never update selection unless primary button is held.
    if ((e.buttons & kPrimaryMouseButton) == 0) {
      _finishSelectionDrag();
      return;
    }
    _lastDragGlobalPos = e.position;
    _updateDragSelectionAt(e.position);
    _updateDragEdgeAutoScroll(e.position);
  }

  void _updateDragSelectionAt(Offset globalPos) {
    final hit = _hitTestLogPosition(globalPos);
    if (hit == null) return;
    if (hit.seq == _selFocus?.seq && hit.charOffset == _selFocus?.charOffset) {
      return;
    }
    _selFocus = hit;
    _selectionNotifier.value = _computeNormalizedRange();
  }

  void _updateDragEdgeAutoScroll(Offset globalPos) {
    final vpBox =
        _listViewportKey.currentContext?.findRenderObject() as RenderBox?;
    if (vpBox == null || !vpBox.hasSize || !_scrollCtrl.hasClients) {
      _dragAutoScrollTimer?.cancel();
      _dragAutoScrollTimer = null;
      return;
    }
    final local = vpBox.globalToLocal(globalPos);
    const edgeBand = 28.0;
    bool needsScroll = local.dy < edgeBand ||
        local.dy > vpBox.size.height - edgeBand ||
        (!_softWrap &&
            _hScrollCtrl.hasClients &&
            (local.dx < edgeBand || local.dx > vpBox.size.width - edgeBand));

    if (!needsScroll) {
      _dragAutoScrollTimer?.cancel();
      _dragAutoScrollTimer = null;
      return;
    }

    _dragAutoScrollTimer ??= Timer.periodic(
      const Duration(milliseconds: 16),
      (_) {
        if (!mounted || !_isDraggingSelection || !_scrollCtrl.hasClients) {
          _dragAutoScrollTimer?.cancel();
          _dragAutoScrollTimer = null;
          return;
        }
        final pos = _lastDragGlobalPos;
        final box =
            _listViewportKey.currentContext?.findRenderObject() as RenderBox?;
        if (pos == null || box == null || !box.hasSize) return;
        final lp = box.globalToLocal(pos);
        double stepY = 0.0;
        if (lp.dy < edgeBand) {
          stepY = -((edgeBand - lp.dy) / edgeBand).clamp(0.2, 1.5) * 14.0;
        } else if (lp.dy > box.size.height - edgeBand) {
          stepY =
              ((lp.dy - (box.size.height - edgeBand)) / edgeBand)
                  .clamp(0.2, 1.5) *
              14.0;
        }
        double stepX = 0.0;
        if (!_softWrap && _hScrollCtrl.hasClients) {
          if (lp.dx < edgeBand) {
            stepX = -((edgeBand - lp.dx) / edgeBand).clamp(0.2, 1.5) * 18.0;
          } else if (lp.dx > box.size.width - edgeBand) {
            stepX =
                ((lp.dx - (box.size.width - edgeBand)) / edgeBand)
                    .clamp(0.2, 1.5) *
                18.0;
          }
        }
        if (stepY == 0.0 && stepX == 0.0) {
          _dragAutoScrollTimer?.cancel();
          _dragAutoScrollTimer = null;
          return;
        }
        var scrolled = false;
        if (stepY != 0.0) {
          final p = _scrollCtrl.position;
          final next =
              (p.pixels + stepY).clamp(p.minScrollExtent, p.maxScrollExtent);
          if ((next - p.pixels).abs() > 0.5) {
            _programmaticScroll = true;
            try {
              _scrollCtrl.jumpTo(next);
            } finally {
              _programmaticScroll = false;
            }
            scrolled = true;
          }
        }
        if (stepX != 0.0 && _hScrollCtrl.hasClients) {
          final hp = _hScrollCtrl.position;
          final nextX =
              (hp.pixels + stepX).clamp(hp.minScrollExtent, hp.maxScrollExtent);
          if ((nextX - hp.pixels).abs() > 0.5) {
            _hScrollCtrl.jumpTo(nextX);
            scrolled = true;
          }
        }
        if (scrolled) {
          _updateDragSelectionAt(pos);
        }
      },
    );
  }

  void _finishSelectionDrag() {
    _dragAutoScrollTimer?.cancel();
    _dragAutoScrollTimer = null;
    _lastDragGlobalPos = null;
    if (!_isDraggingSelection) return;
    _isDraggingSelection = false;
    if (!mounted) return;
    if (_hasTextSelection && _autoScroll) {
      setState(() => _autoScroll = false);
    }
    if (_pendingLines.isNotEmpty) {
      _flushPendingLines();
    }
  }

  String _extractSelectedText() {
    final range = _selectionNotifier.value;
    if (range == null || _visibleEntries.isEmpty) return '';

    final startSeq = range.start.seq;
    final endSeq = range.end.seq;
    final startIdx = _indexOfSeq(startSeq);
    final endIdx = _indexOfSeq(endSeq);

    // Handle case where start or end was evicted or filtered: clamp to bounds.
    var lo = startIdx;
    var hi = endIdx;
    if (lo < 0) {
      lo = 0;
      while (lo < _visibleEntries.length && _visibleEntries[lo].seq < startSeq) {
        lo++;
      }
    }
    if (hi < 0) {
      hi = _visibleEntries.length - 1;
      while (hi >= 0 && _visibleEntries[hi].seq > endSeq) {
        hi--;
      }
    }
    if (lo > hi || lo >= _visibleEntries.length || hi < 0) return '';

    if (lo == hi) {
      final entry = _visibleEntries[lo];
      final plain = _LogcatLogRow.formatPlainText(entry);
      final sOff = entry.seq == startSeq
          ? range.start.charOffset.clamp(0, plain.length)
          : 0;
      final eOff = entry.seq == endSeq
          ? range.end.charOffset.clamp(sOff, plain.length)
          : plain.length;
      return plain.substring(sOff, eOff);
    }

    final sb = StringBuffer();
    for (var i = lo; i <= hi; i++) {
      final entry = _visibleEntries[i];
      final plain = _LogcatLogRow.formatPlainText(entry);
      if (i > lo) sb.write('\n');
      if (i == lo && entry.seq == startSeq) {
        sb.write(plain.substring(range.start.charOffset.clamp(0, plain.length)));
      } else if (i == hi && entry.seq == endSeq) {
        sb.write(plain.substring(0, range.end.charOffset.clamp(0, plain.length)));
      } else {
        sb.write(plain);
      }
    }
    return sb.toString();
  }

  void _copySelectedText() {
    final text = _extractSelectedText();
    if (text.isEmpty) return;
    final s = AppStrings.of(context);
    Clipboard.setData(ClipboardData(text: text));
    final lineCount = '\n'.allMatches(text).length + 1;
    _showSnack(
      lineCount > 1
          ? (s.isEn ? 'Copied $lineCount selected lines' : '已复制选中的 $lineCount 行日志')
          : (s.isEn ? 'Selection copied' : '已复制选中内容'),
    );
  }

  KeyEventResult _handleLogKeyEvent(KeyEvent event) {
    if (_searchFocusNode.hasFocus) return KeyEventResult.ignored;
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final hw = HardwareKeyboard.instance;
    final primaryMod = Platform.isMacOS ? hw.isMetaPressed : hw.isControlPressed;
    final key = event.logicalKey;

    if (primaryMod &&
        !hw.isAltPressed &&
        !hw.isShiftPressed &&
        key == LogicalKeyboardKey.keyC) {
      if (_hasTextSelection) {
        _copySelectedText();
        return KeyEventResult.handled;
      }
    }
    if (key == LogicalKeyboardKey.escape && _hasTextSelection) {
      _clearSelection();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  Future<void> _showLogContextMenu(Offset globalPos) async {
    final s = AppStrings.of(context);
    final overlay =
        Overlay.of(context).context.findRenderObject() as RenderBox?;
    if (overlay == null) return;

    final hit = _hitTestLogPosition(globalPos);
    final hitIdx = hit != null ? _indexOfSeq(hit.seq) : -1;
    final hitEntry = hitIdx >= 0 ? _visibleEntries[hitIdx] : null;
    final hasSel = _hasTextSelection;

    final items = <PopupMenuEntry<String>>[
      if (hasSel)
        PopupMenuItem<String>(
          value: 'copy_sel',
          height: 36,
          child: Row(
            children: [
              const Icon(Icons.content_copy_rounded, size: 16),
              const SizedBox(width: 8),
              Text(s.isEn ? 'Copy selection (Ctrl+C)' : '复制选中内容 (Ctrl+C)'),
            ],
          ),
        ),
      if (hitEntry != null)
        PopupMenuItem<String>(
          value: 'copy_line',
          height: 36,
          child: Row(
            children: [
              const Icon(Icons.notes_rounded, size: 16),
              const SizedBox(width: 8),
              Text(s.isEn ? 'Copy full line' : '复制整行'),
            ],
          ),
        ),
      if (hitEntry != null && hitEntry.tag.isNotEmpty)
        PopupMenuItem<String>(
          value: 'filter_tag',
          height: 36,
          child: Row(
            children: [
              const Icon(Icons.filter_alt_outlined, size: 16),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  s.isEn
                      ? 'Filter by tag "${hitEntry.tag}"'
                      : '按 Tag「${hitEntry.tag}」过滤',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      if (hitIdx >= 0)
        PopupMenuItem<String>(
          value: 'context',
          height: 36,
          child: Row(
            children: [
              const Icon(Icons.open_in_full_rounded, size: 15),
              const SizedBox(width: 8),
              Text(s.isEn ? 'Inspect context (±40 lines)' : '展开上下文（±40 行）'),
            ],
          ),
        ),
    ];
    if (items.isEmpty) return;

    final action = await showMenu<String>(
      context: context,
      position: RelativeRect.fromRect(
        Rect.fromLTWH(globalPos.dx, globalPos.dy, 0, 0),
        Offset.zero & overlay.size,
      ),
      items: items,
    );
    if (!mounted || action == null) return;
    switch (action) {
      case 'copy_sel':
        _copySelectedText();
      case 'copy_line':
        if (hitEntry != null) {
          Clipboard.setData(ClipboardData(text: hitEntry.rawLine));
          _showSnack(s.isEn ? 'Full log line copied' : '已复制整行日志');
        }
      case 'filter_tag':
        if (hitEntry != null) _filterByTag(hitEntry.tag);
      case 'context':
        if (hitIdx >= 0) _openLogContextDialog(hitIdx);
    }
  }

  void _filterByTag(String tag) {
    final trimmed = tag.trim();
    if (trimmed.isEmpty) return;
    _searchCtrl.text = trimmed;
    _useRegex = false;
    _recomputeVisible();
  }

  void _openLogContextDialog(int centerIndex) {
    if (centerIndex < 0 || centerIndex >= _visibleEntries.length) return;
    final start = (centerIndex - 40).clamp(0, _visibleEntries.length - 1);
    final end = (centerIndex + 40).clamp(0, _visibleEntries.length - 1);
    final slice = <LogcatEntry>[
      for (var i = start; i <= end; i++) _visibleEntries[i],
    ];
    final targetSeq = _visibleEntries[centerIndex].seq;
    final s = AppStrings.of(context);
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    unawaited(
      showDialog<void>(
        context: context,
        builder: (ctx) {
          final baseStyle = AppTypography.mono(
            ctx,
            fontSize: 12,
            color: cs.onSurface,
          );
          final spans = <InlineSpan>[];
          for (var i = 0; i < slice.length; i++) {
            final entry = slice[i];
            final color = _levelColor(entry.level, cs, isDark);
            final isTarget = entry.seq == targetSeq;
            final lineBg = isTarget
                ? cs.primaryContainer.withValues(alpha: 0.45)
                : null;
            final paddedTag =
                entry.tag.length < 20 ? entry.tag.padRight(20) : entry.tag;

            if (entry.timestamp.isNotEmpty) {
              spans.add(
                TextSpan(
                  text: '${entry.timestamp} ',
                  style: TextStyle(
                    color: cs.onSurfaceVariant.withValues(alpha: 0.75),
                    backgroundColor: lineBg,
                  ),
                ),
              );
              spans.add(
                TextSpan(
                  text: '${entry.pid.toString().padLeft(5)} ',
                  style: TextStyle(
                    color: cs.onSurfaceVariant,
                    backgroundColor: lineBg,
                  ),
                ),
              );
            }
            spans.add(
              TextSpan(
                text: ' ${entry.level.code} ',
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w700,
                  backgroundColor: color.withValues(alpha: 0.16),
                ),
              ),
            );
            spans.add(
              TextSpan(
                text: ' $paddedTag: ',
                style: TextStyle(color: color, backgroundColor: lineBg),
              ),
            );
            spans.add(
              TextSpan(
                text: i == slice.length - 1
                    ? entry.message
                    : '${entry.message}\n',
                style: TextStyle(
                  color: entry.level.rank >= LogcatLevel.warn.rank
                      ? color
                      : cs.onSurface,
                  backgroundColor: lineBg,
                ),
              ),
            );
          }

          return Dialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            clipBehavior: Clip.antiAlias,
            child: SizedBox(
              width: 860,
              height: 580,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 14, 12, 10),
                    child: Row(
                      children: [
                        Icon(
                          Icons.article_outlined,
                          size: 19,
                          color: cs.primary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            s.isEn
                                ? 'Log Context (${slice.length} lines · Free Multi-Line Select)'
                                : '日志上下文（共 ${slice.length} 行 · 支持自由跨行划选）',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        FilledButton.tonalIcon(
                          style: FilledButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                          ),
                          onPressed: () {
                            final raw =
                                slice.map((e) => e.rawLine).join('\n');
                            Clipboard.setData(ClipboardData(text: raw));
                            _showSnack(
                              s.isEn
                                  ? 'Copied ${slice.length} lines'
                                  : '已复制全部 ${slice.length} 行上下文',
                            );
                          },
                          icon: const Icon(Icons.content_copy_rounded, size: 15),
                          label: Text(
                            s.isEn ? 'Copy All' : '复制全部',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                        const SizedBox(width: 4),
                        IconButton(
                          tooltip: s.isEn ? 'Close' : '关闭',
                          onPressed: () => Navigator.of(ctx).pop(),
                          icon: const Icon(Icons.close_rounded, size: 19),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  Expanded(
                    child: Container(
                      width: double.infinity,
                      color: cs.surfaceContainerLowest,
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(14),
                        child: SelectableText.rich(
                          TextSpan(style: baseStyle, children: spans),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _jumpToBottomNow() {
    setState(() {
      _autoScroll = true;
      _unseenWhileScrolledUp = 0;
    });
    _scheduleJumpToBottom();
  }

  void _recomputeVisible() {
    _searchDebounce?.cancel();
    _activeMatcher = _buildMatcher();
    _ringBuffer.filterInto(_visibleEntries, _activeMatcher);
    var maxChars = 120;
    final len = _visibleEntries.length;
    for (var i = 0; i < len; i++) {
      final lineLen = _LogcatLogRow.formatPlainText(_visibleEntries[i]).length;
      if (lineLen > maxChars) maxChars = lineLen;
    }
    _maxVisibleLineChars = maxChars;
    setState(() {
      _unseenWhileScrolledUp = 0;
    });
    if (_autoScroll && _scrollCtrl.hasClients) {
      _scheduleJumpToBottom();
    }
  }

  void _scheduleSearchRecompute() {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 120), () {
      if (!mounted) return;
      _recomputeVisible();
    });
  }

  bool _handleScrollNotification(ScrollNotification notification) {
    if (_programmaticScroll || notification.metrics.axis != Axis.vertical) {
      return false;
    }
    if (notification is ScrollUpdateNotification) {
      final delta = notification.scrollDelta ?? 0.0;
      final distFromBottom =
          notification.metrics.maxScrollExtent - notification.metrics.pixels;
      if (_autoScroll && delta < -0.5 && distFromBottom > 48) {
        setState(() => _autoScroll = false);
      } else if (!_autoScroll && delta > 0.5 && distFromBottom <= 16) {
        setState(() {
          _autoScroll = true;
          _unseenWhileScrolledUp = 0;
        });
      }
    }
    return false;
  }

  Future<void> _refreshTrackedPackagePids() async {
    final pkg = _selectedApp?.packageName.trim() ?? '';
    if (pkg.isEmpty || !widget.device.state.isReady || !mounted) {
      if (_trackedPids != null && mounted) {
        _trackedPids = null;
        _recomputeVisible();
      }
      return;
    }
    try {
      final quoted = DeviceShortcutsService.shellSingleQuote(pkg);
      final raw = await ref.read(adbSocketClientProvider).shell(
            widget.device.serial,
            'pidof $quoted',
            timeout: const Duration(seconds: 4),
          );
      if (!mounted) return;
      final pids = <int>{};
      for (final token in raw.trim().split(RegExp(r'\s+'))) {
        final v = int.tryParse(token);
        if (v != null && v > 0) pids.add(v);
      }
      final changed = _trackedPids == null ||
          _trackedPids!.length != pids.length ||
          !_trackedPids!.containsAll(pids);
      if (changed) {
        _trackedPids = pids;
        _recomputeVisible();
      }
    } catch (_) {}
  }

  Future<void> _openAppPicker() async {
    final result = await showDialog<LogcatAppPickerResult>(
      context: context,
      builder: (_) => LogcatAppPickerDialog(
        serial: widget.device.serial,
        currentPackage: _selectedApp?.packageName,
        initialPackages: _cachedDevicePackages,
        onPackagesLoaded: (pkgs) => _cachedDevicePackages = pkgs,
      ),
    );
    if (!mounted || result == null) return;
    if (result.cleared) {
      _clearSelectedApp();
      return;
    }
    final sel = result.selection;
    if (sel == null) return;
    setState(() {
      _selectedApp = sel;
      _trackedPids = sel.initialPids != null
          ? Set<int>.of(sel.initialPids!)
          : const <int>{};
    });
    _recomputeVisible();
    unawaited(_refreshTrackedPackagePids());
  }

  void _clearSelectedApp() {
    if (_selectedApp == null && _trackedPids == null) return;
    setState(() {
      _selectedApp = null;
      _trackedPids = null;
    });
    _recomputeVisible();
  }

  Future<void> _lockForegroundPackage() async {
    final s = AppStrings.of(context);
    try {
      final appsSvc = ref.read(deviceAppsServiceProvider);
      final fg = await appsSvc.detectForegroundComponent(widget.device.serial);
      if (!mounted) return;
      final pkg = fg.packageName;
      if (pkg == null || pkg.isEmpty) {
        _showSnack(
          s.isEn ? 'No foreground app detected' : '未检测到前台应用包名',
        );
        return;
      }

      // Immediately apply package filter, then hydrate real app name + icon.
      final existingApp = _cachedDevicePackages
          ?.cast<InstalledAppInfo?>()
          .firstWhere((e) => e!.packageName == pkg, orElse: () => null);
      final preferEnglish = s.isEn;
      final cachedVisual = existingApp != null
          ? ref.read(appIconCacheServiceProvider).peekVisualMemory(
                pkg,
                existingApp.apkPath,
                preferEnglish: preferEnglish,
              )
          : null;

      setState(() {
        _selectedApp = LogcatAppSelection(
          packageName: pkg,
          displayName: cachedVisual?.label,
          apkPath: existingApp?.apkPath,
          iconBytes: cachedVisual?.iconBytes,
        );
        _trackedPids = const <int>{};
      });
      await _refreshTrackedPackagePids();
      if (!mounted) return;

      final shownName = _selectedApp?.displayName;
      _showSnack(
        shownName != null && shownName.isNotEmpty
            ? (s.isEn
                ? 'Tracking: $shownName ($pkg)'
                : '已锁定跟踪：$shownName（$pkg）')
            : (s.isEn ? 'Tracking package: $pkg' : '已锁定跟踪包名：$pkg'),
      );

      // Hydrate localized name & icon in background if not yet cached.
      if (cachedVisual == null) {
        unawaited(_hydrateSelectedAppVisual(pkg, preferEnglish: preferEnglish));
      }
    } catch (e) {
      _showSnack(e.toString());
    }
  }

  Future<void> _hydrateSelectedAppVisual(
    String pkg, {
    required bool preferEnglish,
  }) async {
    try {
      var pkgs = _cachedDevicePackages;
      if (pkgs == null || pkgs.isEmpty) {
        pkgs = await ref
            .read(deviceAppsServiceProvider)
            .listPackages(widget.device.serial, filter: AppPackageFilter.all);
        _cachedDevicePackages = pkgs;
      }
      if (!mounted || _selectedApp?.packageName != pkg) return;
      final match = pkgs.cast<InstalledAppInfo?>().firstWhere(
            (e) => e!.packageName == pkg,
            orElse: () => null,
          );
      if (match == null) return;
      final info = await ref.read(appIconCacheServiceProvider).getVisualInfo(
            serial: widget.device.serial,
            packageName: pkg,
            apkPath: match.apkPath,
            preferEnglish: preferEnglish,
          );
      if (!mounted || _selectedApp?.packageName != pkg) return;
      setState(() {
        _selectedApp = LogcatAppSelection(
          packageName: pkg,
          displayName: info.label,
          apkPath: match.apkPath,
          iconBytes: info.iconBytes,
        );
      });
    } catch (_) {}
  }

  Widget _buildAppFilterSelector({
    required AppStrings s,
    required ColorScheme colorScheme,
  }) {
    final app = _selectedApp;
    final hasApp = app != null && app.packageName.isNotEmpty;
    final hasLabel =
        hasApp && app.displayName != null && app.displayName!.isNotEmpty;
    final pids = _trackedPids;
    final pidSummary = pids == null
        ? ''
        : (pids.isEmpty
            ? (s.isEn ? ' · offline' : ' · 未运行')
            : ' · PID ${pids.join(",")}');
    final tooltipMsg = hasApp
        ? (hasLabel
            ? '${app.displayName} (${app.packageName})$pidSummary'
            : '${app.packageName}$pidSummary')
        : (s.isEn
            ? 'Click to select an app by name or package'
            : '点击选择应用（支持按应用名或包名搜索）');

    return Container(
      height: 40,
      decoration: BoxDecoration(
        color: hasApp
            ? colorScheme.primaryContainer.withValues(alpha: 0.25)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(
          color: hasApp
              ? colorScheme.primary.withValues(alpha: 0.65)
              : colorScheme.outline,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Tooltip(
              message: tooltipMsg,
              waitDuration: const Duration(milliseconds: 450),
              child: InkWell(
                borderRadius: const BorderRadius.horizontal(
                  left: Radius.circular(4),
                ),
                onTap: _openAppPicker,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Row(
                    children: [
                      if (hasApp && app.iconBytes != null)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(5),
                          child: Image.memory(
                            app.iconBytes!,
                            width: 20,
                            height: 20,
                            fit: BoxFit.cover,
                            gaplessPlayback: true,
                          ),
                        )
                      else
                        Icon(
                          Icons.apps_rounded,
                          size: 16,
                          color: hasApp
                              ? colorScheme.primary
                              : colorScheme.onSurfaceVariant,
                        ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: hasApp
                            ? Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      hasLabel
                                          ? app.displayName!
                                          : app.packageName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                        color: colorScheme.onSurface,
                                      ),
                                    ),
                                  ),
                                  if (hasLabel) ...[
                                    const SizedBox(width: 6),
                                    Flexible(
                                      child: Text(
                                        app.packageName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTypography.mono(
                                          context,
                                          fontSize: 11,
                                          color: colorScheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              )
                            : Text(
                                s.isEn
                                    ? 'All apps (pick by name)...'
                                    : '全部应用（点击按名称/包名筛选）...',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                      ),
                      Icon(
                        Icons.arrow_drop_down_rounded,
                        size: 18,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (hasApp)
            IconButton(
              visualDensity: VisualDensity.compact,
              constraints: const BoxConstraints(
                minWidth: 28,
                minHeight: 28,
              ),
              padding: EdgeInsets.zero,
              tooltip: s.isEn ? 'Clear app filter' : '清除应用过滤',
              icon: const Icon(Icons.clear_rounded, size: 15),
              onPressed: _clearSelectedApp,
            ),
          IconButton(
            visualDensity: VisualDensity.compact,
            constraints: const BoxConstraints(
              minWidth: 30,
              minHeight: 30,
            ),
            padding: EdgeInsets.zero,
            tooltip: s.isEn ? 'Lock foreground app' : '一键锁定前台应用',
            icon: Icon(
              Icons.my_location_rounded,
              size: 16,
              color: colorScheme.primary,
            ),
            onPressed: _lockForegroundPackage,
          ),
          const SizedBox(width: 2),
        ],
      ),
    );
  }

  Future<void> _clearDeviceLogcat() async {
    final s = AppStrings.of(context);
    try {
      await ref
          .read(adbSocketClientProvider)
          .shell(widget.device.serial, 'logcat -c');
      _clearSelection();
      _rowTextKeys.clear();
      _ringBuffer.clear();
      _visibleEntries.clear();
      _pendingLines.clear();
      _maxVisibleLineChars = 120;
      setState(() => _unseenWhileScrolledUp = 0);
      _showSnack(s.isEn ? 'Cleared device logcat buffer' : '已清空设备 Logcat 缓冲');
    } catch (e) {
      _showSnack(e.toString());
    }
  }

  Future<void> _exportVisibleLogs() async {
    final s = AppStrings.of(context);
    if (_visibleEntries.isEmpty) {
      _showSnack(s.isEn ? 'No log entries to export' : '当前没有可导出的日志');
      return;
    }
    final ts = DateTime.now()
        .toIso8601String()
        .replaceAll(':', '-')
        .split('.')
        .first;
    final loc = await getSaveLocation(
      suggestedName: 'logcat_${widget.device.serial}_$ts.log',
      acceptedTypeGroups: const [
        XTypeGroup(label: 'Log File', extensions: ['log', 'txt']),
      ],
    );
    if (loc == null || !mounted) return;
    final buf = StringBuffer();
    final count = _visibleEntries.length;
    for (var i = 0; i < count; i++) {
      buf.writeln(_visibleEntries[i].rawLine);
    }
    await File(loc.path).writeAsString(buf.toString(), flush: true);
    _showSnack(
      s.isEn
          ? 'Exported ${_formatInt(count)} lines to ${loc.path}'
          : '已导出 ${_formatInt(count)} 条日志',
    );
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), duration: const Duration(seconds: 2)),
    );
  }

  static String _formatInt(int value) {
    final raw = value.toString();
    if (raw.length <= 3) return raw;
    final sb = StringBuffer();
    for (var i = 0; i < raw.length; i++) {
      if (i > 0 && (raw.length - i) % 3 == 0) sb.write(',');
      sb.write(raw[i]);
    }
    return sb.toString();
  }

  static String _formatCapacityLabel(int cap) {
    if (cap >= 1000 && cap % 1000 == 0) return '${cap ~/ 1000}K';
    return _formatInt(cap);
  }

  Color _levelColor(LogcatLevel level, ColorScheme scheme, bool isDark) {
    return switch (level) {
      LogcatLevel.verbose => scheme.onSurfaceVariant,
      LogcatLevel.debug =>
        isDark ? const Color(0xFF38BDF8) : const Color(0xFF0284C7),
      LogcatLevel.info =>
        isDark ? const Color(0xFF34D399) : const Color(0xFF059669),
      LogcatLevel.warn =>
        isDark ? const Color(0xFFFBBF24) : const Color(0xFFD97706),
      LogcatLevel.error || LogcatLevel.fatal => scheme.error,
    };
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    ref.listen(appSettingsProvider, (_, next) {
      final settings = next.asData?.value;
      if (settings == null) return;
      if (settings.logcatMaxLines != _ringBuffer.maxCapacity) {
        _applyCapacity(settings.logcatMaxLines, persist: false);
      }
      if (settings.logcatSoftWrap != _softWrap) {
        setState(() => _softWrap = settings.logcatSoftWrap);
      }
    });

    final s = AppStrings.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final invalidRegex = _activeMatcher.hasInvalidRegex;

    if (!widget.device.state.isReady) {
      return Center(
        child: Text(
          s.isEn
              ? 'Device is not ready (${widget.device.state.label}).'
              : '设备当前未就绪（${widget.device.state.label}），连接恢复后可查看 Logcat。',
          style: TextStyle(color: colorScheme.onSurfaceVariant),
        ),
      );
    }

    return Column(
      children: [
        // Filter & control bar
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: TextField(
                      controller: _searchCtrl,
                      focusNode: _searchFocusNode,
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.search_rounded, size: 17),
                        hintText: _useRegex
                            ? (s.isEn ? 'Regex filter...' : '正则表达式过滤...')
                            : (s.isEn
                                ? 'Filter by tag or message...'
                                : '按 Tag 或日志内容搜索...'),
                        border: const OutlineInputBorder(),
                        isDense: true,
                        suffixIcon: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Tooltip(
                              message: invalidRegex
                                  ? (s.isEn
                                      ? 'Invalid regular expression'
                                      : '正则表达式语法无效')
                                  : (s.isEn ? 'Use Regex' : '启用正则表达式'),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(4),
                                onTap: () {
                                  _useRegex = !_useRegex;
                                  _recomputeVisible();
                                },
                                child: Container(
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: invalidRegex
                                        ? colorScheme.errorContainer
                                        : (_useRegex
                                            ? colorScheme.primaryContainer
                                            : Colors.transparent),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    '.*',
                                    style: AppTypography.mono(
                                      context,
                                      fontSize: 12,
                                      color: invalidRegex
                                          ? colorScheme.error
                                          : (_useRegex
                                              ? colorScheme.primary
                                              : colorScheme.onSurfaceVariant),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            if (_searchCtrl.text.isNotEmpty)
                              IconButton(
                                icon: const Icon(Icons.clear_rounded, size: 15),
                                onPressed: () {
                                  _searchCtrl.clear();
                                  _recomputeVisible();
                                },
                              ),
                          ],
                        ),
                      ),
                      onChanged: (_) => _scheduleSearchRecompute(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 2,
                    child: _buildAppFilterSelector(
                      s: s,
                      colorScheme: colorScheme,
                    ),
                  ),
                  const SizedBox(width: 8),
                  for (final lv in LogcatLevel.values)
                    Padding(
                      padding: const EdgeInsets.only(right: 3),
                      child: ChoiceChip(
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.zero,
                        label: Text(
                          lv.code,
                          style: AppTypography.mono(
                            context,
                            fontSize: 11.5,
                            color: _minLevel == lv
                                ? colorScheme.onPrimaryContainer
                                : _levelColor(lv, colorScheme, isDark),
                          ),
                        ),
                        selected: _minLevel == lv,
                        onSelected: (_) {
                          _minLevel = lv;
                          _recomputeVisible();
                        },
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: !_streaming
                          ? colorScheme.error
                          : (_paused ? Colors.amber : Colors.green),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '${_formatInt(_visibleEntries.length)} / ${_formatInt(_ringBuffer.length)}'
                    '${_trackedPids != null ? " · PID ${_trackedPids!.isEmpty ? "(offline)" : _trackedPids!.join(",")}" : ""}',
                    style: AppTypography.mono(
                      context,
                      fontSize: 11.5,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(width: 8),
                  PopupMenuButton<int>(
                    tooltip: s.isEn
                        ? 'Adjust Logcat buffer line limit'
                        : '调整 Logcat 缓存行上限',
                    initialValue: _ringBuffer.maxCapacity,
                    onSelected: (cap) => _applyCapacity(cap),
                    itemBuilder: (context) => [
                      for (final cap in _capacityPresets)
                        PopupMenuItem<int>(
                          value: cap,
                          height: 34,
                          child: Row(
                            children: [
                              SizedBox(
                                width: 18,
                                child: cap == _ringBuffer.maxCapacity
                                    ? Icon(
                                        Icons.check_rounded,
                                        size: 15,
                                        color: colorScheme.primary,
                                      )
                                    : null,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                s.isEn
                                    ? '${_formatInt(cap)} lines (${_formatCapacityLabel(cap)})'
                                    : '${_formatInt(cap)} 行（${_formatCapacityLabel(cap)}）',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: cap == _ringBuffer.maxCapacity
                                      ? FontWeight.w600
                                      : FontWeight.w400,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceContainerHigh,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: colorScheme.outlineVariant
                              .withValues(alpha: 0.6),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.storage_rounded,
                            size: 12.5,
                            color: colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            s.isEn
                                ? 'Limit ${_formatCapacityLabel(_ringBuffer.maxCapacity)}'
                                : '上限 ${_formatCapacityLabel(_ringBuffer.maxCapacity)}',
                            style: AppTypography.mono(
                              context,
                              fontSize: 11,
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(width: 2),
                          Icon(
                            Icons.arrow_drop_down_rounded,
                            size: 15,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (_streamError != null) ...[
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _streamError!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: colorScheme.error,
                        ),
                      ),
                    ),
                  ] else
                    const Spacer(),
                  if (!_streaming)
                    TextButton.icon(
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                      ),
                      onPressed: _startStream,
                      icon: const Icon(Icons.refresh_rounded, size: 15),
                      label: Text(s.isEn ? 'Reconnect' : '重连流'),
                    ),
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                    ),
                    onPressed: () => setState(() => _paused = !_paused),
                    icon: Icon(
                      _paused ? Icons.play_arrow_rounded : Icons.pause_rounded,
                      size: 16,
                    ),
                    label: Text(
                      _paused
                          ? (s.isEn ? 'Resume' : '继续')
                          : (s.isEn ? 'Pause' : '暂停'),
                    ),
                  ),
                  FilterChip(
                    visualDensity: VisualDensity.compact,
                    label: Text(
                      s.isEn ? 'Wrap' : '自动换行',
                      style: const TextStyle(fontSize: 11.5),
                    ),
                    selected: _softWrap,
                    onSelected: (v) {
                      setState(() => _softWrap = v);
                      if (v && _hScrollCtrl.hasClients) {
                        _hScrollCtrl.jumpTo(0);
                      }
                      unawaited(
                        ref
                            .read(appSettingsProvider.notifier)
                            .setLogcatSoftWrap(v),
                      );
                    },
                  ),
                  const SizedBox(width: 6),
                  FilterChip(
                    visualDensity: VisualDensity.compact,
                    label: Text(
                      s.isEn ? 'Auto-scroll' : '自动滚底',
                      style: const TextStyle(fontSize: 11.5),
                    ),
                    selected: _autoScroll,
                    onSelected: (v) {
                      if (v) {
                        _jumpToBottomNow();
                      } else {
                        setState(() => _autoScroll = false);
                      }
                    },
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: s.isEn ? 'Clear view' : '清空面板',
                    icon: const Icon(Icons.clear_all_rounded, size: 18),
                    onPressed: () {
                      _clearSelection();
                      _rowTextKeys.clear();
                      _ringBuffer.clear();
                      _visibleEntries.clear();
                      _pendingLines.clear();
                      _maxVisibleLineChars = 120;
                      setState(() => _unseenWhileScrolledUp = 0);
                    },
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: s.isEn
                        ? 'Clear device logcat (logcat -c)'
                        : '清空设备缓存 (logcat -c)',
                    icon: const Icon(Icons.delete_sweep_outlined, size: 18),
                    onPressed: _clearDeviceLogcat,
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: s.isEn ? 'Export .log' : '导出日志',
                    icon: const Icon(Icons.save_alt_rounded, size: 18),
                    onPressed: _exportVisibleLogs,
                  ),
                ],
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        // High-throughput virtualized log view
        Expanded(
          child: Container(
            color: colorScheme.surfaceContainerLowest,
            child: _visibleEntries.isEmpty
                ? Center(
                    child: Text(
                      invalidRegex
                          ? (s.isEn
                              ? 'Invalid regular expression'
                              : '正则表达式语法有误，请修正后查看')
                          : (s.isEn
                              ? 'Waiting for Logcat output...'
                              : '等待 Logcat 日志流...'),
                      style: TextStyle(
                        color: invalidRegex
                            ? colorScheme.error
                            : colorScheme.onSurfaceVariant,
                      ),
                    ),
                  )
                : Stack(
                    children: [
                      NotificationListener<ScrollNotification>(
                        onNotification: _handleScrollNotification,
                        child: LayoutBuilder(
                          builder: (context, viewportConstraints) {
                            final viewportW = viewportConstraints.maxWidth;
                            final horizontalContentW = _softWrap
                                ? viewportW
                                : ((_maxVisibleLineChars * 7.6) + 96.0)
                                    .clamp(viewportW, 24000.0);

                            Widget buildListView() => ListView.builder(
                                  controller: _scrollCtrl,
                                  scrollCacheExtent:
                                      const ScrollCacheExtent.pixels(600),
                                  addAutomaticKeepAlives: false,
                                  addRepaintBoundaries: false,
                                  padding: EdgeInsets.fromLTRB(
                                    12,
                                    6,
                                    12,
                                    _softWrap ? 6 : 16,
                                  ),
                                  itemCount: _visibleEntries.length,
                                  itemBuilder: (context, index) {
                                    final entry = _visibleEntries[index];
                                    final color = _levelColor(
                                      entry.level,
                                      colorScheme,
                                      isDark,
                                    );
                                    return _LogcatLogRow(
                                      key: ValueKey<int>(entry.seq),
                                      entry: entry,
                                      levelColor: color,
                                      colorScheme: colorScheme,
                                      isDark: isDark,
                                      isEn: s.isEn,
                                      softWrap: _softWrap,
                                      viewportWidth: viewportW,
                                      horizontalScrollCtrl: _hScrollCtrl,
                                      selectionListenable: _selectionNotifier,
                                      onRegisterTextKey: (seq, key) {
                                        _rowTextKeys[seq] = key;
                                      },
                                      onUnregisterTextKey: (seq, key) {
                                        if (identical(_rowTextKeys[seq], key)) {
                                          _rowTextKeys.remove(seq);
                                        }
                                      },
                                      onActionPointerDown: () {
                                        _pointerOnRowAction = true;
                                      },
                                      onCopyFullLine: () {
                                        Clipboard.setData(
                                          ClipboardData(text: entry.rawLine),
                                        );
                                        _showSnack(
                                          s.isEn
                                              ? 'Full log line copied'
                                              : '已复制整行日志',
                                        );
                                      },
                                      onFilterByTag: entry.tag.isEmpty
                                          ? null
                                          : () => _filterByTag(entry.tag),
                                      onInspectContext: () =>
                                          _openLogContextDialog(index),
                                    );
                                  },
                                );

                            final listBody = _softWrap
                                ? buildListView()
                                : SingleChildScrollView(
                                    controller: _hScrollCtrl,
                                    scrollDirection: Axis.horizontal,
                                    child: SizedBox(
                                      width: horizontalContentW,
                                      height: viewportConstraints.maxHeight,
                                      child: buildListView(),
                                    ),
                                  );

                            final interactiveBody = Focus(
                              focusNode: _logListFocusNode,
                              onKeyEvent: (_, event) =>
                                  _handleLogKeyEvent(event),
                              child: MouseRegion(
                                cursor: SystemMouseCursors.text,
                                child: Listener(
                                  key: _listViewportKey,
                                  behavior: HitTestBehavior.translucent,
                                  onPointerDown: _handleLogPointerDown,
                                  onPointerMove: _handleLogPointerMove,
                                  onPointerUp: (_) => _finishSelectionDrag(),
                                  onPointerCancel: (_) =>
                                      _finishSelectionDrag(),
                                  child: listBody,
                                ),
                              ),
                            );

                            return Scrollbar(
                              controller: _scrollCtrl,
                              thumbVisibility: true,
                              notificationPredicate: (n) =>
                                  n.metrics.axis == Axis.vertical,
                              child: _softWrap
                                  ? interactiveBody
                                  : Scrollbar(
                                      controller: _hScrollCtrl,
                                      thumbVisibility: true,
                                      notificationPredicate: (n) =>
                                          n.metrics.axis == Axis.horizontal,
                                      child: interactiveBody,
                                    ),
                            );
                          },
                        ),
                      ),
                      if (!_autoScroll)
                        Positioned(
                          right: 18,
                          bottom: 14,
                          child: FilledButton.tonalIcon(
                            style: FilledButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                              elevation: 2,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                            ),
                            onPressed: _jumpToBottomNow,
                            icon: const Icon(
                              Icons.arrow_downward_rounded,
                              size: 15,
                            ),
                            label: Text(
                              _unseenWhileScrolledUp > 0
                                  ? (s.isEn
                                      ? 'Latest (+${_formatInt(_unseenWhileScrolledUp)})'
                                      : '回到底部 (+${_formatInt(_unseenWhileScrolledUp)})')
                                  : (s.isEn ? 'Jump to bottom' : '回到底部'),
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                        ),
                    ],
                  ),
          ),
        ),
      ],
    );
  }
}

class _LogSelectionPoint {
  const _LogSelectionPoint({
    required this.seq,
    required this.charOffset,
  });

  final int seq;
  final int charOffset;
}

class _LogSelectionRange {
  const _LogSelectionRange({
    required this.start,
    required this.end,
  });

  final _LogSelectionPoint start;
  final _LogSelectionPoint end;
}

class _LogcatLogRow extends StatefulWidget {
  const _LogcatLogRow({
    super.key,
    required this.entry,
    required this.levelColor,
    required this.colorScheme,
    required this.isDark,
    required this.isEn,
    required this.softWrap,
    required this.viewportWidth,
    required this.horizontalScrollCtrl,
    required this.selectionListenable,
    required this.onRegisterTextKey,
    required this.onUnregisterTextKey,
    required this.onActionPointerDown,
    required this.onCopyFullLine,
    required this.onFilterByTag,
    required this.onInspectContext,
  });

  final LogcatEntry entry;
  final Color levelColor;
  final ColorScheme colorScheme;
  final bool isDark;
  final bool isEn;
  final bool softWrap;
  final double viewportWidth;
  final ScrollController horizontalScrollCtrl;
  final ValueNotifier<_LogSelectionRange?> selectionListenable;
  final void Function(int seq, GlobalKey key) onRegisterTextKey;
  final void Function(int seq, GlobalKey key) onUnregisterTextKey;
  final VoidCallback onActionPointerDown;
  final VoidCallback onCopyFullLine;
  final VoidCallback? onFilterByTag;
  final VoidCallback onInspectContext;

  static String formatPlainText(LogcatEntry entry) {
    final paddedTag =
        entry.tag.length < 20 ? entry.tag.padRight(20) : entry.tag;
    final prefix = entry.timestamp.isNotEmpty
        ? '${entry.timestamp} ${entry.pid.toString().padLeft(5)} '
        : '';
    return '$prefix ${entry.level.code}  $paddedTag: ${entry.message}';
  }

  @override
  State<_LogcatLogRow> createState() => _LogcatLogRowState();
}

class _LogcatLogRowState extends State<_LogcatLogRow> {
  final GlobalKey _textKey = GlobalKey();
  final ValueNotifier<bool> _hoverNotifier = ValueNotifier<bool>(false);

  @override
  void initState() {
    super.initState();
    widget.onRegisterTextKey(widget.entry.seq, _textKey);
  }

  @override
  void didUpdateWidget(covariant _LogcatLogRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.entry.seq != widget.entry.seq) {
      oldWidget.onUnregisterTextKey(oldWidget.entry.seq, _textKey);
      widget.onRegisterTextKey(widget.entry.seq, _textKey);
    }
  }

  @override
  void dispose() {
    widget.onUnregisterTextKey(widget.entry.seq, _textKey);
    _hoverNotifier.dispose();
    super.dispose();
  }

  List<InlineSpan> _buildSpans({
    required Color selectionBg,
    required int selStart,
    required int selEnd,
  }) {
    final entry = widget.entry;
    final color = widget.levelColor;
    final cs = widget.colorScheme;
    final paddedTag =
        entry.tag.length < 20 ? entry.tag.padRight(20) : entry.tag;

    final rawSegments = <({String text, TextStyle? style})>[
      if (entry.timestamp.isNotEmpty) ...[
        (
          text: '${entry.timestamp} ',
          style: TextStyle(color: cs.onSurfaceVariant.withValues(alpha: 0.75)),
        ),
        (
          text: '${entry.pid.toString().padLeft(5)} ',
          style: TextStyle(color: cs.onSurfaceVariant),
        ),
      ],
      (
        text: ' ${entry.level.code} ',
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w700,
          backgroundColor: color.withValues(alpha: 0.16),
        ),
      ),
      (
        text: ' $paddedTag: ',
        style: TextStyle(color: color),
      ),
      (
        text: entry.message,
        style: null,
      ),
    ];

    if (selStart >= selEnd) {
      return [
        for (final seg in rawSegments)
          TextSpan(text: seg.text, style: seg.style),
      ];
    }

    final result = <InlineSpan>[];
    var cursor = 0;
    for (final seg in rawSegments) {
      final segLen = seg.text.length;
      final segEnd = cursor + segLen;
      final ovStart = selStart > cursor ? selStart : cursor;
      final ovEnd = selEnd < segEnd ? selEnd : segEnd;
      if (ovStart >= ovEnd) {
        result.add(TextSpan(text: seg.text, style: seg.style));
      } else {
        if (ovStart > cursor) {
          result.add(
            TextSpan(
              text: seg.text.substring(0, ovStart - cursor),
              style: seg.style,
            ),
          );
        }
        final selStyle = (seg.style ?? const TextStyle()).copyWith(
          backgroundColor: selectionBg,
        );
        result.add(
          TextSpan(
            text: seg.text.substring(ovStart - cursor, ovEnd - cursor),
            style: selStyle,
          ),
        );
        if (ovEnd < segEnd) {
          result.add(
            TextSpan(
              text: seg.text.substring(ovEnd - cursor),
              style: seg.style,
            ),
          );
        }
      }
      cursor = segEnd;
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final entry = widget.entry;
    final color = widget.levelColor;
    final cs = widget.colorScheme;
    final baseStyle = AppTypography.mono(
      context,
      fontSize: 11.5,
      color: entry.level.rank >= LogcatLevel.warn.rank ? color : cs.onSurface,
    );
    final selectionBg = cs.primary.withValues(alpha: widget.isDark ? 0.40 : 0.25);

    final textWidget = ValueListenableBuilder<_LogSelectionRange?>(
      valueListenable: widget.selectionListenable,
      builder: (context, range, _) {
        var selStart = 0;
        var selEnd = 0;
        if (range != null &&
            entry.seq >= range.start.seq &&
            entry.seq <= range.end.seq) {
          final plainLen = _LogcatLogRow.formatPlainText(entry).length;
          selStart = entry.seq == range.start.seq
              ? range.start.charOffset.clamp(0, plainLen)
              : 0;
          selEnd = entry.seq == range.end.seq
              ? range.end.charOffset.clamp(selStart, plainLen)
              : plainLen;
        }
        return SizedBox(
          width: double.infinity,
          child: RichText(
            key: _textKey,
            softWrap: widget.softWrap,
            maxLines: widget.softWrap ? null : 1,
            overflow: TextOverflow.clip,
            textScaler: MediaQuery.textScalerOf(context),
            text: TextSpan(
              style: baseStyle,
              children: _buildSpans(
                selectionBg: selectionBg,
                selStart: selStart,
                selEnd: selEnd,
              ),
            ),
          ),
        );
      },
    );

    Widget buildHoverActions() => MouseRegion(
          cursor: SystemMouseCursors.click,
          child: Listener(
            onPointerDown: (_) => widget.onActionPointerDown(),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              decoration: BoxDecoration(
                color: cs.surfaceContainerHigh.withValues(alpha: 0.94),
                borderRadius: BorderRadius.circular(5),
                border: Border.all(
                  color: cs.outlineVariant.withValues(alpha: 0.5),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Tooltip(
                    message: widget.isEn
                        ? 'Open context (±40 lines)'
                        : '展开上下文（±40 行）',
                    waitDuration: const Duration(milliseconds: 400),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(4),
                      onTap: widget.onInspectContext,
                      child: Padding(
                        padding: const EdgeInsets.all(2),
                        child: Icon(
                          Icons.open_in_full_rounded,
                          size: 13,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                  if (widget.onFilterByTag != null)
                    Tooltip(
                      message: widget.isEn
                          ? 'Filter by tag "${entry.tag}"'
                          : '按 Tag「${entry.tag}」过滤',
                      waitDuration: const Duration(milliseconds: 400),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(4),
                        onTap: widget.onFilterByTag,
                        child: Padding(
                          padding: const EdgeInsets.all(2),
                          child: Icon(
                            Icons.filter_alt_outlined,
                            size: 13.5,
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                  Tooltip(
                    message: widget.isEn ? 'Copy full line' : '复制整行',
                    waitDuration: const Duration(milliseconds: 400),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(4),
                      onTap: widget.onCopyFullLine,
                      child: Padding(
                        padding: const EdgeInsets.all(2),
                        child: Icon(
                          Icons.content_copy_rounded,
                          size: 13,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );

    return MouseRegion(
      onEnter: (e) {
        if (e.buttons == 0) _hoverNotifier.value = true;
      },
      onHover: (e) {
        if (e.buttons != 0 && _hoverNotifier.value) {
          _hoverNotifier.value = false;
        } else if (e.buttons == 0 && !_hoverNotifier.value) {
          _hoverNotifier.value = true;
        }
      },
      onExit: (_) => _hoverNotifier.value = false,
      child: ValueListenableBuilder<bool>(
        valueListenable: _hoverNotifier,
        child: textWidget,
        builder: (context, hovered, textChild) => Container(
          decoration: hovered
              ? BoxDecoration(
                  color: cs.surfaceContainerHighest.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(4),
                )
              : null,
          padding: const EdgeInsets.symmetric(vertical: 1.5, horizontal: 4),
          child: Stack(
            children: [
              textChild!,
              if (hovered && widget.softWrap)
                Positioned(
                  top: 0,
                  right: 0,
                  child: buildHoverActions(),
                )
              else if (hovered && !widget.softWrap)
                ListenableBuilder(
                  listenable: widget.horizontalScrollCtrl,
                  child: buildHoverActions(),
                  builder: (context, actions) {
                    final hOffset = widget.horizontalScrollCtrl.hasClients
                        ? widget.horizontalScrollCtrl.offset
                        : 0.0;
                    final pillLeft = (hOffset + widget.viewportWidth - 96.0)
                        .clamp(0.0, double.infinity);
                    return Positioned(
                      top: 0,
                      left: pillLeft,
                      child: actions!,
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}
