import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_localizations.dart';
import '../../app/app_typography.dart';
import '../../app/providers.dart';
import '../../core/adb/adb_server_endpoint.dart';
import '../../core/adb/device_quick_actions.dart';
import '../../core/app_version.dart';
import '../../core/binary/binary_info.dart';
import '../../core/binary/runtime_manager.dart';
import '../../core/binary/runtime_models.dart';
import '../../core/ios/ios_mirror_config.dart';
import '../../core/ios/ios_runtime_resolver.dart';
import '../../core/scrcpy/scrcpy_launch_config.dart';
import '../../core/storage/app_settings_store.dart';
import '../../core/update/app_update_models.dart';
import '../bridge/studio_companion_dialog.dart';
import '../ios/ios_mirror_notifier.dart';
import '../mirroring/mirror_shortcuts_guide_dialog.dart';
import 'runtime_updater_notifier.dart';

enum SettingsSection {
  general,
  capture,
  shortcuts,
  appearance,
  runtime,
  paths,
  ios,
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
  late final TextEditingController _adbHostController;
  late final TextEditingController _adbPortController;
  late final TextEditingController _mirrorController;
  late final TextEditingController _manifestController;
  late final TextEditingController _captureDirController;
  late final TextEditingController _iosReceiverNameController;
  late final TextEditingController _iosPinController;
  late final TextEditingController _iosWdaUrlController;
  late final TextEditingController _iosMjpegPortController;
  bool _savingPaths = false;
  bool _savingAdbServer = false;
  bool _testingAdbServer = false;
  bool _aligningStudioAdb = false;

  @override
  void initState() {
    super.initState();
    _section = widget.initialSection;
    final settings = ref.read(appSettingsProvider).value;
    _adbController = TextEditingController(text: settings?.customAdbPath ?? '');
    _scrcpyController =
        TextEditingController(text: settings?.customScrcpyPath ?? '');
    _adbHostController =
        TextEditingController(text: settings?.adbServerHost ?? '');
    _adbPortController = TextEditingController(
      text: settings?.adbServerPort?.toString() ?? '',
    );
    _mirrorController =
        TextEditingController(text: settings?.runtimeMirrorPrefix ?? '');
    _manifestController =
        TextEditingController(text: settings?.runtimeCustomManifestUrl ?? '');
    _captureDirController =
        TextEditingController(text: settings?.captureSaveDir ?? '');
    final iosCfg = settings?.iosMirrorConfig ?? const IosAirPlayConfig();
    _iosReceiverNameController =
        TextEditingController(text: iosCfg.receiverName);
    _iosPinController = TextEditingController(text: iosCfg.pinCode);
    _iosWdaUrlController = TextEditingController(text: iosCfg.wdaEndpoint);
    _iosMjpegPortController =
        TextEditingController(text: '${iosCfg.wdaMjpegPort}');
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
    _adbHostController.dispose();
    _adbPortController.dispose();
    _mirrorController.dispose();
    _manifestController.dispose();
    _captureDirController.dispose();
    _iosReceiverNameController.dispose();
    _iosPinController.dispose();
    _iosWdaUrlController.dispose();
    _iosMjpegPortController.dispose();
    super.dispose();
  }

  Future<void> _updateIosConfig(
    IosAirPlayConfig Function(IosAirPlayConfig current) transform,
  ) async {
    final current =
        (ref.read(appSettingsProvider).value ?? const AppSettings())
            .iosMirrorConfig;
    await ref
        .read(appSettingsProvider.notifier)
        .setIosMirrorConfig(transform(current));
  }

