import 'dart:async';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_localizations.dart';
import '../../app/app_typography.dart';
import '../../app/providers.dart';
import '../../core/adb/device_apps_service.dart';
import '../../core/adb/models/adb_device.dart';

/// Application management tab:
/// - Lists user/system packages with real-time search
/// - Detects live foreground package & Activity
/// - Installs single APK or Split APKs (`install-multiple`)
/// - Launch, force-stop, clear data, export APK (pure ADB sync), inspect, uninstall
class DeviceAppsTab extends ConsumerStatefulWidget {
  const DeviceAppsTab({
    super.key,
    required this.device,
  });

  final ManagedDevice device;

  @override
  ConsumerState<DeviceAppsTab> createState() => _DeviceAppsTabState();
}

class _DeviceAppsTabState extends ConsumerState<DeviceAppsTab> {
  final TextEditingController _searchCtrl = TextEditingController();

  AppPackageFilter _filter = AppPackageFilter.thirdParty;
  List<InstalledAppInfo> _packages = const <InstalledAppInfo>[];
  String? _fgPackage;
  String? _fgActivity;
  bool _loading = false;
  bool _installing = false;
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
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _pickAndInstallApks() async {
    final s = AppStrings.of(context);
    final files = await openFiles(
      acceptedTypeGroups: const [
        XTypeGroup(label: 'Android APK', extensions: ['apk']),
      ],
    );
    if (files.isEmpty || !mounted) return;

    final paths = files.map((f) => f.path).toList(growable: false);
    setState(() {
      _installing = true;
      _busyMessage = s.isEn
          ? 'Installing ${paths.length} APK file(s)...'
          : '正在安装 ${paths.length} 个 APK 文件...';
    });

    try {
      await ref
          .read(deviceAppsServiceProvider)
          .installApks(widget.device.serial, paths);
      if (!mounted) return;
      _showSnack(
        s.isEn
            ? 'Installed ${paths.length} APK(s) successfully!'
            : 'APK 安装成功（共 ${paths.length} 个文件）！',
      );
      await _refreshAll();
    } catch (e) {
      if (!mounted) return;
      _showSnack(
        s.isEn ? 'Install failed: $e' : '安装失败：$e',
      );
    } finally {
      if (mounted) {
        setState(() {
          _installing = false;
          _busyMessage = null;
        });
      }
    }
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

  Future<void> _inspectApp(InstalledAppInfo app) async {
    final s = AppStrings.of(context);
    setState(() {
      _busyMessage = s.isEn
          ? 'Inspecting ${app.packageName}...'
          : '正在读取 ${app.packageName} 详情...';
    });
    try {
      final details = await ref
          .read(deviceAppsServiceProvider)
          .inspectPackageDetails(
            widget.device.serial,
            app.packageName,
            knownApkPath: app.apkPath,
          );
      if (!mounted) return;
      setState(() => _busyMessage = null);
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Row(
            children: [
              const Icon(Icons.android_rounded, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: SelectableText(
                  details.packageName,
                  style: const TextStyle(fontSize: 16),
                ),
              ),
            ],
          ),
          content: SizedBox(
            width: 520,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  _DetailRow('Version',
                      '${details.versionName ?? "-"} (${details.versionCode ?? "-"})'),
                  _DetailRow('SDK',
                      'minSdk ${details.minSdk ?? "-"} · targetSdk ${details.targetSdk ?? "-"}'),
                  _DetailRow('UID', details.uid ?? '-'),
                  _DetailRow('APK Path', details.apkPath ?? '-'),
                  _DetailRow('Installed', details.firstInstallTime ?? '-'),
                  _DetailRow('Updated', details.lastUpdateTime ?? '-'),
                  if (details.grantedPermissions.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(
                      s.isEn
                          ? 'Granted Permissions (${details.grantedPermissions.length})'
                          : '已授予权限（${details.grantedPermissions.length}）',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      width: double.infinity,
                      constraints: const BoxConstraints(maxHeight: 160),
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Theme.of(ctx).colorScheme.surfaceContainerLowest,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: SingleChildScrollView(
                        child: SelectableText(
                          details.grantedPermissions.join('\n'),
                          style: AppTypography.mono(ctx, fontSize: 11),
                        ),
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
    } catch (e) {
      if (!mounted) return;
      setState(() => _busyMessage = null);
      _showSnack(e.toString());
    }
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

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), duration: const Duration(seconds: 3)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colorScheme = Theme.of(context).colorScheme;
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
                  a.packageName.toLowerCase().contains(query) ||
                  a.apkPath.toLowerCase().contains(query),
            )
            .toList(growable: false);

    return Column(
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
                        prefixIcon: const Icon(Icons.search_rounded, size: 18),
                        hintText: s.isEn
                            ? 'Search package name or APK path (${filtered.length}/${_packages.length})...'
                            : '搜索包名或 APK 路径（${filtered.length}/${_packages.length}）...',
                        border: const OutlineInputBorder(),
                        isDense: true,
                        suffixIcon: _searchCtrl.text.isEmpty
                            ? null
                            : IconButton(
                                icon: const Icon(Icons.clear_rounded, size: 16),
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
                  const SizedBox(width: 10),
                  FilledButton.icon(
                    onPressed: _installing ? null : _pickAndInstallApks,
                    icon: _installing
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.install_mobile_rounded, size: 17),
                    label: Text(s.isEn ? 'Install APK' : '安装 APK'),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    tooltip: s.isEn ? 'Refresh' : '刷新列表',
                    onPressed: _loading ? null : _refreshAll,
                    icon: const Icon(Icons.refresh_rounded, size: 20),
                  ),
                ],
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
        // Package list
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
                  : ListView.separated(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 10,
                      ),
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 6),
                      itemBuilder: (context, index) {
                        final app = filtered[index];
                        final isFg = app.packageName == _fgPackage;
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: isFg
                                ? colorScheme.primaryContainer
                                    .withValues(alpha: 0.22)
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
                              Icon(
                                app.isSystem
                                    ? Icons.settings_applications_outlined
                                    : Icons.apps_rounded,
                                size: 20,
                                color: app.isSystem
                                    ? colorScheme.onSurfaceVariant
                                    : colorScheme.primary,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Flexible(
                                          child: SelectableText(
                                            app.packageName,
                                            style: AppTypography.mono(
                                              context,
                                              fontSize: 12.5,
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
                                              borderRadius:
                                                  BorderRadius.circular(4),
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
                                    Text(
                                      app.apkPath,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                tooltip: s.isEn ? 'Launch App' : '启动应用',
                                icon: const Icon(
                                  Icons.play_arrow_rounded,
                                  size: 19,
                                ),
                                onPressed: () => _launchPackage(app.packageName),
                              ),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                tooltip: s.isEn ? 'Force Stop' : '强行停止',
                                icon: const Icon(
                                  Icons.stop_circle_outlined,
                                  size: 18,
                                ),
                                onPressed: () =>
                                    _forceStopPackage(app.packageName),
                              ),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                tooltip: s.isEn ? 'Clear Data' : '清除数据',
                                icon: const Icon(
                                  Icons.cleaning_services_outlined,
                                  size: 17,
                                ),
                                onPressed: () =>
                                    _confirmAndClearData(app.packageName),
                              ),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                tooltip: s.isEn ? 'Export APK' : '导出 APK',
                                icon: const Icon(
                                  Icons.download_rounded,
                                  size: 18,
                                ),
                                onPressed: () => _exportApk(app),
                              ),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                tooltip: s.isEn ? 'Package Info' : '应用详情',
                                icon: const Icon(
                                  Icons.info_outline_rounded,
                                  size: 18,
                                ),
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
                                  onPressed: () =>
                                      _confirmAndUninstall(app.packageName),
                                ),
                            ],
                          ),
                        );
                      },
                    ),
        ),
      ],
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
