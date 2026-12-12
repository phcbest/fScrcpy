import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_localizations.dart';
import '../../app/app_typography.dart';
import '../../app/providers.dart';
import '../../core/adb/device_quick_actions.dart';
import '../../core/app_version.dart';
import '../../core/binary/binary_info.dart';
import '../../core/binary/runtime_manager.dart';
import '../../core/binary/runtime_models.dart';
import '../../core/scrcpy/scrcpy_launch_config.dart';
import '../../core/storage/app_settings_store.dart';
import '../mirroring/mirror_shortcuts_guide_dialog.dart';
import 'runtime_updater_notifier.dart';

enum SettingsSection {
  general,
  capture,
  shortcuts,
  appearance,
  runtime,
  paths,
}

/// Full-featured Settings Center integrated into the desktop workbench.
class SettingsCenterPage extends ConsumerStatefulWidget {
  const SettingsCenterPage({
    super.key,
    required this.initialSection,
    required this.onBack,
  });

  final SettingsSection initialSection;
  final VoidCallback onBack;

  @override
  ConsumerState<SettingsCenterPage> createState() => _SettingsCenterPageState();
}

class _SettingsCenterPageState extends ConsumerState<SettingsCenterPage> {
  late SettingsSection _section;
  late final TextEditingController _adbController;
  late final TextEditingController _scrcpyController;
  late final TextEditingController _mirrorController;
  late final TextEditingController _manifestController;
  late final TextEditingController _captureDirController;
  bool _savingPaths = false;

  @override
  void initState() {
    super.initState();
    _section = widget.initialSection;
    final settings = ref.read(appSettingsProvider).value;
    _adbController = TextEditingController(text: settings?.customAdbPath ?? '');
    _scrcpyController =
        TextEditingController(text: settings?.customScrcpyPath ?? '');
    _mirrorController =
        TextEditingController(text: settings?.runtimeMirrorPrefix ?? '');
    _manifestController =
        TextEditingController(text: settings?.runtimeCustomManifestUrl ?? '');
    _captureDirController =
        TextEditingController(text: settings?.captureSaveDir ?? '');
  }

