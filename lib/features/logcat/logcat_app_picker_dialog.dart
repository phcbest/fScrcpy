import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_localizations.dart';
import '../../app/app_typography.dart';
import '../../app/providers.dart';
import '../../core/adb/app_icon_cache_service.dart';
import '../../core/adb/device_apps_service.dart';

/// Selected app metadata returned by [LogcatAppPickerDialog].
class LogcatAppSelection {
  const LogcatAppSelection({
    required this.packageName,
    this.displayName,
    this.apkPath,
    this.iconBytes,
    this.initialPids,
  });

  final String packageName;
  final String? displayName;
  final String? apkPath;
  final Uint8List? iconBytes;
  final Set<int>? initialPids;
}

/// Dialog result distinguishing "clear filter" from "select specific app".
class LogcatAppPickerResult {
  const LogcatAppPickerResult.cleared()
      : cleared = true,
        selection = null;

  const LogcatAppPickerResult.selected(LogcatAppSelection this.selection)
      : cleared = false;

  final bool cleared;
  final LogcatAppSelection? selection;
}

enum _PickerScope {
  running,
  thirdParty,
  all,
}

/// Searchable app picker dialog for Logcat PID filtering.
///
/// Reuses [DeviceAppsService] and [AppIconCacheService] so users can pick any
/// running, user, or system app by its localized display name or package name
/// with normalized squircle icons and live running-PID indicators.
class LogcatAppPickerDialog extends ConsumerStatefulWidget {
  const LogcatAppPickerDialog({
    super.key,
    required this.serial,
    this.currentPackage,
    this.initialPackages,
    this.onPackagesLoaded,
  });

  final String serial;
  final String? currentPackage;
  final List<InstalledAppInfo>? initialPackages;
  final ValueChanged<List<InstalledAppInfo>>? onPackagesLoaded;

  /// Parses `ps -A -o PID,NAME` (or legacy `ps` with `USER PID ... NAME`) into
  /// a map of base package/process name -> active PID set.
  static Map<String, Set<int>> parseRunningProcessPids(String raw) {
    final result = <String, Set<int>>{};
    for (final rawLine in raw.split('\n')) {
      final line = rawLine.trim();
      if (line.isEmpty) continue;
      final tokens = line.split(RegExp(r'\s+'));
      if (tokens.length < 2) continue;

      final pid = int.tryParse(tokens[0]) ?? int.tryParse(tokens[1]);
      if (pid == null || pid <= 0) continue;

      final procName = tokens.last.trim();
      if (procName.isEmpty || procName == 'NAME' || procName == 'CMD') continue;

      // Strip sub-process suffix (`com.foo.bar:push` -> `com.foo.bar`) so
      // multi-process apps are recognized under their package name.
      final basePkg = procName.split(':').first;
      (result[basePkg] ??= <int>{}).add(pid);
    }
    return result;
  }

  @override
  ConsumerState<LogcatAppPickerDialog> createState() =>
      _LogcatAppPickerDialogState();
}

class _LogcatAppPickerDialogState extends ConsumerState<LogcatAppPickerDialog> {
  final TextEditingController _searchCtrl = TextEditingController();

  List<InstalledAppInfo> _packages = const <InstalledAppInfo>[];
  Map<String, Set<int>> _runningPids = const <String, Set<int>>{};
  final Map<String, String> _labels = <String, String>{};
  String? _foregroundPkg;

  _PickerScope _scope = _PickerScope.thirdParty;
  bool _loading = true;
  String? _error;

  int _hydrateTotal = 0;
  int _hydrateDone = 0;
  bool _hydrating = false;
  int _loadGeneration = 0;

