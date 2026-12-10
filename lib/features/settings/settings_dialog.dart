import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_typography.dart';
import '../../app/providers.dart';
import '../../core/binary/binary_info.dart';
import '../../core/binary/runtime_manager.dart';
import '../../core/binary/runtime_models.dart';
import 'runtime_updater_notifier.dart';

class SettingsDialog extends ConsumerStatefulWidget {
  const SettingsDialog({super.key});

  @override
  ConsumerState<SettingsDialog> createState() => _SettingsDialogState();
}

class _SettingsDialogState extends ConsumerState<SettingsDialog>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  late final TextEditingController _adbController;
  late final TextEditingController _scrcpyController;
  late final TextEditingController _mirrorController;
  late final TextEditingController _manifestController;
  bool _savingPaths = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    final settings = ref.read(appSettingsProvider).asData?.value;
    _adbController = TextEditingController(text: settings?.customAdbPath ?? '');
    _scrcpyController =
        TextEditingController(text: settings?.customScrcpyPath ?? '');
    _mirrorController =
        TextEditingController(text: settings?.runtimeMirrorPrefix ?? '');
    _manifestController =
        TextEditingController(text: settings?.runtimeCustomManifestUrl ?? '');
  }

  @override
  void dispose() {
    _tabController.dispose();
    _adbController.dispose();
    _scrcpyController.dispose();
    _mirrorController.dispose();
    _manifestController.dispose();
    super.dispose();
  }

  Future<void> _saveCustomPaths() async {
    setState(() => _savingPaths = true);
    try {
      await ref.read(appSettingsProvider.notifier).setBinaryPaths(
            adbPath: _adbController.text,
            scrcpyPath: _scrcpyController.text,
          );
      await ref.read(environmentStatusProvider.notifier).refresh();
    } finally {
      if (mounted) {
        setState(() => _savingPaths = false);
      }
    }
  }

  Future<void> _saveUpdateSources() async {
    await ref.read(appSettingsProvider.notifier).setRuntimeUpdateSource(
          mirrorPrefix: _mirrorController.text,
          customManifestUrl: _manifestController.text,
        );
  }

  Future<void> _pickExecutable(TextEditingController target) async {
    final file = await openFile(
      acceptedTypeGroups: const [
        XTypeGroup(label: 'Executables', extensions: ['exe']),
        XTypeGroup(label: 'All files'),
      ],
    );
    if (file == null) return;
    target.text = file.path;
    setState(() {});
  }

  Future<void> _importOfflineArchive() async {
    final file = await openFile(
      acceptedTypeGroups: const [
        XTypeGroup(
          label: 'scrcpy Release Archive',
          extensions: ['zip', 'gz', 'tgz'],
        ),
      ],
    );
    if (file == null) return;
    await ref
        .read(runtimeUpdaterProvider.notifier)
        .importLocalArchive(file.path);
  }

  @override
  Widget build(BuildContext context) {
    final envAsync = ref.watch(environmentStatusProvider);
    final updater = ref.watch(runtimeUpdaterProvider);
    final settings = ref.watch(appSettingsProvider).asData?.value;
    final themeMode = settings?.themeMode ?? ThemeMode.system;

    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.tune_rounded),
          SizedBox(width: 10),
          Text('环境与运行时管理'),
        ],
      ),
      content: SizedBox(
        width: 650,
        height: 520,
        child: Column(
          children: [
            TabBar(
              controller: _tabController,
              tabs: const [
                Tab(
                  icon: Icon(Icons.system_update_alt_rounded, size: 18),
                  text: '运行时与在线升级',
                ),
                Tab(
                  icon: Icon(Icons.folder_open_rounded, size: 18),
                  text: '自定义路径与外观',
                ),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _RuntimeUpdaterTab(
                    envAsync: envAsync,
                    updater: updater,
                    mirrorController: _mirrorController,
                    manifestController: _manifestController,
                    onCheckUpdates: () async {
                      await _saveUpdateSources();
                      await ref
                          .read(runtimeUpdaterProvider.notifier)
                          .checkLatestRelease(
                            mirrorPrefixOverride: _mirrorController.text,
                            customManifestOverride: _manifestController.text,
                          );
                    },
                    onDownloadRelease: (release) async {
                      await _saveUpdateSources();
                      await ref
                          .read(runtimeUpdaterProvider.notifier)
                          .downloadAndInstall(
                            release,
                            mirrorPrefixOverride: _mirrorController.text,
                          );
                    },
                    onImportOffline: _importOfflineArchive,
                    onCancelDownload: () => ref
                        .read(runtimeUpdaterProvider.notifier)
                        .cancelActiveDownload(),
                    onSwitchVersion: (ver) => ref
                        .read(runtimeUpdaterProvider.notifier)
                        .switchToVersion(ver),
                    onResetToBundled: () => ref
                        .read(runtimeUpdaterProvider.notifier)
                        .resetToBundled(),
                  ),
                  _CustomPathsAndThemeTab(
                    adbController: _adbController,
                    scrcpyController: _scrcpyController,
                    themeMode: themeMode,
                    savingPaths: _savingPaths,
                    onPickAdb: () => _pickExecutable(_adbController),
                    onPickScrcpy: () => _pickExecutable(_scrcpyController),
                    onClearAdb: () {
                      _adbController.clear();
                      setState(() {});
                    },
                    onClearScrcpy: () {
                      _scrcpyController.clear();
                      setState(() {});
                    },
                    onChanged: () => setState(() {}),
                    onSavePaths: _saveCustomPaths,
                    onThemeChanged: (mode) => ref
                        .read(appSettingsProvider.notifier)
                        .setThemeMode(mode),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: updater.isBusy ? null : () => Navigator.of(context).pop(),
          child: const Text('关闭'),
        ),
      ],
    );
  }
}

class _RuntimeUpdaterTab extends StatelessWidget {
  const _RuntimeUpdaterTab({
    required this.envAsync,
    required this.updater,
    required this.mirrorController,
    required this.manifestController,
    required this.onCheckUpdates,
    required this.onDownloadRelease,
    required this.onImportOffline,
    required this.onCancelDownload,
    required this.onSwitchVersion,
    required this.onResetToBundled,
  });

  final AsyncValue<EnvironmentStatus> envAsync;
  final RuntimeUpdaterState updater;
  final TextEditingController mirrorController;
  final TextEditingController manifestController;
  final VoidCallback onCheckUpdates;
  final ValueChanged<RuntimeReleaseInfo> onDownloadRelease;
  final VoidCallback onImportOffline;
  final VoidCallback onCancelDownload;
  final ValueChanged<String> onSwitchVersion;
  final VoidCallback onResetToBundled;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final env = envAsync.asData?.value;
    final inventory = updater.inventory;
    final release = updater.latestRelease;
    final progress = updater.progress;

    final hasNewerVersion = release != null &&
        (env?.scrcpy.version == null ||
            RuntimeManager.compareVersions(
                  release.version,
                  env!.scrcpy.version!,
                ) >
                0);

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          envAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 10),
              child: LinearProgressIndicator(),
            ),
            error: (e, _) => Text(
              '探测失败: $e',
              style: TextStyle(color: colorScheme.error),
            ),
            data: (data) => _EnvironmentSummaryCard(env: data),
          ),
          const SizedBox(height: 14),
          Text(
            'scrcpy 运行时在线热升级 / 离线导入',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 6),
          Text(
            '优先级：自定义路径 > 在线热升级版 > 发版内嵌标准版 > 系统 PATH。升级采用独立版本目录解压与冒烟自检，支持秒级回滚。',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: mirrorController,
                  enabled: !updater.isBusy,
                  decoration: const InputDecoration(
                    labelText: 'GitHub 镜像加速前缀（可选）',
                    hintText: '例如 https://gh-proxy.com/',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: manifestController,
                  enabled: !updater.isBusy,
                  decoration: const InputDecoration(
                    labelText: '自定义 Manifest JSON（可选）',
                    hintText: '留空默认查询官方 GitHub Releases',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: updater.isBusy ? null : onCheckUpdates,
                icon: const Icon(Icons.cloud_sync_rounded, size: 18),
                label: const Text('检查在线更新'),
              ),
              OutlinedButton.icon(
                onPressed: updater.isBusy ? null : onImportOffline,
                icon: const Icon(Icons.archive_outlined, size: 18),
                label: const Text('导入离线压缩包 (.zip / .tar.gz)'),
              ),
              if (updater.isBusy &&
                  progress.stage == RuntimeUpdateStage.downloading)
                TextButton.icon(
                  onPressed: onCancelDownload,
                  icon: const Icon(Icons.cancel_outlined, size: 18),
                  label: const Text('取消下载'),
                ),
            ],
          ),
          if (progress.message.isNotEmpty) ...[
            const SizedBox(height: 10),
            if (updater.isBusy)
              LinearProgressIndicator(value: progress.fraction),
            const SizedBox(height: 4),
            Text(
              _formatProgressText(progress),
              style: TextStyle(
                fontSize: 12,
                color: progress.stage == RuntimeUpdateStage.failed
                    ? colorScheme.error
                    : colorScheme.onSurfaceVariant,
              ),
            ),
          ],
          if (updater.errorMessage != null) ...[
            const SizedBox(height: 6),
            SelectableText(
              updater.errorMessage!,
              style: TextStyle(fontSize: 12, color: colorScheme.error),
            ),
          ],
          if (release != null) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colorScheme.primaryContainer.withValues(alpha: 0.32),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: colorScheme.primary.withValues(alpha: 0.4),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '最新版本: scrcpy v${release.version}${hasNewerVersion ? " (可升级)" : " (已是最新)"}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${release.assetName}${release.sizeBytes != null ? " · ${(release.sizeBytes! / (1024 * 1024)).toStringAsFixed(1)} MB" : ""}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  FilledButton.tonalIcon(
                    onPressed: updater.isBusy
                        ? null
                        : () => onDownloadRelease(release),
                    icon: const Icon(Icons.download_rounded, size: 18),
                    label: Text(hasNewerVersion ? '下载并热升级' : '重新安装'),
                  ),
                ],
              ),
            ),
          ],
          if (inventory != null &&
              (inventory.installedVersions.isNotEmpty ||
                  inventory.hasBundledRuntime)) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                Text(
                  '已安装的隔离版本（支持回滚）',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const Spacer(),
                if (inventory.activeVersion != null)
                  TextButton(
                    onPressed: updater.isBusy ? null : onResetToBundled,
                    child: Text(
                      inventory.hasBundledRuntime ? '恢复内嵌标准版' : '恢复系统 PATH',
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            if (inventory.installedVersions.isEmpty)
              Text(
                inventory.hasBundledRuntime
                    ? '当前使用随包内嵌标准版 (${inventory.bundledDir})。'
                    : '暂无通过升级模块安装的隔离版本。',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
              )
            else
              Column(
                children: [
                  for (final item in inventory.installedVersions)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: colorScheme.outlineVariant),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              item.version == inventory.activeVersion
                                  ? Icons.check_circle_rounded
                                  : Icons.history_rounded,
                              size: 16,
                              color: item.version == inventory.activeVersion
                                  ? Colors.green
                                  : colorScheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'v${item.version}  (${item.origin == "offline" ? "离线导入" : "在线安装"})',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            if (item.version == inventory.activeVersion)
                              const Text(
                                '当前激活',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.green,
                                  fontWeight: FontWeight.w600,
                                ),
                              )
                            else
                              TextButton(
                                onPressed: updater.isBusy
                                    ? null
                                    : () => onSwitchVersion(item.version),
                                child: const Text('切换此版本'),
                              ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
          ],
        ],
      ),
    );
  }

  static String _formatProgressText(RuntimeUpdateProgress progress) {
    if (progress.stage == RuntimeUpdateStage.downloading &&
        progress.totalBytes > 0) {
      final rxMb = (progress.receivedBytes / (1024 * 1024)).toStringAsFixed(1);
      final totalMb = (progress.totalBytes / (1024 * 1024)).toStringAsFixed(1);
      final pct = ((progress.fraction ?? 0) * 100).toStringAsFixed(0);
      return '${progress.message}  $rxMb / $totalMb MB ($pct%)';
    }
    return progress.message;
  }
}