  @override
  void didUpdateWidget(covariant SettingsCenterPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialSection != oldWidget.initialSection) {
      _section = widget.initialSection;
    }
  }

  @override
  void dispose() {
    _adbController.dispose();
    _scrcpyController.dispose();
    _mirrorController.dispose();
    _manifestController.dispose();
    _captureDirController.dispose();
    super.dispose();
  }

  Future<void> _pickCaptureDirectory() async {
    final current = _captureDirController.text.trim();
    final dirPath = await getDirectoryPath(
      initialDirectory: current.isNotEmpty
          ? current
          : DeviceQuickActionsService.defaultCaptureDirPath(),
    );
    if (dirPath == null || dirPath.trim().isEmpty) return;
    _captureDirController.text = dirPath;
    await ref.read(appSettingsProvider.notifier).setCaptureSaveDir(dirPath);
    if (!mounted) return;
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppStrings.of(context).saveDirSavedMsg),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _saveCaptureDirectory() async {
    await ref
        .read(appSettingsProvider.notifier)
        .setCaptureSaveDir(_captureDirController.text);
    if (!mounted) return;
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppStrings.of(context).saveDirSavedMsg),
        duration: const Duration(seconds: 2),
      ),
    );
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
      if (mounted) setState(() => _savingPaths = false);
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
    final s = AppStrings.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final settings = ref.watch(appSettingsProvider).value ?? const AppSettings();
    final envAsync = ref.watch(environmentStatusProvider);
    final updater = ref.watch(runtimeUpdaterProvider);

    return Column(
      children: [
        // Top header bar
        Container(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(color: colorScheme.outlineVariant),
            ),
          ),
          child: Row(
            children: [
              Icon(Icons.settings_rounded, color: colorScheme.primary, size: 22),
              const SizedBox(width: 10),
              Text(
                s.settingsCenter,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  AppVersion.display,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              const Spacer(),
              OutlinedButton.icon(
                onPressed: widget.onBack,
                icon: const Icon(Icons.arrow_back_rounded, size: 16),
                label: Text(s.backToWorkspace),
              ),
            ],
          ),
        ),
        // Split navigation + detail content
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 196,
                child: Material(
                  color: colorScheme.surfaceContainerLowest,
                  child: ListView(
                    padding: const EdgeInsets.all(10),
                    children: [
                      _NavTile(
                        icon: Icons.tune_rounded,
                        label: s.navGeneral,
                        selected: _section == SettingsSection.general,
                        onTap: () =>
                            setState(() => _section = SettingsSection.general),
                      ),
                      const SizedBox(height: 4),
                      _NavTile(
                        icon: Icons.camera_alt_outlined,
                        label: s.navCapture,
                        selected: _section == SettingsSection.capture,
                        onTap: () =>
                            setState(() => _section = SettingsSection.capture),
                      ),
                      const SizedBox(height: 4),
                      _NavTile(
                        icon: Icons.keyboard_command_key_rounded,
                        label: s.navShortcuts,
                        selected: _section == SettingsSection.shortcuts,
                        onTap: () => setState(
                          () => _section = SettingsSection.shortcuts,
                        ),
                      ),
                      const SizedBox(height: 4),
                      _NavTile(
                        icon: Icons.palette_outlined,
                        label: s.navAppearance,
                        selected: _section == SettingsSection.appearance,
                        onTap: () => setState(
                            () => _section = SettingsSection.appearance),
                      ),
                      const SizedBox(height: 4),
                      _NavTile(
                        icon: Icons.system_update_alt_rounded,
                        label: s.navRuntime,
                        selected: _section == SettingsSection.runtime,
                        onTap: () =>
                            setState(() => _section = SettingsSection.runtime),
                      ),
                      const SizedBox(height: 4),
                      _NavTile(
                        icon: Icons.folder_open_rounded,
                        label: s.navPaths,
                        selected: _section == SettingsSection.paths,
                        onTap: () =>
                            setState(() => _section = SettingsSection.paths),
                      ),
                    ],
                  ),
                ),
              ),
              VerticalDivider(
                width: 1,
                thickness: 1,
                color: colorScheme.outlineVariant,
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 740),
                    child: switch (_section) {
                      SettingsSection.general =>
                        _buildGeneralSection(context, s, settings),
                      SettingsSection.capture =>
                        _buildCaptureSection(context, s, settings),
                      SettingsSection.shortcuts =>
                        _buildShortcutsSection(context, s, settings),
                      SettingsSection.appearance =>
                        _buildAppearanceSection(context, s, settings),
                      SettingsSection.runtime => _RuntimeUpdaterSection(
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
                                  customManifestOverride:
                                      _manifestController.text,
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
                      SettingsSection.paths => _buildPathsSection(context, s),
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildGeneralSection(
    BuildContext context,
    AppStrings s,
    AppSettings settings,
  ) {
    final notifier = ref.read(appSettingsProvider.notifier);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SettingsGroupCard(
          title: s.languageSectionTitle,
          description: s.languageSectionDesc,
          child: SegmentedButton<AppLanguage>(
            segments: [
              ButtonSegment(
                value: AppLanguage.system,
                label: Text(s.langSystem),
                icon: const Icon(Icons.translate_rounded, size: 16),
              ),
              ButtonSegment(
                value: AppLanguage.zh,
                label: Text(s.langZh),
              ),
              ButtonSegment(
                value: AppLanguage.en,
                label: Text(s.langEn),
              ),
            ],
            selected: <AppLanguage>{settings.language},
            onSelectionChanged: (sel) {
              if (sel.isNotEmpty) notifier.setLanguage(sel.first);
            },
          ),
        ),
        const SizedBox(height: 16),
        _SettingsGroupCard(
          title: s.closeBehaviorTitle,
          description: s.closeBehaviorDesc,
          child: Column(
            children: [
              _CloseBehaviorOptionTile(
                icon: Icons.help_outline_rounded,
                title: s.closeAsk,
                selected: settings.closeBehavior == WindowCloseBehavior.ask,
                onTap: () =>
                    notifier.setCloseBehavior(WindowCloseBehavior.ask),
              ),
              const SizedBox(height: 8),
              _CloseBehaviorOptionTile(
                icon: Icons.minimize_rounded,
                title: s.closeMinimize,
                selected:
                    settings.closeBehavior == WindowCloseBehavior.minimize,
                onTap: () =>
                    notifier.setCloseBehavior(WindowCloseBehavior.minimize),
              ),
              const SizedBox(height: 8),
              _CloseBehaviorOptionTile(
                icon: Icons.exit_to_app_rounded,
                title: s.closeExit,
                selected: settings.closeBehavior == WindowCloseBehavior.exit,
                onTap: () =>
                    notifier.setCloseBehavior(WindowCloseBehavior.exit),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _SettingsGroupCard(
          title: s.autoReconnectTitle,
          description: s.autoReconnectDesc,
          child: SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(s.autoReconnectToggleTitle),
            value: settings.autoReconnectMirror,
            onChanged: (v) => notifier.setAutoReconnectMirror(v),
          ),
        ),
      ],
    );
  }

  Widget _buildCaptureSection(
    BuildContext context,
    AppStrings s,
    AppSettings settings,
  ) {
    final notifier = ref.read(appSettingsProvider.notifier);
    final colorScheme = Theme.of(context).colorScheme;
    final defaultDir = DeviceQuickActionsService.defaultCaptureDirPath();
    final effectiveDir =
        (settings.captureSaveDir != null && settings.captureSaveDir!.isNotEmpty)
            ? settings.captureSaveDir!
            : defaultDir;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SettingsGroupCard(
          title: s.captureDirTitle,
          description: s.captureDirDesc,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _captureDirController,
                      decoration: InputDecoration(
                        labelText: s.captureDirFieldLabel,
                        hintText: defaultDir,
                        border: const OutlineInputBorder(),
                        isDense: true,
                        suffixIcon: _captureDirController.text.isEmpty
                            ? null
                            : IconButton(
                                tooltip: s.isEn ? 'Clear' : '清空',
                                icon: const Icon(Icons.clear, size: 18),
                                onPressed: () {
                                  _captureDirController.clear();
                                  notifier.setCaptureSaveDir(null);
                                  setState(() {});
                                },
                              ),
                      ),
                      onChanged: (_) => setState(() {}),
                      onSubmitted: (_) => _saveCaptureDirectory(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: _pickCaptureDirectory,
                    icon: const Icon(Icons.folder_open_rounded, size: 16),
                    label: Text(s.browseFolderBtn),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: SelectableText(
                  s.captureDirEffectiveHint(effectiveDir),
                  style: AppTypography.mono(
                    context,
                    fontSize: 12,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.tonalIcon(
                    onPressed: _saveCaptureDirectory,
                    icon: const Icon(Icons.save_outlined, size: 16),
                    label: Text(s.isEn ? 'Save Path' : '保存路径'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () {
                      _captureDirController.clear();
                      notifier.setCaptureSaveDir(null);
                      setState(() {});
                    },
                    icon: const Icon(Icons.restore_rounded, size: 16),
                    label: Text(s.restoreDefaultPathBtn),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => ref
                        .read(deviceQuickActionsProvider)
                        .openCaptureDir(customDir: settings.captureSaveDir),
                    icon: const Icon(Icons.launch_rounded, size: 16),
                    label: Text(s.openFolderBtn),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _SettingsGroupCard(
          title: s.clipboardOptionTitle,
          description: s.clipboardOptionDesc,
          child: SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(s.clipboardOptionTitle),
            subtitle: Text(
              s.isEn
                  ? 'Windows supports universal CF_DIB + lossless PNG paste'
                  : 'Windows 原生写入 CF_DIB + 无损 PNG 双格式，直接 Ctrl+V 粘贴',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            value: settings.copyScreenshotToClipboard,
            onChanged: (v) => notifier.setCopyScreenshotToClipboard(v),
          ),
        ),
        const SizedBox(height: 16),
        _SettingsGroupCard(
          title: s.recordingPrefsTitle,
          description: s.recordingPrefsDesc,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    s.recordFormatLabel,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                  const SizedBox(width: 16),
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'mp4', label: Text('MP4')),
                      ButtonSegment(value: 'mkv', label: Text('MKV')),
                    ],
                    selected: <String>{
                      settings.recordFormat == 'mkv' ? 'mkv' : 'mp4',
                    },
                    onSelectionChanged: (sel) {
                      if (sel.isNotEmpty) {
                        notifier.setRecordPreferences(recordFormat: sel.first);
                      }
                    },
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(s.recordAudioToggleTitle),
                subtitle: Text(
                  s.recordAudioToggleDesc,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                value: settings.recordWithAudio,
                onChanged: (v) =>
                    notifier.setRecordPreferences(recordWithAudio: v),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _SettingsGroupCard(
          title: s.timeMachineTitle,
          description: s.timeMachineDesc,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(s.timeMachineEnableTitle),
                subtitle: Text(
                  s.isEn
                      ? 'Saves into timemachine_<Device>_<Package>_<Time>/ inside the capture folder above'
                      : '崩溃现场自动保存在上方截图目录中的 timemachine_<设备>_<包名>_<时间>/ 文件夹内',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                value: settings.crashTimeMachineEnabled,
                onChanged: (v) => notifier.setCrashTimeMachine(enabled: v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(s.timeMachineForegroundOnlyTitle),
                subtitle: Text(
                  s.timeMachineForegroundOnlyDesc,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                value: settings.crashTimeMachineForegroundOnly,
                onChanged: settings.crashTimeMachineEnabled
                    ? (v) => notifier.setCrashTimeMachine(foregroundOnly: v)
                    : null,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildShortcutsSection(
    BuildContext context,
    AppStrings s,
    AppSettings settings,
  ) {
    final notifier = ref.read(appSettingsProvider.notifier);
    final colorScheme = Theme.of(context).colorScheme;
    final isEn = s.isEn;
    final preset = settings.mouseBindPreset;

    final mouseBindings = switch (preset) {
      ScrcpyMouseBindPreset.standard => <(String, String, IconData)>[
          (
            isEn ? 'Right Click' : '鼠标右键',
            isEn ? 'Back (or wake screen)' : '返回上一页（熄屏时亮屏）',
            Icons.arrow_back_rounded,
          ),
          (
            isEn ? 'Middle Click' : '滚轮按下 (中键)',
            isEn ? 'Home' : '回到桌面 (Home)',
            Icons.home_outlined,
          ),
          (
            isEn ? 'Shift + Right / Side 4' : 'Shift + 右键 / 侧键 4',
            isEn ? 'Recents / App Switch' : '多任务切换 (最近应用)',
            Icons.crop_square_rounded,
          ),
          (
            isEn ? 'Shift + Middle / Side 5' : 'Shift + 中键 / 侧键 5',
            isEn ? 'Expand Notifications' : '下拉展开通知栏',
            Icons.notifications_none_rounded,
          ),
        ],
      ScrcpyMouseBindPreset.recentsOnMiddle => <(String, String, IconData)>[
          (
            isEn ? 'Right Click' : '鼠标右键',
            isEn ? 'Back (or wake screen)' : '返回上一页（熄屏时亮屏）',
            Icons.arrow_back_rounded,
          ),
          (
            isEn ? 'Middle Click' : '滚轮按下 (中键)',
            isEn ? 'Recents / App Switch' : '多任务切换（三键无侧键单手神器）',
            Icons.crop_square_rounded,
          ),
          (
            isEn ? 'Shift + Right / Side 4' : 'Shift + 右键 / 侧键 4',
            isEn ? 'Home' : '回到桌面 (Home)',
            Icons.home_outlined,
          ),
          (
            isEn ? 'Shift + Middle / Side 5' : 'Shift + 中键 / 侧键 5',
            isEn ? 'Expand Notifications' : '下拉展开通知栏',
            Icons.notifications_none_rounded,
          ),
        ],
      ScrcpyMouseBindPreset.passthrough => <(String, String, IconData)>[
          (
            isEn ? 'Right / Middle Click' : '右键 / 中键直接点击',
            isEn ? 'Forward directly to Android app/game' : '原样透传给手机游戏或远程 App',
            Icons.sports_esports_outlined,
          ),
          (
            isEn ? 'Shift + Right Click' : 'Shift + 鼠标右键',
            isEn ? 'Back' : '返回上一页 (Back)',
            Icons.arrow_back_rounded,
          ),
          (
            isEn ? 'Shift + Middle Click' : 'Shift + 滚轮中键',
            isEn ? 'Home' : '回到桌面 (Home)',
            Icons.home_outlined,
          ),
          (
            isEn ? 'Shift + Side 4' : 'Shift + 侧键 4',
            isEn ? 'Recents / App Switch' : '多任务切换 (最近应用)',
            Icons.crop_square_rounded,
          ),
        ],
    };

    final keyboardItems = <(String, String)>[
      ('Alt + B', isEn ? 'Back' : '返回'),
      ('Alt + H', isEn ? 'Home' : '主页'),
      ('Alt + S', isEn ? 'Recents' : '多任务'),
      ('Alt + O', isEn ? 'Phone Screen Off' : '熄屏投屏'),
      ('Alt + Shift + O', isEn ? 'Wake Phone Screen' : '点亮手机屏幕'),
      ('Alt + F', isEn ? 'Toggle Fullscreen' : '全屏切换'),
      ('Alt + R', isEn ? 'Rotate Screen' : '旋转屏幕'),
      ('Alt + ↑ / ↓', isEn ? 'Volume + / -' : '音量加 / 减'),
      ('Alt + N', isEn ? 'Notifications' : '展开通知栏'),
      ('Ctrl + C / V', isEn ? 'Sync Clipboard' : '电脑手机双向剪贴板'),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SettingsGroupCard(
          title: s.shortcutsMouseSettingsTitle,
          description: s.shortcutsMouseSettingsDesc,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SegmentedButton<ScrcpyMouseBindPreset>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(
                    value: ScrcpyMouseBindPreset.standard,
                    label: Text(isEn ? 'Standard' : '标准模式（推荐）'),
                  ),
                  ButtonSegment(
                    value: ScrcpyMouseBindPreset.recentsOnMiddle,
                    label: Text(isEn ? '3-Button (M=Recents)' : '三键（中键多任务）'),
                  ),
                  ButtonSegment(
                    value: ScrcpyMouseBindPreset.passthrough,
                    label: Text(isEn ? 'Game Passthrough' : '游戏透传'),
                  ),
                ],
                selected: <ScrcpyMouseBindPreset>{preset},
                onSelectionChanged: (sel) {
                  if (sel.isNotEmpty) notifier.setMouseBindPreset(sel.first);
                },
              ),
              const SizedBox(height: 12),
              Container(
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: colorScheme.outlineVariant.withValues(alpha: 0.7),
                  ),
                ),
                child: Column(
                  children: [
                    for (var i = 0; i < mouseBindings.length; i++) ...[
                      if (i > 0)
                        Divider(
                          height: 1,
                          color: colorScheme.outlineVariant
                              .withValues(alpha: 0.45),
                        ),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 9,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              mouseBindings[i].$3,
                              size: 16,
                              color: colorScheme.primary,
                            ),
                            const SizedBox(width: 10),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: colorScheme.surface,
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: colorScheme.outlineVariant,
                                ),
                              ),
                              child: Text(
                                mouseBindings[i].$1,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                mouseBindings[i].$2,
                                style: const TextStyle(fontSize: 12.5),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _SettingsGroupCard(
          title: s.shortcutsKeyboardSection,
          description: isEn
              ? 'Built-in scrcpy shortcuts active whenever the mirroring window is focused.'
              : '投屏窗口获得焦点时直接生效的常用键盘快捷键。',
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final item in keyboardItems)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: colorScheme.outlineVariant.withValues(alpha: 0.6),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: colorScheme.surface,
                          borderRadius: BorderRadius.circular(5),
                          border: Border.all(color: colorScheme.outlineVariant),
                        ),
                        child: Text(
                          item.$1,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        item.$2,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _SettingsGroupCard(
          title: s.shortcutsReopenGuideTitle,
          description: s.shortcutsReopenGuideDesc,
          child: OutlinedButton.icon(
            onPressed: () {
              showDialog<void>(
                context: context,
                builder: (_) => MirrorShortcutsGuideDialog(
                  initialPreset: settings.mouseBindPreset,
                  isFirstTime: false,
                  onSelectPreset: (next) => notifier.setMouseBindPreset(next),
                ),
              );
            },
            icon: const Icon(Icons.mouse_outlined, size: 16),
            label: Text(s.reopenGuideBtn),
          ),
        ),
      ],
    );
  }

  Widget _buildAppearanceSection(
    BuildContext context,
    AppStrings s,
    AppSettings settings,
  ) {
    final notifier = ref.read(appSettingsProvider.notifier);
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SettingsGroupCard(
          title: s.themeModeTitle,
          description: s.themeModeDesc,
          child: SegmentedButton<ThemeMode>(
            segments: [
              ButtonSegment(
                value: ThemeMode.system,
                label: Text(s.themeSystem),
                icon: const Icon(Icons.brightness_auto_rounded, size: 16),
              ),
              ButtonSegment(
                value: ThemeMode.light,
                label: Text(s.themeLight),
                icon: const Icon(Icons.light_mode_rounded, size: 16),
              ),
              ButtonSegment(
                value: ThemeMode.dark,
                label: Text(s.themeDark),
                icon: const Icon(Icons.dark_mode_rounded, size: 16),
              ),
            ],
            selected: <ThemeMode>{settings.themeMode},
            onSelectionChanged: (sel) {
              if (sel.isNotEmpty) notifier.setThemeMode(sel.first);
            },
          ),
        ),
        const SizedBox(height: 16),
        _SettingsGroupCard(
          title: s.accentColorTitle,
          description: s.accentColorDesc,
          child: Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final preset in AppAccentColor.values)
                _AccentSwatchCard(
                  preset: preset,
                  label: s.isEn ? preset.enName : preset.zhName,
                  selected: settings.accentColor == preset,
                  borderColor: colorScheme.outlineVariant,
                  onTap: () => notifier.setAccentColor(preset),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPathsSection(BuildContext context, AppStrings s) {
    return _SettingsGroupCard(
      title: s.isEn ? 'Executable Path Overrides' : '自定义可执行文件路径',
      description: s.isEn
          ? 'Leave blank to use Managed Hot-Update -> Bundled Standard -> System PATH automatically.'
          : '留空则自动按优先级使用：在线热升级版 > 内嵌标准版 > 系统 PATH。',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _adbController,
                  decoration: InputDecoration(
                    labelText: s.isEn ? 'Custom adb path' : '自定义 adb 路径',
                    hintText: r'C:\platform-tools\adb.exe',
                    border: const OutlineInputBorder(),
                    isDense: true,
                    suffixIcon: _adbController.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: s.isEn ? 'Clear' : '清空',
                            icon: const Icon(Icons.clear, size: 18),
                            onPressed: () {
                              _adbController.clear();
                              setState(() {});
                            },
                          ),
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: () => _pickExecutable(_adbController),
                child: Text(s.isEn ? 'Browse...' : '浏览...'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _scrcpyController,
                  decoration: InputDecoration(
                    labelText: s.isEn ? 'Custom scrcpy path' : '自定义 scrcpy 路径',
                    hintText: r'D:\tools\scrcpy-win64\scrcpy.exe',
                    border: const OutlineInputBorder(),
                    isDense: true,
                    suffixIcon: _scrcpyController.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: s.isEn ? 'Clear' : '清空',
                            icon: const Icon(Icons.clear, size: 18),
                            onPressed: () {
                              _scrcpyController.clear();
                              setState(() {});
                            },
                          ),
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: () => _pickExecutable(_scrcpyController),
                child: Text(s.isEn ? 'Browse...' : '浏览...'),
              ),
            ],
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: _savingPaths ? null : _saveCustomPaths,
            icon: _savingPaths
                ? const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.save_outlined, size: 18),
            label: Text(s.isEn ? 'Save & Re-probe' : '保存路径并重新检测'),
          ),
        ],
      ),
    );
  }
}

class _NavTile extends StatelessWidget {
  const _NavTile({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Material(
      color: selected
          ? colorScheme.primaryContainer.withValues(alpha: 0.7)
          : Colors.transparent,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Icon(
                icon,
                size: 18,
                color: selected
                    ? colorScheme.onPrimaryContainer
                    : colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    color: selected
                        ? colorScheme.onPrimaryContainer
                        : colorScheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingsGroupCard extends StatelessWidget {
  const _SettingsGroupCard({
    required this.title,
    required this.description,
    required this.child,
  });

  final String title;
  final String description;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 4),
            Text(
              description,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 14),
            child,
          ],
        ),
      ),
    );
  }
}

class _CloseBehaviorOptionTile extends StatelessWidget {
  const _CloseBehaviorOptionTile({
    required this.icon,
    required this.title,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Material(
      color: selected
          ? colorScheme.primaryContainer.withValues(alpha: 0.45)
          : colorScheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: selected ? colorScheme.primary : colorScheme.outlineVariant,
            ),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                size: 18,
                color: selected
                    ? colorScheme.primary
                    : colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ),
              Icon(
                selected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_off_rounded,
                size: 18,
                color: selected
                    ? colorScheme.primary
                    : colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AccentSwatchCard extends StatelessWidget {
  const _AccentSwatchCard({
    required this.preset,
    required this.label,
    required this.selected,
    required this.borderColor,
    required this.onTap,
  });

  final AppAccentColor preset;
  final String label;
  final bool selected;
  final Color borderColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected
          ? preset.color.withValues(alpha: 0.12)
          : Theme.of(context).colorScheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Container(
          width: 128,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              width: selected ? 1.8 : 1,
              color: selected ? preset.color : borderColor,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: preset.color,
                  shape: BoxShape.circle,
                ),
                child: selected
                    ? const Icon(Icons.check, size: 14, color: Colors.white)
                    : null,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RuntimeUpdaterSection extends StatelessWidget {
  const _RuntimeUpdaterSection({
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
    final s = AppStrings.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final env = envAsync.value;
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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        envAsync.when(
          loading: () => const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: LinearProgressIndicator(),
          ),
          error: (e, _) => Text(
            '${s.isEn ? "Probe failed" : "探测失败"}: $e',
            style: TextStyle(color: colorScheme.error),
          ),
          data: (data) => _EnvironmentSummaryCard(env: data),
        ),
        const SizedBox(height: 16),
        _SettingsGroupCard(
          title: s.runtimeUpdateTitle,
          description: s.runtimeUpdateDesc,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: mirrorController,
                      enabled: !updater.isBusy,
                      decoration: InputDecoration(
                        labelText: s.mirrorPrefixLabel,
                        hintText: s.mirrorPrefixHint,
                        border: const OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: manifestController,
                      enabled: !updater.isBusy,
                      decoration: InputDecoration(
                        labelText: s.customManifestLabel,
                        hintText: s.customManifestHint,
                        border: const OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    onPressed: updater.isBusy ? null : onCheckUpdates,
                    icon: const Icon(Icons.cloud_sync_rounded, size: 18),
                    label: Text(s.checkOnlineUpdateBtn),
                  ),
                  OutlinedButton.icon(
                    onPressed: updater.isBusy ? null : onImportOffline,
                    icon: const Icon(Icons.archive_outlined, size: 18),
                    label: Text(s.importOfflineBtn),
                  ),
                  if (updater.isBusy &&
                      progress.stage == RuntimeUpdateStage.downloading)
                    TextButton.icon(
                      onPressed: onCancelDownload,
                      icon: const Icon(Icons.cancel_outlined, size: 18),
                      label: Text(s.cancelDownloadBtn),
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
                              s.latestReleaseLabel(
                                release.version,
                                hasNewerVersion,
                              ),
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700),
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
                        label: Text(
                          hasNewerVersion
                              ? s.downloadAndUpgradeBtn
                              : s.reinstallBtn,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (inventory != null &&
                  (inventory.installedVersions.isNotEmpty ||
                      inventory.hasBundledRuntime)) ...[
                const Divider(height: 28),
                Row(
                  children: [
                    Text(
                      s.installedVersionsTitle,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const Spacer(),
                    if (inventory.activeVersion != null)
                      TextButton(
                        onPressed: updater.isBusy ? null : onResetToBundled,
                        child: Text(
                          inventory.hasBundledRuntime
                              ? s.resetToBundledBtn
                              : s.resetToPathBtn,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                if (inventory.installedVersions.isEmpty)
                  Text(
                    inventory.hasBundledRuntime
                        ? s.usingBundledHint(inventory.bundledDir!)
                        : s.noManagedVersionsHint,
                    style: Theme.of(context).textTheme.bodySmall,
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
                              border:
                                  Border.all(color: colorScheme.outlineVariant),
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
                                    'v${item.version}  (${item.origin == "offline" ? s.originOffline : s.originOnline})',
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                if (item.version == inventory.activeVersion)
                                  Text(
                                    s.activeTag,
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      color: Colors.green,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  )
                                else
                                  TextButton(
                                    onPressed: updater.isBusy
                                        ? null
                                        : () => onSwitchVersion(item.version),
                                    child: Text(s.switchToVersionBtn),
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
        ),
      ],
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

class _EnvironmentSummaryCard extends StatelessWidget {
  const _EnvironmentSummaryCard({required this.env});

  final EnvironmentStatus env;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final cap = env.scrcpyCapability;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(
              alpha: 0.45,
            ),
        borderRadius: BorderRadius.circular(12),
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
                _CapabilityChip(label: s.capAudio, enabled: cap.supportsAudio),
                _CapabilityChip(label: s.capCamera, enabled: cap.supportsCamera),
                _CapabilityChip(
                  label: s.capVirtualDisplay,
                  enabled: cap.supportsNewDisplay,
                ),
                _CapabilityChip(
                  label: s.capStartApp,
                  enabled: cap.supportsStartApp,
                ),
                _CapabilityChip(
                  label: s.capGamepad,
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
    final s = AppStrings.of(context);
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
                        : s.notReady,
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
                      s.binarySourceLabel(info.source),
                      style: TextStyle(
                        fontSize: 10.5,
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
                    : (info.error ?? s.notFound),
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
