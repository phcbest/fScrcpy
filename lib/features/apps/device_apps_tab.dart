import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../../app/app_localizations.dart';
import '../../app/app_typography.dart';
import '../../app/providers.dart';
import '../../core/adb/apk_drop_resolver.dart';
import '../../core/adb/app_icon_cache_service.dart';
import '../../core/adb/device_apps_service.dart';
import '../../core/adb/models/adb_device.dart';
import '../../core/platform/desktop_file_drop_service.dart';

/// Application management tab:
/// - Lists user/system packages with real-time search
/// - Detects live foreground package & Activity
/// - Installs single APK, Split APKs (`install-multiple`), or batch APKs via
///   file picker or OS drag-and-drop
/// - Launch, force-stop, clear data, export APK (pure ADB sync), inspect, uninstall
class DeviceAppsTab extends ConsumerStatefulWidget {
  const DeviceAppsTab({
    super.key,
    required this.device,
    this.fileDropService,
    this.onOpenRemoteDirectory,
    this.isActiveTab = true,
  });

  final ManagedDevice device;
  final DesktopFileDropService? fileDropService;
  final ValueChanged<String>? onOpenRemoteDirectory;
  final bool isActiveTab;

  @override
  ConsumerState<DeviceAppsTab> createState() => _DeviceAppsTabState();
}

