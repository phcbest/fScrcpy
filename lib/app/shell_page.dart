import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../core/adb/adb_server_endpoint.dart';
import '../core/adb/adb_socket_client.dart';
import '../core/adb/adb_sync_client.dart';
import '../core/adb/apk_drop_resolver.dart';
import '../core/adb/device_shortcuts_service.dart';
import '../core/adb/dropped_transfer_classifier.dart';
import '../core/adb/models/adb_device.dart';
import '../core/binary/binary_info.dart';
import '../core/platform/desktop_file_drop_service.dart';
import '../core/scrcpy/mirror_driver.dart';
import '../core/scrcpy/scrcpy_launch_config.dart';
import '../core/update/app_update_models.dart';
import '../features/apps/device_apps_tab.dart';
import '../features/bridge/companion_bridge_notifier.dart';
import '../features/bridge/studio_companion_dialog.dart';
import '../features/devices/device_registry_notifier.dart';
import '../features/devices/wireless_connect_dialog.dart';
import '../features/files/device_files_tab.dart';
import '../features/logcat/device_logcat_tab.dart';
import '../features/mirroring/crash_time_machine_notifier.dart';
import '../features/mirroring/mirror_config_panel.dart';
import '../features/mirroring/mirror_console_panel.dart';
import '../features/mirroring/mirror_session_notifier.dart';
import '../features/mirroring/mirror_shortcuts_guide_dialog.dart';
import '../features/settings/app_update_notifier.dart';
import '../features/settings/settings_center_page.dart';
import '../features/tools/device_shortcuts_tab.dart';
import 'app_localizations.dart';
import 'app_typography.dart';
import 'providers.dart';

class ShellPage extends ConsumerStatefulWidget {
  const ShellPage({super.key});

  @override
  ConsumerState<ShellPage> createState() => _ShellPageState();
}