  @override
  void initState() {
    super.initState();
    if (widget.initialPackages != null && widget.initialPackages!.isNotEmpty) {
      _packages = widget.initialPackages!;
      _loading = false;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        unawaited(_loadData(forceRefreshPackages: _packages.isEmpty));
      }
    });
  }

  @override
  void dispose() {
    _loadGeneration++;
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadData({required bool forceRefreshPackages}) async {
    final gen = ++_loadGeneration;
    if (forceRefreshPackages || _packages.isEmpty) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }

    final appsSvc = ref.read(deviceAppsServiceProvider);
    final adb = ref.read(adbSocketClientProvider);
    final preferEnglish = mounted ? AppStrings.of(context).isEn : false;

    try {
      final results = await Future.wait<Object?>([
        if (forceRefreshPackages || _packages.isEmpty)
          appsSvc.listPackages(widget.serial, filter: AppPackageFilter.all)
        else
          Future<List<InstalledAppInfo>>.value(_packages),
        appsSvc
            .detectForegroundComponent(widget.serial)
            .catchError((_) => (packageName: null, activityName: null)),
        adb
            .shell(
              widget.serial,
              'ps -A -o PID,NAME 2>/dev/null || ps',
              timeout: const Duration(seconds: 6),
            )
            .catchError((_) => ''),
      ]);
      if (!mounted || gen != _loadGeneration) return;

      final pkgs = results[0]! as List<InstalledAppInfo>;
      final fg = results[1]! as ({String? packageName, String? activityName});
      final psOut = results[2]! as String;

      widget.onPackagesLoaded?.call(pkgs);

      final running = LogcatAppPickerDialog.parseRunningProcessPids(psOut);
      setState(() {
        _packages = pkgs;
        _foregroundPkg = fg.packageName;
        _runningPids = running;
        _loading = false;
        _error = null;
      });

      // Hydrate all disk-cached localized labels immediately so searching by
      // app name works on frame 1 for previously seen apps.
      final cache = ref.read(appIconCacheServiceProvider);
      final diskLabels = await cache.preloadDiskLabels(
        pkgs.map((e) => (packageName: e.packageName, apkPath: e.apkPath)),
        preferEnglish: preferEnglish,
      );
      if (!mounted || gen != _loadGeneration) return;

      if (diskLabels.isNotEmpty) {
        setState(() {
          _labels.addAll(diskLabels);
        });
      }

      // Gently hydrate uncached running & third-party app labels in background
      // so name-based search works even on first visit without opening Apps tab.
      unawaited(
        _hydrateUncachedLabels(
          gen: gen,
          pkgs: pkgs,
          running: running,
          preferEnglish: preferEnglish,
        ),
      );
    } catch (e) {
      if (!mounted || gen != _loadGeneration) return;
      setState(() {
        _loading = false;
        _error = e.toString();
      });
    }
  }

  Future<void> _hydrateUncachedLabels({
    required int gen,
    required List<InstalledAppInfo> pkgs,
    required Map<String, Set<int>> running,
    required bool preferEnglish,
  }) async {
    final cache = ref.read(appIconCacheServiceProvider);
    final candidates = pkgs.where((app) {
      if (_labels.containsKey(app.packageName)) return false;
      if (cache.hasResolvedInMemory(
        app.packageName,
        app.apkPath,
        preferEnglish: preferEnglish,
      )) {
        final mem = cache.peekVisualMemory(
          app.packageName,
          app.apkPath,
          preferEnglish: preferEnglish,
        );
        if (mem?.label != null && mem!.label!.isNotEmpty) {
          _labels[app.packageName] = mem.label!;
        }
        return false;
      }
      // Prioritize running apps and user apps; system apps are hydrated on-scroll.
      return !app.isSystem ||
          running.containsKey(app.packageName) ||
          app.packageName == _foregroundPkg;
    }).toList();

    if (candidates.isEmpty || !mounted || gen != _loadGeneration) return;

    // Foreground & running apps first so the most relevant names resolve fastest.
    candidates.sort((a, b) {
      final aFg = a.packageName == _foregroundPkg ? 0 : 1;
      final bFg = b.packageName == _foregroundPkg ? 0 : 1;
      if (aFg != bFg) return aFg.compareTo(bFg);
      final aRun = running.containsKey(a.packageName) ? 0 : 1;
      final bRun = running.containsKey(b.packageName) ? 0 : 1;
      if (aRun != bRun) return aRun.compareTo(bRun);
      return a.packageName.compareTo(b.packageName);
    });

    setState(() {
      _hydrating = true;
      _hydrateTotal = candidates.length;
      _hydrateDone = 0;
    });

    var lastUiMs = 0;
    var done = 0;

    // AppIconCacheService internally bounds concurrency to 3 workers, so
    // kicking off a small sliding window keeps latency low without blocking close.
    const batchSize = 6;
    for (var i = 0; i < candidates.length; i += batchSize) {
      if (!mounted || gen != _loadGeneration) return;
      final slice = candidates.sublist(
        i,
        (i + batchSize).clamp(0, candidates.length),
      );
      await Future.wait(
        slice.map((app) async {
          if (!mounted || gen != _loadGeneration) return;
          final info = await cache.getVisualInfo(
            serial: widget.serial,
            packageName: app.packageName,
            apkPath: app.apkPath,
            preferEnglish: preferEnglish,
          );
          if (!mounted || gen != _loadGeneration) return;
          if (info.label != null && info.label!.isNotEmpty) {
            _labels[app.packageName] = info.label!;
          }
          done++;
        }),
      );
      if (!mounted || gen != _loadGeneration) return;
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      if (nowMs - lastUiMs >= 140 || done >= candidates.length) {
        lastUiMs = nowMs;
        setState(() => _hydrateDone = done);
      }
    }

    if (mounted && gen == _loadGeneration) {
      setState(() => _hydrating = false);
    }
  }

  List<InstalledAppInfo> _computeFiltered() {
    final q = _searchCtrl.text.trim().toLowerCase();
    final matches = _packages.where((app) {
      final isRunning = _runningPids.containsKey(app.packageName);
      // When typing a search query, search across ALL installed packages if
      // user is on thirdParty/running? Keep scope honored unless query is
      // non-empty in running/thirdParty — actually honoring scope is clearer,
      // while switching to All is 1 click away.
      if (q.isEmpty) {
        if (_scope == _PickerScope.running && !isRunning) return false;
        if (_scope == _PickerScope.thirdParty && app.isSystem) return false;
      } else {
        if (_scope == _PickerScope.running && !isRunning) return false;
        if (_scope == _PickerScope.thirdParty && app.isSystem) return false;
        final label = _labels[app.packageName]?.toLowerCase() ?? '';
        if (!label.contains(q) && !app.packageName.toLowerCase().contains(q)) {
          return false;
        }
      }
      return true;
    }).toList();

    matches.sort((a, b) {
      // 1. Currently selected app or foreground app on top
      final aFg = a.packageName == _foregroundPkg ? 0 : 1;
      final bFg = b.packageName == _foregroundPkg ? 0 : 1;
      if (aFg != bFg) return aFg.compareTo(bFg);

      // 2. Running apps next
      final aRun = _runningPids.containsKey(a.packageName) ? 0 : 1;
      final bRun = _runningPids.containsKey(b.packageName) ? 0 : 1;
      if (aRun != bRun) return aRun.compareTo(bRun);

      // 3. User apps before system apps (in All/Running tabs)
      if (a.isSystem != b.isSystem) return a.isSystem ? 1 : -1;

      // 4. Alphabetical by display name (fallback to package name)
      final aName = (_labels[a.packageName] ?? a.packageName).toLowerCase();
      final bName = (_labels[b.packageName] ?? b.packageName).toLowerCase();
      return aName.compareTo(bName);
    });
    return matches;
  }

  void _selectApp(InstalledAppInfo app) {
    final preferEnglish = AppStrings.of(context).isEn;
    final visual = ref.read(appIconCacheServiceProvider).peekVisualMemory(
          app.packageName,
          app.apkPath,
          preferEnglish: preferEnglish,
        );
    Navigator.of(context).pop(
      LogcatAppPickerResult.selected(
        LogcatAppSelection(
          packageName: app.packageName,
          displayName: visual?.label ?? _labels[app.packageName],
          apkPath: app.apkPath,
          iconBytes: visual?.iconBytes,
          initialPids: _runningPids[app.packageName],
        ),
      ),
    );
  }

  void _selectRawPackage(String raw) {
    final pkg = raw.trim();
    if (pkg.isEmpty) return;
    final match = _packages.cast<InstalledAppInfo?>().firstWhere(
          (e) => e!.packageName == pkg,
          orElse: () => null,
        );
    if (match != null) {
      _selectApp(match);
      return;
    }
    Navigator.of(context).pop(
      LogcatAppPickerResult.selected(
        LogcatAppSelection(
          packageName: pkg,
          initialPids: _runningPids[pkg],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final cs = Theme.of(context).colorScheme;
    final filtered = _computeFiltered();
    final query = _searchCtrl.text.trim();

    final runningCount =
        _packages.where((e) => _runningPids.containsKey(e.packageName)).length;
    final userCount = _packages.where((e) => !e.isSystem).length;
    final allCount = _packages.length;

    final fgApp = _foregroundPkg == null
        ? null
        : _packages.cast<InstalledAppInfo?>().firstWhere(
              (e) => e!.packageName == _foregroundPkg,
              orElse: () => null,
            );
    final fgLabel =
        _foregroundPkg != null ? _labels[_foregroundPkg!] : null;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        width: 540,
        height: 580,
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 12, 10),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: cs.primaryContainer,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.apps_rounded,
                      size: 18,
                      color: cs.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.isEn ? 'Filter Logcat by App' : '选择要过滤的应用',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          s.isEn
                              ? 'Search by app display name or package name · running apps pinned first'
                              : '支持按应用名称或包名检索 · 正在运行的应用置顶显示',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: s.isEn ? 'Refresh app list' : '刷新应用与运行状态',
                    onPressed: _loading
                        ? null
                        : () => unawaited(_loadData(forceRefreshPackages: true)),
                    icon: const Icon(Icons.refresh_rounded, size: 19),
                  ),
                  IconButton(
                    tooltip: s.isEn ? 'Close' : '关闭',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded, size: 19),
                  ),
                ],
              ),
            ),
            // Search input
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: TextField(
                controller: _searchCtrl,
                autofocus: true,
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search_rounded, size: 18),
                  hintText: s.isEn
                      ? 'Search app name or package (Enter to pick)...'
                      : '输入应用名或包名搜索（回车选中首项）...',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  isDense: true,
                  suffixIcon: query.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear_rounded, size: 16),
                          onPressed: () {
                            _searchCtrl.clear();
                            setState(() {});
                          },
                        )
                      : null,
                ),
                onChanged: (_) => setState(() {}),
                onSubmitted: (_) {
                  if (filtered.isNotEmpty) {
                    _selectApp(filtered.first);
                  } else if (query.isNotEmpty) {
                    _selectRawPackage(query);
                  }
                },
              ),
            ),
            const SizedBox(height: 10),
            // Scope chips + Quick Actions
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Row(
                children: [
                  ChoiceChip(
                    visualDensity: VisualDensity.compact,
                    label: Text(
                      s.isEn
                          ? 'User ($userCount)'
                          : '用户应用 ($userCount)',
                      style: const TextStyle(fontSize: 11.5),
                    ),
                    selected: _scope == _PickerScope.thirdParty,
                    onSelected: (_) =>
                        setState(() => _scope = _PickerScope.thirdParty),
                  ),
                  const SizedBox(width: 6),
                  ChoiceChip(
                    visualDensity: VisualDensity.compact,
                    label: Text(
                      s.isEn
                          ? 'Running ($runningCount)'
                          : '运行中 ($runningCount)',
                      style: const TextStyle(fontSize: 11.5),
                    ),
                    selected: _scope == _PickerScope.running,
                    onSelected: (_) =>
                        setState(() => _scope = _PickerScope.running),
                  ),
                  const SizedBox(width: 6),
                  ChoiceChip(
                    visualDensity: VisualDensity.compact,
                    label: Text(
                      s.isEn ? 'All ($allCount)' : '全部 ($allCount)',
                      style: const TextStyle(fontSize: 11.5),
                    ),
                    selected: _scope == _PickerScope.all,
                    onSelected: (_) =>
                        setState(() => _scope = _PickerScope.all),
                  ),
                  const Spacer(),
                  if (widget.currentPackage != null &&
                      widget.currentPackage!.isNotEmpty)
                    TextButton.icon(
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                      ),
                      onPressed: () => Navigator.of(context).pop(
                        const LogcatAppPickerResult.cleared(),
                      ),
                      icon: const Icon(Icons.filter_alt_off_outlined, size: 15),
                      label: Text(
                        s.isEn ? 'All apps' : '不过滤',
                        style: const TextStyle(fontSize: 11.5),
                      ),
                    ),
                ],
              ),
            ),
            // Foreground app 1-click banner
            if (_foregroundPkg != null && _foregroundPkg!.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 2),
                child: Material(
                  color: cs.primaryContainer.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(10),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () {
                      if (fgApp != null) {
                        _selectApp(fgApp);
                      } else {
                        _selectRawPackage(_foregroundPkg!);
                      }
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 7,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.my_location_rounded,
                            size: 15,
                            color: cs.primary,
                          ),
                          const SizedBox(width: 7),
                          Text(
                            s.isEn ? 'Foreground:' : '当前前台：',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: cs.primary,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              fgLabel != null && fgLabel.isNotEmpty
                                  ? '$fgLabel ($_foregroundPkg)'
                                  : _foregroundPkg!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.mono(
                                context,
                                fontSize: 11.5,
                                color: cs.onSurface,
                              ),
                            ),
                          ),
                          Icon(
                            Icons.chevron_right_rounded,
                            size: 16,
                            color: cs.primary,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 6),
            const Divider(height: 1),
            // App List
            Expanded(
              child: _loading
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const CircularProgressIndicator(strokeWidth: 2.4),
                          const SizedBox(height: 10),
                          Text(
                            s.isEn
                                ? 'Loading installed apps...'
                                : '正在读取设备应用列表...',
                            style: TextStyle(
                              fontSize: 12,
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    )
                  : _error != null
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Text(
                              _error!,
                              style: TextStyle(color: cs.error, fontSize: 12),
                            ),
                          ),
                        )
                      : filtered.isEmpty
                          ? Center(
                              child: Padding(
                                padding: const EdgeInsets.all(20),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.search_off_rounded,
                                      size: 28,
                                      color: cs.onSurfaceVariant
                                          .withValues(alpha: 0.7),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      query.isNotEmpty &&
                                              _scope != _PickerScope.all
                                          ? (s.isEn
                                              ? 'No match in current tab. Try "All ($allCount)"?'
                                              : '当前分类无匹配，可切换到「全部 ($allCount)」查看')
                                          : (s.isEn
                                              ? 'No matching apps'
                                              : '未找到匹配的应用'),
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color: cs.onSurfaceVariant,
                                      ),
                                    ),
                                    if (query.isNotEmpty) ...[
                                      const SizedBox(height: 10),
                                      Wrap(
                                        spacing: 8,
                                        children: [
                                          if (_scope != _PickerScope.all)
                                            OutlinedButton(
                                              onPressed: () => setState(
                                                () => _scope = _PickerScope.all,
                                              ),
                                              child: Text(
                                                s.isEn
                                                    ? 'Search All Apps'
                                                    : '在全部应用中查找',
                                              ),
                                            ),
                                          FilledButton.tonalIcon(
                                            onPressed: () =>
                                                _selectRawPackage(query),
                                            icon: const Icon(
                                              Icons.track_changes_rounded,
                                              size: 15,
                                            ),
                                            label: Text(
                                              s.isEn
                                                  ? 'Track "$query" directly'
                                                  : '直接追踪进程「$query」',
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              itemCount: filtered.length +
                                  (query.isNotEmpty &&
                                          !filtered.any(
                                            (e) => e.packageName == query,
                                          )
                                      ? 1
                                      : 0),
                              itemBuilder: (context, index) {
                                if (index >= filtered.length) {
                                  return ListTile(
                                    dense: true,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    leading: Icon(
                                      Icons.terminal_rounded,
                                      size: 20,
                                      color: cs.primary,
                                    ),
                                    title: Text(
                                      s.isEn
                                          ? 'Track custom package/process: "$query"'
                                          : '直接按自定义包名/进程追踪：「$query」',
                                      style: const TextStyle(fontSize: 12.5),
                                    ),
                                    onTap: () => _selectRawPackage(query),
                                  );
                                }
                                final app = filtered[index];
                                final pids = _runningPids[app.packageName];
                                final isSelected =
                                    widget.currentPackage == app.packageName;
                                return _AppPickerTile(
                                  key: ValueKey(app.packageName),
                                  serial: widget.serial,
                                  app: app,
                                  cachedLabel: _labels[app.packageName],
                                  runningPids: pids,
                                  isSelected: isSelected,
                                  isForeground:
                                      app.packageName == _foregroundPkg,
                                  onLabelResolved: (label) {
                                    if (label.isNotEmpty &&
                                        _labels[app.packageName] != label &&
                                        mounted) {
                                      setState(
                                        () => _labels[app.packageName] = label,
                                      );
                                    }
                                  },
                                  onTap: () => _selectApp(app),
                                );
                              },
                            ),
            ),
            // Subtle bottom status bar for background name indexing
            if (_hydrating)
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
                decoration: BoxDecoration(
                  color: cs.surfaceContainerLow,
                  border: Border(
                    top: BorderSide(
                      color: cs.outlineVariant.withValues(alpha: 0.4),
                    ),
                  ),
                ),
                child: Row(
                  children: [
                    const SizedBox(
                      width: 12,
                      height: 12,
                      child: CircularProgressIndicator(strokeWidth: 1.6),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      s.isEn
                          ? 'Indexing app names ($_hydrateDone/$_hydrateTotal)...'
                          : '正在缓存应用名称以支持中文/名称搜索（$_hydrateDone/$_hydrateTotal）...',
                      style: TextStyle(
                        fontSize: 11,
                        color: cs.onSurfaceVariant,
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

class _AppPickerTile extends ConsumerStatefulWidget {
  const _AppPickerTile({
    super.key,
    required this.serial,
    required this.app,
    required this.cachedLabel,
    required this.runningPids,
    required this.isSelected,
    required this.isForeground,
    required this.onLabelResolved,
    required this.onTap,
  });

  final String serial;
  final InstalledAppInfo app;
  final String? cachedLabel;
  final Set<int>? runningPids;
  final bool isSelected;
  final bool isForeground;
  final ValueChanged<String> onLabelResolved;
  final VoidCallback onTap;

  @override
  ConsumerState<_AppPickerTile> createState() => _AppPickerTileState();
}

class _AppPickerTileState extends ConsumerState<_AppPickerTile> {
  AppVisualInfo? _visual;
  bool _requested = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_requested) {
      _requested = true;
      _loadVisual();
    }
  }

  void _loadVisual() {
    final preferEnglish = AppStrings.of(context).isEn;
    final cache = ref.read(appIconCacheServiceProvider);
    final mem = cache.peekVisualMemory(
      widget.app.packageName,
      widget.app.apkPath,
      preferEnglish: preferEnglish,
    );
    if (mem != null) {
      _visual = mem;
      return;
    }
    unawaited(
      cache
          .getVisualInfo(
        serial: widget.serial,
        packageName: widget.app.packageName,
        apkPath: widget.app.apkPath,
        preferEnglish: preferEnglish,
      )
          .then((info) {
        if (!mounted) return;
        setState(() => _visual = info);
        if (info.label != null && info.label!.isNotEmpty) {
          widget.onLabelResolved(info.label!);
        }
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final cs = Theme.of(context).colorScheme;
    final label = _visual?.label ?? widget.cachedLabel;
    final hasLabel = label != null && label.isNotEmpty;
    final iconBytes = _visual?.iconBytes;
    final pids = widget.runningPids;
    final isRunning = pids != null && pids.isNotEmpty;

    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: widget.onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: widget.isSelected
              ? cs.primaryContainer.withValues(alpha: 0.45)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                width: 32,
                height: 32,
                child: iconBytes != null
                    ? Image.memory(
                        iconBytes,
                        width: 32,
                        height: 32,
                        fit: BoxFit.cover,
                        gaplessPlayback: true,
                      )
                    : Container(
                        color: cs.surfaceContainerHighest,
                        child: Icon(
                          widget.app.isSystem
                              ? Icons.android_rounded
                              : Icons.apps_rounded,
                          size: 18,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          hasLabel ? label : widget.app.packageName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: widget.isSelected
                                ? FontWeight.w700
                                : FontWeight.w600,
                            color: widget.isSelected ? cs.primary : cs.onSurface,
                          ),
                        ),
                      ),
                      if (widget.isForeground) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: cs.primaryContainer,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            s.isEn ? 'FG' : '前台',
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              color: cs.onPrimaryContainer,
                            ),
                          ),
                        ),
                      ],
                      if (widget.app.isSystem) ...[
                        const SizedBox(width: 5),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: cs.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            s.isEn ? 'SYS' : '系统',
                            style: TextStyle(
                              fontSize: 9.5,
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (hasLabel) ...[
                    const SizedBox(height: 1),
                    Text(
                      widget.app.packageName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.mono(
                        context,
                        fontSize: 11,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (isRunning)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.circle,
                      size: 6,
                      color: Color(0xFF10B981),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      pids.length == 1
                          ? 'PID ${pids.first}'
                          : '${pids.length} PIDs',
                      style: AppTypography.mono(
                        context,
                        fontSize: 10.5,
                        color: const Color(0xFF059669),
                      ),
                    ),
                  ],
                ),
              ),
            if (widget.isSelected) ...[
              const SizedBox(width: 6),
              Icon(Icons.check_rounded, size: 17, color: cs.primary),
            ],
          ],
        ),
      ),
    );
  }
}
