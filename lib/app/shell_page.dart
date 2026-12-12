import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/adb/adb_socket_client.dart';
import '../core/adb/models/adb_device.dart';
import '../core/binary/binary_info.dart';
import '../core/scrcpy/mirror_driver.dart';
import '../core/scrcpy/scrcpy_launch_config.dart';
import '../features/devices/device_registry_notifier.dart';
import '../features/devices/wireless_connect_dialog.dart';
import '../features/mirroring/mirror_config_panel.dart';
import '../features/mirroring/mirror_console_panel.dart';
import '../features/mirroring/mirror_session_notifier.dart';
import '../features/settings/settings_center_page.dart';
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
  bool _consoleExpanded = false;
  double _consoleHeight = 230;
  String? _consoleFocusedSessionId;
  bool _showSettingsCenter = false;
  SettingsSection _settingsSection = SettingsSection.general;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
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
    final controller = TextEditingController(text: device.alias ?? '');
    final result = await showDialog<String?>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('设置设备别名'),
        content: SizedBox(
          width: 360,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '别名绑定到归一化硬件标识 (${device.deviceUid})，切换 USB / Wi-Fi 后自动沿用。留空则恢复默认型号名。',
                style: Theme.of(ctx).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: '设备别名',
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
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(controller.text),
            child: const Text('保存'),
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

    final settings = ref.read(appSettingsProvider).asData?.value;
    final config =
        settings?.mirrorConfigFor(device.deviceUid) ?? ScrcpyLaunchConfig.dailyDev();

    try {
      await sessionsNotifier.startMirroring(device, config);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('启动投屏失败: $e')),
      );
    }
  }

  Future<void> _switchUsbToWireless(ManagedDevice device) async {
    final ip = device.details?.wifiIp;
    if (ip == null || ip.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('未检测到设备 WLAN IP，请先连接同一 Wi-Fi 后刷新设备信息')),
      );
      return;
    }

    try {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('正在为 ${device.displayName} 开启 tcpip 5555 并连接 $ip:5555...')),
      );
      await ref.read(adbCliRunnerProvider).enableTcpIp(device.serial);
      await Future<void>.delayed(const Duration(milliseconds: 900));
      final resp = await ref
          .read(deviceRegistryProvider.notifier)
          .connectWireless('$ip:5555');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(resp.isEmpty ? '已连接 $ip:5555' : resp)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('切换无线失败: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final registry = ref.watch(deviceRegistryProvider);
    final envAsync = ref.watch(environmentStatusProvider);
    final sessionsMap = ref.watch(mirrorSessionsProvider);
    final selected = registry.selectedDevice;
    final colorScheme = Theme.of(context).colorScheme;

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
                  activeMirrorSerials: activeSerials,
                  settingsSelected: _showSettingsCenter,
                  onSelectDevice: (serial) {
                    if (_showSettingsCenter) {
                      setState(() => _showSettingsCenter = false);
                    }
                    ref
                        .read(deviceRegistryProvider.notifier)
                        .selectDevice(serial);
                  },
                  onToggleMirrorDevice: _toggleMirrorForDevice,
                  onOpenWireless: _openWirelessConnect,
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
                                        onOpenWireless: _openWirelessConnect,
                                        onOpenSettings: () => _openSettings(
                                          SettingsSection.runtime,
                                        ),
                                        onReconnect: () => ref
                                            .read(
                                              deviceRegistryProvider.notifier,
                                            )
                                            .reconnectTracker(),
                                      )
                                    : Column(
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
                                                        DeviceTransportType.wifi
                                                    ? () => _disconnectWireless(
                                                          selected.serial,
                                                        )
                                                    : null,
                                          ),
                                          Container(
                                            alignment: Alignment.centerLeft,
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
                                              tabAlignment: TabAlignment.start,
                                              tabs: tabs,
                                            ),
                                          ),
                                          Expanded(
                                            child: TabBarView(
                                              controller: _tabController,
                                              children: [
                                                _DeviceOverviewTab(
                                                  device: selected,
                                                  env: envAsync.value,
                                                  onOpenSettings: () =>
                                                      _openSettings(
                                                    SettingsSection.runtime,
                                                  ),
                                                  onInspectSessionLogs:
                                                      _openConsoleForSession,
                                                ),
                                                const _PlannedFeatureTab(
                                                  icon: Icons.apps_rounded,
                                                  title: '应用管理 (Sprint 3)',
                                                  description:
                                                      '支持第三方/系统包检索、窗口拖拽安装 APK / Split APKs、导出 APK 与前台 Activity 一键探测。',
                                                ),
                                                const _PlannedFeatureTab(
                                                  icon: Icons.folder_outlined,
                                                  title: '可视化文件管理 (Sprint 3)',
                                                  description:
                                                      '基于 ADB sync 二进制协议实现，支持目录浏览、拖拽上传/下载、实时字节进度与随时取消。',
                                                ),
                                                const _PlannedFeatureTab(
                                                  icon: Icons.article_outlined,
                                                  title: '实时 Logcat 查看器 (Sprint 3)',
                                                  description:
                                                      '定长环形缓冲 + 80ms 节流刷新，支持按包名自动跟踪 PID、级别与正则过滤。',
                                                ),
                                                const _PlannedFeatureTab(
                                                  icon: Icons.terminal_rounded,
                                                  title: '快捷调试与命令片段 (Sprint 4)',
                                                  description:
                                                      '支持抓包代理一键开关、物理按键快捷栏以及自定义 ADB Shell 命令片段。',
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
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
            sessions: sessionsMap.values.toList(growable: false),
            consoleExpanded: _consoleExpanded,
            onOpenSettings: () => _openSettings(SettingsSection.runtime),
            onToggleConsole: _toggleConsole,
          ),
        ],
      ),
    );
  }

  Future<void> _disconnectWireless(String serial) async {
    try {
      final msg = await ref
          .read(deviceRegistryProvider.notifier)
          .disconnectWireless(serial);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg.isEmpty ? '已断开 $serial' : msg)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('断开失败: $e')),
      );
    }
  }
}