class _ShellPageState extends ConsumerState<ShellPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  int _activeTabIndex = 0;
  bool _consoleExpanded = false;
  double _consoleHeight = 230;
  String? _consoleFocusedSessionId;
  bool _showSettingsCenter = false;
  SettingsSection _settingsSection = SettingsSection.general;
  bool _ideBannerDismissed = false;

  // Main control-center workspace drag-and-drop state (active on tabs other
  // than Apps/Files, which provide their own specialized drop handlers).
  bool _workspaceDragHovering = false;
  TransferHoverSummary? _workspaceHoverSummary;
  bool _workspaceDropBusy = false;
  String? _workspaceDropStatus;

  // Cross-tab navigation target from Apps Tab -> Files Tab.
  String? _filesTargetDir;
  int _filesNavRequestId = 0;

  void _openDeviceDirectory(String remoteDir) {
    setState(() {
      _filesTargetDir = remoteDir;
      _filesNavRequestId++;
    });
    _tabController.animateTo(2);
  }

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
    _tabController.addListener(_onTabIndexChanged);
  }

  void _onTabIndexChanged() {
    if (_activeTabIndex != _tabController.index && mounted) {
      setState(() {
        _activeTabIndex = _tabController.index;
        if (_activeTabIndex == 1 || _activeTabIndex == 2) {
          _workspaceDragHovering = false;
          _workspaceHoverSummary = null;
        }
      });
    }
  }

  @override
  void dispose() {
    _tabController.removeListener(_onTabIndexChanged);
    _tabController.dispose();
    super.dispose();
  }

  void _onWorkspaceDragStateChanged(bool hovering, List<String> previewPaths) {
    if (!mounted) return;
    setState(() {
      _workspaceDragHovering = hovering;
      _workspaceHoverSummary = hovering
          ? DroppedTransferClassifier.inspectHoverPaths(previewPaths)
          : null;
    });
  }

  Future<void> _handleWorkspaceDroppedFiles(
    ManagedDevice device,
    List<String> rawPaths,
  ) async {
    final s = AppStrings.of(context);
    if (!device.state.isReady) return;
    if (_workspaceDropBusy) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            s.isEn
                ? 'A drag-and-drop transfer is already in progress.'
                : '当前正在处理拖入任务，请等待完成后再试。',
          ),
        ),
      );
      return;
    }

    final plan = await DroppedTransferClassifier.resolveForGeneralDrop(rawPaths);
    if (!mounted) return;
    if (plan.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            s.isEn
                ? 'No installable APKs or uploadable files found.'
                : '未检测到可安装的 APK 或可传输的文件。',
          ),
        ),
      );
      return;
    }

    setState(() {
      _workspaceDropBusy = true;
      _workspaceDropStatus = s.isEn
          ? 'Preparing dropped files...'
          : '正在准备处理拖入的文件...';
    });

    final appsSvc = ref.read(deviceAppsServiceProvider);
    final syncClient = ref.read(adbSyncClientProvider);
    final adbClient = ref.read(adbSocketClientProvider);

    var installedApks = 0;
    var pushedFiles = 0;
    final errors = <String>[];

    try {
      for (var i = 0; i < plan.regularFilePaths.length; i++) {
        final localPath = plan.regularFilePaths[i];
        final name = p.basename(localPath);
        if (mounted) {
          setState(() {
            _workspaceDropStatus = s.isEn
                ? 'Transferring (${i + 1}/${plan.regularFilePaths.length}): $name -> /sdcard/Download...'
                : '正在传输 (${i + 1}/${plan.regularFilePaths.length})：$name -> /sdcard/Download...';
          });
        }
        try {
          final remotePath = AdbSyncClient.joinRemotePath(
            DroppedTransferClassifier.defaultPushDir,
            name,
          );
          await syncClient.pushFile(
            serial: device.serial,
            localPath: localPath,
            remotePath: remotePath,
          );
          pushedFiles++;
          final quotedUri =
              DeviceShortcutsService.shellSingleQuote('file://$remotePath');
          unawaited(
            adbClient
                .shell(
                  device.serial,
                  'am broadcast -a android.intent.action.MEDIA_SCANNER_SCAN_FILE -d $quotedUri',
                  timeout: const Duration(seconds: 4),
                )
                .catchError((_) => ''),
          );
        } catch (e) {
          errors.add('$name: $e');
        }
      }

      if (plan.hasApks) {
        if (plan.apkPaths.length == 1 ||
            plan.recommendedApkMode == ApkInstallMode.splitMultiple) {
          if (mounted) {
            setState(() {
              _workspaceDropStatus = plan.apkPaths.length == 1
                  ? (s.isEn
                      ? 'Installing ${p.basename(plan.apkPaths.first)}...'
                      : '正在安装 ${p.basename(plan.apkPaths.first)}...')
                  : (s.isEn
                      ? 'Installing ${plan.apkPaths.length} Split APKs...'
                      : '正在合并安装 ${plan.apkPaths.length} 个 Split APKs...');
            });
          }
          try {
            await appsSvc.installApks(device.serial, plan.apkPaths);
            installedApks += plan.apkPaths.length;
          } catch (e) {
            errors.add('APK: $e');
          }
        } else {
          for (var i = 0; i < plan.apkPaths.length; i++) {
            final apkPath = plan.apkPaths[i];
            final name = p.basename(apkPath);
            if (mounted) {
              setState(() {
                _workspaceDropStatus = s.isEn
                    ? 'Installing APK (${i + 1}/${plan.apkPaths.length}): $name...'
                    : '正在安装 APK (${i + 1}/${plan.apkPaths.length})：$name...';
              });
            }
            try {
              await appsSvc.installApks(device.serial, <String>[apkPath]);
              installedApks++;
            } catch (e) {
              errors.add('$name: $e');
            }
          }
        }
      }

      if (!mounted) return;
      final parts = <String>[];
      if (installedApks > 0) {
        parts.add(
          s.isEn ? 'installed $installedApks APK(s)' : '已安装 $installedApks 个 APK',
        );
      }
      if (pushedFiles > 0) {
        parts.add(
          s.isEn
              ? 'sent $pushedFiles file(s) to /sdcard/Download'
              : '已传输 $pushedFiles 个文件到 /sdcard/Download',
        );
      }
      if (errors.isNotEmpty) {
        parts.add(
          s.isEn
              ? '${errors.length} failed (${errors.first})'
              : '${errors.length} 项失败（${errors.first}）',
        );
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            parts.isEmpty
                ? (s.isEn ? 'Completed' : '处理完成')
                : parts.join(s.isEn ? '; ' : '，'),
          ),
          duration: Duration(seconds: errors.isNotEmpty ? 5 : 3),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _workspaceDropBusy = false;
          _workspaceDropStatus = null;
        });
      }
    }
  }

  void _openSettings([SettingsSection section = SettingsSection.general]) {
    setState(() {
      _settingsSection = section;
      _showSettingsCenter = true;
    });
  }

  void _openWirelessConnect() {
    showDialog<void>(
      context: context,
      builder: (_) => const WirelessConnectDialog(),
    );
  }

  void _toggleConsole() {
    setState(() {
      _consoleExpanded = !_consoleExpanded;
    });
  }

  void _openConsoleForSession(String sessionId) {
    setState(() {
      _consoleExpanded = true;
      _consoleFocusedSessionId = sessionId;
    });
  }

  Future<void> _renameDevice(ManagedDevice device) async {
    final s = AppStrings.of(context);
    final controller = TextEditingController(text: device.alias ?? '');
    final result = await showDialog<String?>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.renameDialogTitle),
        content: SizedBox(
          width: 360,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                s.renameDialogHint(device.deviceUid),
                style: Theme.of(ctx).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: s.aliasLabel,
                  hintText: device.details?.model ?? device.serial,
                  border: const OutlineInputBorder(),
                  isDense: true,
                ),
                onSubmitted: (v) => Navigator.of(ctx).pop(v),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(s.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(controller.text),
            child: Text(s.save),
          ),
        ],
      ),
    );
    controller.dispose();

    if (result != null) {
      await ref
          .read(appSettingsProvider.notifier)
          .setDeviceAlias(device.deviceUid, result);
    }
  }

  Future<void> _toggleMirrorForDevice(ManagedDevice device) async {
    final s = AppStrings.of(context);
    final sessionsNotifier = ref.read(mirrorSessionsProvider.notifier);
    final active = sessionsNotifier.activeSessionForSerial(device.serial);
    if (active != null) {
      await sessionsNotifier.stopSession(active.sessionId);
      return;
    }

    final env = ref.read(environmentStatusProvider).value;
    if (env == null || !env.scrcpy.isAvailable) {
      _openSettings(SettingsSection.runtime);
      return;
    }

    final settings = ref.read(appSettingsProvider).value;
    final config = settings?.mirrorConfigFor(device.deviceUid) ??
        ScrcpyLaunchConfig.dailyDev();

    try {
      final hasSeenGuide = settings?.hasSeenMirrorGuide ?? false;
      await sessionsNotifier.startMirroring(device, config);
      if (!hasSeenGuide && mounted) {
        final preset =
            settings?.mouseBindPreset ?? ScrcpyMouseBindPreset.standard;
        unawaited(ref.read(appSettingsProvider.notifier).markMirrorGuideSeen());
        unawaited(
          showDialog<void>(
            context: context,
            builder: (_) => MirrorShortcutsGuideDialog(
              initialPreset: preset,
              isFirstTime: true,
              onSelectPreset: (nextPreset) {
                ref
                    .read(appSettingsProvider.notifier)
                    .setMouseBindPreset(nextPreset);
              },
            ),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.launchMirrorFailed(e))),
      );
    }
  }

  Future<void> _switchUsbToWireless(ManagedDevice device) async {
    final s = AppStrings.of(context);
    final ip = device.details?.wifiIp;
    if (ip == null || ip.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.noWifiIpWarning)),
      );
      return;
    }

    try {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.switchingToWifiMsg(device.displayName, ip))),
      );
      await ref.read(adbCliRunnerProvider).enableTcpIp(device.serial);
      await Future<void>.delayed(const Duration(milliseconds: 900));
      final resp = await ref
          .read(deviceRegistryProvider.notifier)
          .connectWireless('$ip:5555');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(resp.isEmpty ? s.connectedToAddr('$ip:5555') : resp),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.switchWifiFailed(e))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final registry = ref.watch(deviceRegistryProvider);
    final envAsync = ref.watch(environmentStatusProvider);
    final sessionsMap = ref.watch(mirrorSessionsProvider);
    final timeMachine = ref.watch(crashTimeMachineProvider);
    final ideBridge = ref.watch(companionBridgeProvider);
    final selected = registry.selectedDevice;
    final colorScheme = Theme.of(context).colorScheme;

    ref.listen<CrashTimeMachineState>(crashTimeMachineProvider, (prev, next) {
      final prevLen = prev?.records.length ?? 0;
      if (next.records.length > prevLen && next.latestRecord != null) {
        final rec = next.latestRecord!;
        if (!mounted) return;
        final strings = AppStrings.of(context);
        final ideConnected = ref.read(companionBridgeProvider).isIdeConnected;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              strings.timeMachineCapturedMsg(rec.packageName, rec.activityCount),
            ),
            duration: const Duration(seconds: 6),
            action: SnackBarAction(
              label: ideConnected
                  ? (strings.isEn ? 'Inspect / PSI Jump' : '查看 / 跳源码')
                  : strings.timeMachineOpenFolderAction,
              onPressed: () {
                if (ideConnected) {
                  unawaited(_showCrashTimeMachineDialog());
                } else {
                  unawaited(
                    ref
                        .read(crashTimeMachineProvider.notifier)
                        .openRecordFolder(rec.folderPath),
                  );
                }
              },
            ),
          ),
        );
      }
    });

    ref.listen<CompanionBridgeState>(companionBridgeProvider, (prev, next) {
      if (next.lastEventSeq > (prev?.lastEventSeq ?? 0) &&
          next.lastEventSummary != null) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(next.lastEventSummary!),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    });

    final activeEndpoint = ref.watch(activeAdbEndpointProvider);
    final appUpdate = ref.watch(appUpdateProvider);
    final activeSerials = <String>{
      for (final s in sessionsMap.values)
        if (s.isActive) s.deviceSerial,
    };

    final s = AppStrings.of(context);
    final tabs = <Tab>[
      Tab(icon: const Icon(Icons.dashboard_outlined, size: 18), text: s.tabOverview),
      Tab(icon: const Icon(Icons.apps_rounded, size: 18), text: s.tabApps),
      Tab(icon: const Icon(Icons.folder_outlined, size: 18), text: s.tabFiles),
      Tab(icon: const Icon(Icons.article_outlined, size: 18), text: s.tabLogcat),
      Tab(icon: const Icon(Icons.terminal_rounded, size: 18), text: s.tabTools),
    ];

    return Scaffold(
      body: Column(
        children: [
          Expanded(
            child: Row(
              children: [
                _DeviceSidebar(
                  registry: registry,
                  env: envAsync.value,
                  adbEndpoint: activeEndpoint,
                  ideBridge: ideBridge,
                  activeMirrorSerials: activeSerials,
                  settingsSelected: _showSettingsCenter,
                  onSelectDevice: (serial) {
                    setState(() {
                      _showSettingsCenter = false;
                      _filesTargetDir = null;
                    });
                    ref
                        .read(deviceRegistryProvider.notifier)
                        .selectDevice(serial);
                  },
                  onToggleMirrorDevice: _toggleMirrorForDevice,
                  onDisconnectWireless: _disconnectWireless,
                  onRemoveOfflineDevice: _removeOfflineDevice,
                  onOpenWireless: _openWirelessConnect,
                  onOpenIdeBridge: _showIdeBridgeDialog,
                  onOpenSettings: () => _openSettings(SettingsSection.general),
                  onReconnect: () => ref
                      .read(deviceRegistryProvider.notifier)
                      .reconnectTracker(),
                ),
                VerticalDivider(
                  width: 1,
                  thickness: 1,
                  color: colorScheme.outlineVariant,
                ),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final maxConsoleHeight =
                          (constraints.maxHeight * 0.62).clamp(150.0, 480.0);
                      final effectiveConsoleHeight =
                          _consoleHeight.clamp(140.0, maxConsoleHeight);

                      return Column(
                        children: [
                          if (appUpdate.shouldShowBanner)
                            _AppUpdateBanner(
                              updateState: appUpdate,
                              onDownload: () => ref
                                  .read(appUpdateProvider.notifier)
                                  .downloadAndStageUpdate(),
                              onApply: () => ref
                                  .read(appUpdateProvider.notifier)
                                  .applyStagedUpdateAndRestart(),
                              onCancel: () => ref
                                  .read(appUpdateProvider.notifier)
                                  .cancelDownload(),
                              onOpenDetails: () =>
                                  _openSettings(SettingsSection.general),
                              onDismiss: () => ref
                                  .read(appUpdateProvider.notifier)
                                  .dismissBanner(),
                            ),
                          Expanded(
                            child: _showSettingsCenter
                                ? SettingsCenterPage(
                                    initialSection: _settingsSection,
                                    onBack: () => setState(
                                      () => _showSettingsCenter = false,
                                    ),
                                  )
                                : selected == null
                                    ? _EmptyWorkspace(
                                        registry: registry,
                                        env: envAsync.value,
                                        ideBridge: ideBridge,
                                        onOpenWireless: _openWirelessConnect,
                                        onOpenIdeBridge: _showIdeBridgeDialog,
                                        onOpenSettings: () => _openSettings(
                                          SettingsSection.runtime,
                                        ),
                                        onReconnect: () => ref
                                            .read(
                                              deviceRegistryProvider.notifier,
                                            )
                                            .reconnectTracker(),
                                      )
                                    : DesktopFileDropZone(
                                        enabled: selected.state.isReady &&
                                            _activeTabIndex != 1 &&
                                            _activeTabIndex != 2,
                                        onDragStateChanged:
                                            _onWorkspaceDragStateChanged,
                                        onFilesDropped: (paths) => unawaited(
                                          _handleWorkspaceDroppedFiles(
                                            selected,
                                            paths,
                                          ),
                                        ),
                                        child: Stack(
                                          children: [
                                            Column(
                                              children: [
                                                _DeviceWorkspaceHeader(
                                                  device: selected,
                                                  env: envAsync.value,
                                                  isMirroring: activeSerials
                                                      .contains(selected.serial),
                                                  onRename: () =>
                                                      _renameDevice(selected),
                                                  onRefresh: () => ref
                                                      .read(
                                                        deviceRegistryProvider
                                                            .notifier,
                                                      )
                                                      .refreshDeviceDetails(
                                                        selected.serial,
                                                      ),
                                                  onToggleMirror: () =>
                                                      _toggleMirrorForDevice(
                                                    selected,
                                                  ),
                                                  onSwitchToWireless:
                                                      selected.transportType ==
                                                                  DeviceTransportType
                                                                      .usb &&
                                                              selected
                                                                  .state.isReady &&
                                                              selected.details
                                                                      ?.wifiIp !=
                                                                  null
                                                          ? () =>
                                                              _switchUsbToWireless(
                                                                selected,
                                                              )
                                                          : null,
                                                  onDisconnectWireless:
                                                      selected.transportType ==
                                                              DeviceTransportType
                                                                  .wifi
                                                          ? () =>
                                                              _disconnectWireless(
                                                                selected.serial,
                                                              )
                                                          : null,
                                                ),
                                                if (_workspaceDropStatus != null)
                                                  Container(
                                                    width: double.infinity,
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                      horizontal: 20,
                                                      vertical: 6,
                                                    ),
                                                    color: colorScheme
                                                        .primaryContainer
                                                        .withValues(alpha: 0.45),
                                                    child: Row(
                                                      children: [
                                                        const SizedBox(
                                                          width: 14,
                                                          height: 14,
                                                          child:
                                                              CircularProgressIndicator(
                                                            strokeWidth: 2,
                                                          ),
                                                        ),
                                                        const SizedBox(width: 10),
                                                        Expanded(
                                                          child: Text(
                                                            _workspaceDropStatus!,
                                                            maxLines: 1,
                                                            overflow: TextOverflow
                                                                .ellipsis,
                                                            style:
                                                                const TextStyle(
                                                              fontSize: 12,
                                                              fontWeight:
                                                                  FontWeight.w600,
                                                            ),
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                Container(
                                                  alignment:
                                                      Alignment.centerLeft,
                                                  decoration: BoxDecoration(
                                                    border: Border(
                                                      bottom: BorderSide(
                                                        color: colorScheme
                                                            .outlineVariant,
                                                      ),
                                                    ),
                                                  ),
                                                  child: TabBar(
                                                    controller: _tabController,
                                                    isScrollable: true,
                                                    tabAlignment:
                                                        TabAlignment.start,
                                                    tabs: tabs,
                                                  ),
                                                ),
                                                Expanded(
                                                  child: TabBarView(
                                                    controller: _tabController,
                                                    physics:
                                                        const NeverScrollableScrollPhysics(),
                                                    children: [
                                                      _DeviceOverviewTab(
                                                        device: selected,
                                                        env: envAsync.value,
                                                        ideBridge: ideBridge,
                                                        showIdeInstallBanner:
                                                            !ideBridge
                                                                .isIdeConnected &&
                                                            !_ideBannerDismissed,
                                                        onOpenIdeBridge:
                                                            _showIdeBridgeDialog,
                                                        onDismissIdeBanner: () =>
                                                            setState(
                                                          () =>
                                                              _ideBannerDismissed =
                                                                  true,
                                                        ),
                                                        onOpenSettings: () =>
                                                            _openSettings(
                                                          SettingsSection
                                                              .runtime,
                                                        ),
                                                        onInspectSessionLogs:
                                                            _openConsoleForSession,
                                                      ),
                                                      DeviceAppsTab(
                                                        device: selected,
                                                        isActiveTab:
                                                            _activeTabIndex ==
                                                                1,
                                                        onOpenRemoteDirectory:
                                                            _openDeviceDirectory,
                                                      ),
                                                      DeviceFilesTab(
                                                        device: selected,
                                                        isActiveTab:
                                                            _activeTabIndex ==
                                                                2,
                                                        requestedDirectory:
                                                            _filesTargetDir,
                                                        navigationRequestId:
                                                            _filesNavRequestId,
                                                      ),
                                                      DeviceLogcatTab(
                                                        device: selected,
                                                      ),
                                                      DeviceShortcutsTab(
                                                        device: selected,
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            ),
                                            Positioned.fill(
                                              child: IgnorePointer(
                                                child: AnimatedSwitcher(
                                                  duration: const Duration(
                                                    milliseconds: 140,
                                                  ),
                                                  switchInCurve: Curves.easeOut,
                                                  switchOutCurve: Curves.easeIn,
                                                  child: _workspaceDragHovering
                                                      ? _WorkspaceDragOverlay(
                                                          key: const ValueKey(
                                                            'workspace-drag-overlay',
                                                          ),
                                                          deviceName: selected
                                                              .displayName,
                                                          summary:
                                                              _workspaceHoverSummary,
                                                          isBusy:
                                                              _workspaceDropBusy,
                                                        )
                                                      : const SizedBox.shrink(
                                                          key: ValueKey(
                                                            'workspace-drag-empty',
                                                          ),
                                                        ),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                          ),
                          if (_consoleExpanded)
                            MirrorConsolePanel(
                              height: effectiveConsoleHeight,
                              preferredSessionId: _consoleFocusedSessionId,
                              onHeightChanged: (nextHeight) {
                                setState(() {
                                  _consoleHeight =
                                      nextHeight.clamp(140.0, maxConsoleHeight);
                                });
                              },
                              onClose: () {
                                setState(() => _consoleExpanded = false);
                              },
                            ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          _BottomStatusBar(
            registry: registry,
            envAsync: envAsync,
            adbEndpoint: activeEndpoint,
            sessions: sessionsMap.values.toList(growable: false),
            timeMachine: timeMachine,
            ideBridge: ideBridge,
            consoleExpanded: _consoleExpanded,
            onOpenSettings: () => _openSettings(SettingsSection.runtime),
            onOpenAdbServerSettings: () => _openSettings(SettingsSection.paths),
            onIdeBridgeTap: () => unawaited(_showIdeBridgeDialog()),
            onToggleConsole: _toggleConsole,
            onTileWindows: () => unawaited(
              ref.read(mirrorSessionsProvider.notifier).tileActiveWindows(),
            ),
            onTimeMachineTap: () {
              final latest = timeMachine.latestRecord;
              if (latest != null) {
                if (ideBridge.isIdeConnected) {
                  unawaited(_showCrashTimeMachineDialog());
                } else {
                  unawaited(
                    ref
                        .read(crashTimeMachineProvider.notifier)
                        .openRecordFolder(latest.folderPath),
                  );
                }
              } else {
                _openSettings(SettingsSection.capture);
              }
            },
          ),
        ],
      ),
    );
  }

  Future<void> _showIdeBridgeDialog() async {
    await showStudioCompanionDialog(context);
  }

  Future<void> _showCrashTimeMachineDialog() async {
    final s = AppStrings.of(context);
    final records = ref.read(crashTimeMachineProvider).records;
    if (records.isEmpty) return;

    await showDialog<void>(
      context: context,
      builder: (ctx) {
        final cs = Theme.of(ctx).colorScheme;
        return AlertDialog(
          title: Row(
            children: [
              Icon(Icons.history_rounded, color: cs.error, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  s.isEn
                      ? 'Crash Time Machine (${records.length})'
                      : '崩溃时光机记录（${records.length} 条 · 点击堆栈 PSI 跳源码）',
                ),
              ),
            ],
          ),
          content: SizedBox(
            width: 640,
            height: 440,
            child: ListView.separated(
              itemCount: records.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (ctx, idx) {
                final rec = records[idx];
                return Material(
                  color: cs.surfaceContainerLow,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                    side: BorderSide(color: cs.outlineVariant),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${rec.packageName} · ${rec.deviceName}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                            OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                textStyle: const TextStyle(fontSize: 11.5),
                              ),
                              onPressed: () => unawaited(
                                ref
                                    .read(crashTimeMachineProvider.notifier)
                                    .openRecordFolder(rec.folderPath),
                              ),
                              icon: const Icon(
                                Icons.folder_open_rounded,
                                size: 14,
                              ),
                              label: Text(s.isEn ? 'Open Folder' : '打开目录'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          rec.summary,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 12, color: cs.error),
                        ),
                        if (rec.stackFrames.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              for (final frame in rec.stackFrames.take(8))
                                ActionChip(
                                  visualDensity: VisualDensity.compact,
                                  avatar: Icon(
                                    Icons.code_rounded,
                                    size: 13.5,
                                    color: frame.isLikelyFrameworkFrame
                                        ? cs.onSurfaceVariant
                                        : cs.primary,
                                  ),
                                  label: Text(
                                    frame.displayLabel,
                                    style: AppTypography.mono(ctx, fontSize: 11),
                                  ),
                                  onPressed: () async {
                                    final res = await ref
                                        .read(companionBridgeProvider.notifier)
                                        .openSymbolInIde(
                                          className: frame.className,
                                          fileName: frame.fileName,
                                          lineNumber: frame.lineNumber,
                                          packageName: rec.packageName,
                                        );
                                    if (!mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          res.ok
                                              ? (s.isEn
                                                  ? 'Jumped in Android Studio (${res.projectName ?? ""})'
                                                  : '已在 Android Studio 定位源码${res.projectName != null ? "（${res.projectName}）" : ""}')
                                              : (res.message ?? 'Jump failed'),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(s.close),
            ),
          ],
        );
      },
    );
  }

  Future<void> _disconnectWireless(String serial) async {
    final s = AppStrings.of(context);
    try {
      final msg = await ref
          .read(deviceRegistryProvider.notifier)
          .disconnectWireless(serial);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg.isEmpty ? s.disconnectedFromAddr(serial) : msg),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.disconnectFailed(e))),
      );
    }
  }

  Future<void> _removeOfflineDevice(ManagedDevice device) async {
    final s = AppStrings.of(context);
    await ref
        .read(deviceRegistryProvider.notifier)
        .removeOfflineDevice(device);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(s.removedOfflineDeviceMsg(device.displayName)),
        duration: const Duration(seconds: 2),
      ),
    );
  }
}

class _DeviceSidebar extends StatefulWidget {
  const _DeviceSidebar({
    required this.registry,
    required this.env,
    required this.adbEndpoint,
    required this.ideBridge,
    required this.activeMirrorSerials,
    required this.settingsSelected,
    required this.onSelectDevice,
    required this.onToggleMirrorDevice,
    required this.onDisconnectWireless,
    required this.onRemoveOfflineDevice,
    required this.onOpenWireless,
    required this.onOpenIdeBridge,
    required this.onOpenSettings,
    required this.onReconnect,
  });

  final DeviceRegistryState registry;
  final EnvironmentStatus? env;
  final AdbServerEndpoint adbEndpoint;
  final CompanionBridgeState ideBridge;
  final Set<String> activeMirrorSerials;
  final bool settingsSelected;
  final ValueChanged<String> onSelectDevice;
  final ValueChanged<ManagedDevice> onToggleMirrorDevice;
  final ValueChanged<String> onDisconnectWireless;
  final ValueChanged<ManagedDevice> onRemoveOfflineDevice;
  final VoidCallback onOpenWireless;
  final VoidCallback onOpenIdeBridge;
  final VoidCallback onOpenSettings;
  final VoidCallback onReconnect;

  @override
  State<_DeviceSidebar> createState() => _DeviceSidebarState();
}

class _DeviceSidebarState extends State<_DeviceSidebar> {
  final Set<String> _collapsedGroupUids = <String>{};

  void _toggleGroupExpanded(String deviceUid) {
    setState(() {
      if (!_collapsedGroupUids.remove(deviceUid)) {
        _collapsedGroupUids.add(deviceUid);
      }
    });
  }

  Future<void> _showDeviceContextMenu(
    BuildContext context,
    Offset globalPosition,
    ManagedDevice device,
  ) async {
    final s = AppStrings.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final isMirroring = widget.activeMirrorSerials.contains(device.serial);
    final isOffline = !device.state.isReady;
    final isWifi = device.transportType == DeviceTransportType.wifi;

    final overlay =
        Overlay.of(context).context.findRenderObject() as RenderBox?;
    if (overlay == null) return;

    final items = <PopupMenuEntry<String>>[
      if (device.state.isReady)
        PopupMenuItem<String>(
          value: 'mirror',
          height: 36,
          child: Row(
            children: [
              Icon(
                isMirroring
                    ? Icons.stop_circle_outlined
                    : Icons.play_circle_outline_rounded,
                size: 16,
                color: isMirroring ? colorScheme.error : colorScheme.primary,
              ),
              const SizedBox(width: 8),
              Text(isMirroring ? s.stopCast : s.oneClickCast),
            ],
          ),
        ),
      PopupMenuItem<String>(
        value: 'copy_serial',
        height: 36,
        child: Row(
          children: [
            Icon(
              Icons.copy_rounded,
              size: 15,
              color: colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: 8),
            Text(s.copyDeviceSerial),
          ],
        ),
      ),
      if (isWifi && device.state.isReady)
        PopupMenuItem<String>(
          value: 'disconnect',
          height: 36,
          child: Row(
            children: [
              Icon(
                Icons.link_off_rounded,
                size: 16,
                color: colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 8),
              Text(s.disconnectWifi),
            ],
          ),
        ),
      if (isOffline) ...[
        const PopupMenuDivider(height: 6),
        PopupMenuItem<String>(
          value: 'remove_offline',
          height: 36,
          child: Row(
            children: [
              Icon(
                Icons.delete_outline_rounded,
                size: 16,
                color: colorScheme.error,
              ),
              const SizedBox(width: 8),
              Text(
                s.removeOfflineDevice,
                style: TextStyle(
                  color: colorScheme.error,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    ];

    final chosen = await showMenu<String>(
      context: context,
      position: RelativeRect.fromRect(
        Rect.fromLTWH(globalPosition.dx, globalPosition.dy, 0, 0),
        Offset.zero & overlay.size,
      ),
      items: items,
    );
    if (!context.mounted || chosen == null) return;

    switch (chosen) {
      case 'mirror':
        widget.onToggleMirrorDevice(device);
      case 'copy_serial':
        await Clipboard.setData(ClipboardData(text: device.serial));
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(s.copiedFeedback(s.copyDeviceSerial, device.serial)),
            duration: const Duration(seconds: 2),
          ),
        );
      case 'disconnect':
        widget.onDisconnectWireless(device.serial);
      case 'remove_offline':
        widget.onRemoveOfflineDevice(device);
    }
  }

  @override
  Widget build(BuildContext context) {
    final registry = widget.registry;
    final env = widget.env;
    final activeMirrorSerials = widget.activeMirrorSerials;
    final settingsSelected = widget.settingsSelected;
    final groups = registry.deviceGroups;

    final s = AppStrings.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final trackerConnected =
        registry.trackerStatus == AdbTrackerStatus.connected;
    final headerCount = groups.length == registry.devices.length
        ? '${groups.length}'
        : '${groups.length} · ${s.connectionCountBadge(registry.devices.length)}';

    return SizedBox(
      width: 284,
      child: Material(
        color: colorScheme.surfaceContainerLow,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 12, 10),
              child: Row(
                children: [
                  Image.asset(
                    'assets/icon/app_icon.png',
                    width: 26,
                    height: 26,
                    filterQuality: FilterQuality.medium,
                    errorBuilder: (_, _, _) => Icon(
                      Icons.smartphone_rounded,
                      color: colorScheme.primary,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'fScrcpy',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const Spacer(),
                  Tooltip(
                    message: trackerConnected
                        ? s.adbBadgeConnectedTipAt(widget.adbEndpoint.address)
                        : (registry.errorMessage ?? s.adbBadgeConnectingTip),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(999),
                      onTap: widget.onReconnect,
                      child: Ink(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: (trackerConnected ? Colors.green : Colors.orange)
                              .withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 7,
                              height: 7,
                              decoration: BoxDecoration(
                                color: trackerConnected
                                    ? Colors.green
                                    : Colors.orange,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 5),
                            Text(
                              trackerConnected ? 'ADB' : s.adbReconnectShort,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: trackerConnected
                                    ? Colors.green.shade700
                                    : Colors.orange.shade800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: widget.onOpenWireless,
                  icon: const Icon(Icons.qr_code_2_rounded, size: 17),
                  label: Text(s.wirelessConnect),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Row(
                children: [
                  Text(
                    '${s.devicesTitle} ($headerCount)',
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                  const Spacer(),
                  if (groups.isNotEmpty)
                    Text(
                      s.doubleClickToCast,
                      style: TextStyle(
                        fontSize: 11,
                        color: colorScheme.onSurfaceVariant.withValues(
                          alpha: 0.7,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: groups.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Text(
                          trackerConnected ? s.noDevicesHint : s.waitingAdb,
                          textAlign: TextAlign.center,
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(10, 4, 10, 12),
                      itemCount: groups.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 6),
                      itemBuilder: (context, index) {
                        final group = groups[index];
                        if (!group.hasMultipleConnections) {
                          final device = group.primaryDevice;
                          final isSelected = !settingsSelected &&
                              device.serial == registry.selectedDevice?.serial;
                          return _DeviceListTile(
                            device: device,
                            selected: isSelected,
                            isMirroring:
                                activeMirrorSerials.contains(device.serial),
                            onTap: () => widget.onSelectDevice(device.serial),
                            onSecondaryTapDown: (pos) =>
                                _showDeviceContextMenu(context, pos, device),
                            onToggleMirror: device.state.isReady
                                ? () => widget.onToggleMirrorDevice(device)
                                : null,
                          );
                        }

                        final expanded =
                            !_collapsedGroupUids.contains(group.deviceUid);
                        return _DeviceGroupTreeTile(
                          group: group,
                          selectedSerial: settingsSelected
                              ? null
                              : registry.selectedDevice?.serial,
                          activeMirrorSerials: activeMirrorSerials,
                          expanded: expanded,
                          onToggleExpand: () =>
                              _toggleGroupExpanded(group.deviceUid),
                          onSelectConnection: widget.onSelectDevice,
                          onConnectionSecondaryTapDown: (device, pos) =>
                              _showDeviceContextMenu(context, pos, device),
                          onToggleMirrorDevice: widget.onToggleMirrorDevice,
                          onDisconnectWireless: widget.onDisconnectWireless,
                        );
                      },
                    ),
            ),
            Divider(height: 1, color: colorScheme.outlineVariant),
            Builder(
              builder: (context) {
                final ide = widget.ideBridge;
                final connected = ide.isIdeConnected;
                final focused = ide.focusedProject;
                return ListTile(
                  dense: true,
                  leading: Icon(
                    Icons.hub_rounded,
                    size: 18,
                    color: connected ? Colors.green : colorScheme.primary,
                  ),
                  title: Text(
                    s.isEn ? 'AS Companion Plugin' : 'Android Studio 插件',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    connected
                        ? (s.isEn
                            ? 'Connected · ${focused?.name ?? ide.primaryClient!.ideName}'
                            : '已连接 · ${focused?.name ?? ide.primaryClient!.ideName}')
                        : (s.isEn
                            ? '1-click install · PSI jump & debug'
                            : '一键安装 · 投屏/跳源码/调试'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      color: connected
                          ? Colors.green.shade600
                          : colorScheme.primary,
                    ),
                  ),
                  trailing: connected
                      ? Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: Colors.green,
                            shape: BoxShape.circle,
                          ),
                        )
                      : Icon(
                          Icons.download_done_rounded,
                          size: 16,
                          color: colorScheme.primary,
                        ),
                  onTap: widget.onOpenIdeBridge,
                );
              },
            ),
            Divider(
              height: 1,
              color: colorScheme.outlineVariant.withValues(alpha: 0.6),
            ),
            ListTile(
              dense: true,
              selected: settingsSelected,
              selectedTileColor:
                  colorScheme.primaryContainer.withValues(alpha: 0.45),
              leading: Icon(
                Icons.settings_rounded,
                size: 18,
                color: (env != null &&
                        (!env.adb.isAvailable || !env.scrcpy.isAvailable))
                    ? colorScheme.error
                    : (settingsSelected
                        ? colorScheme.primary
                        : colorScheme.onSurfaceVariant),
              ),
              title: Text(s.settingsCenter),
              subtitle: Text(
                env == null
                    ? s.detecting
                    : 'scrcpy ${env.scrcpy.isAvailable ? "v${env.scrcpy.version}" : s.notInstalled}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11),
              ),
              onTap: widget.onOpenSettings,
            ),
          ],
        ),
      ),
    );
  }
}

class _DeviceListTile extends StatefulWidget {
  const _DeviceListTile({
    required this.device,
    required this.selected,
    required this.isMirroring,
    required this.onTap,
    required this.onSecondaryTapDown,
    this.onToggleMirror,
  });

  final ManagedDevice device;
  final bool selected;
  final bool isMirroring;
  final VoidCallback onTap;
  final ValueChanged<Offset> onSecondaryTapDown;
  final VoidCallback? onToggleMirror;

  @override
  State<_DeviceListTile> createState() => _DeviceListTileState();
}

class _DeviceListTileState extends State<_DeviceListTile> {
  static const Duration _doubleTapThreshold = Duration(milliseconds: 350);
  DateTime? _lastTapAt;

  void _handleTileTap() {
    widget.onTap();
    final now = DateTime.now();
    final prev = _lastTapAt;
    if (prev != null && now.difference(prev) <= _doubleTapThreshold) {
      _lastTapAt = null;
      if (!widget.isMirroring && widget.onToggleMirror != null) {
        widget.onToggleMirror!();
      }
    } else {
      _lastTapAt = now;
    }
  }

  @override
  Widget build(BuildContext context) {
    final device = widget.device;
    final selected = widget.selected;
    final isMirroring = widget.isMirroring;
    final onToggleMirror = widget.onToggleMirror;

    final s = AppStrings.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final stateColor = switch (device.state) {
      DeviceConnectionState.device => Colors.green,
      DeviceConnectionState.unauthorized => Colors.amber.shade700,
      DeviceConnectionState.offline => colorScheme.error,
      _ => Colors.blueGrey,
    };

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onSecondaryTapDown: (details) =>
          widget.onSecondaryTapDown(details.globalPosition),
      child: Material(
        color: selected
            ? colorScheme.primaryContainer.withValues(alpha: 0.55)
            : colorScheme.surface,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: _handleTileTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: selected
                    ? colorScheme.primary.withValues(alpha: 0.65)
                    : colorScheme.outlineVariant.withValues(alpha: 0.6),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: stateColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        device.connectionKind == DeviceConnectionKind.wifiTls
                            ? '${device.displayName} (${s.autoDiscoveredBadge})'
                            : device.displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    if (isMirroring) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.green.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          s.mirroringBadge,
                          style: const TextStyle(
                            fontSize: 10,
                            color: Colors.green,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ] else if (device.details?.batteryLevel != null) ...[
                      const SizedBox(width: 6),
                      Text(
                        '${device.details!.batteryLevel}%',
                        style: TextStyle(
                          fontSize: 11,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                    if (onToggleMirror != null) ...[
                      const SizedBox(width: 2),
                      IconButton(
                        tooltip: isMirroring ? s.stopCast : s.oneClickCast,
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints.tightFor(
                          width: 26,
                          height: 26,
                        ),
                        iconSize: 17,
                        color: isMirroring
                            ? colorScheme.error
                            : colorScheme.primary,
                        onPressed: onToggleMirror,
                        icon: Icon(
                          isMirroring
                              ? Icons.stop_circle_outlined
                              : Icons.play_circle_outline_rounded,
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color:
                            device.connectionKind == DeviceConnectionKind.wifiTls
                                ? Colors.deepPurpleAccent.withValues(alpha: 0.14)
                                : colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        s.connectionKindTag(device.connectionKind),
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: device.connectionKind ==
                                  DeviceConnectionKind.wifiTls
                              ? Colors.deepPurpleAccent
                              : colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Tooltip(
                        message: s.connectionTooltip(device),
                        waitDuration: const Duration(milliseconds: 400),
                        child: Text(
                          s.connectionEndpointSummary(device),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.mono(
                            context,
                            fontSize: 11,
                            color: device.state.isReady
                                ? colorScheme.onSurfaceVariant
                                : stateColor,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Expandable tree card representing one physical device with multiple active
/// ADB transport links (e.g. USB + Wi-Fi, or Wi-Fi IP + mDNS TLS).
class _DeviceGroupTreeTile extends StatefulWidget {
  const _DeviceGroupTreeTile({
    required this.group,
    required this.selectedSerial,
    required this.activeMirrorSerials,
    required this.expanded,
    required this.onToggleExpand,
    required this.onSelectConnection,
    required this.onConnectionSecondaryTapDown,
    required this.onToggleMirrorDevice,
    required this.onDisconnectWireless,
  });

  final DeviceGroup group;
  final String? selectedSerial;
  final Set<String> activeMirrorSerials;
  final bool expanded;
  final VoidCallback onToggleExpand;
  final ValueChanged<String> onSelectConnection;
  final void Function(ManagedDevice device, Offset position)
      onConnectionSecondaryTapDown;
  final ValueChanged<ManagedDevice> onToggleMirrorDevice;
  final ValueChanged<String> onDisconnectWireless;

  @override
  State<_DeviceGroupTreeTile> createState() => _DeviceGroupTreeTileState();
}

class _DeviceGroupTreeTileState extends State<_DeviceGroupTreeTile> {
  static const Duration _doubleTapThreshold = Duration(milliseconds: 350);
  DateTime? _lastHeaderTapAt;
  final Map<String, DateTime> _lastChildTapAt = <String, DateTime>{};

  void _handleHeaderTap(ManagedDevice activeTarget, bool isGroupSelected) {
    if (!isGroupSelected) {
      widget.onSelectConnection(activeTarget.serial);
    }
    final now = DateTime.now();
    final prev = _lastHeaderTapAt;
    if (prev != null && now.difference(prev) <= _doubleTapThreshold) {
      _lastHeaderTapAt = null;
      final mirroring = widget.activeMirrorSerials.contains(activeTarget.serial);
      if (!mirroring && activeTarget.state.isReady) {
        widget.onToggleMirrorDevice(activeTarget);
      }
    } else {
      _lastHeaderTapAt = now;
    }
  }

  void _handleChildTap(ManagedDevice conn) {
    widget.onSelectConnection(conn.serial);
    final now = DateTime.now();
    final prev = _lastChildTapAt[conn.serial];
    if (prev != null && now.difference(prev) <= _doubleTapThreshold) {
      _lastChildTapAt.remove(conn.serial);
      final mirroring = widget.activeMirrorSerials.contains(conn.serial);
      if (!mirroring && conn.state.isReady) {
        widget.onToggleMirrorDevice(conn);
      }
    } else {
      _lastChildTapAt[conn.serial] = now;
    }
  }

  Color _badgeTint(DeviceConnectionKind kind, ColorScheme colorScheme) {
    return switch (kind) {
      DeviceConnectionKind.usb => colorScheme.primary,
      DeviceConnectionKind.wifiIp => Colors.teal,
      DeviceConnectionKind.wifiTls => Colors.deepPurpleAccent,
    };
  }

  @override
  Widget build(BuildContext context) {
    final group = widget.group;
    final s = AppStrings.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final isGroupSelected = group.containsSerial(widget.selectedSerial);
    final activeConn = group.activeConnectionFor(widget.selectedSerial);
    final anyMirroring =
        group.connections.any((c) => widget.activeMirrorSerials.contains(c.serial));
    final activeIsMirroring =
        widget.activeMirrorSerials.contains(activeConn.serial);
    final statusColor = group.hasAnyReady ? Colors.green : Colors.amber.shade700;
    final battery = group.batteryLevel;

    return Material(
      color: isGroupSelected
          ? colorScheme.primaryContainer.withValues(alpha: 0.32)
          : colorScheme.surface,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isGroupSelected
                ? colorScheme.primary.withValues(alpha: 0.65)
                : colorScheme.outlineVariant.withValues(alpha: 0.6),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Parent physical device header row
            InkWell(
              borderRadius: BorderRadius.vertical(
                top: const Radius.circular(10),
                bottom: Radius.circular(widget.expanded ? 4 : 10),
              ),
              onTap: () => _handleHeaderTap(activeConn, isGroupSelected),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(6, 9, 10, 9),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Tooltip(
                          message: s.expandConnectionsTip,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(6),
                            onTap: widget.onToggleExpand,
                            child: Padding(
                              padding: const EdgeInsets.all(2),
                              child: AnimatedRotation(
                                turns: widget.expanded ? 0.25 : 0.0,
                                duration: const Duration(milliseconds: 160),
                                child: Icon(
                                  Icons.chevron_right_rounded,
                                  size: 16,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 2),
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: statusColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Text(
                            group.displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: colorScheme.primary.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            s.connectionCountBadge(group.connections.length),
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: colorScheme.primary,
                            ),
                          ),
                        ),
                        if (anyMirroring) ...[
                          const SizedBox(width: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.green.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              s.mirroringBadge,
                              style: const TextStyle(
                                fontSize: 9.5,
                                color: Colors.green,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ] else if (battery != null) ...[
                          const SizedBox(width: 5),
                          Text(
                            '$battery%',
                            style: TextStyle(
                              fontSize: 11,
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                        if (activeConn.state.isReady) ...[
                          const SizedBox(width: 2),
                          IconButton(
                            tooltip:
                                activeIsMirroring ? s.stopCast : s.oneClickCast,
                            visualDensity: VisualDensity.compact,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints.tightFor(
                              width: 24,
                              height: 24,
                            ),
                            iconSize: 16,
                            color: activeIsMirroring
                                ? colorScheme.error
                                : colorScheme.primary,
                            onPressed: () =>
                                widget.onToggleMirrorDevice(activeConn),
                            icon: Icon(
                              activeIsMirroring
                                  ? Icons.stop_circle_outlined
                                  : Icons.play_circle_outline_rounded,
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (!widget.expanded) ...[
                      const SizedBox(height: 5),
                      Padding(
                        padding: const EdgeInsets.only(left: 22),
                        child: Wrap(
                          spacing: 4,
                          runSpacing: 4,
                          children: [
                            for (final conn in group.connections)
                              _TransportTagBadge(
                                label: s.connectionKindTag(conn.connectionKind),
                                tint: _badgeTint(
                                  conn.connectionKind,
                                  colorScheme,
                                ),
                                active: conn.serial == widget.selectedSerial,
                              ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            // Expandable tree branches for individual connections
            AnimatedSize(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: widget.expanded
                  ? Padding(
                      padding: const EdgeInsets.fromLTRB(12, 0, 8, 8),
                      child: Column(
                        children: [
                          for (var i = 0; i < group.connections.length; i++)
                            _ConnectionBranchRow(
                              device: group.connections[i],
                              isLast: i == group.connections.length - 1,
                              selected: group.connections[i].serial ==
                                  widget.selectedSerial,
                              isMirroring: widget.activeMirrorSerials
                                  .contains(group.connections[i].serial),
                              badgeTint: _badgeTint(
                                group.connections[i].connectionKind,
                                colorScheme,
                              ),
                              onTap: () =>
                                  _handleChildTap(group.connections[i]),
                              onSecondaryTapDown: (pos) =>
                                  widget.onConnectionSecondaryTapDown(
                                    group.connections[i],
                                    pos,
                                  ),
                              onToggleMirror: group.connections[i].state.isReady
                                  ? () => widget.onToggleMirrorDevice(
                                        group.connections[i],
                                      )
                                  : null,
                              onDisconnect: group.connections[i].transportType ==
                                      DeviceTransportType.wifi
                                  ? () => widget.onDisconnectWireless(
                                        group.connections[i].serial,
                                      )
                                  : null,
                            ),
                        ],
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }
}

class _ConnectionBranchRow extends StatelessWidget {
  const _ConnectionBranchRow({
    required this.device,
    required this.isLast,
    required this.selected,
    required this.isMirroring,
    required this.badgeTint,
    required this.onTap,
    required this.onSecondaryTapDown,
    this.onToggleMirror,
    this.onDisconnect,
  });

  final ManagedDevice device;
  final bool isLast;
  final bool selected;
  final bool isMirroring;
  final Color badgeTint;
  final VoidCallback onTap;
  final ValueChanged<Offset> onSecondaryTapDown;
  final VoidCallback? onToggleMirror;
  final VoidCallback? onDisconnect;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final stateColor = switch (device.state) {
      DeviceConnectionState.device => Colors.green,
      DeviceConnectionState.unauthorized => Colors.amber.shade700,
      DeviceConnectionState.offline => colorScheme.error,
      _ => Colors.blueGrey,
    };

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Tree guide stem + horizontal connector
          SizedBox(
            width: 14,
            child: CustomPaint(
              painter: _TreeBranchPainter(
                color: colorScheme.outlineVariant.withValues(alpha: 0.85),
                isLast: isLast,
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 3),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onSecondaryTapDown: (details) =>
                    onSecondaryTapDown(details.globalPosition),
                child: Material(
                  color: selected
                      ? colorScheme.primaryContainer.withValues(alpha: 0.58)
                      : colorScheme.surfaceContainerLowest
                          .withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(7),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(7),
                    onTap: onTap,
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(7, 5, 4, 5),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(7),
                        border: Border.all(
                          color: selected
                              ? colorScheme.primary.withValues(alpha: 0.65)
                              : colorScheme.outlineVariant
                                  .withValues(alpha: 0.45),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: stateColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 5),
                          _TransportTagBadge(
                            label: s.connectionKindTag(device.connectionKind),
                            tint: badgeTint,
                            active: selected,
                          ),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Tooltip(
                              message: s.connectionTooltip(device),
                              waitDuration: const Duration(milliseconds: 400),
                              child: Text(
                                s.connectionEndpointSummary(device),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.mono(
                                  context,
                                  fontSize: 10.5,
                                  color: device.state.isReady
                                      ? colorScheme.onSurfaceVariant
                                      : stateColor,
                                ),
                              ),
                            ),
                          ),
                          if (onToggleMirror != null)
                            IconButton(
                              tooltip:
                                  isMirroring ? s.stopCast : s.oneClickCast,
                              visualDensity: VisualDensity.compact,
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints.tightFor(
                                width: 22,
                                height: 22,
                              ),
                              iconSize: 14,
                              color: isMirroring
                                  ? colorScheme.error
                                  : colorScheme.primary,
                              onPressed: onToggleMirror,
                              icon: Icon(
                                isMirroring
                                    ? Icons.stop_circle_outlined
                                    : Icons.play_arrow_rounded,
                              ),
                            ),
                          if (onDisconnect != null)
                            IconButton(
                              tooltip: s.disconnectChannelTip,
                              visualDensity: VisualDensity.compact,
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints.tightFor(
                                width: 20,
                                height: 20,
                              ),
                              iconSize: 13,
                              color: colorScheme.onSurfaceVariant
                                  .withValues(alpha: 0.75),
                              onPressed: onDisconnect,
                              icon: const Icon(Icons.link_off_rounded),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TransportTagBadge extends StatelessWidget {
  const _TransportTagBadge({
    required this.label,
    required this.tint,
    required this.active,
  });

  final String label;
  final Color tint;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
      decoration: BoxDecoration(
        color: tint.withValues(alpha: active ? 0.22 : 0.12),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: tint,
        ),
      ),
    );
  }
}

class _TreeBranchPainter extends CustomPainter {
  const _TreeBranchPainter({
    required this.color,
    required this.isLast,
  });

  final Color color;
  final bool isLast;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    const double x = 4.5;
    final double midY = size.height / 2 + 1.5;

    canvas.drawLine(
      const Offset(x, 0),
      Offset(x, isLast ? midY : size.height),
      paint,
    );
    canvas.drawLine(
      Offset(x, midY),
      Offset(size.width - 1, midY),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _TreeBranchPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.isLast != isLast;
  }
}

class _DeviceWorkspaceHeader extends StatelessWidget {
  const _DeviceWorkspaceHeader({
    required this.device,
    required this.env,
    required this.isMirroring,
    required this.onRename,
    required this.onRefresh,
    required this.onToggleMirror,
    required this.onSwitchToWireless,
    required this.onDisconnectWireless,
  });

  final ManagedDevice device;
  final EnvironmentStatus? env;
  final bool isMirroring;
  final VoidCallback onRename;
  final VoidCallback onRefresh;
  final VoidCallback onToggleMirror;
  final VoidCallback? onSwitchToWireless;
  final VoidCallback? onDisconnectWireless;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final details = device.details;
    final scrcpyReady = env?.scrcpy.isAvailable ?? false;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        device.displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ),
                    if (device.connectionKind ==
                        DeviceConnectionKind.wifiTls) ...[
                      const SizedBox(width: 8),
                      Tooltip(
                        message: s.connectionTooltip(device),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.deepPurpleAccent
                                .withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: Colors.deepPurpleAccent
                                  .withValues(alpha: 0.35),
                            ),
                          ),
                          child: Text(
                            s.autoDiscoveredBadge,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: Colors.deepPurpleAccent,
                            ),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(width: 4),
                    IconButton(
                      tooltip: s.renameDeviceTip,
                      icon: const Icon(Icons.edit_outlined, size: 17),
                      visualDensity: VisualDensity.compact,
                      onPressed: onRename,
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Tooltip(
                      message: s.connectionTooltip(device),
                      child: Text(
                        '${s.connectionKindTag(device.connectionKind)} · ${s.connectionEndpointSummary(device)}',
                        style: AppTypography.mono(
                          context,
                          fontSize: 12,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    if (details?.androidVersion != null)
                      Text(
                        'Android ${details!.androidVersion} (API ${details.sdkInt ?? "?"})',
                        style: TextStyle(
                          fontSize: 12,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    if (details?.batteryLevel != null)
                      Text(
                        s.batteryText(
                          details!.batteryLevel!,
                          details.isCharging == true,
                        ),
                        style: TextStyle(
                          fontSize: 12,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          if (onSwitchToWireless != null) ...[
            OutlinedButton.icon(
              onPressed: onSwitchToWireless,
              icon: const Icon(Icons.wifi_rounded, size: 16),
              label: Text(s.switchToWifi),
            ),
            const SizedBox(width: 8),
          ],
          if (onDisconnectWireless != null) ...[
            OutlinedButton.icon(
              onPressed: onDisconnectWireless,
              icon: const Icon(Icons.link_off_rounded, size: 16),
              label: Text(s.disconnectWifi),
            ),
            const SizedBox(width: 8),
          ],
          IconButton(
            tooltip: s.refreshDeviceTip,
            onPressed: device.state.isReady ? onRefresh : null,
            icon: device.isLoadingDetails
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh_rounded),
          ),
          const SizedBox(width: 8),
          FilledButton.icon(
            onPressed: !device.state.isReady ? null : onToggleMirror,
            icon: Icon(
              isMirroring
                  ? Icons.stop_circle_outlined
                  : (scrcpyReady
                      ? Icons.cast_connected_rounded
                      : Icons.download_rounded),
              size: 18,
            ),
            label: Text(
              isMirroring
                  ? s.stopCast
                  : (scrcpyReady ? s.oneClickCast : s.getScrcpy),
            ),
          ),
        ],
      ),
    );
  }
}

class _DeviceOverviewTab extends StatelessWidget {
  const _DeviceOverviewTab({
    required this.device,
    required this.env,
    required this.ideBridge,
    required this.showIdeInstallBanner,
    required this.onOpenIdeBridge,
    required this.onDismissIdeBanner,
    required this.onOpenSettings,
    required this.onInspectSessionLogs,
  });

  final ManagedDevice device;
  final EnvironmentStatus? env;
  final CompanionBridgeState ideBridge;
  final bool showIdeInstallBanner;
  final VoidCallback onOpenIdeBridge;
  final VoidCallback onDismissIdeBanner;
  final VoidCallback onOpenSettings;
  final ValueChanged<String> onInspectSessionLogs;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final details = device.details;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!device.state.isReady) ...[
            Card(
              color: colorScheme.errorContainer.withValues(alpha: 0.6),
              child: ListTile(
                leading: Icon(
                  Icons.warning_amber_rounded,
                  color: colorScheme.onErrorContainer,
                ),
                title: Text(s.deviceNotReadyTitle(s.deviceStateLabel(device.state))),
                subtitle: Text(
                  device.state == DeviceConnectionState.unauthorized
                      ? s.deviceUnauthorizedDesc
                      : s.deviceUnavailableDesc,
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
          if (env != null && !env!.scrcpy.isAvailable) ...[
            Card(
              color: colorScheme.tertiaryContainer.withValues(alpha: 0.55),
              child: ListTile(
                leading: const Icon(Icons.system_update_alt_rounded),
                title: Text(s.scrcpyMissingBannerTitle),
                subtitle: Text(s.scrcpyMissingBannerDesc),
                trailing: FilledButton.tonal(
                  onPressed: onOpenSettings,
                  child: Text(s.installRuntimeBtn),
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
          if (showIdeInstallBanner) ...[
            Material(
              color: colorScheme.primaryContainer.withValues(alpha: 0.35),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(
                  color: colorScheme.primary.withValues(alpha: 0.32),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Icon(
                        Icons.hub_rounded,
                        size: 18,
                        color: colorScheme.primary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.isEn
                                ? 'Android Studio Companion Plugin (87 KB · Offline 1-Click Install)'
                                : 'Android Studio 伴生插件联动（内置 87 KB · 一键安装）',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            s.isEn
                                ? 'Unlock AS toolbar 1-click high-FPS mirror, editor gutter Activity/DeepLink launch, PSI jump-to-source, and 1-click Attach Debugger.'
                                : '安装后即解锁 AS 工具栏一键独立高帧投屏、代码行旁拉起 Activity/DeepLink、跨项目 PSI 精准跳源码与一键附加调试器。',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    FilledButton.tonalIcon(
                      onPressed: onOpenIdeBridge,
                      icon: const Icon(Icons.download_done_rounded, size: 16),
                      label: Text(
                        s.isEn ? '1-Click Install' : '一键安装',
                      ),
                    ),
                    const SizedBox(width: 4),
                    IconButton(
                      tooltip: s.isEn ? 'Dismiss for now' : '暂时收起',
                      visualDensity: VisualDensity.compact,
                      onPressed: onDismissIdeBanner,
                      icon: Icon(
                        Icons.close_rounded,
                        size: 17,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
          MirrorConfigPanel(
            device: device,
            env: env,
            onOpenSettings: onOpenSettings,
            onInspectSessionLogs: onInspectSessionLogs,
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 16,
            runSpacing: 16,
            children: [
              _InfoPanelCard(
                title: s.hardwareSpecTitle,
                icon: Icons.memory_rounded,
                rows: [
                  _InfoRow(s.manufacturerLabel, details?.manufacturer ?? '-'),
                  _InfoRow(s.modelLabel, details?.model ?? device.raw.model ?? '-'),
                  _InfoRow(
                    s.androidVersionLabel,
                    details?.androidVersion != null
                        ? '${details!.androidVersion} (API ${details.sdkInt ?? "-"})'
                        : '-',
                  ),
                  _InfoRow(s.abiLabel, details?.abi ?? '-'),
                  _InfoRow(
                    s.screenSpecLabel,
                    details?.screenResolution != null
                        ? '${details!.screenResolution}${details.screenDensity != null ? " · ${details.screenDensity} dpi" : ""}'
                        : '-',
                  ),
                ],
              ),
              _InfoPanelCard(
                title: s.connectionIdTitle,
                icon: Icons.hub_outlined,
                rows: [
                  _InfoRow(s.normalizedUidLabel, device.deviceUid, copyable: true),
                  _InfoRow(s.adbSerialLabel, device.serial, copyable: true),
                  _InfoRow(s.transportLabel, device.transportType.label),
                  _InfoRow(s.wlanIpLabel, details?.wifiIp ?? '-', copyable: true),
                  _InfoRow(s.transportIdLabel, device.raw.transportId ?? '-'),
                ],
              ),
            ],
          ),
          if (device.detailsError != null) ...[
            const SizedBox(height: 12),
            Text(
              s.inspectErrorTip(device.detailsError!),
              style: TextStyle(fontSize: 12, color: colorScheme.error),
            ),
          ],
        ],
      ),
    );
  }
}

class _InfoPanelCard extends StatelessWidget {
  const _InfoPanelCard({
    required this.title,
    required this.icon,
    required this.rows,
  });

  final String title;
  final IconData icon;
  final List<_InfoRow> rows;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return SizedBox(
      width: 390,
      child: Card(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: colorScheme.outlineVariant),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, size: 18, color: colorScheme.primary),
                  const SizedBox(width: 8),
                  Text(
                    title,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              for (final row in rows)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 96,
                        child: Text(
                          row.label,
                          style: TextStyle(
                            fontSize: 12,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      Expanded(
                        child: SelectableText(
                          row.value,
                          style: AppTypography.mono(context, fontSize: 12.5),
                        ),
                      ),
                      if (row.copyable && row.value != '-')
                        IconButton(
                          tooltip: AppStrings.of(context).copy,
                          visualDensity: VisualDensity.compact,
                          icon: const Icon(Icons.copy_rounded, size: 14),
                          onPressed: () {
                            Clipboard.setData(ClipboardData(text: row.value));
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  AppStrings.of(context)
                                      .copiedFeedback(row.label, row.value),
                                ),
                                duration: const Duration(seconds: 1),
                              ),
                            );
                          },
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoRow {
  const _InfoRow(this.label, this.value, {this.copyable = false});

  final String label;
  final String value;
  final bool copyable;
}

class _EmptyWorkspace extends StatelessWidget {
  const _EmptyWorkspace({
    required this.registry,
    required this.env,
    required this.ideBridge,
    required this.onOpenWireless,
    required this.onOpenIdeBridge,
    required this.onOpenSettings,
    required this.onReconnect,
  });

  final DeviceRegistryState registry;
  final EnvironmentStatus? env;
  final CompanionBridgeState ideBridge;
  final VoidCallback onOpenWireless;
  final VoidCallback onOpenIdeBridge;
  final VoidCallback onOpenSettings;
  final VoidCallback onReconnect;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final adbMissing = env != null && !env!.adb.isAvailable;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                adbMissing
                    ? Icons.build_circle_outlined
                    : Icons.devices_other_rounded,
                size: 56,
                color: colorScheme.primary.withValues(alpha: 0.7),
              ),
              const SizedBox(height: 16),
              Text(
                adbMissing ? s.adbMissingTitle : s.waitingConnectTitle,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 8),
              Text(
                adbMissing
                    ? s.adbMissingSubtitle
                    : (registry.errorMessage ?? s.waitingConnectSubtitle),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
              ),
              const SizedBox(height: 20),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                alignment: WrapAlignment.center,
                children: [
                  FilledButton.icon(
                    onPressed: adbMissing ? onOpenSettings : onOpenWireless,
                    icon: Icon(
                      adbMissing
                          ? Icons.system_update_alt_rounded
                          : Icons.qr_code_2_rounded,
                      size: 18,
                    ),
                    label: Text(
                      adbMissing ? s.openRuntimeManager : s.wirelessConnect,
                    ),
                  ),
                  if (!adbMissing)
                    OutlinedButton.icon(
                      onPressed: onReconnect,
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      label: Text(s.reconnectAdb),
                    ),
                ],
              ),
              const SizedBox(height: 22),
              Material(
                color: ideBridge.isIdeConnected
                    ? colorScheme.primaryContainer.withValues(alpha: 0.35)
                    : colorScheme.surfaceContainerLow,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(
                    color: ideBridge.isIdeConnected
                        ? colorScheme.primary.withValues(alpha: 0.45)
                        : colorScheme.outlineVariant,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: onOpenIdeBridge,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: ideBridge.isIdeConnected
                                ? Colors.green.withValues(alpha: 0.16)
                                : colorScheme.primaryContainer,
                            borderRadius: BorderRadius.circular(9),
                          ),
                          child: Icon(
                            Icons.hub_rounded,
                            size: 18,
                            color: ideBridge.isIdeConnected
                                ? Colors.green
                                : colorScheme.primary,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                ideBridge.isIdeConnected
                                    ? (s.isEn
                                        ? 'Android Studio Connected · ${ideBridge.focusedProject?.name ?? ideBridge.primaryClient!.ideName}'
                                        : 'Android Studio 已联动 · ${ideBridge.focusedProject?.name ?? ideBridge.primaryClient!.ideName}')
                                    : (s.isEn
                                        ? 'Android Studio Companion Plugin'
                                        : 'Android Studio 插件一键安装'),
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                ideBridge.isIdeConnected
                                    ? (s.isEn
                                        ? 'Click to inspect synced projects or manage plugin installations.'
                                        : '点击查看已同步的多项目上下文、一键对齐 ADB 或管理插件。')
                                    : (s.isEn
                                        ? '1-click offline install for toolbar mirror, gutter DeepLink, PSI jump & Attach Debugger.'
                                        : '离线一键装进本机 AS：工具栏高帧投屏、行号旁拉起页面、PSI 跳源码、一键调试。'),
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        FilledButton.tonal(
                          onPressed: onOpenIdeBridge,
                          style: FilledButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                          ),
                          child: Text(
                            ideBridge.isIdeConnected
                                ? (s.isEn ? 'Manage' : '查看')
                                : (s.isEn ? 'Install' : '去安装'),
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                      ],
                    ),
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

class _AppUpdateBanner extends StatelessWidget {
  const _AppUpdateBanner({
    required this.updateState,
    required this.onDownload,
    required this.onApply,
    required this.onCancel,
    required this.onOpenDetails,
    required this.onDismiss,
  });

  final AppUpdateState updateState;
  final VoidCallback onDownload;
  final VoidCallback onApply;
  final VoidCallback onCancel;
  final VoidCallback onOpenDetails;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final release = updateState.availableRelease;
    final staged = updateState.stagedUpdate;
    final progress = updateState.progress;
    if (release == null) return const SizedBox.shrink();

    final pct = progress.fraction != null
        ? '${(progress.fraction! * 100).toStringAsFixed(0)}%'
        : '';

    final statusText = switch (progress.stage) {
      AppUpdateStage.downloading => s.isEn
          ? 'Downloading fScrcpy v${release.version}... $pct'
          : '正在后台下载 fScrcpy v${release.version}... $pct',
      AppUpdateStage.verifying => s.isEn
          ? 'Verifying SHA-256 for v${release.version}...'
          : '正在校验 v${release.version} SHA-256 完整性...',
      AppUpdateStage.staging => s.isEn
          ? 'Staging install-free update v${release.version}...'
          : '正在解压暂存 v${release.version} 免安装包...',
      AppUpdateStage.readyToApply => s.isEn
          ? 'fScrcpy v${release.version} is ready — restart to swap in-place.'
          : 'fScrcpy v${release.version} 已就绪，点击即可免安装原地更新并重启。',
      AppUpdateStage.applying => s.isEn
          ? 'Restarting to apply v${release.version}...'
          : '正在重启并替换至 v${release.version}...',
      _ => s.isEn
          ? 'fScrcpy v${release.version}${release.isPrerelease ? " (Beta)" : ""} is available (install-free update).'
          : '发现新版本 fScrcpy v${release.version}${release.isPrerelease ? "（预览版）" : ""}（支持免安装原地更新）',
    };

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        color: colorScheme.primaryContainer.withValues(alpha: 0.45),
        border: Border(
          bottom: BorderSide(color: colorScheme.primary.withValues(alpha: 0.3)),
        ),
      ),
      child: Row(
        children: [
          Icon(
            updateState.isReadyToApply
                ? Icons.restart_alt_rounded
                : Icons.system_update_rounded,
            size: 16,
            color: colorScheme.primary,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  statusText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: colorScheme.onSurface,
                  ),
                ),
                if (updateState.isBusy) ...[
                  const SizedBox(height: 4),
                  LinearProgressIndicator(
                    minHeight: 2.5,
                    value: progress.fraction,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 10),
          if (progress.stage == AppUpdateStage.downloading)
            TextButton(
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
              ),
              onPressed: onCancel,
              child: Text(s.cancelDownloadBtn, style: const TextStyle(fontSize: 12)),
            )
          else if (updateState.isReadyToApply && staged != null)
            FilledButton(
              style: FilledButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              ),
              onPressed: updateState.isBusy ? null : onApply,
              child: Text(
                staged.applyMode == AppUpdateApplyMode.manualPackage
                    ? (s.isEn ? 'Open Package' : '打开安装包')
                    : (s.isEn ? 'Restart & Update' : '立即重启更新'),
                style: const TextStyle(fontSize: 12),
              ),
            )
          else if (!updateState.isBusy)
            FilledButton.tonal(
              style: FilledButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              ),
              onPressed: onDownload,
              child: Text(
                s.isEn ? 'Download' : '后台下载',
                style: const TextStyle(fontSize: 12),
              ),
            ),
          const SizedBox(width: 4),
          TextButton(
            style: TextButton.styleFrom(
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 8),
            ),
            onPressed: onOpenDetails,
            child: Text(
              s.isEn ? 'Details' : '详情',
              style: const TextStyle(fontSize: 12),
            ),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
            tooltip: s.isEn ? 'Dismiss' : '暂不提示',
            icon: const Icon(Icons.close_rounded, size: 15),
            onPressed: onDismiss,
          ),
        ],
      ),
    );
  }
}

class _BottomStatusBar extends StatelessWidget {
  const _BottomStatusBar({
    required this.registry,
    required this.envAsync,
    required this.adbEndpoint,
    required this.sessions,
    required this.timeMachine,
    required this.ideBridge,
    required this.consoleExpanded,
    required this.onOpenSettings,
    required this.onOpenAdbServerSettings,
    required this.onIdeBridgeTap,
    required this.onToggleConsole,
    required this.onTileWindows,
    required this.onTimeMachineTap,
  });

  final DeviceRegistryState registry;
  final AsyncValue<EnvironmentStatus> envAsync;
  final AdbServerEndpoint adbEndpoint;
  final List<MirrorSessionRecord> sessions;
  final CrashTimeMachineState timeMachine;
  final CompanionBridgeState ideBridge;
  final bool consoleExpanded;
  final VoidCallback onOpenSettings;
  final VoidCallback onOpenAdbServerSettings;
  final VoidCallback onIdeBridgeTap;
  final VoidCallback onToggleConsole;
  final VoidCallback onTileWindows;
  final VoidCallback onTimeMachineTap;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final env = envAsync.value;
    final activeCount = sessions.where((s) => s.isActive).length;
    final hasFailed = sessions.any((s) => s.state == MirrorSessionState.failed);

    final endpointLabel = adbEndpoint.displayLabel;
    final trackerLabel = switch (registry.trackerStatus) {
      AdbTrackerStatus.connected => s.adbConnectedAt(endpointLabel),
      AdbTrackerStatus.connecting => s.adbConnectingAt(endpointLabel),
      AdbTrackerStatus.reconnecting => s.adbReconnectingAt(endpointLabel),
      AdbTrackerStatus.disconnected => s.adbDisconnectedAt(endpointLabel),
    };

    final consoleAccent = activeCount > 0
        ? Colors.green
        : (hasFailed
            ? colorScheme.error
            : (consoleExpanded
                ? colorScheme.primary
                : colorScheme.onSurfaceVariant));

    return Material(
      color: colorScheme.surfaceContainer,
      child: Container(
        height: 30,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: colorScheme.outlineVariant)),
        ),
        child: Row(
          children: [
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Tooltip(
              message: s.adbStatusTooltip(adbEndpoint),
              child: InkWell(
                borderRadius: BorderRadius.circular(4),
                onTap: onOpenAdbServerSettings,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 2,
                  ),
                  child: Text(
                    trackerLabel,
                    style: TextStyle(
                      fontSize: 11,
                      color: adbEndpoint.source == AdbEndpointSource.fallback
                          ? colorScheme.primary
                          : colorScheme.onSurfaceVariant,
                      fontWeight:
                          adbEndpoint.source == AdbEndpointSource.fallback
                              ? FontWeight.w600
                              : FontWeight.normal,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Text(
              '${s.onlineDevices}: ${registry.onlinePhysicalDeviceCount}/${registry.totalPhysicalDeviceCount}',
              style:
                  TextStyle(fontSize: 11, color: colorScheme.onSurfaceVariant),
            ),
            const SizedBox(width: 14),
            InkWell(
              borderRadius: BorderRadius.circular(4),
              onTap: onToggleConsole,
              child: Ink(
                decoration: BoxDecoration(
                  color: consoleExpanded
                      ? colorScheme.primaryContainer.withValues(alpha: 0.55)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.terminal_rounded,
                        size: 13,
                        color: consoleAccent,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        activeCount > 0
                            ? '${s.activeSessionsLabel}: $activeCount'
                            : (hasFailed
                                ? s.logsWithError
                                : '${s.mirrorLogs} (${sessions.length})'),
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: (activeCount > 0 ||
                                  hasFailed ||
                                  consoleExpanded)
                              ? FontWeight.w600
                              : FontWeight.normal,
                          color: consoleAccent,
                        ),
                      ),
                      const SizedBox(width: 2),
                      Icon(
                        consoleExpanded
                            ? Icons.keyboard_arrow_down_rounded
                            : Icons.keyboard_arrow_up_rounded,
                        size: 14,
                        color: consoleAccent,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (Platform.isWindows && activeCount >= 2) ...[
              const SizedBox(width: 8),
              Tooltip(
                message: s.tileWindowsTip,
                child: InkWell(
                  borderRadius: BorderRadius.circular(4),
                  onTap: onTileWindows,
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.view_column_outlined,
                          size: 13,
                          color: colorScheme.primary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          s.tileWindowsCompactBtn,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: colorScheme.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
            if (timeMachine.enabled) ...[
              const SizedBox(width: 8),
              Tooltip(
                message: s.timeMachineStatusTip(
                  watchedDevices: timeMachine.watchedDeviceCount,
                  capturedCount: timeMachine.records.length,
                  latestPackage: timeMachine.latestRecord?.packageName,
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(4),
                  onTap: onTimeMachineTap,
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.history_rounded,
                          size: 13,
                          color: timeMachine.records.isNotEmpty
                              ? colorScheme.error
                              : colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          s.timeMachineStatusBadge(timeMachine.records.length),
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: timeMachine.records.isNotEmpty
                                ? FontWeight.w600
                                : FontWeight.normal,
                            color: timeMachine.records.isNotEmpty
                                ? colorScheme.error
                                : colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(width: 6),
            Tooltip(
              message: ideBridge.isIdeConnected
                  ? (s.isEn
                      ? 'Android Studio Companion connected (${ideBridge.focusedProject?.name ?? ideBridge.primaryClient!.ideName}). Click for details.'
                      : '已连接 Android Studio 插件（${ideBridge.focusedProject?.name ?? ideBridge.primaryClient!.ideName}），点击查看多项目联动详情。')
                  : (s.isEn
                      ? 'Android Studio Companion bridge ready (port ${ideBridge.port ?? "-"}). Click to one-click install the AS plugin.'
                      : 'Android Studio 插件未连接（本地端口 ${ideBridge.port ?? "-"} 已就绪），点击打开一键安装引导。'),
              child: InkWell(
                borderRadius: BorderRadius.circular(999),
                onTap: onIdeBridgeTap,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: ideBridge.isIdeConnected
                        ? colorScheme.primaryContainer.withValues(alpha: 0.75)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.hub_rounded,
                        size: 12.5,
                        color: ideBridge.isIdeConnected
                            ? colorScheme.primary
                            : colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
                      ),
                      const SizedBox(width: 4),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 190),
                        child: Text(
                          ideBridge.isIdeConnected
                              ? 'AS: ${ideBridge.focusedProject?.name ?? "Connected"}${ideBridge.focusedProject?.gitBranch != null ? " (${ideBridge.focusedProject!.gitBranch})" : ""}'
                              : 'AS',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: ideBridge.isIdeConnected
                                ? FontWeight.w600
                                : FontWeight.normal,
                            color: ideBridge.isIdeConnected
                                ? colorScheme.onPrimaryContainer
                                : colorScheme.onSurfaceVariant
                                    .withValues(alpha: 0.75),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                    if (env?.adbAlignment?.hasConflictOrMismatch == true) ...[
                      Builder(
                        builder: (context) {
                          final align = env!.adbAlignment!;
                          final isSevere = align.isProtocolConflict;
                          final isDark =
                              Theme.of(context).brightness == Brightness.dark;
                          final bg = isSevere
                              ? colorScheme.errorContainer
                              : (isDark
                                  ? const Color(0xFF3E2C12)
                                  : const Color(0xFFFEF3C7));
                          final fg = isSevere
                              ? colorScheme.onErrorContainer
                              : (isDark
                                  ? const Color(0xFFFCD34D)
                                  : const Color(0xFF92400E));
                          final activeVer =
                              align.activeAdb.shortPackageVersion ??
                                  align.activeAdb.version ??
                                  '?';
                          final studioVer =
                              align.studioAdb?.shortPackageVersion ??
                                  align.studioAdb?.version ??
                                  '?';
                          return Tooltip(
                            message: s.isEn
                                ? 'ADB differs from Android Studio ($activeVer vs $studioVer).\nClick to open Settings and align with one click.'
                                : '当前 ADB ($activeVer) 与 Android Studio SDK ADB ($studioVer) 版本不一致，可能导致断点/Logcat 断连。\n点击前往设置中心一键对齐。',
                            child: InkWell(
                              borderRadius: BorderRadius.circular(999),
                              onTap: onOpenAdbServerSettings,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: bg,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      isSevere
                                          ? Icons.warning_amber_rounded
                                          : Icons.sync_problem_rounded,
                                      size: 12.5,
                                      color: fg,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      isSevere
                                          ? (s.isEn
                                              ? 'ADB Conflict'
                                              : 'ADB 冲突 · 对齐 AS')
                                          : (s.isEn
                                              ? 'Align AS ADB'
                                              : '对齐 AS ADB'),
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: fg,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(width: 6),
                    ],
                    Flexible(
                      child: Tooltip(
                        message: env == null
                            ? s.detecting
                            : 'adb (${s.binarySourceLabel(env.adb.source)}): ${env.adb.path ?? s.notFound}\n'
                                'scrcpy (${s.binarySourceLabel(env.scrcpy.source)}): ${env.scrcpy.path ?? s.notInstalled}',
                        child: InkWell(
                          borderRadius: BorderRadius.circular(4),
                          onTap: onOpenSettings,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            child: Text(
                              env == null
                                  ? s.detecting
                                  : 'adb: ${env.adb.version ?? s.notFound}   |   scrcpy: ${env.scrcpy.version ?? s.notInstalled}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5,
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ),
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

class _WorkspaceDragOverlay extends StatelessWidget {
  const _WorkspaceDragOverlay({
    super.key,
    required this.deviceName,
    required this.summary,
    required this.isBusy,
  });

  final String deviceName;
  final TransferHoverSummary? summary;
  final bool isBusy;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final cs = Theme.of(context).colorScheme;

    final Color accent;
    final IconData icon;
    final String title;
    final String subtitle;

    if (isBusy) {
      accent = cs.tertiary;
      icon = Icons.hourglass_top_rounded;
      title = s.isEn ? 'Processing dropped items...' : '正在处理拖入的任务，请稍候';
      subtitle = s.isEn
          ? 'Please wait until the active install or transfer completes.'
          : '请等待当前安装或文件传输完成后再拖入。';
    } else {
      final sum = summary;
      if (sum == null || sum.isUnknownBeforeDrop) {
        accent = cs.primary;
        icon = Icons.file_download_done_rounded;
        title = s.isEn
            ? 'Drop APK to install or file to send'
            : '松手安装 APK 或传输文件到 $deviceName';
        subtitle = s.isEn
            ? '.apk files install automatically · other files push to /sdcard/Download'
            : '.apk 自动安装到设备 · 其他文件高速推送至 /sdcard/Download';
      } else if (sum.isMixed) {
        accent = cs.secondary;
        icon = Icons.bolt_rounded;
        title = s.isEn
            ? 'Drop to install ${sum.apkCount} APK(s) & send ${sum.regularFileCount} file(s)'
            : '松手安装 ${sum.apkCount} 个 APK 并传输 ${sum.regularFileCount} 个文件';
        subtitle = s.isEn
            ? 'Target device: $deviceName · files -> /sdcard/Download'
            : '目标设备：$deviceName · 普通文件推送至 /sdcard/Download';
      } else if (sum.hasApks) {
        accent = cs.primary;
        icon = Icons.install_mobile_rounded;
        title = sum.apkCount == 1
            ? (s.isEn
                ? 'Drop to install ${sum.firstApkName}'
                : '松手安装 ${sum.firstApkName}')
            : (s.isEn
                ? 'Drop to install ${sum.apkCount} APK files'
                : '松手安装 ${sum.apkCount} 个 APK 文件');
        subtitle = s.isEn
            ? 'Target device: $deviceName (-r -d overwrite & downgrade)'
            : '目标设备：$deviceName（自动启用覆写与降级参数 -r -d）';
      } else if (sum.hasRegularFiles) {
        accent = const Color(0xFF10B981);
        icon = Icons.drive_file_move_outlined;
        title = sum.regularFileCount == 1
            ? (s.isEn
                ? 'Drop to send ${sum.firstRegularFileName}'
                : '松手传输 ${sum.firstRegularFileName}')
            : (s.isEn
                ? 'Drop to send ${sum.regularFileCount} files'
                : '松手传输 ${sum.regularFileCount} 个文件');
        subtitle = s.isEn
            ? 'Push to $deviceName · /sdcard/Download (pure ADB sync)'
            : '推送至 $deviceName · /sdcard/Download（纯 ADB sync 高速通道）';
      } else if (sum.directoryCount > 0) {
        accent = cs.primary;
        icon = Icons.folder_zip_outlined;
        title = s.isEn
            ? 'Drop to scan ${sum.directoryCount} folder(s) for APKs'
            : '松手扫描 ${sum.directoryCount} 个文件夹中的 APK';
        subtitle = s.isEn
            ? 'Discovers .apk files inside dropped folder(s) for $deviceName.'
            : '自动识别文件夹中的 .apk 并安装到 $deviceName。';
      } else {
        accent = cs.error;
        icon = Icons.block_rounded;
        title = s.isEn ? 'Nothing to transfer' : '没有可传输的文件';
        subtitle = s.isEn
            ? 'Drop .apk files or regular files to send to $deviceName.'
            : '请拖入 .apk 安装包或普通文件到 $deviceName。';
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
          constraints: const BoxConstraints(maxWidth: 460),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 22),
            decoration: BoxDecoration(
              color: cs.surfaceContainerHigh.withValues(alpha: 0.96),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: accent.withValues(alpha: 0.45)),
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