  Future<void> _commitIosTextFields() async {
    final mjpegPort = int.tryParse(_iosMjpegPortController.text.trim());
    await _updateIosConfig(
      (c) => c.copyWith(
        receiverName: _iosReceiverNameController.text.trim().isEmpty
            ? 'fScrcpy'
            : _iosReceiverNameController.text.trim(),
        pinCode: _iosPinController.text.replaceAll(RegExp(r'[^0-9]'), ''),
        wdaEndpoint: _iosWdaUrlController.text.trim().isEmpty
            ? 'http://127.0.0.1:8100'
            : _iosWdaUrlController.text.trim(),
        wdaMjpegPort: (mjpegPort != null && mjpegPort >= 1 && mjpegPort <= 65535)
            ? mjpegPort
            : c.wdaMjpegPort,
      ),
    );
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

  Future<void> _alignWithAndroidStudioAdb(String studioAdbPath) async {
    final s = AppStrings.of(context);
    setState(() => _aligningStudioAdb = true);
    try {
      _adbController.text = studioAdbPath;
      await ref.read(appSettingsProvider.notifier).setBinaryPaths(
            adbPath: studioAdbPath,
            scrcpyPath: _scrcpyController.text,
          );
      await ref.read(environmentStatusProvider.notifier).refresh();
      ref.read(deviceRegistryProvider.notifier).reconnectTracker();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            s.t.settingsAlignedWithAndroidStudioAdb(studioAdbPath),
          ),
          duration: const Duration(seconds: 3),
        ),
      );
    } finally {
      if (mounted) setState(() => _aligningStudioAdb = false);
    }
  }

  Future<void> _resetAdbPathToAuto() async {
    final s = AppStrings.of(context);
    setState(() => _aligningStudioAdb = true);
    try {
      _adbController.clear();
      await ref.read(appSettingsProvider.notifier).setBinaryPaths(
            adbPath: '',
            scrcpyPath: _scrcpyController.text,
          );
      await ref.read(environmentStatusProvider.notifier).refresh();
      ref.read(deviceRegistryProvider.notifier).reconnectTracker();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            s.t.settingsRestoredAutomaticAdbResolution,
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    } finally {
      if (mounted) setState(() => _aligningStudioAdb = false);
    }
  }

  Future<void> _saveAdbServerConfig() async {
    final s = AppStrings.of(context);
    final rawPort = _adbPortController.text.trim();
    int? parsedPort;
    if (rawPort.isNotEmpty) {
      parsedPort = AdbServerEndpoint.parsePort(rawPort);
      if (parsedPort == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              s.t.settingsInvalidPortNumberPleaseEnter,
            ),
            duration: const Duration(seconds: 3),
          ),
        );
        return;
      }
    }

    setState(() => _savingAdbServer = true);
    try {
      await ref.read(appSettingsProvider.notifier).setAdbServerConfig(
            host: _adbHostController.text,
            port: parsedPort,
          );
      ref.read(adbSocketClientProvider).resetEndpointFallback();
      ref.read(deviceRegistryProvider.notifier).reconnectTracker();
      if (!mounted) return;
      final endpoint = ref.read(configuredAdbEndpointProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            s.t.settingsAdbServerEndpointSavedReconnecting(endpoint.address),
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    } finally {
      if (mounted) setState(() => _savingAdbServer = false);
    }
  }

  Future<void> _resetAdbServerConfig() async {
    _adbHostController.clear();
    _adbPortController.clear();
    setState(() {});
    await _saveAdbServerConfig();
  }

  Future<void> _testAdbServerEndpoint() async {
    final s = AppStrings.of(context);
    final rawPort = _adbPortController.text.trim();
    int? parsedPort;
    if (rawPort.isNotEmpty) {
      parsedPort = AdbServerEndpoint.parsePort(rawPort);
      if (parsedPort == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              s.t.settingsInvalidPortNumber165535,
            ),
          ),
        );
        return;
      }
    }
    final probeTarget = AdbServerEndpoint.resolve(
      customHost: _adbHostController.text,
      customPort: parsedPort,
    );

    setState(() => _testingAdbServer = true);
    try {
      final version = await ref
          .read(adbSocketClientProvider)
          .probeServerVersion(probeTarget, autoStartServer: false);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            s.t.settingsConnectedToAdbServerAt(probeTarget.address, version),
          ),
          duration: const Duration(seconds: 3),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            s.t.settingsCannotReachAdbServerAt(probeTarget.address, e),
          ),
          duration: const Duration(seconds: 4),
        ),
      );
    } finally {
      if (mounted) setState(() => _testingAdbServer = false);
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
                      const SizedBox(height: 4),
                      _NavTile(
                        icon: Icons.tablet_mac_rounded,
                        label: s.t.iosNavTitle,
                        selected: _section == SettingsSection.ios,
                        onTap: () =>
                            setState(() => _section = SettingsSection.ios),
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
                      SettingsSection.paths =>
                        _buildPathsSection(context, s, settings),
                      SettingsSection.ios =>
                        _buildIosSection(context, s, settings),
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
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final lang in AppLanguage.values)
                ChoiceChip(
                  avatar: lang == AppLanguage.system
                      ? const Icon(Icons.translate_rounded, size: 16)
                      : null,
                  label: Text(
                    lang == AppLanguage.system ? s.langSystem : lang.nativeLabel,
                  ),
                  selected: settings.language == lang,
                  onSelected: (_) => notifier.setLanguage(lang),
                ),
            ],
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
        const SizedBox(height: 16),
        _buildAppUpdateCard(context, s, settings),
      ],
    );
  }

  Widget _buildAppUpdateCard(
    BuildContext context,
    AppStrings s,
    AppSettings settings,
  ) {
    final colorScheme = Theme.of(context).colorScheme;
    final notifier = ref.read(appSettingsProvider.notifier);
    final updateState = ref.watch(appUpdateProvider);
    final updateNotifier = ref.read(appUpdateProvider.notifier);
    final release = updateState.availableRelease;
    final staged = updateState.stagedUpdate;
    final progress = updateState.progress;

    final inPlaceSupported = updateState.canApplyInPlace ?? true;
    final modeBadge = inPlaceSupported
        ? (s.t.settingsInstallFreeInPlaceSwap)
        : (s.t.settingsReadOnlyDirFallback);

    return _SettingsGroupCard(
      title: s.t.settingsAppAutoUpdateInstallFree,
      description: s.t.settingsDownloadsTheVerifiedPortableRelease,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: colorScheme.secondaryContainer.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  s.t.settingsCurrent(AppVersion.display, modeBadge),
                  style: AppTypography.mono(
                    context,
                    fontSize: 12,
                    color: colorScheme.onSecondaryContainer,
                  ),
                ),
              ),
              if (progress.stage == AppUpdateStage.upToDate)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.check_circle_rounded,
                      size: 16,
                      color: Colors.green,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      s.t.settingsAlreadyUpToDate,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.green,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 10),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: settings.autoCheckAppUpdates,
            title: Text(
              s.t.settingsCheckForUpdatesAutomaticallyOn,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w500,
              ),
            ),
            onChanged: (v) => notifier.setAppUpdatePreferences(
              autoCheckAppUpdates: v,
            ),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: settings.includePrereleaseUpdates,
            title: Text(
              s.t.settingsIncludeBetaPreReleaseBuilds,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w500,
              ),
            ),
            subtitle: Text(
              s.t.settingsReceiveEarlyAccessToBeta,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            onChanged: (v) => notifier.setAppUpdatePreferences(
              includePrereleaseUpdates: v,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.tonalIcon(
                onPressed: updateState.isBusy
                    ? null
                    : () => updateNotifier.checkForUpdates(silent: false),
                icon: progress.stage == AppUpdateStage.checking
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh_rounded, size: 18),
                label: Text(s.t.settingsCheckForUpdates),
              ),
              if (progress.stage == AppUpdateStage.downloading)
                TextButton.icon(
                  onPressed: updateNotifier.cancelDownload,
                  icon: const Icon(Icons.cancel_outlined, size: 18),
                  label: Text(s.cancelDownloadBtn),
                ),
            ],
          ),
          if (updateState.isBusy &&
              progress.stage != AppUpdateStage.checking) ...[
            const SizedBox(height: 12),
            LinearProgressIndicator(value: progress.fraction),
            const SizedBox(height: 4),
            Text(
              _formatAppUpdateProgress(s, progress),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
          if (updateState.errorMessage != null) ...[
            const SizedBox(height: 8),
            SelectableText(
              updateState.errorMessage!,
              style: TextStyle(fontSize: 12, color: colorScheme.error),
            ),
          ],
          if (release != null) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colorScheme.primaryContainer.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: colorScheme.primary.withValues(alpha: 0.4),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              release.isPrerelease
                                  ? s.t.settingsNewVersionPrerelease(
                                      release.version)
                                  : s.t.settingsNewVersionAvailable(
                                      release.version),
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${release.primaryAsset.name}${release.primaryAsset.sizeBytes != null ? " · ${(release.primaryAsset.sizeBytes! / (1024 * 1024)).toStringAsFixed(1)} MB" : ""}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      if (updateState.isReadyToApply && staged != null)
                        FilledButton.icon(
                          onPressed: updateState.isBusy
                              ? null
                              : updateNotifier.applyStagedUpdateAndRestart,
                          icon: Icon(
                            staged.applyMode == AppUpdateApplyMode.manualPackage
                                ? Icons.folder_open_rounded
                                : Icons.restart_alt_rounded,
                            size: 18,
                          ),
                          label: Text(
                            staged.applyMode == AppUpdateApplyMode.manualPackage
                                ? (s.t.shellOpenPackage)
                                : (s.t.settingsRestartUpdate),
                          ),
                        )
                      else
                        FilledButton.icon(
                          onPressed: updateState.isBusy
                              ? null
                              : updateNotifier.downloadAndStageUpdate,
                          icon: const Icon(Icons.download_rounded, size: 18),
                          label: Text(
                            s.t.settingsDownloadUpdate,
                          ),
                        ),
                    ],
                  ),
                  if (release.htmlUrl.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    TextButton.icon(
                      style: TextButton.styleFrom(
                        padding: EdgeInsets.zero,
                        minimumSize: const Size(0, 28),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      onPressed: () =>
                          updateNotifier.openReleaseUrl(release.htmlUrl),
                      icon: const Icon(Icons.open_in_new_rounded, size: 14),
                      label: Text(
                        s.t.settingsViewReleaseNotesOnGithub,
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  static String _formatAppUpdateProgress(
    AppStrings s,
    AppUpdateProgress progress,
  ) {
    if (progress.stage == AppUpdateStage.downloading &&
        progress.totalBytes > 0) {
      final rxMb = (progress.receivedBytes / (1024 * 1024)).toStringAsFixed(1);
      final totalMb = (progress.totalBytes / (1024 * 1024)).toStringAsFixed(1);
      final pct = ((progress.fraction ?? 0) * 100).toStringAsFixed(0);
      return s.t.settingsDownloadingMb(rxMb, totalMb, pct);
    }
    return switch (progress.stage) {
      AppUpdateStage.verifying =>
        s.t.settingsVerifyingSha256Checksum,
      AppUpdateStage.staging => s.t.settingsExtractingIntoIsolatedStagingDirectory,
      AppUpdateStage.applying => s.t.settingsHandingOffToUpdaterRestarting,
      _ => progress.message,
    };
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
                                tooltip: s.t.coreClear,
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
                    label: Text(s.t.settingsSavePath),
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
              s.t.settingsWindowsSupportsUniversalCfDib,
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
                  s.t.settingsSavesIntoTimemachineDevicePackage,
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
    final preset = settings.mouseBindPreset;

    final mouseBindings = switch (preset) {
      ScrcpyMouseBindPreset.standard => <(String, String, IconData)>[
          (
            s.t.settingsRightClick,
            s.t.settingsBackOrWakeScreen,
            Icons.arrow_back_rounded,
          ),
          (
            s.t.settingsMiddleClick,
            s.t.settingsHome,
            Icons.home_outlined,
          ),
          (
            s.t.settingsShiftRightSide4,
            s.t.settingsRecentsAppSwitch,
            Icons.crop_square_rounded,
          ),
          (
            s.t.settingsShiftMiddleSide5,
            s.t.settingsExpandNotifications,
            Icons.notifications_none_rounded,
          ),
        ],
      ScrcpyMouseBindPreset.recentsOnMiddle => <(String, String, IconData)>[
          (
            s.t.settingsRightClick,
            s.t.settingsBackOrWakeScreen,
            Icons.arrow_back_rounded,
          ),
          (
            s.t.settingsMiddleClick,
            s.t.settingsRecentsAppSwitch2,
            Icons.crop_square_rounded,
          ),
          (
            s.t.settingsShiftRightSide4,
            s.t.settingsHome,
            Icons.home_outlined,
          ),
          (
            s.t.settingsShiftMiddleSide5,
            s.t.settingsExpandNotifications,
            Icons.notifications_none_rounded,
          ),
        ],
      ScrcpyMouseBindPreset.passthrough => <(String, String, IconData)>[
          (
            s.t.settingsRightMiddleClick,
            s.t.settingsForwardDirectlyToAndroidApp,
            Icons.sports_esports_outlined,
          ),
          (
            s.t.settingsShiftRightClick,
            s.t.settingsBack,
            Icons.arrow_back_rounded,
          ),
          (
            s.t.settingsShiftMiddleClick,
            s.t.settingsHome,
            Icons.home_outlined,
          ),
          (
            s.t.settingsShiftSide4,
            s.t.settingsRecentsAppSwitch,
            Icons.crop_square_rounded,
          ),
        ],
    };

    final keyboardItems = <(String, String)>[
      ('Alt + B', s.t.coreBack),
      ('Alt + H', s.t.coreHome),
      ('Alt + S', s.t.settingsRecents),
      ('Alt + O', s.t.settingsPhoneScreenOff),
      ('Alt + Shift + O', s.t.settingsWakePhoneScreen),
      ('Alt + F', s.t.settingsToggleFullscreen),
      ('Alt + R', s.t.coreRotateScreen),
      ('Alt + ↑ / ↓', s.t.settingsVolume),
      ('Alt + N', s.t.settingsNotifications),
      ('Ctrl + C / V', s.t.settingsSyncClipboard),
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
                    label: Text(s.t.settingsMouseStandard),
                  ),
                  ButtonSegment(
                    value: ScrcpyMouseBindPreset.recentsOnMiddle,
                    label: Text(s.t.settingsMouseThreeButton),
                  ),
                  ButtonSegment(
                    value: ScrcpyMouseBindPreset.passthrough,
                    label: Text(s.t.settingsMouseGamePassthrough),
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
          description: s.t.settingsShortcutsKeyboardDesc,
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
                  label: s.accentColorLabel(preset),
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

  Widget _buildPathsSection(
    BuildContext context,
    AppStrings s,
    AppSettings settings,
  ) {
    final colorScheme = Theme.of(context).colorScheme;
    final activeEndpoint = ref.watch(activeAdbEndpointProvider);
    final envAsync = ref.watch(environmentStatusProvider);
    final alignment = envAsync.value?.adbAlignment;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildCompanionPluginCard(context, s),
        const SizedBox(height: 16),
        _buildAdbAlignmentCard(
          context,
          s,
          settings,
          alignment,
          isProbing: envAsync.isLoading,
        ),
        const SizedBox(height: 16),
        _SettingsGroupCard(
          title: s.t.settingsAdbServerHostPort,
          description: s.t.settingsLeaveBlankToInheritAndroid,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: colorScheme.secondaryContainer.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.hub_outlined,
                      size: 15,
                      color: colorScheme.primary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      s.t.settingsActiveEndpoint(activeEndpoint.address, s.adbEndpointSourceLabel(activeEndpoint.source)),
                      style: AppTypography.mono(
                        context,
                        fontSize: 12,
                        color: colorScheme.onSecondaryContainer,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: TextField(
                      controller: _adbHostController,
                      decoration: InputDecoration(
                        labelText: s.t.settingsAdbServerHostOptional,
                        hintText: AdbServerEndpoint.defaultHost,
                        border: const OutlineInputBorder(),
                        isDense: true,
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: TextField(
                      controller: _adbPortController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(5),
                      ],
                      decoration: InputDecoration(
                        labelText: s.t.settingsAdbServerPort165535,
                        hintText: '${AdbServerEndpoint.defaultPort}',
                        border: const OutlineInputBorder(),
                        isDense: true,
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: settings.autoFallbackAdbPort,
                title: Text(
                  s.t.settingsAutoSwitchToAFree,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                subtitle: Text(
                  s.t.settingsReusesHealthyAdbServersLike,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                onChanged: (enabled) {
                  ref
                      .read(appSettingsProvider.notifier)
                      .setAdbServerConfig(
                        host: settings.adbServerHost,
                        port: settings.adbServerPort,
                        autoFallbackPort: enabled,
                      );
                },
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    onPressed: _savingAdbServer ? null : _saveAdbServerConfig,
                    icon: _savingAdbServer
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.save_outlined, size: 18),
                    label: Text(
                      s.t.settingsSaveReconnect,
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed:
                        _testingAdbServer ? null : _testAdbServerEndpoint,
                    icon: _testingAdbServer
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.network_check_rounded, size: 18),
                    label: Text(
                      s.t.settingsTestConnection,
                    ),
                  ),
                  if (_adbHostController.text.isNotEmpty ||
                      _adbPortController.text.isNotEmpty)
                    TextButton(
                      onPressed:
                          _savingAdbServer ? null : _resetAdbServerConfig,
                      child: Text(
                        s.t.settingsResetDefault5037,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _SettingsGroupCard(
          title: s.t.settingsExecutablePathOverrides,
          description: s.t.settingsLeaveBlankToResolveAutomatically,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _adbController,
                      decoration: InputDecoration(
                        labelText: s.t.settingsCustomAdbPath,
                        hintText: r'C:\platform-tools\adb.exe',
                        border: const OutlineInputBorder(),
                        isDense: true,
                        suffixIcon: _adbController.text.isEmpty
                            ? null
                            : IconButton(
                                tooltip: s.t.coreClear,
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
                    child: Text(s.t.coreBrowse),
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
                        labelText:
                            s.t.settingsCustomScrcpyPath,
                        hintText: r'D:\tools\scrcpy-win64\scrcpy.exe',
                        border: const OutlineInputBorder(),
                        isDense: true,
                        suffixIcon: _scrcpyController.text.isEmpty
                            ? null
                            : IconButton(
                                tooltip: s.t.coreClear,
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
                    child: Text(s.t.coreBrowse),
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
                label: Text(s.t.settingsSaveReProbe),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildIosSection(
    BuildContext context,
    AppStrings s,
    AppSettings settings,
  ) {
    final iosCfg = settings.iosMirrorConfig;
    final airPlayActive = ref.watch(iosAirPlayProvider).isActive;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildIosUxPlayRuntimeCard(context, s, settings),
        const SizedBox(height: 16),
        _SettingsGroupCard(
          title: s.t.iosAirPlayCardTitle,
          description: s.t.iosAirPlayCardDesc,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _iosReceiverNameController,
                enabled: !airPlayActive,
                decoration: InputDecoration(
                  isDense: true,
                  labelText: s.t.iosReceiverNameLabel,
                  border: const OutlineInputBorder(),
                  prefixIcon: const Icon(Icons.airplay_rounded, size: 18),
                ),
                onSubmitted: (_) => _commitIosTextFields(),
                onTapOutside: (_) => _commitIosTextFields(),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: DropdownButtonFormField<IosAirPlayResolutionPreset>(
                      initialValue: iosCfg.resolution,
                      decoration: InputDecoration(
                        isDense: true,
                        labelText: s.t.iosResolutionLabel,
                        border: const OutlineInputBorder(),
                      ),
                      items: [
                        for (final preset in IosAirPlayResolutionPreset.values)
                          DropdownMenuItem(
                            value: preset,
                            child: Text(preset.shortLabel),
                          ),
                      ],
                      onChanged: airPlayActive
                          ? null
                          : (v) {
                              if (v != null) {
                                _updateIosConfig(
                                  (c) => c.copyWith(resolution: v),
                                );
                              }
                            },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: DropdownButtonFormField<int>(
                      initialValue: iosCfg.maxFps <= 30 ? 30 : 60,
                      decoration: InputDecoration(
                        isDense: true,
                        labelText: s.t.iosFpsLabel,
                        border: const OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem(value: 60, child: Text('60 fps')),
                        DropdownMenuItem(value: 30, child: Text('30 fps')),
                      ],
                      onChanged: airPlayActive
                          ? null
                          : (v) {
                              if (v != null) {
                                _updateIosConfig((c) => c.copyWith(maxFps: v));
                              }
                            },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(s.t.iosAudioToggle),
                value: iosCfg.enableAudio,
                onChanged: airPlayActive
                    ? null
                    : (v) => _updateIosConfig((c) => c.copyWith(enableAudio: v)),
              ),
              SwitchListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(s.t.iosLowLatencyToggle),
                value: iosCfg.lowLatency,
                onChanged: airPlayActive
                    ? null
                    : (v) => _updateIosConfig((c) => c.copyWith(lowLatency: v)),
              ),
              SwitchListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(s.t.iosPinToggle),
                value: iosCfg.enablePin,
                onChanged: airPlayActive
                    ? null
                    : (v) => _updateIosConfig((c) => c.copyWith(enablePin: v)),
              ),
              if (iosCfg.enablePin) ...[
                const SizedBox(height: 6),
                SizedBox(
                  width: 240,
                  child: TextField(
                    controller: _iosPinController,
                    enabled: !airPlayActive,
                    maxLength: 4,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: InputDecoration(
                      isDense: true,
                      counterText: '',
                      hintText: s.t.iosPinCodeHint,
                      border: const OutlineInputBorder(),
                    ),
                    onSubmitted: (_) => _commitIosTextFields(),
                    onTapOutside: (_) => _commitIosTextFields(),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        _SettingsGroupCard(
          title: s.t.iosWdaCardTitle,
          description: s.t.iosWdaCardDesc,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: TextField(
                      controller: _iosWdaUrlController,
                      decoration: InputDecoration(
                        isDense: true,
                        labelText: s.t.iosWdaEndpointLabel,
                        border: const OutlineInputBorder(),
                        prefixIcon: const Icon(Icons.link_rounded, size: 17),
                      ),
                      onSubmitted: (_) => _commitIosTextFields(),
                      onTapOutside: (_) => _commitIosTextFields(),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 1,
                    child: TextField(
                      controller: _iosMjpegPortController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(5),
                      ],
                      decoration: InputDecoration(
                        isDense: true,
                        labelText: s.t.iosWdaMjpegPortLabel,
                        border: const OutlineInputBorder(),
                      ),
                      onSubmitted: (_) => _commitIosTextFields(),
                      onTapOutside: (_) => _commitIosTextFields(),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(s.t.iosWdaAutoForwardUsb),
                value: iosCfg.autoForwardUsb,
                onChanged: (v) =>
                    _updateIosConfig((c) => c.copyWith(autoForwardUsb: v)),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildIosUxPlayRuntimeCard(
    BuildContext context,
    AppStrings s,
    AppSettings settings,
  ) {
    final cs = Theme.of(context).colorScheme;
    final envAsync = ref.watch(iosEnvironmentProvider);
    final env = envAsync.value;
    final installer = ref.watch(uxPlayInstallerProvider);
    final iosCfg = settings.iosMirrorConfig;

    final sourceLabel = switch (env?.uxPlay.sourceLabel) {
      'bundled' => s.t.iosSourceBundled,
      'managed' => s.t.iosSourceManaged,
      'custom' => s.t.iosSourceCustom,
      final other? => other,
      null => s.notInstalled,
    };

    final bonjourText = switch (env?.bonjourStatus) {
      IosBonjourStatus.nativeSupported => s.t.iosEnvBonjourNative,
      IosBonjourStatus.running => s.t.iosEnvBonjourRunning,
      IosBonjourStatus.installedStopped => s.t.iosEnvBonjourStopped,
      IosBonjourStatus.missing => s.t.iosEnvBonjourMissing,
      _ => s.detecting,
    };

    return _SettingsGroupCard(
      title: s.t.iosRuntimeCardTitle,
      description: s.t.iosRuntimeCardDesc,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              Chip(
                avatar: Icon(
                  (env?.uxPlay.isAvailable ?? false)
                      ? Icons.check_circle_rounded
                      : Icons.error_outline_rounded,
                  size: 16,
                  color: (env?.uxPlay.isAvailable ?? false)
                      ? Colors.green
                      : cs.error,
                ),
                label: Text(
                  (env?.uxPlay.isAvailable ?? false)
                      ? s.t.iosEnvUxPlayReady(sourceLabel)
                      : s.t.iosEnvUxPlayMissing,
                  style: const TextStyle(fontSize: 12),
                ),
              ),
              Chip(
                avatar: const Icon(Icons.wifi_tethering_rounded, size: 15),
                label: Text(bonjourText, style: const TextStyle(fontSize: 12)),
              ),
            ],
          ),
          if (env?.uxPlay.executablePath != null) ...[
            const SizedBox(height: 6),
            SelectableText(
              env!.uxPlay.executablePath!,
              style: AppTypography.mono(
                context,
                fontSize: 11,
                color: cs.onSurfaceVariant,
              ),
            ),
          ],
          if (installer.isBusy) ...[
            const SizedBox(height: 10),
            LinearProgressIndicator(value: installer.fraction),
            const SizedBox(height: 4),
            Text(
              installer.message,
              style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
            ),
          ] else if (installer.errorMessage != null) ...[
            const SizedBox(height: 8),
            Text(
              installer.errorMessage!,
              style: TextStyle(fontSize: 12, color: cs.error),
            ),
          ],
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (Platform.isWindows || Platform.isMacOS)
                FilledButton.icon(
                  onPressed: installer.isBusy
                      ? null
                      : () async {
                          if (Platform.isWindows) {
                            await ref
                                .read(uxPlayInstallerProvider.notifier)
                                .downloadLatestWindows();
                          } else {
                            await ref
                                .read(uxPlayInstallerProvider.notifier)
                                .installViaHomebrew();
                          }
                        },
                  icon: const Icon(Icons.download_rounded, size: 17),
                  label: Text(
                    Platform.isWindows
                        ? s.t.iosDownloadUxPlay
                        : s.t.iosInstallUxPlayBrew,
                  ),
                ),
              OutlinedButton.icon(
                onPressed: installer.isBusy
                    ? null
                    : () async {
                        final picked = await openFile(
                          acceptedTypeGroups: const <XTypeGroup>[
                            XTypeGroup(
                              label: 'ZIP Archive',
                              extensions: <String>['zip'],
                            ),
                          ],
                        );
                        if (picked == null) return;
                        await ref
                            .read(uxPlayInstallerProvider.notifier)
                            .importOfflineZip(picked.path);
                      },
                icon: const Icon(Icons.archive_outlined, size: 16),
                label: Text(s.t.iosImportUxPlayZip),
              ),
              OutlinedButton.icon(
                onPressed: installer.isBusy
                    ? null
                    : () async {
                        final picked = await openFile(
                          acceptedTypeGroups: Platform.isWindows
                              ? const <XTypeGroup>[
                                  XTypeGroup(
                                    label: 'Executable',
                                    extensions: <String>['exe'],
                                  ),
                                ]
                              : const <XTypeGroup>[],
                        );
                        if (picked == null) return;
                        await ref
                            .read(appSettingsProvider.notifier)
                            .setIosMirrorConfig(
                              iosCfg.copyWith(customUxPlayPath: picked.path),
                            );
                        await ref
                            .read(iosEnvironmentProvider.notifier)
                            .refresh();
                      },
                icon: const Icon(Icons.folder_open_rounded, size: 16),
                label: Text(s.t.iosEnvBrowseUxPlay),
              ),
              if (iosCfg.customUxPlayPath != null)
                TextButton(
                  onPressed: () async {
                    await ref
                        .read(appSettingsProvider.notifier)
                        .setIosMirrorConfig(
                          iosCfg.copyWith(clearCustomUxPlayPath: true),
                        );
                    await ref.read(iosEnvironmentProvider.notifier).refresh();
                  },
                  child: Text(s.t.iosEnvClearUxPlay),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCompanionPluginCard(BuildContext context, AppStrings s) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bridge = ref.watch(companionBridgeProvider);
    final bundledPluginVer =
        ref.watch(bundledStudioPluginVersionProvider).value;
    final connected = bridge.isIdeConnected;
    final client = bridge.primaryClient;
    final focused = bridge.focusedProject;

    final badgeBg = connected
        ? (isDark ? const Color(0xFF143524) : const Color(0xFFDCFCE7))
        : cs.surfaceContainerHighest;
    final badgeFg = connected
        ? (isDark ? const Color(0xFF86EFAC) : const Color(0xFF166534))
        : cs.onSurfaceVariant;

    return _SettingsGroupCard(
      title: s.t.settingsAndroidStudioCompanionPlugin,
      description: s.t.settingsLightweight87KbIdeCompanion,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      connected
                          ? Icons.verified_rounded
                          : Icons.hub_outlined,
                      size: 14,
                      color: badgeFg,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      connected
                          ? (s.t.shellConnected(focused?.name ?? client!.ideName))
                          : (s.t.settingsNotConnectedLocalBridgePort(bridge.port ?? "-")),
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: badgeFg,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              if (bundledPluginVer != null && bundledPluginVer.isNotEmpty)
                Text(
                  'v$bundledPluginVer',
                  style: AppTypography.mono(
                    context,
                    fontSize: 11,
                    color: cs.onSurfaceVariant,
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
                onPressed: () => showStudioCompanionDialog(context),
                icon: Icon(
                  connected
                      ? Icons.tune_rounded
                      : Icons.download_done_rounded,
                  size: 17,
                ),
                label: Text(
                  connected
                      ? (s.t.settingsManageConnectedIdePlugin)
                      : (s.t.settingsOneClickInstallGuide),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAdbAlignmentCard(
    BuildContext context,
    AppStrings s,
    AppSettings settings,
    AdbAlignmentReport? alignment, {
    required bool isProbing,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final status = alignment?.status ?? AdbAlignmentStatus.sdkNotFound;
    final (
      Color badgeBg,
      Color badgeFg,
      IconData badgeIcon,
      String badgeText,
    ) = switch (status) {
      AdbAlignmentStatus.aligned => (
          isDark ? const Color(0xFF143524) : const Color(0xFFDCFCE7),
          isDark ? const Color(0xFF86EFAC) : const Color(0xFF166534),
          Icons.verified_rounded,
          s.t.settingsAlignedWithAndroidStudioConflict,
        ),
      AdbAlignmentStatus.protocolConflict => (
          colorScheme.errorContainer,
          colorScheme.onErrorContainer,
          Icons.warning_amber_rounded,
          s.t.settingsProtocolConflictWillKillShared,
        ),
      AdbAlignmentStatus.revisionMismatch => (
          isDark ? const Color(0xFF3E2C12) : const Color(0xFFFEF3C7),
          isDark ? const Color(0xFFFCD34D) : const Color(0xFF92400E),
          Icons.sync_problem_rounded,
          s.t.settingsPlatformToolsVersionDiffersRecommended,
        ),
      AdbAlignmentStatus.sameVersionDifferentPath => (
          colorScheme.secondaryContainer.withValues(alpha: 0.7),
          colorScheme.onSecondaryContainer,
          Icons.check_circle_outline_rounded,
          s.t.settingsVersionsMatchDifferentBinaryPath,
        ),
      AdbAlignmentStatus.sdkNotFound => (
          colorScheme.surfaceContainerHighest,
          colorScheme.onSurfaceVariant,
          Icons.search_off_rounded,
          isProbing
              ? (s.t.settingsScanningAndroidStudioSdk)
              : (s.t.settingsNoLocalAndroidStudioSdk),
        ),
    };

    String formatAdbMeta(BinaryInfo? info) {
      if (info == null || !info.isAvailable) {
        return s.t.settingsNotAvailable;
      }
      final parts = <String>[
        if (info.version != null) 'ADB ${info.version}',
        if (info.shortPackageVersion != null)
          'Platform-Tools ${info.shortPackageVersion}',
      ];
      return parts.isEmpty ? 'Detected' : parts.join(' · ');
    }

    return _SettingsGroupCard(
      title: s.t.settingsAndroidStudioAdbAlignmentGuard,
      description: s.t.settingsPreventsAdbServerVersionMismatch,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: badgeBg,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(badgeIcon, size: 15, color: badgeFg),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    badgeText,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: badgeFg,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (alignment != null) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: colorScheme.outlineVariant),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _AdbCompareRow(
                    label: s.t.settingsFscrcpyActiveAdb,
                    versionSummary: formatAdbMeta(alignment.activeAdb),
                    sourceTag: s.binarySourceLabel(alignment.activeAdb.source),
                    path: alignment.activeAdb.path ?? s.notFound,
                  ),
                  if (alignment.studioAdb != null) ...[
                    const Divider(height: 14),
                    _AdbCompareRow(
                      label: s.t.settingsAndroidStudioSdkAdb,
                      versionSummary: formatAdbMeta(alignment.studioAdb),
                      sourceTag: alignment.discoverySource ?? 'Android SDK',
                      path: alignment.studioAdb!.path ?? s.notFound,
                    ),
                  ],
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (alignment != null && alignment.canOneClickAlign)
                FilledButton.icon(
                  onPressed: _aligningStudioAdb
                      ? null
                      : () => _alignWithAndroidStudioAdb(
                            alignment.studioAdb!.path!,
                          ),
                  icon: _aligningStudioAdb
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.link_rounded, size: 17),
                  label: Text(
                    s.t.settingsAlignWithAndroidStudioAdb,
                  ),
                ),
              if (settings.customAdbPath != null &&
                  settings.customAdbPath!.isNotEmpty)
                OutlinedButton.icon(
                  onPressed: _aligningStudioAdb ? null : _resetAdbPathToAuto,
                  icon: const Icon(Icons.restore_rounded, size: 17),
                  label: Text(
                    s.t.settingsRestoreAutoAdb,
                  ),
                ),
              TextButton.icon(
                onPressed: isProbing || _aligningStudioAdb
                    ? null
                    : () => ref.read(environmentStatusProvider.notifier).refresh(),
                icon: const Icon(Icons.refresh_rounded, size: 16),
                label: Text(s.t.settingsReScan),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AdbCompareRow extends StatelessWidget {
  const _AdbCompareRow({
    required this.label,
    required this.versionSummary,
    required this.sourceTag,
    required this.path,
  });

  final String label;
  final String versionSummary;
  final String sourceTag;
  final String path;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              label,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
            Text(
              versionSummary,
              style: AppTypography.mono(
                context,
                fontSize: 11.5,
                color: cs.primary,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              decoration: BoxDecoration(
                color: cs.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                sourceTag,
                style: TextStyle(fontSize: 10.5, color: cs.onSurfaceVariant),
              ),
            ),
          ],
        ),
        const SizedBox(height: 3),
        SelectableText(
          path,
          style: AppTypography.mono(
            context,
            fontSize: 11,
            color: cs.onSurfaceVariant,
          ),
        ),
      ],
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
            '${s.t.settingsProbeFailed}: $e',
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
