import 'dart:async';
import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_localizations.dart';
import '../../app/app_typography.dart';
import '../../app/providers.dart';
import '../../core/adb/device_shortcuts_service.dart';
import '../../core/adb/logcat_parser.dart';
import '../../core/adb/models/adb_device.dart';

/// High-performance real-time Android Logcat viewer backed by pure ADB 5037
/// streaming, a fixed-capacity ring buffer, throttled UI refreshes, regex
/// filtering, and automatic package-to-PID tracking.
class DeviceLogcatTab extends ConsumerStatefulWidget {
  const DeviceLogcatTab({
    super.key,
    required this.device,
  });

  final ManagedDevice device;

  @override
  ConsumerState<DeviceLogcatTab> createState() => _DeviceLogcatTabState();
}

class _DeviceLogcatTabState extends ConsumerState<DeviceLogcatTab> {
  final TextEditingController _searchCtrl = TextEditingController();
  final TextEditingController _packageCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();

  final LogcatRingBuffer _ringBuffer = LogcatRingBuffer(maxCapacity: 6000);
  final List<String> _pendingLines = <String>[];

  StreamSubscription<String>? _logcatSub;
  Timer? _flushTimer;
  Timer? _pidPollTimer;

  LogcatLevel _minLevel = LogcatLevel.verbose;
  bool _useRegex = false;
  bool _paused = false;
  bool _autoScroll = true;
  bool _streaming = false;
  String? _streamError;
  Set<int>? _trackedPids;
  List<LogcatEntry> _visibleEntries = const <LogcatEntry>[];