class _DeviceSidebar extends StatelessWidget {
  const _DeviceSidebar({
    required this.registry,
    required this.env,
    required this.activeMirrorSerials,
    required this.settingsSelected,
    required this.onSelectDevice,
    required this.onToggleMirrorDevice,
    required this.onOpenWireless,
    required this.onOpenSettings,
    required this.onReconnect,
  });

  final DeviceRegistryState registry;
  final EnvironmentStatus? env;
  final Set<String> activeMirrorSerials;
  final bool settingsSelected;
  final ValueChanged<String> onSelectDevice;
  final ValueChanged<ManagedDevice> onToggleMirrorDevice;
  final VoidCallback onOpenWireless;
  final VoidCallback onOpenSettings;
  final VoidCallback onReconnect;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final trackerConnected =
        registry.trackerStatus == AdbTrackerStatus.connected;

    return SizedBox(
      width: 280,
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
                        ? '已直连 ADB Server (5037)'
                        : (registry.errorMessage ?? '正在连接 ADB Server...'),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(999),
                      onTap: onReconnect,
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
                              trackerConnected ? 'ADB' : '重连',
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
                  onPressed: onOpenWireless,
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
                    '${s.devicesTitle} (${registry.devices.length})',
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                  const Spacer(),
                  if (registry.devices.isNotEmpty)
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
              child: registry.devices.isEmpty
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
                      itemCount: registry.devices.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 6),
                      itemBuilder: (context, index) {
                        final device = registry.devices[index];
                        final isSelected = !settingsSelected &&
                            device.serial == registry.selectedDevice?.serial;
                        return _DeviceListTile(
                          device: device,
                          selected: isSelected,
                          isMirroring:
                              activeMirrorSerials.contains(device.serial),
                          onTap: () => onSelectDevice(device.serial),
                          onToggleMirror: device.state.isReady
                              ? () => onToggleMirrorDevice(device)
                              : null,
                        );
                      },
                    ),
            ),
            Divider(height: 1, color: colorScheme.outlineVariant),
            ListTile(
              dense: true,
              selected: settingsSelected,
              selectedTileColor:
                  colorScheme.primaryContainer.withValues(alpha: 0.45),
              leading: Icon(
                Icons.settings_rounded,
                size: 18,
                color: (env != null &&
                        (!env!.adb.isAvailable || !env!.scrcpy.isAvailable))
                    ? colorScheme.error
                    : (settingsSelected
                        ? colorScheme.primary
                        : colorScheme.onSurfaceVariant),
              ),
              title: Text(s.settingsCenter),
              subtitle: Text(
                env == null
                    ? '...'
                    : 'scrcpy ${env!.scrcpy.isAvailable ? "v${env!.scrcpy.version} (${env!.scrcpy.source.label})" : (s.isEn ? "Not installed" : "未安装 · 点此升级")}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11),
              ),
              onTap: onOpenSettings,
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
    this.onToggleMirror,
  });

  final ManagedDevice device;
  final bool selected;
  final bool isMirroring;
  final VoidCallback onTap;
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

    final colorScheme = Theme.of(context).colorScheme;
    final stateColor = switch (device.state) {
      DeviceConnectionState.device => Colors.green,
      DeviceConnectionState.unauthorized => Colors.amber.shade700,
      DeviceConnectionState.offline => colorScheme.error,
      _ => Colors.blueGrey,
    };

    return Material(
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
                      device.displayName,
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
                      child: const Text(
                        '投屏中',
                        style: TextStyle(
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
                      tooltip: isMirroring ? '停止投屏' : '一键投屏',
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
                      color: colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      device.transportType.label,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      device.state.isReady ? device.serial : device.state.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.mono(
                        context,
                        fontSize: 11.5,
                        color: device.state.isReady
                            ? colorScheme.onSurfaceVariant
                            : stateColor,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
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
                    const SizedBox(width: 4),
                    IconButton(
                      tooltip: '重命名设备别名',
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
                    Text(
                      '${device.transportType.label} · ${device.serial}',
                      style: AppTypography.mono(
                        context,
                        fontSize: 12,
                        color: colorScheme.onSurfaceVariant,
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
                        '电量 ${details!.batteryLevel}%${details.isCharging == true ? " ⚡" : ""}',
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
              label: const Text('切无线'),
            ),
            const SizedBox(width: 8),
          ],
          if (onDisconnectWireless != null) ...[
            OutlinedButton.icon(
              onPressed: onDisconnectWireless,
              icon: const Icon(Icons.link_off_rounded, size: 16),
              label: const Text('断开无线'),
            ),
            const SizedBox(width: 8),
          ],
          IconButton(
            tooltip: '刷新设备信息',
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
                  ? '停止投屏'
                  : (scrcpyReady ? '一键投屏' : '获取 scrcpy'),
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
    required this.onOpenSettings,
    required this.onInspectSessionLogs,
  });

  final ManagedDevice device;
  final EnvironmentStatus? env;
  final VoidCallback onOpenSettings;
  final ValueChanged<String> onInspectSessionLogs;

  @override
  Widget build(BuildContext context) {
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
                title: Text('设备当前状态: ${device.state.label}'),
                subtitle: Text(
                  device.state == DeviceConnectionState.unauthorized
                      ? '请在手机屏幕上确认“允许 USB 调试”弹窗后继续。'
                      : '设备当前不可执行 Shell 命令，请检查数据线或无线连接状态。',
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
                title: const Text('scrcpy 运行时未安装'),
                subtitle: const Text(
                  '可点击右侧按钮在“运行时与在线升级”中一键下载最新官方 scrcpy，或导入本地离线 zip 压缩包。',
                ),
                trailing: FilledButton.tonal(
                  onPressed: onOpenSettings,
                  child: const Text('安装运行时'),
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
                title: '硬件与系统规格',
                icon: Icons.memory_rounded,
                rows: [
                  _InfoRow('厂商', details?.manufacturer ?? '-'),
                  _InfoRow('型号', details?.model ?? device.raw.model ?? '-'),
                  _InfoRow(
                    'Android 版本',
                    details?.androidVersion != null
                        ? '${details!.androidVersion} (API ${details.sdkInt ?? "-"})'
                        : '-',
                  ),
                  _InfoRow('CPU ABI', details?.abi ?? '-'),
                  _InfoRow(
                    '屏幕规格',
                    details?.screenResolution != null
                        ? '${details!.screenResolution}${details.screenDensity != null ? " · ${details.screenDensity} dpi" : ""}'
                        : '-',
                  ),
                ],
              ),
              _InfoPanelCard(
                title: '连接与身份标识',
                icon: Icons.hub_outlined,
                rows: [
                  _InfoRow('归一化 UID', device.deviceUid, copyable: true),
                  _InfoRow('ADB Serial', device.serial, copyable: true),
                  _InfoRow('传输方式', device.transportType.label),
                  _InfoRow('WLAN IP', details?.wifiIp ?? '-', copyable: true),
                  _InfoRow('Transport ID', device.raw.transportId ?? '-'),
                ],
              ),
            ],
          ),
          if (device.detailsError != null) ...[
            const SizedBox(height: 12),
            Text(
              '属性探测提示: ${device.detailsError}',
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
                          tooltip: '复制',
                          visualDensity: VisualDensity.compact,
                          icon: const Icon(Icons.copy_rounded, size: 14),
                          onPressed: () {
                            Clipboard.setData(ClipboardData(text: row.value));
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('已复制 ${row.label}: ${row.value}'),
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
    required this.onOpenWireless,
    required this.onOpenSettings,
    required this.onReconnect,
  });

  final DeviceRegistryState registry;
  final EnvironmentStatus? env;
  final VoidCallback onOpenWireless;
  final VoidCallback onOpenSettings;
  final VoidCallback onReconnect;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final adbMissing = env != null && !env!.adb.isAvailable;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Padding(
          padding: const EdgeInsets.all(24),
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
                adbMissing ? '未检测到 ADB 环境' : '等待连接 Android 设备',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 8),
              Text(
                adbMissing
                    ? '请在“运行时与设置”中在线安装 scrcpy（内置最新 adb），或手动指定本地 adb 路径。'
                    : (registry.errorMessage ??
                        '通过 USB 连接已开启调试的设备，或点击下方按钮使用二维码 / 配对码无线连接。'),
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
                    label: Text(adbMissing ? '打开运行时管理' : '无线连接 / 扫码配对'),
                  ),
                  if (!adbMissing)
                    OutlinedButton.icon(
                      onPressed: onReconnect,
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      label: const Text('重连 ADB Server'),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PlannedFeatureTab extends StatelessWidget {
  const _PlannedFeatureTab({
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 42, color: colorScheme.primary),
              const SizedBox(height: 12),
              Text(
                title,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 8),
              Text(
                description,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BottomStatusBar extends StatelessWidget {
  const _BottomStatusBar({
    required this.registry,
    required this.envAsync,
    required this.sessions,
    required this.consoleExpanded,
    required this.onOpenSettings,
    required this.onToggleConsole,
  });

  final DeviceRegistryState registry;
  final AsyncValue<EnvironmentStatus> envAsync;
  final List<MirrorSessionRecord> sessions;
  final bool consoleExpanded;
  final VoidCallback onOpenSettings;
  final VoidCallback onToggleConsole;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final env = envAsync.value;
    final activeCount = sessions.where((s) => s.isActive).length;
    final hasFailed = sessions.any((s) => s.state == MirrorSessionState.failed);

    final trackerLabel = switch (registry.trackerStatus) {
      AdbTrackerStatus.connected => s.adbConnected,
      AdbTrackerStatus.connecting => s.adbConnecting,
      AdbTrackerStatus.reconnecting => s.adbReconnecting,
      AdbTrackerStatus.disconnected => s.adbDisconnected,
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
            Text(
              trackerLabel,
              style:
                  TextStyle(fontSize: 11, color: colorScheme.onSurfaceVariant),
            ),
            const SizedBox(width: 14),
            Text(
              '${s.onlineDevices}: ${registry.devices.where((d) => d.state.isReady).length}/${registry.devices.length}',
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
            const Spacer(),
            InkWell(
              borderRadius: BorderRadius.circular(4),
              onTap: onOpenSettings,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                child: Text(
                  env == null
                      ? '环境检测中...'
                      : 'adb: ${env.adb.version ?? "未找到"}   |   scrcpy: ${env.scrcpy.version ?? "未安装"} (${env.scrcpy.source.label})',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