class _CustomPathsAndThemeTab extends StatelessWidget {
  const _CustomPathsAndThemeTab({
    required this.adbController,
    required this.scrcpyController,
    required this.themeMode,
    required this.savingPaths,
    required this.onPickAdb,
    required this.onPickScrcpy,
    required this.onClearAdb,
    required this.onClearScrcpy,
    required this.onChanged,
    required this.onSavePaths,
    required this.onThemeChanged,
  });

  final TextEditingController adbController;
  final TextEditingController scrcpyController;
  final ThemeMode themeMode;
  final bool savingPaths;
  final VoidCallback onPickAdb;
  final VoidCallback onPickScrcpy;
  final VoidCallback onClearAdb;
  final VoidCallback onClearScrcpy;
  final VoidCallback onChanged;
  final VoidCallback onSavePaths;
  final ValueChanged<ThemeMode> onThemeChanged;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '覆盖可执行文件路径（留空则自动使用热升级版 / 内嵌标准版 / PATH）',
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: adbController,
                  decoration: InputDecoration(
                    labelText: '自定义 adb 路径',
                    hintText: r'例如 C:\platform-tools\adb.exe',
                    border: const OutlineInputBorder(),
                    isDense: true,
                    suffixIcon: adbController.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: '清空',
                            icon: const Icon(Icons.clear, size: 18),
                            onPressed: onClearAdb,
                          ),
                  ),
                  onChanged: (_) => onChanged(),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: onPickAdb,
                child: const Text('浏览...'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: scrcpyController,
                  decoration: InputDecoration(
                    labelText: '自定义 scrcpy 路径',
                    hintText: r'例如 D:\tools\scrcpy-win64\scrcpy.exe',
                    border: const OutlineInputBorder(),
                    isDense: true,
                    suffixIcon: scrcpyController.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: '清空',
                            icon: const Icon(Icons.clear, size: 18),
                            onPressed: onClearScrcpy,
                          ),
                  ),
                  onChanged: (_) => onChanged(),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: onPickScrcpy,
                child: const Text('浏览...'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: savingPaths ? null : onSavePaths,
            icon: savingPaths
                ? const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.save_outlined, size: 18),
            label: const Text('保存路径并重新检测'),
          ),
          const Divider(height: 32),
          Text(
            '外观主题',
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: 10),
          SegmentedButton<ThemeMode>(
            segments: const [
              ButtonSegment(
                value: ThemeMode.system,
                label: Text('跟随系统'),
                icon: Icon(Icons.brightness_auto_rounded, size: 16),
              ),
              ButtonSegment(
                value: ThemeMode.light,
                label: Text('浅色'),
                icon: Icon(Icons.light_mode_rounded, size: 16),
              ),
              ButtonSegment(
                value: ThemeMode.dark,
                label: Text('深色'),
                icon: Icon(Icons.dark_mode_rounded, size: 16),
              ),
            ],
            selected: <ThemeMode>{themeMode},
            onSelectionChanged: (selection) {
              if (selection.isEmpty) return;
              onThemeChanged(selection.first);
            },
          ),
        ],
      ),
    );
  }
}