  @override
  void initState() {
    super.initState();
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
      _pendingLines.clear();
      _visibleEntries = const <LogcatEntry>[];
      _trackedPids = null;
      _startStream();
    }
  }

  @override
  void dispose() {
    _flushTimer?.cancel();
    _pidPollTimer?.cancel();
    unawaited(_logcatSub?.cancel());
    _searchCtrl.dispose();
    _packageCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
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
          'logcat -v threadtime -T 200',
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

  void _flushPendingLines() {
    if (!mounted || _pendingLines.isEmpty) return;
    final batch = List<String>.of(_pendingLines);
    _pendingLines.clear();
    _ringBuffer.addRawLines(batch);
    _recomputeVisible();
    if (_autoScroll && _scrollCtrl.hasClients) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_autoScroll || !_scrollCtrl.hasClients) return;
        _scrollCtrl.jumpTo(_scrollCtrl.position.maxScrollExtent);
      });
    }
  }

  void _recomputeVisible() {
    final pkg = _packageCtrl.text.trim();
    final filtered = _ringBuffer.filter(
      minLevel: _minLevel,
      query: _searchCtrl.text,
      useRegex: _useRegex,
      trackedPids: pkg.isEmpty ? null : (_trackedPids ?? const <int>{}),
    );
    setState(() {
      _visibleEntries = filtered;
    });
  }

  Future<void> _refreshTrackedPackagePids() async {
    final pkg = _packageCtrl.text.trim();
    if (pkg.isEmpty || !widget.device.state.isReady || !mounted) {
      if (_trackedPids != null && mounted) {
        _trackedPids = null;
        _recomputeVisible();
      }
      return;
    }
    try {
      final quoted = DeviceShortcutsService.shellSingleQuote(pkg);
      final raw = await ref
          .read(adbSocketClientProvider)
          .shell(widget.device.serial, 'pidof $quoted',
              timeout: const Duration(seconds: 4));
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

  Future<void> _lockForegroundPackage() async {
    final s = AppStrings.of(context);
    try {
      final fg = await ref
          .read(deviceAppsServiceProvider)
          .detectForegroundComponent(widget.device.serial);
      if (!mounted) return;
      final pkg = fg.packageName;
      if (pkg == null || pkg.isEmpty) {
        _showSnack(
          s.isEn ? 'No foreground app detected' : '未检测到前台应用包名',
        );
        return;
      }
      _packageCtrl.text = pkg;
      await _refreshTrackedPackagePids();
      _showSnack(
        s.isEn ? 'Tracking package: $pkg' : '已锁定跟踪包名：$pkg',
      );
    } catch (e) {
      _showSnack(e.toString());
    }
  }

  Future<void> _clearDeviceLogcat() async {
    final s = AppStrings.of(context);
    try {
      await ref
          .read(adbSocketClientProvider)
          .shell(widget.device.serial, 'logcat -c');
      _ringBuffer.clear();
      _pendingLines.clear();
      _recomputeVisible();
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
    final content =
        _visibleEntries.map((e) => e.rawLine).join('\n');
    await File(loc.path).writeAsString('$content\n', flush: true);
    _showSnack(
      s.isEn
          ? 'Exported ${_visibleEntries.length} lines to ${loc.path}'
          : '已导出 ${_visibleEntries.length} 条日志',
    );
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), duration: const Duration(seconds: 2)),
    );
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
    final s = AppStrings.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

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
                              message: s.isEn ? 'Use Regex' : '启用正则表达式',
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
                                    color: _useRegex
                                        ? colorScheme.primaryContainer
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    '.*',
                                    style: AppTypography.mono(
                                      context,
                                      fontSize: 12,
                                      color: _useRegex
                                          ? colorScheme.primary
                                          : colorScheme.onSurfaceVariant,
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
                      onChanged: (_) => _recomputeVisible(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 2,
                    child: TextField(
                      controller: _packageCtrl,
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.apps_rounded, size: 16),
                        hintText: s.isEn
                            ? 'Track package PID...'
                            : '按包名追踪 PID...',
                        border: const OutlineInputBorder(),
                        isDense: true,
                        suffixIcon: _packageCtrl.text.isEmpty
                            ? IconButton(
                                tooltip: s.isEn
                                    ? 'Lock foreground app'
                                    : '一键锁定前台应用',
                                icon: const Icon(
                                  Icons.my_location_rounded,
                                  size: 16,
                                ),
                                onPressed: _lockForegroundPackage,
                              )
                            : IconButton(
                                icon: const Icon(Icons.clear_rounded, size: 15),
                                onPressed: () {
                                  _packageCtrl.clear();
                                  _trackedPids = null;
                                  _recomputeVisible();
                                },
                              ),
                      ),
                      onSubmitted: (_) => unawaited(_refreshTrackedPackagePids()),
                      onChanged: (_) {
                        if (_packageCtrl.text.trim().isEmpty) {
                          _trackedPids = null;
                          _recomputeVisible();
                        }
                      },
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
                    '${_visibleEntries.length} / ${_ringBuffer.length}'
                    '${_trackedPids != null ? " · PID ${_trackedPids!.isEmpty ? "(offline)" : _trackedPids!.join(",")}" : ""}',
                    style: AppTypography.mono(
                      context,
                      fontSize: 11.5,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  if (_streamError != null) ...[
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _streamError!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 11.5, color: colorScheme.error),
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
                    onSelected: (v) => setState(() => _autoScroll = v),
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: s.isEn ? 'Clear view' : '清空面板',
                    icon: const Icon(Icons.clear_all_rounded, size: 18),
                    onPressed: () {
                      _ringBuffer.clear();
                      _pendingLines.clear();
                      _recomputeVisible();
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
                      s.isEn ? 'Waiting for Logcat output...' : '等待 Logcat 日志流...',
                      style: TextStyle(color: colorScheme.onSurfaceVariant),
                    ),
                  )
                : ListView.builder(
                    controller: _scrollCtrl,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    itemCount: _visibleEntries.length,
                    itemBuilder: (context, index) {
                      final entry = _visibleEntries[index];
                      final color = _levelColor(entry.level, colorScheme, isDark);
                      return InkWell(
                        onTap: () {
                          Clipboard.setData(ClipboardData(text: entry.rawLine));
                          _showSnack(s.isEn ? 'Log line copied' : '已复制日志行');
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 1.5),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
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
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                              ],
                              Container(
                                width: 18,
                                alignment: Alignment.center,
                                margin: const EdgeInsets.only(right: 6),
                                decoration: BoxDecoration(
                                  color: color.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(3),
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
      ],
    );
  }
}
