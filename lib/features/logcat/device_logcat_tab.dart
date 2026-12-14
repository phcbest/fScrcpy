import 'dart:async';
import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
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
  final ScrollController _scrollCtrl = ScrollController();

  late final LogcatRingBuffer _ringBuffer;
  late final IndexedRingBuffer<LogcatEntry> _visibleEntries;
  final List<String> _pendingLines = <String>[];

  StreamSubscription<String>? _logcatSub;
  Timer? _flushTimer;
  Timer? _pidPollTimer;
  Timer? _searchDebounce;

  LogcatLevel _minLevel = LogcatLevel.verbose;
  bool _useRegex = false;
  bool _paused = false;
  bool _autoScroll = true;
  bool _programmaticScroll = false;
  bool _streaming = false;
  String? _streamError;
  LogcatAppSelection? _selectedApp;
  List<InstalledAppInfo>? _cachedDevicePackages;
  Set<int>? _trackedPids;
  int _unseenWhileScrolledUp = 0;
  late LogcatFilterMatcher _activeMatcher;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    final savedMax = ref
            .read(appSettingsProvider)
            .asData
            ?.value
            .logcatMaxLines ??
        LogcatRingBuffer.defaultMaxCapacity;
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
      _ringBuffer.clear();
      _visibleEntries.clear();
      _pendingLines.clear();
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
    unawaited(_logcatSub?.cancel());
    _searchCtrl.dispose();
    _scrollCtrl.dispose();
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
    if (!mounted || _pendingLines.isEmpty) return;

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

    if (_autoScroll && matchedNew > 0 && _scrollCtrl.hasClients) {
      _scheduleJumpToBottom();
    }
  }

  void _scheduleJumpToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_autoScroll || !_scrollCtrl.hasClients) return;
      _programmaticScroll = true;
      try {
        _scrollCtrl.jumpTo(_scrollCtrl.position.maxScrollExtent);
      } finally {
        _programmaticScroll = false;
      }
    });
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
    if (_programmaticScroll) return false;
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
      _ringBuffer.clear();
      _visibleEntries.clear();
      _pendingLines.clear();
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
      final saved = next.asData?.value.logcatMaxLines;
      if (saved != null && saved != _ringBuffer.maxCapacity) {
        _applyCapacity(saved, persist: false);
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
                      _ringBuffer.clear();
                      _visibleEntries.clear();
                      _pendingLines.clear();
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
                        child: Scrollbar(
                          controller: _scrollCtrl,
                          thumbVisibility: true,
                          child: ListView.builder(
                            controller: _scrollCtrl,
                            addAutomaticKeepAlives: false,
                            addRepaintBoundaries: false,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            itemCount: _visibleEntries.length,
                            itemBuilder: (context, index) {
                              final entry = _visibleEntries[index];
                              final color =
                                  _levelColor(entry.level, colorScheme, isDark);
                              return InkWell(
                                onTap: () {
                                  Clipboard.setData(
                                    ClipboardData(text: entry.rawLine),
                                  );
                                  _showSnack(
                                    s.isEn ? 'Log line copied' : '已复制日志行',
                                  );
                                },
                                child: Padding(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 1.5),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      if (entry.timestamp.isNotEmpty) ...[
                                        Text(
                                          entry.timestamp,
                                          style: AppTypography.mono(
                                            context,
                                            fontSize: 11.5,
                                            color: colorScheme.onSurfaceVariant
                                                .withValues(alpha: 0.75),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        SizedBox(
                                          width: 48,
                                          child: Text(
                                            '${entry.pid}',
                                            style: AppTypography.mono(
                                              context,
                                              fontSize: 11.5,
                                              color:
                                                  colorScheme.onSurfaceVariant,
                                            ),
                                          ),
                                        ),
                                      ],
                                      Container(
                                        width: 18,
                                        alignment: Alignment.center,
                                        margin:
                                            const EdgeInsets.only(right: 6),
                                        decoration: BoxDecoration(
                                          color: color.withValues(alpha: 0.16),
                                          borderRadius:
                                              BorderRadius.circular(3),
                                        ),
                                        child: Text(
                                          entry.level.code,
                                          style: AppTypography.mono(
                                            context,
                                            fontSize: 11,
                                            color: color,
                                          ),
                                        ),
                                      ),
                                      SizedBox(
                                        width: 148,
                                        child: Text(
                                          entry.tag,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: AppTypography.mono(
                                            context,
                                            fontSize: 11.5,
                                            color: color,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          entry.message,
                                          style: AppTypography.mono(
                                            context,
                                            fontSize: 11.5,
                                            color: entry.level.rank >=
                                                    LogcatLevel.warn.rank
                                                ? color
                                                : colorScheme.onSurface,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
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
