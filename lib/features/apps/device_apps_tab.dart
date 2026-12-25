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
        s.t.appsAnApkInstallationIsAlready,
      );
      return;
    }

    final resolution = await ApkDropResolver.resolvePaths(rawPaths);
    if (!mounted) return;

    if (!resolution.hasApks) {
      _showSnack(
        s.t.appsNoInstallableApkFilesFound,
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
                    s.t.appsInstallApkFiles(resolution.apkPaths.length),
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
                          resolution.recommendedMode ==
                                  ApkInstallMode.batchSequential
                              ? s.t.appsBatchInstallRecommended
                              : s.t.appsBatchInstallIndependent,
                        ),
                      ),
                      ButtonSegment<ApkInstallMode>(
                        value: ApkInstallMode.splitMultiple,
                        icon: const Icon(Icons.extension_outlined, size: 16),
                        label: Text(
                          resolution.recommendedMode ==
                                  ApkInstallMode.splitMultiple
                              ? s.t.appsSplitApksRecommended
                              : s.t.appsSplitApksSingleApp,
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
                        ? (s.t.appsUsesAdbInstallMultipleR)
                        : (s.t.appsUsesAdbInstallRD),
                    style: TextStyle(
                      fontSize: 12,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                  if (resolution.ignoredPaths.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      s.t.appsIgnoredNonApkItemS(resolution.ignoredPaths.length),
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
                label: Text(s.t.appsStartInstall),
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
          ? (s.t.shellInstalling(p.basename(apkPaths.first)))
          : mode == ApkInstallMode.splitMultiple
              ? (s.t.appsInstallingSplitApks(apkPaths.length))
              : (s.t.appsInstalling1(apkPaths.length, p.basename(apkPaths.first)));
    });

    final failures = <({String name, String error})>[];
    var succeeded = 0;

    try {
      void updateInstallProgress(String label, ApkInstallProgress prog) {
        if (!mounted) return;
        if (prog.stage == ApkInstallStage.installing) {
          setState(() {
            _busyMessage = s.t.appsVerifyingInstallingConfirmOnPhone(label);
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
          _busyMessage = s.t.appsStreaming2(label, pct, _formatBytes(prog.sentBytes), _formatBytes(prog.totalBytes), speed);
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
              _busyMessage = s.t.appsStreaming(label);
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
          ? (s.t.appsIgnoredNonApk(ignoredCount))
          : '';

      if (failures.isEmpty) {
        _showSnack(
          apkPaths.length == 1
              ? (s.t.appsInstalledSuccessfully(p.basename(apkPaths.first), ignoredNote))
              : mode == ApkInstallMode.splitMultiple
                  ? (s.t.appsInstalledSplitApksSuccessfully(apkPaths.length, ignoredNote))
                  : (s.t.appsBatchInstallFinishedApkS(succeeded, ignoredNote)),
        );
      } else {
        _showSnack(
          s.t.appsInstallFinishedSucceededFailed(succeeded, failures.length),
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
            Text(s.t.appsApkInstallErrors),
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
      _busyMessage = s.t.appsExportingApk(app.packageName);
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
        s.t.appsExportedApkMb(app.packageName, mb),
      );
    } catch (e) {
      if (!mounted) return;
      _showSnack(s.t.appsExportFailed(e));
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
        title: Text(s.t.appsClearAppData),
        content: Text(
          s.t.appsClearAllLocalStorageAnd(pkg),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(s.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(s.t.appsClearData3),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await ref
          .read(deviceAppsServiceProvider)
          .clearAppData(widget.device.serial, pkg);
      _showSnack(s.t.appsClearedDataFor(pkg));
    } catch (e) {
      _showSnack(e.toString());
    }
  }

  Future<void> _confirmAndUninstall(String pkg) async {
    final s = AppStrings.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.t.appsUninstallApp),
        content: Text(
          s.t.appsUninstallFrom(pkg, widget.device.displayName),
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
            child: Text(s.t.appsUninstall3),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await ref
          .read(deviceAppsServiceProvider)
          .uninstallApp(widget.device.serial, pkg);
      _showSnack(s.t.appsUninstalled(pkg));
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
      _showSnack(s.t.appsLaunched(pkg));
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
      _showSnack(s.t.appsForceStopped(pkg));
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
                                  s.t.appsTop,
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
                    tooltip: s.t.appsLaunchApp,
                    icon: const Icon(Icons.play_arrow_rounded, size: 19),
                    onPressed: () => _launchPackage(app.packageName),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: s.t.appsForceStop2,
                    icon: const Icon(Icons.stop_circle_outlined, size: 18),
                    onPressed: () => _forceStopPackage(app.packageName),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: s.t.appsClearData2,
                    icon: const Icon(Icons.cleaning_services_outlined, size: 17),
                    onPressed: () => _confirmAndClearData(app.packageName),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: s.t.appsExportApk,
                    icon: const Icon(Icons.download_rounded, size: 18),
                    onPressed: () => _exportApk(app),
                  ),
                  if (widget.onOpenRemoteDirectory != null)
                    PopupMenuButton<bool>(
                      tooltip: s.t.appsOpenAppDirectory,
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
                                    s.t.appsExternalDataDir2,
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
                                    s.t.appsInternalDataDirDebugRoot,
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
                    tooltip: s.t.appsPackageInfo,
                    icon: const Icon(Icons.info_outline_rounded, size: 18),
                    onPressed: () => _inspectApp(app),
                  ),
                  if (!app.isSystem)
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: s.t.appsUninstall2,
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
                                            s.t.appsTop,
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
                                              ? (s.t.appsSystem2)
                                              : (s.t.appsUser2),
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
                            tooltip: s.t.appsLaunchApp,
                            icon:
                                const Icon(Icons.play_arrow_rounded, size: 18),
                            onPressed: () => _launchPackage(app.packageName),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            tooltip: s.t.appsForceStop2,
                            icon: const Icon(
                              Icons.stop_circle_outlined,
                              size: 17,
                            ),
                            onPressed: () => _forceStopPackage(app.packageName),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            tooltip: s.t.appsExportApk,
                            icon: const Icon(Icons.download_rounded, size: 17),
                            onPressed: () => _exportApk(app),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            tooltip: s.t.appsPackageInfo,
                            icon: const Icon(
                              Icons.info_outline_rounded,
                              size: 17,
                            ),
                            onPressed: () => _inspectApp(app),
                          ),
                          PopupMenuButton<String>(
                            tooltip: s.t.appsMoreActions,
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
                                  _showSnack(s.t.appsCopied);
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
                                        s.t.appsExternalDataDir,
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
                                        s.t.appsInternalDirDebugRoot,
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
                                    Text(s.t.appsCopyPackage),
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
                                    Text(s.t.appsClearData2),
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
                                        s.t.appsUninstall,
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
          s.t.appsDeviceIsNotReady(widget.device.state.label),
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
                              hintText: s.t.appsSearchAppNamePackageOr(filtered.length, _packages.length),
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
                              label: Text(s.t.appsUser),
                            ),
                            ButtonSegment(
                              value: AppPackageFilter.system,
                              label: Text(s.t.appsSystem),
                            ),
                            ButtonSegment(
                              value: AppPackageFilter.all,
                              label: Text(s.t.toolsAll),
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
                                message: s.t.appsListView,
                                child: const Icon(
                                  Icons.view_list_rounded,
                                  size: 17,
                                ),
                              ),
                            ),
                            ButtonSegment<bool>(
                              value: true,
                              icon: Tooltip(
                                message: s.t.appsGridView,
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
                          message: s.t.appsPickOrDragAndDrop,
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
                            label: Text(s.t.appsInstallApk),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          tooltip: s.t.appsRefresh,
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
                                s.t.appsDragDropApkFilesSplit,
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
                              s.t.appsBrowse,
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
                        s.t.toolsForeground,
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
                          _showSnack(s.t.coreCopied);
                        },
                        child: Text(s.t.coreCopy),
                      ),
                      TextButton(
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                        ),
                        onPressed: () => _forceStopPackage(_fgPackage!),
                        child: Text(s.t.appsForceStop),
                      ),
                      TextButton(
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                        ),
                        onPressed: () => _confirmAndClearData(_fgPackage!),
                        child: Text(s.t.appsClearData),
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
                        s.t.appsNoMatchingPackages,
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
      title = s.t.appsInstallationInProgress;
      subtitle = s.t.appsWaitForTheActiveInstall;
    } else if (!canAccept) {
      accent = cs.error;
      icon = Icons.block_rounded;
      title = s.t.appsUnsupportedFileType;
      subtitle = s.t.appsDropApkFileSOr;
    } else {
      accent = cs.primary;
      icon = Icons.install_mobile_rounded;
      final sum = summary;
      if (sum == null || sum.isUnknownBeforeDrop) {
        title = s.t.appsDropToInstallApk;
        subtitle = s.t.appsSupportsSingleApkSplitApks2;
      } else if (sum.apkCount == 1 && sum.directoryCount == 0) {
        title = s.t.shellDropToInstall(sum.firstApkName ?? '');
        subtitle = sum.otherCount > 0
            ? (s.t.appsNonApkFileSWill(sum.otherCount))
            : (s.t.appsInstallsImmediatelyWithOverwriteDowngrade);
      } else if (sum.apkCount > 1 && sum.directoryCount == 0) {
        title = s.t.shellDropToInstallApkFiles(sum.apkCount);
        subtitle = s.t.appsAutoDetectsSplitApksVs;
      } else if (sum.apkCount == 0 && sum.directoryCount > 0) {
        title = s.t.shellDropToScanFolderS(sum.directoryCount);
        subtitle = s.t.appsAutomaticallyDiscoversApkFilesInside;
      } else {
        title = s.t.appsDropToInstallApkS(sum.apkCount, sum.directoryCount);
        subtitle = s.t.appsSupportsSingleApkSplitApks;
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
        _permError = AppStrings.of(context)
            .t
            .appsSkippedProtectedPermissions(failures.join(', '));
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
                                s.t.appsRuntimePermissions(details.runtimePermissions.where((p) => p.granted).length, details.runtimePermissions.length),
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
                              child: Text(s.t.appsGrantAll),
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
                              child: Text(s.t.appsRevokeAll),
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
                                        ? '${perm.name} (${s.t.appsSystemFixed})'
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
                          s.t.appsAllGrantedPermissions(details.grantedPermissions.length),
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
                          s.t.appsLoadingPackageMetadata,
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
            label: Text(s.t.appsExternalDir),
          ),
          OutlinedButton.icon(
            onPressed: () {
              Navigator.of(context).pop();
              widget.onOpenDirectory!(true);
            },
            icon: const Icon(Icons.lock_open_outlined, size: 16),
            label: Text(s.t.appsInternalDir),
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