class _DeviceAppsTabState extends ConsumerState<DeviceAppsTab>
    with AutomaticKeepAliveClientMixin<DeviceAppsTab> {
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  bool get wantKeepAlive => true;

  AppPackageFilter _filter = AppPackageFilter.thirdParty;
  List<InstalledAppInfo> _packages = const <InstalledAppInfo>[];
  final Map<String, String> _resolvedLabels = <String, String>{};
  final Map<String, AppPackageDetails> _detailsCache =
      <String, AppPackageDetails>{};
  String? _fgPackage;
  String? _fgActivity;
  bool _loading = false;
  bool _installing = false;
  bool _isDragHovering = false;
  ApkHoverSummary? _hoverSummary;
  String? _busyMessage;
  String? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_refreshAll());
  }

  @override
  void didUpdateWidget(covariant DeviceAppsTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.device.serial != widget.device.serial) {
      _resolvedLabels.clear();
      _detailsCache.clear();
      unawaited(_refreshAll());
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _refreshAll() async {
    if (!widget.device.state.isReady) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    final svc = ref.read(deviceAppsServiceProvider);
    try {
      final results = await Future.wait<Object?>([
        svc.listPackages(widget.device.serial, filter: _filter),
        svc.detectForegroundComponent(widget.device.serial),
      ]);
      if (!mounted) return;
      final pkgs = results[0]! as List<InstalledAppInfo>;
      final fg = results[1]! as ({String? packageName, String? activity});
      setState(() {
        _packages = pkgs;
        _fgPackage = fg.packageName;
        _fgActivity = fg.activity;
      });
      _detailsCache.clear();
      unawaited(_preloadCachedLabels(pkgs));
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _preloadCachedLabels(List<InstalledAppInfo> pkgs) async {
    if (!mounted || pkgs.isEmpty) return;
    final preferEnglish = AppStrings.of(context).isEn;
    final labels = await ref.read(appIconCacheServiceProvider).preloadDiskLabels(
          pkgs.map((e) => (packageName: e.packageName, apkPath: e.apkPath)),
          preferEnglish: preferEnglish,
        );
    if (!mounted || labels.isEmpty) return;
    setState(() {
      _resolvedLabels.addAll(labels);
    });
  }

  void _recordResolvedLabel(String packageName, String? label) {
    if (label == null || label.isEmpty) return;
    if (_resolvedLabels[packageName] == label) return;
    _resolvedLabels[packageName] = label;
    if (_searchCtrl.text.trim().isNotEmpty && mounted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() {});
      });
    }
  }

  Future<void> _pickAndInstallApks() async {
    if (_installing) return;
    final files = await openFiles(
      acceptedTypeGroups: const [
        XTypeGroup(label: 'Android APK', extensions: ['apk']),
      ],
    );
    if (files.isEmpty || !mounted) return;
    final paths = files.map((f) => f.path).toList(growable: false);
    await _handleIncomingApkPaths(paths);
  }

  void _onDragStateChanged(bool hovering, List<String> previewPaths) {
    if (!mounted) return;
    setState(() {
      _isDragHovering = hovering;
      _hoverSummary =
          hovering ? ApkDropResolver.inspectHoverPaths(previewPaths) : null;
    });
  }

  Future<void> _handleIncomingApkPaths(List<String> rawPaths) async {
    final s = AppStrings.of(context);
    if (!widget.device.state.isReady) return;
    if (_installing) {
      _showSnack(
        s.isEn
            ? 'An APK installation is already in progress. Please wait.'
            : '当前正在安装 APK，请等待当前任务完成后再试。',
      );
      return;
    }

    final resolution = await ApkDropResolver.resolvePaths(rawPaths);
    if (!mounted) return;

    if (!resolution.hasApks) {
      _showSnack(
        s.isEn
            ? 'No installable .apk files found. Drop .apk file(s) or a folder containing APKs.'
            : '未找到可安装的 .apk 文件（支持拖入 .apk 或包含 APK 的文件夹）。',
      );
      return;
    }

    ApkInstallMode mode = ApkInstallMode.batchSequential;
    if (resolution.apkPaths.length > 1) {
      final selectedMode = await _confirmMultiApkInstall(resolution);
      if (selectedMode == null || !mounted) return;
      mode = selectedMode;
    }

    await _executeApkInstall(
      resolution.apkPaths,
      mode: mode,
      ignoredCount: resolution.ignoredPaths.length,
    );
  }

  Future<ApkInstallMode?> _confirmMultiApkInstall(
    ApkDropResolution resolution,
  ) async {
    final s = AppStrings.of(context);
    final sizes = <String, String>{};
    for (final path in resolution.apkPaths) {
      try {
        final bytes = await File(path).length();
        sizes[path] = _formatBytes(bytes);
      } catch (_) {
        sizes[path] = '-';
      }
    }
    if (!mounted) return null;

    var selectedMode = resolution.recommendedMode;
    return showDialog<ApkInstallMode>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final cs = Theme.of(ctx).colorScheme;
          final isSplit = selectedMode == ApkInstallMode.splitMultiple;
          return AlertDialog(
            title: Row(
              children: [
                Icon(Icons.install_mobile_rounded, size: 20, color: cs.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    s.isEn
                        ? 'Install ${resolution.apkPaths.length} APK Files'
                        : '安装 ${resolution.apkPaths.length} 个 APK 文件',
                  ),
                ),
              ],
            ),
            content: SizedBox(
              width: 520,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SegmentedButton<ApkInstallMode>(
                    segments: [
                      ButtonSegment<ApkInstallMode>(
                        value: ApkInstallMode.batchSequential,
                        icon: const Icon(Icons.layers_outlined, size: 16),
                        label: Text(
                          s.isEn
                              ? 'Batch (${resolution.recommendedMode == ApkInstallMode.batchSequential ? "Recommended" : "Independent"})'
                              : '逐个批量安装${resolution.recommendedMode == ApkInstallMode.batchSequential ? "（推荐）" : ""}',
                        ),
                      ),
                      ButtonSegment<ApkInstallMode>(
                        value: ApkInstallMode.splitMultiple,
                        icon: const Icon(Icons.extension_outlined, size: 16),
                        label: Text(
                          s.isEn
                              ? 'Split APKs (${resolution.recommendedMode == ApkInstallMode.splitMultiple ? "Recommended" : "Single App"})'
                              : 'Split APKs 合并安装${resolution.recommendedMode == ApkInstallMode.splitMultiple ? "（推荐）" : ""}',
                        ),
                      ),
                    ],
                    selected: <ApkInstallMode>{selectedMode},
                    onSelectionChanged: (sel) {
                      if (sel.isEmpty) return;
                      setDialogState(() => selectedMode = sel.first);
                    },
                  ),
                  const SizedBox(height: 8),
                  Text(
                    isSplit
                        ? (s.isEn
                            ? 'Uses `adb install-multiple -r -d` to install all splits as one app.'
                            : '使用 `adb install-multiple -r -d` 将所有分包合并安装为同一个应用。')
                        : (s.isEn
                            ? 'Uses `adb install -r -d` to install each APK sequentially.'
                            : '使用 `adb install -r -d` 按顺序逐个安装独立应用，单个失败不影响其余包。'),
                    style: TextStyle(
                      fontSize: 12,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                  if (resolution.ignoredPaths.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      s.isEn
                          ? 'Ignored ${resolution.ignoredPaths.length} non-APK item(s).'
                          : '已自动忽略 ${resolution.ignoredPaths.length} 个非 APK 文件/空目录。',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: cs.tertiary,
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    constraints: const BoxConstraints(maxHeight: 200),
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: cs.surfaceContainerLowest,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: cs.outlineVariant),
                    ),
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: resolution.apkPaths.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 4),
                      itemBuilder: (ctx, index) {
                        final path = resolution.apkPaths[index];
                        return Row(
                          children: [
                            Icon(
                              Icons.android_rounded,
                              size: 15,
                              color: cs.primary,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                p.basename(path),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.mono(ctx, fontSize: 12),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              sizes[path] ?? '-',
                              style: TextStyle(
                                fontSize: 11,
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(null),
                child: Text(s.cancel),
              ),
              FilledButton.icon(
                onPressed: () => Navigator.of(ctx).pop(selectedMode),
                icon: const Icon(Icons.install_mobile_rounded, size: 16),
                label: Text(s.isEn ? 'Start Install' : '开始安装'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _executeApkInstall(
    List<String> apkPaths, {
    required ApkInstallMode mode,
    int ignoredCount = 0,
  }) async {
    final s = AppStrings.of(context);
    final svc = ref.read(deviceAppsServiceProvider);
    final serial = widget.device.serial;

    setState(() {
      _installing = true;
      _error = null;
      _busyMessage = apkPaths.length == 1
          ? (s.isEn
              ? 'Installing ${p.basename(apkPaths.first)}...'
              : '正在安装 ${p.basename(apkPaths.first)}...')
          : mode == ApkInstallMode.splitMultiple
              ? (s.isEn
                  ? 'Installing ${apkPaths.length} Split APKs...'
                  : '正在合并安装 ${apkPaths.length} 个 Split APK 文件...')
              : (s.isEn
                  ? 'Installing (1/${apkPaths.length}): ${p.basename(apkPaths.first)}...'
                  : '正在批量安装 (1/${apkPaths.length})：${p.basename(apkPaths.first)}...');
    });

    final failures = <({String name, String error})>[];
    var succeeded = 0;

    try {
      void updateInstallProgress(String label, ApkInstallProgress prog) {
        if (!mounted) return;
        if (prog.stage == ApkInstallStage.installing) {
          setState(() {
            _busyMessage = s.isEn
                ? 'Verifying & installing $label (confirm on phone if prompted)...'
                : '正在校验并安装 $label（如手机弹窗请点击允许）...';
          });
          return;
        }
        final pct = (prog.fraction * 100).round();
        final speed = prog.bytesPerSecond >= 1024 * 1024
            ? ' · ${(prog.bytesPerSecond / (1024 * 1024)).toStringAsFixed(1)} MB/s'
            : (prog.bytesPerSecond >= 1024
                ? ' · ${(prog.bytesPerSecond / 1024).toStringAsFixed(0)} KB/s'
                : '');
        setState(() {
          _busyMessage = s.isEn
              ? 'Streaming $label · $pct% (${_formatBytes(prog.sentBytes)}/${_formatBytes(prog.totalBytes)}$speed)'
              : '正在推送 $label · $pct%（${_formatBytes(prog.sentBytes)}/${_formatBytes(prog.totalBytes)}$speed）';
        });
      }

      if (apkPaths.length == 1 || mode == ApkInstallMode.splitMultiple) {
        final label = apkPaths.length == 1
            ? p.basename(apkPaths.first)
            : '${apkPaths.length} Split APKs';
        var lastUiMs = 0;
        try {
          await svc.installApks(
            serial,
            apkPaths,
            onProgress: (prog) {
              final now = DateTime.now().millisecondsSinceEpoch;
              if (prog.stage == ApkInstallStage.streaming &&
                  now - lastUiMs < 80 &&
                  prog.sentBytes < prog.totalBytes) {
                return;
              }
              lastUiMs = now;
              updateInstallProgress(label, prog);
            },
          );
          succeeded = apkPaths.length;
        } catch (e) {
          failures.add((
            name: label,
            error: e.toString(),
          ));
        }
      } else {
        for (var i = 0; i < apkPaths.length; i++) {
          final path = apkPaths[i];
          final name = p.basename(path);
          final label = '(${i + 1}/${apkPaths.length}) $name';
          var lastUiMs = 0;
          if (mounted) {
            setState(() {
              _busyMessage = s.isEn
                  ? 'Streaming $label...'
                  : '正在推送 $label...';
            });
          }
          try {
            await svc.installApks(
              serial,
              <String>[path],
              onProgress: (prog) {
                final now = DateTime.now().millisecondsSinceEpoch;
                if (prog.stage == ApkInstallStage.streaming &&
                    now - lastUiMs < 80 &&
                    prog.sentBytes < prog.totalBytes) {
                  return;
                }
                lastUiMs = now;
                updateInstallProgress(label, prog);
              },
            );
            succeeded++;
          } catch (e) {
            failures.add((name: name, error: e.toString()));
          }
        }
      }

      if (!mounted) return;
      final ignoredNote = ignoredCount > 0
          ? (s.isEn
              ? ' (ignored $ignoredCount non-APK)'
              : '（已忽略 $ignoredCount 个非 APK）')
          : '';

      if (failures.isEmpty) {
        _showSnack(
          apkPaths.length == 1
              ? (s.isEn
                  ? 'Installed ${p.basename(apkPaths.first)} successfully!$ignoredNote'
                  : '已成功安装 ${p.basename(apkPaths.first)}！$ignoredNote')
              : mode == ApkInstallMode.splitMultiple
                  ? (s.isEn
                      ? 'Installed ${apkPaths.length} Split APKs successfully!$ignoredNote'
                      : 'Split APKs 合并安装成功（共 ${apkPaths.length} 个分包）！$ignoredNote')
                  : (s.isEn
                      ? 'Batch install finished: $succeeded APK(s) installed!$ignoredNote'
                      : '批量安装完成：成功安装 $succeeded 个 APK！$ignoredNote'),
        );
      } else {
        _showSnack(
          s.isEn
              ? 'Install finished: $succeeded succeeded, ${failures.length} failed.'
              : '安装完成：成功 $succeeded 个，失败 ${failures.length} 个。',
        );
        unawaited(_showInstallFailuresDialog(failures));
      }

      if (succeeded > 0) {
        await _refreshAll();
      }
    } finally {
      if (mounted) {
        setState(() {
          _installing = false;
          _busyMessage = null;
        });
      }
    }
  }

  Future<void> _showInstallFailuresDialog(
    List<({String name, String error})> failures,
  ) async {
    if (!mounted) return;
    final s = AppStrings.of(context);
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            Icon(
              Icons.error_outline_rounded,
              size: 20,
              color: Theme.of(ctx).colorScheme.error,
            ),
            const SizedBox(width: 8),
            Text(s.isEn ? 'APK Install Errors' : 'APK 安装失败详情'),
          ],
        ),
        content: SizedBox(
          width: 520,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final f in failures) ...[
                  Text(
                    f.name,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(8),
                    margin: const EdgeInsets.only(bottom: 10),
                    decoration: BoxDecoration(
                      color: Theme.of(ctx).colorScheme.surfaceContainerLowest,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: SelectableText(
                      f.error,
                      style: AppTypography.mono(ctx, fontSize: 11.5),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(s.close),
          ),
        ],
      ),
    );
  }

  static String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  Future<void> _exportApk(InstalledAppInfo app) async {
    final s = AppStrings.of(context);
    final loc = await getSaveLocation(
      suggestedName: '${app.packageName}.apk',
      acceptedTypeGroups: const [
        XTypeGroup(label: 'Android APK', extensions: ['apk']),
      ],
    );
    if (loc == null || !mounted) return;

    setState(() {
      _busyMessage = s.isEn
          ? 'Exporting ${app.packageName}.apk...'
          : '正在导出 ${app.packageName}.apk...';
    });
    try {
      final bytes = await ref.read(adbSyncClientProvider).pullFile(
            serial: widget.device.serial,
            remotePath: app.apkPath,
            localPath: loc.path,
          );
      if (!mounted) return;
      final mb = (bytes / (1024 * 1024)).toStringAsFixed(2);
      _showSnack(
        s.isEn
            ? 'Exported ${app.packageName}.apk ($mb MB)'
            : '导出成功：${app.packageName}.apk（$mb MB）',
      );
    } catch (e) {
      if (!mounted) return;
      _showSnack(s.isEn ? 'Export failed: $e' : '导出失败：$e');
    } finally {
      if (mounted) setState(() => _busyMessage = null);
    }
  }

  void _openAppDirectory(String packageName, {required bool internal}) {
    final target = internal
        ? '/data/data/$packageName'
        : '/sdcard/Android/data/$packageName';
    widget.onOpenRemoteDirectory?.call(target);
  }

  Future<void> _inspectApp(InstalledAppInfo app) async {
    final s = AppStrings.of(context);
    final preferEn = s.isEn;
    final cacheKey = '${app.packageName}|${app.apkPath}';
    final cachedVisual = ref.read(appIconCacheServiceProvider).peekVisualMemory(
          app.packageName,
          app.apkPath,
          preferEnglish: preferEn,
        );
    final displayLabel = cachedVisual?.label ?? _resolvedLabels[app.packageName];

    await showDialog<void>(
      context: context,
      builder: (_) => _AppDetailsDialog(
        serial: widget.device.serial,
        app: app,
        displayLabel: displayLabel,
        preferEnglish: preferEn,
        initialDetails: _detailsCache[cacheKey],
        onOpenDirectory: widget.onOpenRemoteDirectory == null
            ? null
            : (internal) =>
                _openAppDirectory(app.packageName, internal: internal),
        onSetRuntimePermission: (perm, granted) => ref
            .read(deviceAppsServiceProvider)
            .setRuntimePermission(
              widget.device.serial,
              packageName: app.packageName,
              permission: perm,
              granted: granted,
            ),
        onDetailsUpdated: (updated) {
          _detailsCache[cacheKey] = updated;
        },
        loadDetails: () async {
          final loaded = await ref
              .read(deviceAppsServiceProvider)
              .inspectPackageDetails(
                widget.device.serial,
                app.packageName,
                knownApkPath: app.apkPath,
              );
          _detailsCache[cacheKey] = loaded;
          return loaded;
        },
      ),
    );
  }

  Future<void> _confirmAndClearData(String pkg) async {
    final s = AppStrings.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.isEn ? 'Clear App Data' : '清除应用数据'),
        content: Text(
          s.isEn
              ? 'Clear all local storage and cache for "$pkg"?'
              : '确定清除应用 "$pkg" 的全部本地数据与缓存吗？',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(s.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(s.isEn ? 'Clear Data' : '确认清除'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await ref
          .read(deviceAppsServiceProvider)
          .clearAppData(widget.device.serial, pkg);
      _showSnack(s.isEn ? 'Cleared data for $pkg' : '已清除 $pkg 应用数据');
    } catch (e) {
      _showSnack(e.toString());
    }
  }

  Future<void> _confirmAndUninstall(String pkg) async {
    final s = AppStrings.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.isEn ? 'Uninstall App' : '卸载应用'),
        content: Text(
          s.isEn
              ? 'Uninstall "$pkg" from ${widget.device.displayName}?'
              : '确定从设备 ${widget.device.displayName} 卸载 "$pkg" 吗？',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(s.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
              foregroundColor: Theme.of(ctx).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(s.isEn ? 'Uninstall' : '确认卸载'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await ref
          .read(deviceAppsServiceProvider)
          .uninstallApp(widget.device.serial, pkg);
      _showSnack(s.isEn ? 'Uninstalled $pkg' : '已卸载 $pkg');
      await _refreshAll();
    } catch (e) {
      _showSnack(e.toString());
    }
  }

  Future<void> _launchPackage(String pkg) async {
    final s = AppStrings.of(context);
    try {
      await ref
          .read(deviceAppsServiceProvider)
          .launchApp(widget.device.serial, pkg);
      _showSnack(s.isEn ? 'Launched $pkg' : '已启动 $pkg');
    } catch (e) {
      _showSnack(e.toString());
    }
  }

  Future<void> _forceStopPackage(String pkg) async {
    final s = AppStrings.of(context);
    try {
      await ref
          .read(deviceAppsServiceProvider)
          .forceStopApp(widget.device.serial, pkg);
      _showSnack(s.isEn ? 'Force-stopped $pkg' : '已强行停止 $pkg');
    } catch (e) {
      _showSnack(e.toString());
    }
  }

  Widget _buildListView(
    List<InstalledAppInfo> filtered,
    AppStrings s,
    ColorScheme colorScheme,
  ) {
    return ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      itemCount: filtered.length,
      separatorBuilder: (_, _) => const SizedBox(height: 6),
      itemBuilder: (context, index) {
        final app = filtered[index];
        final isFg = app.packageName == _fgPackage;
        return _AppVisualEntry(
          key: ValueKey(
            'list|${widget.device.serial}|${app.packageName}|${app.apkPath}|${s.isEn}',
          ),
          serial: widget.device.serial,
          packageName: app.packageName,
          apkPath: app.apkPath,
          preferEnglish: s.isEn,
          onLabelResolved: (label) =>
              _recordResolvedLabel(app.packageName, label),
          builder: (context, visual) {
            final appLabel = visual?.label ?? _resolvedLabels[app.packageName];
            final hasLabel = appLabel != null && appLabel.isNotEmpty;
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: isFg
                    ? colorScheme.primaryContainer.withValues(alpha: 0.22)
                    : colorScheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: isFg
                      ? colorScheme.primary.withValues(alpha: 0.5)
                      : colorScheme.outlineVariant,
                ),
              ),
              child: Row(
                children: [
                  _AppIconBox(
                    bytes: visual?.iconBytes,
                    isSystem: app.isSystem,
                    size: 38,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: hasLabel
                                  ? Text(
                                      appLabel,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    )
                                  : SelectableText(
                                      app.packageName,
                                      style: AppTypography.mono(
                                        context,
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                            ),
                            if (isFg) ...[
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 1,
                                ),
                                decoration: BoxDecoration(
                                  color: colorScheme.primary,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  s.isEn ? 'TOP' : '前台',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: colorScheme.onPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 2),
                        Tooltip(
                          message: app.apkPath,
                          waitDuration: const Duration(milliseconds: 450),
                          child: hasLabel
                              ? SelectableText(
                                  app.packageName,
                                  style: AppTypography.mono(
                                    context,
                                    fontSize: 11.5,
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                )
                              : Text(
                                  app.apkPath,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: s.isEn ? 'Launch App' : '启动应用',
                    icon: const Icon(Icons.play_arrow_rounded, size: 19),
                    onPressed: () => _launchPackage(app.packageName),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: s.isEn ? 'Force Stop' : '强行停止',
                    icon: const Icon(Icons.stop_circle_outlined, size: 18),
                    onPressed: () => _forceStopPackage(app.packageName),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: s.isEn ? 'Clear Data' : '清除数据',
                    icon: const Icon(Icons.cleaning_services_outlined, size: 17),
                    onPressed: () => _confirmAndClearData(app.packageName),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: s.isEn ? 'Export APK' : '导出 APK',
                    icon: const Icon(Icons.download_rounded, size: 18),
                    onPressed: () => _exportApk(app),
                  ),
                  if (widget.onOpenRemoteDirectory != null)
                    PopupMenuButton<bool>(
                      tooltip: s.isEn ? 'Open App Directory' : '打开应用目录',
                      icon: const Icon(Icons.folder_open_rounded, size: 18),
                      padding: EdgeInsets.zero,
                      onSelected: (internal) => _openAppDirectory(
                        app.packageName,
                        internal: internal,
                      ),
                      itemBuilder: (ctx) => [
                        PopupMenuItem<bool>(
                          value: false,
                          child: Row(
                            children: [
                              const Icon(Icons.sd_storage_outlined, size: 16),
                              const SizedBox(width: 8),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    s.isEn ? 'External Data Dir' : '外部私有目录',
                                    style: const TextStyle(fontSize: 13),
                                  ),
                                  Text(
                                    '/sdcard/Android/data/${app.packageName}',
                                    style: AppTypography.mono(
                                      ctx,
                                      fontSize: 10.5,
                                      color: Theme.of(ctx)
                                          .colorScheme
                                          .onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        PopupMenuItem<bool>(
                          value: true,
                          child: Row(
                            children: [
                              const Icon(Icons.lock_open_outlined, size: 16),
                              const SizedBox(width: 8),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    s.isEn
                                        ? 'Internal Data Dir (Debug / Root)'
                                        : '内部私有目录（Debug / Root）',
                                    style: const TextStyle(fontSize: 13),
                                  ),
                                  Text(
                                    '/data/data/${app.packageName}',
                                    style: AppTypography.mono(
                                      ctx,
                                      fontSize: 10.5,
                                      color: Theme.of(ctx)
                                          .colorScheme
                                          .onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: s.isEn ? 'Package Info' : '应用详情',
                    icon: const Icon(Icons.info_outline_rounded, size: 18),
                    onPressed: () => _inspectApp(app),
                  ),
                  if (!app.isSystem)
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: s.isEn ? 'Uninstall' : '卸载',
                      icon: Icon(
                        Icons.delete_outline_rounded,
                        size: 18,
                        color: colorScheme.error,
                      ),
                      onPressed: () => _confirmAndUninstall(app.packageName),
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildGridView(
    List<InstalledAppInfo> filtered,
    AppStrings s,
    ColorScheme colorScheme,
  ) {
    return GridView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 248,
        mainAxisExtent: 140,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
      ),
      itemCount: filtered.length,
      itemBuilder: (context, index) {
        final app = filtered[index];
        final isFg = app.packageName == _fgPackage;
        return _AppVisualEntry(
          key: ValueKey(
            'grid|${widget.device.serial}|${app.packageName}|${app.apkPath}|${s.isEn}',
          ),
          serial: widget.device.serial,
          packageName: app.packageName,
          apkPath: app.apkPath,
          preferEnglish: s.isEn,
          onLabelResolved: (label) =>
              _recordResolvedLabel(app.packageName, label),
          builder: (context, visual) {
            final appLabel = visual?.label ?? _resolvedLabels[app.packageName];
            final hasLabel = appLabel != null && appLabel.isNotEmpty;
            return Material(
              color: isFg
                  ? colorScheme.primaryContainer.withValues(alpha: 0.24)
                  : colorScheme.surfaceContainerLow,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(
                  color: isFg
                      ? colorScheme.primary.withValues(alpha: 0.55)
                      : colorScheme.outlineVariant,
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () => _inspectApp(app),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _AppIconBox(
                              bytes: visual?.iconBytes,
                              isSystem: app.isSystem,
                              size: 46,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Tooltip(
                                    message: hasLabel
                                        ? '$appLabel\n${app.packageName}\n${app.apkPath}'
                                        : '${app.packageName}\n${app.apkPath}',
                                    waitDuration:
                                        const Duration(milliseconds: 400),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          hasLabel ? appLabel : app.packageName,
                                          maxLines: hasLabel ? 1 : 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: hasLabel
                                              ? const TextStyle(
                                                  fontSize: 13.5,
                                                  fontWeight: FontWeight.w700,
                                                )
                                              : AppTypography.mono(
                                                  context,
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                        ),
                                        if (hasLabel) ...[
                                          const SizedBox(height: 2),
                                          Text(
                                            app.packageName,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: AppTypography.mono(
                                              context,
                                              fontSize: 11,
                                              color:
                                                  colorScheme.onSurfaceVariant,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                  const Spacer(),
                                  Row(
                                    children: [
                                      if (isFg)
                                        Container(
                                          margin:
                                              const EdgeInsets.only(right: 6),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 1.5,
                                          ),
                                          decoration: BoxDecoration(
                                            color: colorScheme.primary,
                                            borderRadius:
                                                BorderRadius.circular(4),
                                          ),
                                          child: Text(
                                            s.isEn ? 'TOP' : '前台',
                                            style: TextStyle(
                                              fontSize: 9.5,
                                              fontWeight: FontWeight.w700,
                                              color: colorScheme.onPrimary,
                                            ),
                                          ),
                                        ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 1.5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: colorScheme
                                              .surfaceContainerHighest,
                                          borderRadius:
                                              BorderRadius.circular(4),
                                        ),
                                        child: Text(
                                          app.isSystem
                                              ? (s.isEn ? 'System' : '系统')
                                              : (s.isEn ? 'User' : '用户'),
                                          style: TextStyle(
                                            fontSize: 9.5,
                                            color: colorScheme.onSurfaceVariant,
                                          ),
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
                    ),
                  ),
                  Divider(
                    height: 1,
                    color: colorScheme.outlineVariant.withValues(alpha: 0.65),
                  ),
                  SizedBox(
                    height: 36,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            tooltip: s.isEn ? 'Launch App' : '启动应用',
                            icon:
                                const Icon(Icons.play_arrow_rounded, size: 18),
                            onPressed: () => _launchPackage(app.packageName),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            tooltip: s.isEn ? 'Force Stop' : '强行停止',
                            icon: const Icon(
                              Icons.stop_circle_outlined,
                              size: 17,
                            ),
                            onPressed: () => _forceStopPackage(app.packageName),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            tooltip: s.isEn ? 'Export APK' : '导出 APK',
                            icon: const Icon(Icons.download_rounded, size: 17),
                            onPressed: () => _exportApk(app),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            tooltip: s.isEn ? 'Package Info' : '应用详情',
                            icon: const Icon(
                              Icons.info_outline_rounded,
                              size: 17,
                            ),
                            onPressed: () => _inspectApp(app),
                          ),
                          PopupMenuButton<String>(
                            tooltip: s.isEn ? 'More actions' : '更多操作',
                            icon:
                                const Icon(Icons.more_horiz_rounded, size: 18),
                            padding: EdgeInsets.zero,
                            onSelected: (action) {
                              switch (action) {
                                case 'ext_dir':
                                  _openAppDirectory(
                                    app.packageName,
                                    internal: false,
                                  );
                                case 'int_dir':
                                  _openAppDirectory(
                                    app.packageName,
                                    internal: true,
                                  );
                                case 'copy':
                                  Clipboard.setData(
                                    ClipboardData(text: app.packageName),
                                  );
                                  _showSnack(s.isEn ? 'Copied' : '已复制包名');
                                case 'clear':
                                  unawaited(
                                    _confirmAndClearData(app.packageName),
                                  );
                                case 'uninstall':
                                  unawaited(
                                    _confirmAndUninstall(app.packageName),
                                  );
                              }
                            },
                            itemBuilder: (ctx) => [
                              if (widget.onOpenRemoteDirectory != null) ...[
                                PopupMenuItem<String>(
                                  value: 'ext_dir',
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.sd_storage_outlined,
                                        size: 16,
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        s.isEn ? 'External Data Dir' : '打开外部目录',
                                      ),
                                    ],
                                  ),
                                ),
                                PopupMenuItem<String>(
                                  value: 'int_dir',
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.lock_open_outlined,
                                        size: 16,
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        s.isEn
                                            ? 'Internal Dir (Debug/Root)'
                                            : '打开内部目录（Debug/Root）',
                                      ),
                                    ],
                                  ),
                                ),
                                const PopupMenuDivider(),
                              ],
                              PopupMenuItem<String>(
                                value: 'copy',
                                child: Row(
                                  children: [
                                    const Icon(Icons.copy_rounded, size: 16),
                                    const SizedBox(width: 8),
                                    Text(s.isEn ? 'Copy Package' : '复制包名'),
                                  ],
                                ),
                              ),
                              PopupMenuItem<String>(
                                value: 'clear',
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.cleaning_services_outlined,
                                      size: 16,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(s.isEn ? 'Clear Data' : '清除数据'),
                                  ],
                                ),
                              ),
                              if (!app.isSystem)
                                PopupMenuItem<String>(
                                  value: 'uninstall',
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.delete_outline_rounded,
                                        size: 16,
                                        color: Theme.of(ctx).colorScheme.error,
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        s.isEn ? 'Uninstall' : '卸载应用',
                                        style: TextStyle(
                                          color:
                                              Theme.of(ctx).colorScheme.error,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), duration: const Duration(seconds: 3)),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final s = AppStrings.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final isGridView = ref.watch(
      appSettingsProvider.select((v) => v.asData?.value.appsGridView ?? false),
    );
    if (!widget.device.state.isReady) {
      return Center(
        child: Text(
          s.isEn
              ? 'Device is not ready (${widget.device.state.label}).'
              : '设备当前未就绪（${widget.device.state.label}），连接恢复后可管理应用。',
          style: TextStyle(color: colorScheme.onSurfaceVariant),
        ),
      );
    }

    final query = _searchCtrl.text.trim().toLowerCase();
    final filtered = query.isEmpty
        ? _packages
        : _packages
            .where(
              (a) =>
                  (_resolvedLabels[a.packageName]
                          ?.toLowerCase()
                          .contains(query) ??
                      false) ||
                  a.packageName.toLowerCase().contains(query) ||
                  a.apkPath.toLowerCase().contains(query),
            )
            .toList(growable: false);

    return DesktopFileDropZone(
      service: widget.fileDropService,
      enabled: widget.device.state.isReady && widget.isActiveTab,
      onDragStateChanged: _onDragStateChanged,
      onFilesDropped: (paths) => unawaited(_handleIncomingApkPaths(paths)),
      child: Stack(
        children: [
          Column(
            children: [
              // Top action bar
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _searchCtrl,
                            decoration: InputDecoration(
                              prefixIcon:
                                  const Icon(Icons.search_rounded, size: 18),
                              hintText: s.isEn
                                  ? 'Search app name, package or APK path (${filtered.length}/${_packages.length})...'
                                  : '搜索应用名称、包名或 APK 路径（${filtered.length}/${_packages.length}）...',
                              border: const OutlineInputBorder(),
                              isDense: true,
                              suffixIcon: _searchCtrl.text.isEmpty
                                  ? null
                                  : IconButton(
                                      icon: const Icon(
                                        Icons.clear_rounded,
                                        size: 16,
                                      ),
                                      onPressed: () {
                                        _searchCtrl.clear();
                                        setState(() {});
                                      },
                                    ),
                            ),
                            onChanged: (_) => setState(() {}),
                          ),
                        ),
                        const SizedBox(width: 10),
                        SegmentedButton<AppPackageFilter>(
                          style: const ButtonStyle(
                            visualDensity: VisualDensity.compact,
                          ),
                          segments: [
                            ButtonSegment(
                              value: AppPackageFilter.thirdParty,
                              label: Text(s.isEn ? 'User' : '用户应用'),
                            ),
                            ButtonSegment(
                              value: AppPackageFilter.system,
                              label: Text(s.isEn ? 'System' : '系统应用'),
                            ),
                            ButtonSegment(
                              value: AppPackageFilter.all,
                              label: Text(s.isEn ? 'All' : '全部'),
                            ),
                          ],
                          selected: <AppPackageFilter>{_filter},
                          onSelectionChanged: (sel) {
                            if (sel.isEmpty) return;
                            setState(() => _filter = sel.first);
                            unawaited(_refreshAll());
                          },
                        ),
                        const SizedBox(width: 8),
                        SegmentedButton<bool>(
                          showSelectedIcon: false,
                          style: const ButtonStyle(
                            visualDensity: VisualDensity.compact,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          segments: [
                            ButtonSegment<bool>(
                              value: false,
                              icon: Tooltip(
                                message: s.isEn ? 'List view' : '列表布局',
                                child: const Icon(
                                  Icons.view_list_rounded,
                                  size: 17,
                                ),
                              ),
                            ),
                            ButtonSegment<bool>(
                              value: true,
                              icon: Tooltip(
                                message: s.isEn ? 'Grid view' : '网格布局',
                                child: const Icon(
                                  Icons.grid_view_rounded,
                                  size: 17,
                                ),
                              ),
                            ),
                          ],
                          selected: <bool>{isGridView},
                          onSelectionChanged: (sel) {
                            if (sel.isEmpty) return;
                            unawaited(
                              ref
                                  .read(appSettingsProvider.notifier)
                                  .setAppsGridView(sel.first),
                            );
                          },
                        ),
                        const SizedBox(width: 10),
                        Tooltip(
                          message: s.isEn
                              ? 'Pick or drag-and-drop .apk / Split APKs anywhere onto this tab'
                              : '点击选择或直接拖拽 .apk / Split APKs 到此页面安装',
                          child: FilledButton.icon(
                            onPressed:
                                _installing ? null : _pickAndInstallApks,
                            icon: _installing
                                ? const SizedBox(
                                    width: 14,
                                    height: 14,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(
                                    Icons.install_mobile_rounded,
                                    size: 17,
                                  ),
                            label: Text(s.isEn ? 'Install APK' : '安装 APK'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          tooltip: s.isEn ? 'Refresh' : '刷新列表',
                          onPressed: _loading ? null : _refreshAll,
                          icon: const Icon(Icons.refresh_rounded, size: 20),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: _installing ? null : _pickAndInstallApks,
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: colorScheme.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: colorScheme.outlineVariant
                                .withValues(alpha: 0.8),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.file_upload_outlined,
                              size: 15,
                              color: colorScheme.primary,
                            ),
                            const SizedBox(width: 7),
                            Expanded(
                              child: Text(
                                s.isEn
                                    ? 'Drag & drop .apk files, Split APKs, or an APK folder anywhere here to install'
                                    : '支持直接拖拽 .apk、Split APKs 或 APK 文件夹到此页面任意位置快速安装',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              s.isEn ? 'Browse...' : '选择文件',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: colorScheme.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
              if (_fgPackage != null) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.primaryContainer.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(
                      color: colorScheme.primary.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.bolt_rounded,
                        size: 16,
                        color: colorScheme.primary,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        s.isEn ? 'Foreground: ' : '当前前台：',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: colorScheme.primary,
                        ),
                      ),
                      Expanded(
                        child: Text(
                          _fgActivity ?? _fgPackage!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.mono(context, fontSize: 12),
                        ),
                      ),
                      TextButton(
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                        ),
                        onPressed: () {
                          Clipboard.setData(
                            ClipboardData(text: _fgActivity ?? _fgPackage!),
                          );
                          _showSnack(s.isEn ? 'Copied' : '已复制');
                        },
                        child: Text(s.isEn ? 'Copy' : '复制'),
                      ),
                      TextButton(
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                        ),
                        onPressed: () => _forceStopPackage(_fgPackage!),
                        child: Text(s.isEn ? 'Force Stop' : '强停'),
                      ),
                      TextButton(
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                        ),
                        onPressed: () => _confirmAndClearData(_fgPackage!),
                        child: Text(s.isEn ? 'Clear Data' : '清数据'),
                      ),
                    ],
                  ),
                ),
              ],
              if (_busyMessage != null) ...[
                const SizedBox(height: 8),
                LinearProgressIndicator(minHeight: 2.5),
                const SizedBox(height: 4),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    _busyMessage!,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    _error!,
                    style: TextStyle(fontSize: 12, color: colorScheme.error),
                  ),
                ),
              ],
            ],
          ),
        ),
        const Divider(height: 1),
        // Package list or grid
        Expanded(
          child: _loading && _packages.isEmpty
              ? const Center(child: CircularProgressIndicator())
              : filtered.isEmpty
                  ? Center(
                      child: Text(
                        s.isEn ? 'No matching packages' : '没有匹配的应用包',
                        style: TextStyle(color: colorScheme.onSurfaceVariant),
                      ),
                    )
                  : isGridView
                      ? _buildGridView(filtered, s, colorScheme)
                      : _buildListView(filtered, s, colorScheme),
              ),
            ],
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 140),
                switchInCurve: Curves.easeOut,
                switchOutCurve: Curves.easeIn,
                child: _isDragHovering
                    ? _ApkDragOverlay(
                        key: const ValueKey('apk-drag-overlay'),
                        summary: _hoverSummary,
                        isInstalling: _installing,
                      )
                    : const SizedBox.shrink(
                        key: ValueKey('apk-drag-empty'),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ApkDragOverlay extends StatelessWidget {
  const _ApkDragOverlay({
    super.key,
    required this.summary,
    required this.isInstalling,
  });

  final ApkHoverSummary? summary;
  final bool isInstalling;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final cs = Theme.of(context).colorScheme;
    final canAccept = !isInstalling && (summary?.canAccept ?? true);

    final Color accent;
    final IconData icon;
    final String title;
    final String subtitle;

    if (isInstalling) {
      accent = cs.tertiary;
      icon = Icons.hourglass_top_rounded;
      title = s.isEn
          ? 'Installation in progress'
          : '正在安装 APK，请稍候';
      subtitle = s.isEn
          ? 'Wait for the active install to finish before dropping new files.'
          : '请等待当前安装完成后再拖入新的安装包。';
    } else if (!canAccept) {
      accent = cs.error;
      icon = Icons.block_rounded;
      title = s.isEn
          ? 'Unsupported file type'
          : '不支持的文件类型';
      subtitle = s.isEn
          ? 'Drop .apk file(s) or a folder containing .apk files.'
          : '仅支持 .apk 文件或包含 .apk 的文件夹。';
    } else {
      accent = cs.primary;
      icon = Icons.install_mobile_rounded;
      final sum = summary;
      if (sum == null || sum.isUnknownBeforeDrop) {
        title = s.isEn
            ? 'Drop to install APK'
            : '松手即可安装 APK';
        subtitle = s.isEn
            ? 'Supports single APK, Split APKs, batch APKs, or APK folders.'
            : '支持单包安装、Split APKs 合并安装、多包批量安装与文件夹扫描。';
      } else if (sum.apkCount == 1 && sum.directoryCount == 0) {
        title = s.isEn
            ? 'Drop to install ${sum.firstApkName}'
            : '松手安装 ${sum.firstApkName}';
        subtitle = sum.otherCount > 0
            ? (s.isEn
                ? '${sum.otherCount} non-APK file(s) will be ignored automatically.'
                : '将自动忽略一起拖入的 ${sum.otherCount} 个非 APK 文件。')
            : (s.isEn
                ? 'Installs immediately with overwrite & downgrade (-r -d).'
                : '松手后立即开始安装（自动启用覆写与降级参数 -r -d）。');
      } else if (sum.apkCount > 1 && sum.directoryCount == 0) {
        title = s.isEn
            ? 'Drop to install ${sum.apkCount} APK files'
            : '松手安装 ${sum.apkCount} 个 APK 文件';
        subtitle = s.isEn
            ? 'Auto-detects Split APKs vs batch sequential install.'
            : '松手后自动识别 Split APKs 合并安装或逐个批量安装。';
      } else if (sum.apkCount == 0 && sum.directoryCount > 0) {
        title = s.isEn
            ? 'Drop to scan ${sum.directoryCount} folder(s) for APKs'
            : '松手扫描 ${sum.directoryCount} 个文件夹中的 APK';
        subtitle = s.isEn
            ? 'Automatically discovers .apk files inside the dropped folder(s).'
            : '自动扫描目录内所有 .apk 文件并准备安装。';
      } else {
        title = s.isEn
            ? 'Drop to install ${sum.apkCount} APK(s) + ${sum.directoryCount} folder(s)'
            : '松手安装 ${sum.apkCount} 个 APK 并扫描 ${sum.directoryCount} 个文件夹';
        subtitle = s.isEn
            ? 'Supports single APK, Split APKs, and batch installation.'
            : '自动整理安装包并识别 Split APKs 或批量模式。';
      }
    }

    return Container(
      margin: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cs.surface.withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accent, width: 2),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 22),
            decoration: BoxDecoration(
              color: cs.surfaceContainerHigh.withValues(alpha: 0.96),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: accent.withValues(alpha: 0.45),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.14),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.14),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, size: 28, color: accent),
                ),
                const SizedBox(height: 12),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: cs.onSurface,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  subtitle,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: cs.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 86,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            child: SelectableText(
              value,
              style: AppTypography.mono(context, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

class _AppDetailsDialog extends StatefulWidget {
  const _AppDetailsDialog({
    required this.serial,
    required this.app,
    required this.displayLabel,
    required this.preferEnglish,
    required this.initialDetails,
    required this.loadDetails,
    required this.onSetRuntimePermission,
    this.onDetailsUpdated,
    this.onOpenDirectory,
  });

  final String serial;
  final InstalledAppInfo app;
  final String? displayLabel;
  final bool preferEnglish;
  final AppPackageDetails? initialDetails;
  final Future<AppPackageDetails> Function() loadDetails;
  final Future<void> Function(String permission, bool granted)
      onSetRuntimePermission;
  final ValueChanged<AppPackageDetails>? onDetailsUpdated;
  final ValueChanged<bool>? onOpenDirectory;

  @override
  State<_AppDetailsDialog> createState() => _AppDetailsDialogState();
}

class _AppDetailsDialogState extends State<_AppDetailsDialog> {
  AppPackageDetails? _details;
  String? _error;
  String? _permError;
  final Set<String> _busyPermissions = <String>{};
  bool _batchUpdatingPerms = false;

  @override
  void initState() {
    super.initState();
    _details = widget.initialDetails;
    if (_details == null) {
      unawaited(_fetch());
    }
  }

  Future<void> _fetch() async {
    try {
      final loaded = await widget.loadDetails();
      if (!mounted) return;
      setState(() => _details = loaded);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    }
  }

  Future<void> _togglePermission(
    AppRuntimePermission perm,
    bool nextGranted,
  ) async {
    final current = _details;
    if (current == null || _busyPermissions.contains(perm.name)) return;
    setState(() {
      _busyPermissions.add(perm.name);
      _permError = null;
    });
    try {
      await widget.onSetRuntimePermission(perm.name, nextGranted);
      if (!mounted) return;
      final updatedRuntime = current.runtimePermissions
          .map((p) => p.name == perm.name ? p.copyWith(granted: nextGranted) : p)
          .toList(growable: false);
      final nextGrantedSet = <String>{...current.grantedPermissions};
      if (nextGranted) {
        nextGrantedSet.add(perm.name);
      } else {
        nextGrantedSet.remove(perm.name);
      }
      final updated = current.copyWith(
        runtimePermissions: List<AppRuntimePermission>.unmodifiable(updatedRuntime),
        grantedPermissions: List<String>.unmodifiable(nextGrantedSet),
      );
      setState(() => _details = updated);
      widget.onDetailsUpdated?.call(updated);
    } catch (e) {
      if (!mounted) return;
      setState(() => _permError = '${perm.shortName}: $e');
    } finally {
      if (mounted) {
        setState(() => _busyPermissions.remove(perm.name));
      }
    }
  }

  Future<void> _setAllRuntimePermissions(bool granted) async {
    final current = _details;
    if (current == null || _batchUpdatingPerms) return;
    final targets = current.runtimePermissions
        .where((p) => !p.isSystemFixed && p.granted != granted)
        .toList();
    if (targets.isEmpty) return;

    setState(() {
      _batchUpdatingPerms = true;
      _permError = null;
    });
    final updatedMap = <String, bool>{
      for (final p in current.runtimePermissions) p.name: p.granted,
    };
    final failures = <String>[];
    for (final perm in targets) {
      try {
        await widget.onSetRuntimePermission(perm.name, granted);
        updatedMap[perm.name] = granted;
      } catch (_) {
        failures.add(perm.shortName);
      }
    }
    if (!mounted) return;
    final nextRuntime = current.runtimePermissions
        .map((p) => p.copyWith(granted: updatedMap[p.name] ?? p.granted))
        .toList(growable: false);
    final nextGrantedSet = <String>{...current.grantedPermissions};
    for (final entry in updatedMap.entries) {
      if (entry.value) {
        nextGrantedSet.add(entry.key);
      } else {
        nextGrantedSet.remove(entry.key);
      }
    }
    final updated = current.copyWith(
      runtimePermissions: List<AppRuntimePermission>.unmodifiable(nextRuntime),
      grantedPermissions: List<String>.unmodifiable(nextGrantedSet),
    );
    setState(() {
      _details = updated;
      _batchUpdatingPerms = false;
      if (failures.isNotEmpty) {
        _permError = AppStrings.of(context).isEn
            ? 'Skipped system-protected permissions: ${failures.join(", ")}'
            : '部分系统受限权限无法修改：${failures.join("、")}';
      }
    });
    widget.onDetailsUpdated?.call(updated);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final cs = Theme.of(context).colorScheme;
    final label = widget.displayLabel;
    final details = _details;

    return AlertDialog(
      title: Row(
        children: [
          _AppIconAvatar(
            serial: widget.serial,
            packageName: widget.app.packageName,
            apkPath: widget.app.apkPath,
            isSystem: widget.app.isSystem,
            preferEnglish: widget.preferEnglish,
            size: 36,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (label != null && label.isNotEmpty) ...[
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 1),
                ],
                SelectableText(
                  widget.app.packageName,
                  style: label != null && label.isNotEmpty
                      ? AppTypography.mono(
                          context,
                          fontSize: 12,
                          color: cs.onSurfaceVariant,
                        )
                      : const TextStyle(fontSize: 16),
                ),
              ],
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 520,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 140),
          child: details != null
              ? SingleChildScrollView(
                  key: const ValueKey('details-loaded'),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _DetailRow(
                        'Version',
                        '${details.versionName ?? "-"} (${details.versionCode ?? "-"})',
                      ),
                      _DetailRow(
                        'SDK',
                        'minSdk ${details.minSdk ?? "-"} · targetSdk ${details.targetSdk ?? "-"}',
                      ),
                      _DetailRow('UID', details.uid ?? '-'),
                      _DetailRow('APK Path', details.apkPath ?? '-'),
                      _DetailRow('Installed', details.firstInstallTime ?? '-'),
                      _DetailRow('Updated', details.lastUpdateTime ?? '-'),
                      if (details.runtimePermissions.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                s.isEn
                                    ? 'Runtime Permissions (${details.runtimePermissions.where((p) => p.granted).length}/${details.runtimePermissions.length})'
                                    : '运行时权限一键开关（已授 ${details.runtimePermissions.where((p) => p.granted).length}/${details.runtimePermissions.length}）',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            TextButton(
                              style: TextButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 6),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                textStyle: const TextStyle(fontSize: 11.5),
                              ),
                              onPressed: _batchUpdatingPerms
                                  ? null
                                  : () => _setAllRuntimePermissions(true),
                              child: Text(s.isEn ? 'Grant All' : '全部授予'),
                            ),
                            TextButton(
                              style: TextButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 6),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                textStyle: const TextStyle(fontSize: 11.5),
                              ),
                              onPressed: _batchUpdatingPerms
                                  ? null
                                  : () => _setAllRuntimePermissions(false),
                              child: Text(s.isEn ? 'Revoke All' : '全部撤销'),
                            ),
                          ],
                        ),
                        if (_permError != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            _permError!,
                            style: TextStyle(fontSize: 11, color: cs.error),
                          ),
                        ],
                        const SizedBox(height: 6),
                        Material(
                          color: cs.surfaceContainerLowest,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                            side: BorderSide(
                              color: cs.outlineVariant.withValues(alpha: 0.7),
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxHeight: 200),
                            child: ListView.separated(
                              shrinkWrap: true,
                              itemCount: details.runtimePermissions.length,
                              separatorBuilder: (_, _) => Divider(
                                height: 1,
                                color: cs.outlineVariant.withValues(alpha: 0.4),
                              ),
                              itemBuilder: (context, index) {
                                final perm = details.runtimePermissions[index];
                                final busy = _busyPermissions.contains(perm.name) ||
                                    _batchUpdatingPerms;
                                return SwitchListTile(
                                  dense: true,
                                  visualDensity: VisualDensity.compact,
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 0,
                                  ),
                                  value: perm.granted,
                                  title: Text(
                                    perm.shortName,
                                    style: AppTypography.mono(
                                      context,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  subtitle: Text(
                                    perm.isSystemFixed
                                        ? '${perm.name} (${s.isEn ? "System Fixed" : "系统锁定"})'
                                        : perm.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      color: cs.onSurfaceVariant,
                                    ),
                                  ),
                                  onChanged: (busy || perm.isSystemFixed)
                                      ? null
                                      : (v) => _togglePermission(perm, v),
                                );
                              },
                            ),
                          ),
                        ),
                      ],
                      if (details.grantedPermissions.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Text(
                          s.isEn
                              ? 'All Granted Permissions (${details.grantedPermissions.length})'
                              : '全部已授予权限（${details.grantedPermissions.length}）',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          width: double.infinity,
                          constraints: const BoxConstraints(maxHeight: 120),
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: cs.surfaceContainerLowest,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: SingleChildScrollView(
                            child: SelectableText(
                              details.grantedPermissions.join('\n'),
                              style: AppTypography.mono(context, fontSize: 11),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                )
              : _error != null
                  ? Padding(
                      key: const ValueKey('details-error'),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Text(
                        _error!,
                        style: TextStyle(fontSize: 12.5, color: cs.error),
                      ),
                    )
                  : Column(
                      key: const ValueKey('details-loading'),
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _DetailRow('APK Path', widget.app.apkPath),
                        const SizedBox(height: 12),
                        const LinearProgressIndicator(minHeight: 2),
                        const SizedBox(height: 10),
                        Text(
                          s.isEn
                              ? 'Loading package metadata...'
                              : '正在读取版本、SDK 与权限信息...',
                          style: TextStyle(
                            fontSize: 12,
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
        ),
      ),
      actions: [
        if (widget.onOpenDirectory != null) ...[
          OutlinedButton.icon(
            onPressed: () {
              Navigator.of(context).pop();
              widget.onOpenDirectory!(false);
            },
            icon: const Icon(Icons.sd_storage_outlined, size: 16),
            label: Text(s.isEn ? 'External Dir' : '外部目录'),
          ),
          OutlinedButton.icon(
            onPressed: () {
              Navigator.of(context).pop();
              widget.onOpenDirectory!(true);
            },
            icon: const Icon(Icons.lock_open_outlined, size: 16),
            label: Text(s.isEn ? 'Internal Dir' : '内部目录'),
          ),
        ],
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(s.close),
        ),
      ],
    );
  }
}

class _AppVisualEntry extends ConsumerStatefulWidget {
  const _AppVisualEntry({
    super.key,
    required this.serial,
    required this.packageName,
    required this.apkPath,
    required this.preferEnglish,
    required this.builder,
    this.onLabelResolved,
  });

  final String serial;
  final String packageName;
  final String apkPath;
  final bool preferEnglish;
  final ValueChanged<String?>? onLabelResolved;
  final Widget Function(BuildContext context, AppVisualInfo? visual) builder;

  @override
  ConsumerState<_AppVisualEntry> createState() => _AppVisualEntryState();
}

class _AppVisualEntryState extends ConsumerState<_AppVisualEntry> {
  AppVisualInfo? _visual;
  int _loadToken = 0;

  @override
  void initState() {
    super.initState();
    _syncAndLoad();
  }

  @override
  void didUpdateWidget(covariant _AppVisualEntry oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.serial != widget.serial ||
        oldWidget.packageName != widget.packageName ||
        oldWidget.apkPath != widget.apkPath ||
        oldWidget.preferEnglish != widget.preferEnglish) {
      _syncAndLoad();
    }
  }

  void _syncAndLoad() {
    final token = ++_loadToken;
    final cache = ref.read(appIconCacheServiceProvider);
    final cached = cache.peekVisualMemory(
      widget.packageName,
      widget.apkPath,
      preferEnglish: widget.preferEnglish,
    );
    _visual = cached;
    if (cached?.label != null) {
      widget.onLabelResolved?.call(cached!.label);
    }

    if (cache.hasResolvedInMemory(
      widget.packageName,
      widget.apkPath,
      preferEnglish: widget.preferEnglish,
    )) {
      return;
    }

    unawaited(
      cache
          .getVisualInfo(
            serial: widget.serial,
            packageName: widget.packageName,
            apkPath: widget.apkPath,
            preferEnglish: widget.preferEnglish,
          )
          .then((result) {
        if (!mounted || token != _loadToken) return;
        if (result.label != null) {
          widget.onLabelResolved?.call(result.label);
        }
        if (result.iconBytes != null || result.label != null) {
          setState(() => _visual = result);
        }
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    return widget.builder(context, _visual);
  }
}

class _AppIconBox extends StatelessWidget {
  const _AppIconBox({
    required this.bytes,
    required this.isSystem,
    this.size = 38,
  });

  final Uint8List? bytes;
  final bool isSystem;
  final double size;

  Widget _buildFallback(ColorScheme cs, BorderRadius radius) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: isSystem
            ? cs.surfaceContainerHighest
            : cs.primaryContainer.withValues(alpha: 0.45),
        borderRadius: radius,
        border: Border.all(
          color: cs.outlineVariant.withValues(alpha: 0.7),
        ),
      ),
      alignment: Alignment.center,
      child: Icon(
        isSystem ? Icons.settings_applications_outlined : Icons.apps_rounded,
        size: size * 0.54,
        color: isSystem ? cs.onSurfaceVariant : cs.primary,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(size * 0.24);
    final data = bytes;
    if (data == null) {
      return _buildFallback(cs, radius);
    }

    final decodeTarget = (size * 2).round().clamp(64, 128);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 3,
            offset: const Offset(0, 1),
          ),
        ],
        border: Border.all(
          color: cs.outlineVariant.withValues(alpha: 0.55),
          width: 0.6,
        ),
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Image.memory(
          data,
          width: size,
          height: size,
          fit: BoxFit.cover,
          gaplessPlayback: true,
          filterQuality: FilterQuality.medium,
          cacheWidth: decodeTarget,
          errorBuilder: (_, _, _) => _buildFallback(cs, radius),
        ),
      ),
    );
  }
}

class _AppIconAvatar extends ConsumerWidget {
  const _AppIconAvatar({
    required this.serial,
    required this.packageName,
    required this.apkPath,
    required this.isSystem,
    this.preferEnglish = false,
    this.size = 34,
  });

  final String serial;
  final String packageName;
  final String apkPath;
  final bool isSystem;
  final bool preferEnglish;
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return _AppVisualEntry(
      serial: serial,
      packageName: packageName,
      apkPath: apkPath,
      preferEnglish: preferEnglish,
      builder: (_, visual) => _AppIconBox(
        bytes: visual?.iconBytes,
        isSystem: isSystem,
        size: size,
      ),
    );
  }
}