class _EnvironmentSummaryCard extends StatelessWidget {
  const _EnvironmentSummaryCard({required this.env});

  final EnvironmentStatus env;

  @override
  Widget build(BuildContext context) {
    final cap = env.scrcpyCapability;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(
              alpha: 0.45,
            ),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: Theme.of(context).colorScheme.outlineVariant,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _BinaryStatusRow(info: env.adb),
          const Divider(height: 18),
          _BinaryStatusRow(info: env.scrcpy),
          if (env.scrcpy.isAvailable) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                _CapabilityChip(label: '音频转发', enabled: cap.supportsAudio),
                _CapabilityChip(label: '摄像头投屏', enabled: cap.supportsCamera),
                _CapabilityChip(
                  label: '虚拟屏 (3.x)',
                  enabled: cap.supportsNewDisplay,
                ),
                _CapabilityChip(
                  label: '应用启动 (3.x)',
                  enabled: cap.supportsStartApp,
                ),
                _CapabilityChip(
                  label: 'Gamepad (3.x)',
                  enabled: cap.supportsGamepad,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _BinaryStatusRow extends StatelessWidget {
  const _BinaryStatusRow({required this.info});

  final BinaryInfo info;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final statusColor = info.isAvailable ? Colors.green : colorScheme.error;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          info.isAvailable
              ? Icons.check_circle_rounded
              : Icons.error_outline_rounded,
          size: 18,
          color: statusColor,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    info.name,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    info.isAvailable
                        ? 'v${info.version ?? "unknown"}'
                        : '未就绪',
                    style: TextStyle(
                      fontSize: 12,
                      color: statusColor,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                    decoration: BoxDecoration(
                      color: colorScheme.secondaryContainer,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      info.source.label,
                      style: TextStyle(
                        fontSize: 10,
                        color: colorScheme.onSecondaryContainer,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              SelectableText(
                info.isAvailable
                    ? (info.path ?? '')
                    : (info.error ?? '未检测到可执行文件'),
                style: AppTypography.mono(
                  context,
                  fontSize: 12,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CapabilityChip extends StatelessWidget {
  const _CapabilityChip({required this.label, required this.enabled});

  final String label;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: enabled
            ? colorScheme.primaryContainer.withValues(alpha: 0.7)
            : colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        enabled ? '✓ $label' : '× $label',
        style: TextStyle(
          fontSize: 11,
          color: enabled
              ? colorScheme.onPrimaryContainer
              : colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
