import 'package:flutter/material.dart';

import '../core/adb/adb_server_endpoint.dart';
import '../core/adb/models/adb_device.dart';
import '../core/binary/binary_info.dart';
import '../core/scrcpy/scrcpy_launch_config.dart';

/// Complete bilingual (Simplified Chinese / English) string dictionary.
class AppStrings {
  const AppStrings(this.isEn);

  final bool isEn;

  static AppStrings of(BuildContext context) {
    final locale = Localizations.maybeLocaleOf(context);
    final isEn = locale?.languageCode.toLowerCase() == 'en';
    return AppStrings(isEn);
  }

  // General
  String get wirelessConnect => isEn ? 'Wireless / QR Pair' : '无线连接 / 扫码配对';
  String get devicesTitle => isEn ? 'Devices' : '设备列表';
  String get doubleClickToCast => isEn ? 'Double-click to cast' : '双击投屏';
  String get settingsCenter => isEn ? 'Settings Center' : '设置中心';
  String get backToWorkspace => isEn ? 'Back to Devices' : '返回设备工作台';
  String get close => isEn ? 'Close' : '关闭';
  String get cancel => isEn ? 'Cancel' : '取消';
  String get save => isEn ? 'Save' : '保存';
  String get copy => isEn ? 'Copy' : '复制';
  String get dismiss => isEn ? 'Dismiss' : '忽略';
  String get clear => isEn ? 'Clear' : '清空';
  String get browse => isEn ? 'Browse...' : '浏览...';
  String get detecting => isEn ? 'Detecting...' : '检测中...';
  String get notInstalled => isEn ? 'Not installed' : '未安装';
  String get notFound => isEn ? 'Not found' : '未找到';
  String get notReady => isEn ? 'Not ready' : '未就绪';

  // Enum labels (describe where the executable is located clearly)
  String binarySourceLabel(BinarySource source) => switch (source) {
        BinarySource.custom => isEn ? 'Custom Path' : '自定义路径',
        BinarySource.managed => isEn ? 'App Data Dir' : '应用数据目录',
        BinarySource.bundled => isEn ? 'Built-in' : '应用内置目录',
        BinarySource.systemPath => isEn ? 'System PATH' : '系统 PATH',
        BinarySource.missing => isEn ? 'Missing' : '未配置',
      };

  String deviceStateLabel(DeviceConnectionState state) => switch (state) {
        DeviceConnectionState.device => isEn ? 'Online' : '在线',
        DeviceConnectionState.offline => isEn ? 'Offline' : '离线',
        DeviceConnectionState.unauthorized => isEn ? 'Unauthorized' : '未授权',
        DeviceConnectionState.authorizing => isEn ? 'Authorizing' : '授权中',
        DeviceConnectionState.bootloader => 'Bootloader',
        DeviceConnectionState.recovery => 'Recovery',
        DeviceConnectionState.sideload => 'Sideload',
        DeviceConnectionState.unknown => isEn ? 'Unknown' : '未知',
      };

  String codecLabel(ScrcpyVideoCodec codec) => switch (codec) {
        ScrcpyVideoCodec.h264 =>
          isEn ? 'H.264 (Best Compat)' : 'H.264 (兼容性最佳)',
        ScrcpyVideoCodec.h265 => 'H.265 / HEVC',
        ScrcpyVideoCodec.av1 => 'AV1',
      };

  // Tabs
  String get tabOverview => isEn ? 'Overview & Mirror' : '概览与投屏';
  String get tabApps => isEn ? 'Apps' : '应用';
  String get tabFiles => isEn ? 'Files' : '文件';
  String get tabLogcat => 'Logcat';
  String get tabTools => isEn ? 'Shortcuts' : '快捷命令';

  // Sidebar & Device Header
  String adbBadgeConnectedTipAt(String endpoint) => isEn
      ? 'Connected directly to ADB Server ($endpoint)'
      : '已直连 ADB Server ($endpoint)';
  String get adbBadgeConnectedTip => adbBadgeConnectedTipAt('127.0.0.1:5037');
  String get adbBadgeConnectingTip =>
      isEn ? 'Connecting to ADB Server...' : '正在连接 ADB Server...';
  String get adbReconnectShort => isEn ? 'Retry' : '重连';
  String get noDevicesHint => isEn
      ? 'No devices detected\nConnect via USB debugging or use wireless pairing above'
      : '未检测到设备\n请插入 USB 并开启调试，或点击上方无线配对';
  String get waitingAdb => isEn ? 'Waiting for ADB Server...' : '等待 ADB Server 就绪...';
  String get waitingConnectTitle =>
      isEn ? 'Waiting for Android Devices' : '等待连接 Android 设备';
  String get waitingConnectSubtitle => isEn
      ? 'Plug in a USB device with debugging enabled, or pair wirelessly via QR code / pairing code.'
      : '通过 USB 连接已开启调试的设备，或点击下方按钮使用二维码 / 配对码无线连接。';
  String get adbMissingTitle => isEn ? 'ADB Environment Not Found' : '未检测到 ADB 环境';
  String get adbMissingSubtitle => isEn
      ? 'Install the bundled/online scrcpy runtime (includes adb) in Settings Center, or configure a custom adb path.'
      : '请在“设置中心”中在线安装 scrcpy（内置最新 adb），或手动指定本地 adb 路径。';
  String get openRuntimeManager => isEn ? 'Open Runtime Settings' : '打开运行时管理';
  String get reconnectAdb => isEn ? 'Reconnect ADB Server' : '重连 ADB Server';
  String get oneClickCast => isEn ? 'Mirror Now' : '一键投屏';
  String get stopCast => isEn ? 'Stop Mirroring' : '停止投屏';
  String get getScrcpy => isEn ? 'Install scrcpy' : '获取 scrcpy';
  String get mirroringBadge => isEn ? 'Live' : '投屏中';
  String get switchToWifi => isEn ? 'Switch to Wi-Fi' : '切无线';
  String get disconnectWifi => isEn ? 'Disconnect' : '断开无线';
  String connectionCountBadge(int count) => isEn ? '$count links' : '$count 路';
  String get disconnectChannelTip =>
      isEn ? 'Disconnect this Wi-Fi channel' : '断开此无线通道';
  String get removeOfflineDevice =>
      isEn ? 'Remove Offline Device' : '删除下线设备';
  String removedOfflineDeviceMsg(String name) =>
      isEn ? 'Removed offline device: $name' : '已删除下线设备: $name';
  String get copyDeviceSerial => isEn ? 'Copy Device ID' : '复制设备标识';
  String get expandConnectionsTip =>
      isEn ? 'Expand / collapse connections' : '展开 / 收起连接通道';
  String get autoDiscoveredBadge => isEn ? 'Auto-discovered' : '自动发现';
  String connectionKindTag(DeviceConnectionKind kind) => switch (kind) {
        DeviceConnectionKind.usb => 'USB',
        DeviceConnectionKind.wifiIp => isEn ? 'Wi-Fi IP' : 'IP 直连',
        DeviceConnectionKind.wifiTls => isEn ? 'Auto mDNS' : '自动发现',
      };
  String connectionEndpointSummary(ManagedDevice device) {
    if (!device.state.isReady) return device.state.label;
    if (device.connectionKind == DeviceConnectionKind.wifiTls) {
      return isEn ? 'Auto-discovered (mDNS TLS)' : '无线调试自动发现 (mDNS)';
    }
    return device.serial;
  }
  String connectionTooltip(ManagedDevice device) => switch (device.connectionKind) {
        DeviceConnectionKind.wifiTls => isEn
            ? 'Auto-discovered via Android Wireless Debugging (mDNS TLS)\nADB ID: ${device.serial}'
            : '系统自动扫描发现的 Android 无线调试通道（mDNS TLS）\n原始标识: ${device.serial}',
        DeviceConnectionKind.wifiIp => isEn
            ? 'Direct TCP/IP wireless connection\nAddress: ${device.serial}'
            : '手动 IP:端口 无线连接通道\n地址: ${device.serial}',
        DeviceConnectionKind.usb => isEn
            ? 'Direct USB cable connection\nSerial: ${device.serial}'
            : 'USB 数据线直连\n序列号: ${device.serial}',
      };
  String get renameDeviceTip => isEn ? 'Rename device alias' : '重命名设备别名';
  String get refreshDeviceTip => isEn ? 'Refresh device details' : '刷新设备信息';
  String get renameDialogTitle => isEn ? 'Set Device Alias' : '设置设备别名';
  String renameDialogHint(String uid) => isEn
      ? 'Alias binds to normalized hardware UID ($uid) and persists across USB / Wi-Fi. Leave empty to restore default model name.'
      : '别名绑定到归一化硬件标识 ($uid)，切换 USB / Wi-Fi 后自动沿用。留空则恢复默认型号名。';
  String get aliasLabel => isEn ? 'Device Alias' : '设备别名';
  String batteryText(int level, bool charging) => isEn
      ? 'Battery $level%${charging ? " ⚡" : ""}'
      : '电量 $level%${charging ? " ⚡" : ""}';
  String get noWifiIpWarning => isEn
      ? 'No WLAN IP detected. Connect the phone to the same Wi-Fi and refresh device details.'
      : '未检测到设备 WLAN IP，请先连接同一 Wi-Fi 后刷新设备信息';
  String switchingToWifiMsg(String name, String ip) => isEn
      ? 'Enabling tcpip 5555 for $name and connecting to $ip:5555...'
      : '正在为 $name 开启 tcpip 5555 并连接 $ip:5555...';
  String connectedToAddr(String addr) => isEn ? 'Connected to $addr' : '已连接 $addr';
  String disconnectedFromAddr(String addr) =>
      isEn ? 'Disconnected $addr' : '已断开 $addr';
  String switchWifiFailed(Object e) => isEn ? 'Switch to Wi-Fi failed: $e' : '切换无线失败: $e';
  String disconnectFailed(Object e) => isEn ? 'Disconnect failed: $e' : '断开失败: $e';
  String launchMirrorFailed(Object e) => isEn ? 'Failed to launch mirror: $e' : '启动投屏失败: $e';
  String copiedFeedback(String label, String val) =>
      isEn ? 'Copied $label: $val' : '已复制 $label: $val';

  // Overview cards
  String deviceNotReadyTitle(String stateLabel) =>
      isEn ? 'Device status: $stateLabel' : '设备当前状态: $stateLabel';
  String get deviceUnauthorizedDesc => isEn
      ? 'Please tap "Allow USB debugging" on your Android device to continue.'
      : '请在手机屏幕上确认“允许 USB 调试”弹窗后继续。';
  String get deviceUnavailableDesc => isEn
      ? 'Shell commands are currently unavailable. Check your USB cable or Wi-Fi connection.'
      : '设备当前不可执行 Shell 命令，请检查数据线或无线连接状态。';
  String get scrcpyMissingBannerTitle =>
      isEn ? 'scrcpy Runtime Not Installed' : 'scrcpy 运行时未安装';
  String get scrcpyMissingBannerDesc => isEn
      ? 'Download the latest official scrcpy or import a local zip archive in Settings Center.'
      : '可点击右侧按钮在“设置中心”中一键下载最新官方 scrcpy，或导入本地离线 zip 压缩包。';
  String get installRuntimeBtn => isEn ? 'Install Runtime' : '安装运行时';
  String get hardwareSpecTitle => isEn ? 'Hardware & System' : '硬件与系统规格';
  String get connectionIdTitle => isEn ? 'Connection & Identity' : '连接与身份标识';
  String get manufacturerLabel => isEn ? 'Manufacturer' : '厂商';
  String get modelLabel => isEn ? 'Model' : '型号';
  String get androidVersionLabel => isEn ? 'Android' : 'Android 版本';
  String get abiLabel => 'CPU ABI';
  String get screenSpecLabel => isEn ? 'Display' : '屏幕规格';
  String get normalizedUidLabel => isEn ? 'Normalized UID' : '归一化 UID';
  String get adbSerialLabel => 'ADB Serial';
  String get transportLabel => isEn ? 'Transport' : '传输方式';
  String get wlanIpLabel => 'WLAN IP';
  String get transportIdLabel => 'Transport ID';
  String inspectErrorTip(String err) =>
      isEn ? 'Inspection warning: $err' : '属性探测提示: $err';

  // Planned Sprint 3/4 Tabs
  String get plannedAppsTitle => isEn ? 'App Manager (Sprint 3)' : '应用管理 (Sprint 3)';
  String get plannedAppsDesc => isEn
      ? 'Package search, drag-and-drop APK / Split APKs installation, APK export, and foreground Activity inspector.'
      : '支持第三方/系统包检索、窗口拖拽安装 APK / Split APKs、导出 APK 与前台 Activity 一键探测。';
  String get plannedFilesTitle =>
      isEn ? 'Visual File Explorer (Sprint 3)' : '可视化文件管理 (Sprint 3)';
  String get plannedFilesDesc => isEn
      ? 'Built on ADB sync binary protocol with directory browsing, drag-and-drop transfers, live byte progress, and cancellation.'
      : '基于 ADB sync 二进制协议实现，支持目录浏览、拖拽上传/下载、实时字节进度与随时取消。';
  String get plannedLogcatTitle =>
      isEn ? 'Live Logcat Viewer (Sprint 3)' : '实时 Logcat 查看器 (Sprint 3)';
  String get plannedLogcatDesc => isEn
      ? 'Fixed-size ring buffer with throttled UI refresh, package-to-PID auto tracking, level and regex filtering.'
      : '定长环形缓冲 + 80ms 节流刷新，支持按包名自动跟踪 PID、级别与正则过滤。';
  String get plannedToolsTitle =>
      isEn ? 'Shortcuts & Snippets (Sprint 4)' : '快捷调试与命令片段 (Sprint 4)';
  String get plannedToolsDesc => isEn
      ? 'One-click HTTP capture proxy toggle, hardware control bar, and custom ADB shell command snippets.'
      : '支持抓包代理一键开关、物理按键快捷栏以及自定义 ADB Shell 命令片段。';

  // Mirror Config Panel & Quick Remote
  String get mirrorPanelTitle =>
      isEn ? 'Mirroring Config & Presets' : '投屏参数与预设';
  String get mirrorGlobalScopeHint => isEn
      ? 'Global profile (window bounds saved per device)'
      : '全局通用配置（窗口位置按设备独立记忆）';
  String stopMirrorPid(int? pid) =>
      isEn ? 'Stop (PID ${pid ?? "..."})' : '停止投屏 (PID ${pid ?? "..."})';
  String get startWithCurrentConfig =>
      isEn ? 'Start Mirroring' : '按当前参数投屏';
  String get installScrcpyFirst => isEn ? 'Install scrcpy First' : '先安装 scrcpy';
  String get quickRemoteLabel => isEn ? 'Quick Remote:' : '快捷遥控:';
  String get actBack => isEn ? 'Back' : '返回';
  String get actHome => isEn ? 'Home' : '主页';
  String get actRecent => isEn ? 'Recents' : '最近应用';
  String get actNotifications => isEn ? 'Notifications' : '下拉通知栏';
  String get actVolUp => isEn ? 'Volume +' : '音量 +';
  String get actVolDown => isEn ? 'Volume -' : '音量 -';
  String get actPower => isEn ? 'Power / Wake' : '电源 / 亮息屏';
  String get actScreenOff => isEn ? 'Screen Off' : '熄屏投屏';
  String get actScreenOffTip => isEn
      ? 'Turn phone screen off while keeping mirroring active'
      : '熄屏投屏（仅关手机屏幕，保持电脑投屏画面）';
  String get actScreenOnTip => isEn
      ? 'Phone screen is off · Click to wake phone display'
      : '手机已熄屏 · 点击点亮手机屏幕';
  String get actRotate => isEn ? 'Rotate Screen' : '旋转屏幕';
  String get actScreenshot => isEn ? 'Screenshot' : '一键截图';
  String get actScreenshotCapturing => isEn ? 'Capturing...' : '截图中...';
  String get actScreenshotSaved => isEn ? 'Saved' : '已截图';
  String get actScreenshotCopied => isEn ? 'Copied' : '已复制';
  String get actRecordStart => isEn ? 'Record' : '开始录屏';
  String actRecordStop(String duration) =>
      isEn ? 'Stop ($duration)' : '停止录屏 ($duration)';
  String get actRecordStopping => isEn ? 'Saving...' : '保存中...';
  String get actCopyClipboardToggle => isEn ? 'Copy to Clipboard' : '截图到剪贴板';
  String get actOpenCaptureDir =>
      isEn ? 'Open capture folder' : '打开截图/录屏目录';
  String screenshotSavedMsg(String path, {bool copied = false}) {
    if (isEn) {
      return copied
          ? 'Screenshot copied to clipboard & saved: $path'
          : 'Screenshot saved: $path';
    }
    return copied ? '截图已复制到剪贴板并保存: $path' : '截图已保存: $path';
  }
  String recordingStartedMsg(String path) =>
      isEn ? 'Recording started: $path' : '已开始录屏，输出至: $path';
  String recordingSavedMsg(String path) =>
      isEn ? 'Recording saved: $path' : '录屏已保存: $path';
  String recordingFailedMsg(String err) =>
      isEn ? 'Recording failed: $err' : '录屏失败: $err';
  String actionFailedMsg(String label, Object e) =>
      isEn ? '$label failed: $e' : '$label 失败: $e';
  String get quickPresetsLabel => isEn ? 'Presets:' : '快捷预设:';
  String get presetDaily =>
      isEn ? 'Daily Dev (1920 · 12M)' : '日常开发 (1920 · 12M)';
  String get presetHighQuality =>
      isEn ? 'High Quality (Native · 16M · H.265)' : '高画质演示 (原画 · 16M · H.265)';
  String get presetBattery =>
      isEn ? 'Battery Saver (1280 · 4M · Off)' : '息屏省电 (1280 · 4M · 息屏)';
  String get maxSizeLabel => isEn ? 'Max Size' : '最大尺寸';
  String get nativeResolution => isEn ? 'Native Resolution' : '原始分辨率';
  String get bitrateLabel => isEn ? 'Video Bitrate' : '视频码率';
  String get maxFpsLabel => isEn ? 'Max FPS' : '帧率上限';
  String get codecFieldLabel => isEn ? 'Video Codec' : '视频编码器';
  String get initialWindowSizeLabel => isEn ? 'Initial Window Size' : '初始窗口尺寸';
  String get mouseBindLabel => isEn ? 'Mouse Shortcuts' : '鼠标快捷映射';
  String mouseBindPresetTitle(ScrcpyMouseBindPreset preset) => switch (preset) {
        ScrcpyMouseBindPreset.standard =>
          isEn ? 'Standard (R:Back · M:Home)' : '标准模式（右返回 · 中主页）',
        ScrcpyMouseBindPreset.recentsOnMiddle =>
          isEn ? '3-Button (R:Back · M:Recents)' : '三键模式（右返回 · 中多任务）',
        ScrcpyMouseBindPreset.passthrough =>
          isEn ? 'Passthrough (Games / Shift+Nav)' : '原生透传（游戏 · Shift 导航）',
      };
  String get shortcutsGuideBtn => isEn ? 'Controls Guide' : '操作指南';
  String get shortcutsGuideTitle =>
      isEn ? 'Mirroring Controls & Mouse Shortcuts' : '投屏高效操作指南';
  String get shortcutsFirstTimeBanner => isEn
      ? 'Quick tip for your first mirror session — adjust anytime in Settings Center -> Shortcuts & Controls.'
      : '首次投屏小贴士：记住这几个鼠标快捷键，操控流畅度翻倍（后续可随时在「设置中心 -> 快捷键与操作」修改或重看）。';
  String get shortcutsMouseSection =>
      isEn ? 'Mouse Navigation (Zero-Latency Native)' : '鼠标快捷导航（原生零延迟）';
  String get shortcutsWindowSection =>
      isEn ? 'Window & Companion Bar Tricks' : '窗口与伴生工具栏技巧';
  String get shortcutsKeyboardSection =>
      isEn ? 'Keyboard Shortcuts (Inside Mirror Window)' : '常用键盘快捷键（投屏窗口内）';
  String get gotItBtn => isEn ? 'Got It' : '知道了';
  String get dismissHintTip => isEn ? 'Hide quick hint bar' : '收起快捷提示条';
  String get autoFitDisplay =>
      isEn ? 'Auto-fit (~72% height)' : '自适应屏幕 (~72% 屏高)';
  String get compactWindow => isEn ? 'Compact (640 px)' : '紧凑 (640 px)';
  String get standardWindow => isEn ? 'Standard (800 px)' : '标准 (800 px)';
  String get largeWindow => isEn ? 'Large (1000 px)' : '大屏 (1000 px)';
  String get nativeWindow => isEn ? 'Unlimited (Native)' : '不限制 (跟随原画)';
  String get chipSideToolbar => isEn ? 'Right Side Toolbar' : '右侧快捷工具栏';
  String get chipAutoHideTop =>
      isEn ? 'Top-Edge Auto-Hide' : '贴顶自动隐藏';
  String get chipRememberWindow =>
      isEn ? 'Remember Window Bounds' : '记忆窗口尺寸与位置';
  String savedBoundsChip(int w, int h) =>
      isEn ? 'Saved $w×$h' : '已记忆 $w×$h';
  String get resetSavedBoundsTip =>
      isEn ? 'Reset remembered window size & position' : '重置已记忆的窗口尺寸与位置';
  String get chipAudio => isEn ? 'Audio Forwarding' : '音频转发';
  String get chipTurnScreenOff => isEn ? 'Turn Screen Off (-S)' : '息屏投屏 (-S)';
  String get chipStayAwake => isEn ? 'Stay Awake (-w)' : '保持唤醒 (-w)';
  String get chipShowTouches => isEn ? 'Show Touches (-t)' : '显示触摸点 (-t)';
  String get chipAlwaysOnTop => isEn ? 'Always on Top' : '窗口置顶';
  String get chipBorderless => isEn ? 'Borderless' : '无边框窗口';
  String get chipPowerOffOnClose => isEn ? 'Power Off on Close' : '关闭时息屏';
  String get chipForceForward => isEn ? 'Force adb forward' : '强制 adb forward';
  String get virtualDisplayTitle =>
      isEn ? 'Virtual Display / App Window (scrcpy 3.x+)' : '虚拟屏 / 独立应用窗口模式 (scrcpy 3.x+)';
  String get virtualDisplayEnabledDesc => isEn
      ? 'Launch an app inside an isolated virtual display without disturbing the main phone screen.'
      : '开启后将在独立虚拟屏运行指定应用，不干扰手机当前主屏。';
  String get virtualDisplayDisabledDesc => isEn
      ? 'Current scrcpy version is below 3.0. Upgrade in Settings Center -> Runtime & Updates.'
      : '当前运行时版本低于 3.0，可在“设置中心 -> 运行时与热升级”一键热升级。';
  String get vdSpecLabel => isEn ? 'Virtual Display Spec (optional)' : '虚拟屏规格（可选）';
  String get vdSpecHint =>
      isEn ? 'Blank for auto, or e.g. 1080x2400/420' : '留空自适应，或如 1080x2400/420';
  String get startAppLabel => isEn ? 'Start App Package (optional)' : '启动应用包名（可选）';
  String get startAppHint =>
      isEn ? 'e.g. +com.android.settings' : '例如 +com.android.settings';
  String totalActiveMirrors(int count) =>
      isEn ? 'Total active mirrors: $count' : '当前全部活跃投屏数: $count';
  String get viewLogsBtn => isEn ? 'View Logs' : '查看日志';
  String get quickFixRetryBtn => isEn ? 'Quick Fix & Retry' : '一键修复重试';

  // Docked Mirror Console Panel
  String get consoleEmptyHint => isEn
      ? 'No mirroring sessions yet. Live scrcpy logs will stream here once started.'
      : '暂无投屏会话，启动投屏后将在此实时输出日志';
  String get stopCurrent => isEn ? 'Stop' : '停止当前';
  String get stopAll => isEn ? 'Stop All' : '停止全部';
  String get autoScrollOnTip => isEn ? 'Auto-scroll enabled' : '已开启自动滚底';
  String get autoScrollOffTip => isEn ? 'Auto-scroll paused' : '已暂停自动滚底';
  String get copySessionLogsTip => isEn ? 'Copy session logs' : '复制当前会话日志';
  String get copiedSessionLogs => isEn ? 'Mirror logs copied' : '已复制当前投屏日志';
  String get clearFinishedTip =>
      isEn ? 'Clear finished sessions' : '清理已结束会话';
  String get collapseConsoleTip => isEn ? 'Collapse console' : '收起日志面板';
  String get waitingScrcpyOutput =>
      isEn ? 'Waiting for scrcpy output...' : '等待 scrcpy 输出...';

  // Wireless Connect Dialog
  String get wirelessDialogTitle =>
      isEn ? 'Wireless ADB Connect & Pairing' : '无线 ADB 连接与配对';
  String get wirelessTabQr => isEn ? 'QR Pair (11+)' : '扫码配对 (11+)';
  String get wirelessTabCode => isEn ? 'Pairing Code' : '配对码配对';
  String get wirelessTabIp => isEn ? 'Direct IP' : 'IP 直连';
  String get qrWaitingHint => isEn
      ? 'On phone: Developer Options -> Wireless Debugging -> Pair device with QR code'
      : '请在手机“开发者选项 -> 无线调试 -> 使用二维码配对设备”扫描上方二维码';
  String get qrWaitingMdns => isEn
      ? 'Waiting for phone broadcast (_adb-tls-pairing._tcp)...'
      : '等待手机扫码广播 (_adb-tls-pairing._tcp)...';
  String get refreshQrBtn => isEn ? 'Refresh QR Code' : '刷新二维码';
  String get pairAddrLabel => isEn ? 'Pairing IP & Port' : '配对 IP 和端口';
  String get pairAddrHint => isEn ? 'e.g. 192.168.1.25:37123' : '例如 192.168.1.25:37123';
  String get pairCodeLabel => isEn ? '6-Digit Pairing Code' : '6 位 WLAN 配对码';
  String get pairCodeHint => isEn ? 'e.g. 482910' : '例如 482910';
  String get connectPortLabel =>
      isEn ? 'Wireless Debug Port (optional auto-connect)' : '无线调试主端口（可选，配对后自动连接）';
  String get connectPortHint =>
      isEn ? 'e.g. 192.168.1.25:41589' : '例如 192.168.1.25:41589';
  String get runPairBtn => isEn ? 'Pair Device' : '执行配对';
  String get directIpDesc => isEn
      ? 'Connect directly via ADB Server protocol (defaults to port 5555 when omitted).'
      : '通过 ADB Server 协议直接连接已开启无线调试或 tcpip 的设备（省略端口默认 5555）。';
  String get deviceAddrLabel => isEn ? 'Device Address' : '设备地址';
  String get connectNowBtn => isEn ? 'Connect' : '立即连接';

  // Bottom status bar
  String adbConnectedAt(String endpoint) =>
      isEn ? 'ADB $endpoint Connected' : 'ADB $endpoint 已连接';
  String adbConnectingAt(String endpoint) =>
      isEn ? 'Connecting ADB $endpoint...' : '正在连接 ADB $endpoint...';
  String adbReconnectingAt(String endpoint) =>
      isEn ? 'Reconnecting ADB $endpoint...' : 'ADB $endpoint 重连中...';
  String adbDisconnectedAt(String endpoint) =>
      isEn ? 'ADB $endpoint Disconnected' : 'ADB $endpoint 未连接';
  String adbEndpointSourceLabel(AdbEndpointSource source) => switch (source) {
        AdbEndpointSource.defaultPort => isEn ? 'Default' : '默认',
        AdbEndpointSource.environment =>
          isEn ? 'Env (ANDROID_ADB_SERVER_PORT)' : '环境变量',
        AdbEndpointSource.custom => isEn ? 'Custom' : '自定义',
        AdbEndpointSource.fallback => isEn ? 'Auto-Fallback' : '冲突自动切换',
      };
  String adbStatusTooltip(AdbServerEndpoint endpoint) => isEn
      ? 'ADB Server: ${endpoint.address} (${adbEndpointSourceLabel(endpoint.source)}) · Click to configure'
      : 'ADB Server: ${endpoint.address}（${adbEndpointSourceLabel(endpoint.source)}）· 点击配置端口';
  String get adbConnected => adbConnectedAt('5037');
  String get adbConnecting => adbConnectingAt('5037');
  String get adbReconnecting => adbReconnectingAt('5037');
  String get adbDisconnected => adbDisconnectedAt('5037');
  String get onlineDevices => isEn ? 'Online' : '在线设备';
  String get mirrorLogs => isEn ? 'Mirror Logs' : '投屏日志';
  String get activeSessionsLabel => isEn ? 'Active Mirrors' : '活跃投屏';
  String get logsWithError => isEn ? 'Mirror Logs (Error)' : '投屏日志 (有异常)';

  // Close confirmation panel
  String get closeDialogTitle => isEn ? 'Close fScrcpy' : '关闭 fScrcpy';
  String closeDialogBody(int activeMirrors) {
    if (isEn) {
      return activeMirrors > 0
          ? 'There are $activeMirrors active mirroring session(s). Choose whether to minimize to the system tray (keeping mirroring alive) or exit completely.'
          : 'Choose how fScrcpy should behave when closing the main control center:';
    }
    return activeMirrors > 0
        ? '当前还有 $activeMirrors 个正在运行的投屏会话。请选择最小化到系统托盘（隐藏任务栏、保持投屏运行），或彻底退出应用：'
        : '请选择关闭主控制中心窗口时的操作方式：';
  }

  String get minimizeOptionTitle =>
      isEn ? 'Minimize to System Tray' : '最小化到系统托盘';
  String get minimizeOptionSubtitle => isEn
      ? 'Hide from taskbar and stay in system tray; click tray icon to restore'
      : '从任务栏隐藏并驻留右下角托盘，单击托盘图标即可唤回主窗口';
  String get exitOptionTitle => isEn ? 'Exit Application' : '彻底退出应用';
  String get exitOptionSubtitle => isEn
      ? 'Stop managed scrcpy sessions and close fScrcpy (ADB server stays alive)'
      : '关闭所有托管的投屏会话并退出应用（不会杀掉 ADB Server）';
  String get rememberChoice => isEn
      ? 'Remember my choice (changeable anytime in Settings Center)'
      : '记住我的选择（后续可随时在「设置中心」修改）';

  // Settings Center
  String get navGeneral => isEn ? 'General & Window' : '通用与窗口';
  String get navCapture => isEn ? 'Capture & Record' : '截图与录屏';
  String get navShortcuts => isEn ? 'Shortcuts & Controls' : '快捷键与操作';
  String get navAppearance => isEn ? 'Appearance & Color' : '外观与配色';
  String get navRuntime => isEn ? 'Runtime & Updates' : '运行时与热升级';
  String get navPaths => isEn ? 'ADB & Paths' : 'ADB 与路径';

  // Settings Center: Shortcuts & Controls
  String get shortcutsMouseSettingsTitle =>
      isEn ? 'Global Mouse Navigation Mapping' : '全局鼠标快捷映射';
  String get shortcutsMouseSettingsDesc => isEn
      ? 'Applies uniformly to all devices via native scrcpy --mouse-bind. Changes take effect on the next mirror launch.'
      : '全局统一应用于所有设备（基于 scrcpy 原生 --mouse-bind 零延迟映射），修改后在下次启动投屏时生效。';
  String get shortcutsReopenGuideTitle =>
      isEn ? 'First-Time Mirroring Guide' : '投屏操作引导';
  String get shortcutsReopenGuideDesc => isEn
      ? 'Automatically shown only on your first mirror session. You can reopen it here anytime.'
      : '仅在首次启动投屏时自动弹出一次，后续可随时在此重新查看完整指引。';
  String get reopenGuideBtn => isEn ? 'Preview Guide' : '查看引导弹窗';

  // Settings Center: Capture & Recording
  String get captureDirTitle => isEn ? 'Capture Save Directory' : '截图与录屏保存路径';
  String get captureDirDesc => isEn
      ? 'Leave empty to save into the Desktop/fScrcpy folder with formatted timestamps (YYYY-MM-DD_HH-mm-ss).'
      : '留空默认保存到桌面的 fScrcpy 文件夹（Desktop/fScrcpy），文件自动带格式化时间戳，也可自定义目录。';
  String get captureDirFieldLabel =>
      isEn ? 'Custom save folder (blank = Desktop/fScrcpy)' : '自定义保存目录（留空则默认桌面 fScrcpy 文件夹）';
  String captureDirEffectiveHint(String path) =>
      isEn ? 'Active save path: $path' : '当前生效目录: $path';
  String get browseFolderBtn => isEn ? 'Browse Folder...' : '选择文件夹...';
  String get openFolderBtn => isEn ? 'Open Folder' : '打开目录';
  String get restoreDefaultPathBtn =>
      isEn ? 'Default (Desktop)' : '恢复默认（桌面）';
  String get saveDirSavedMsg => isEn ? 'Capture save directory saved' : '保存路径已更新';
  String get clipboardOptionTitle =>
      isEn ? 'Copy Screenshot to Clipboard' : '截图自动复制到剪贴板';
  String get clipboardOptionDesc => isEn
      ? 'When enabled, capturing a screenshot saves the PNG file and copies the image directly to the system clipboard (Ctrl+V ready).'
      : '开启后，每次截图在保存 PNG 文件的同时，会自动将图片写入系统剪贴板（可直接 Ctrl+V 粘贴到微信、飞书或文档）。';
  String get recordingPrefsTitle => isEn ? 'Screen Recording Options' : '录屏参数设置';
  String get recordingPrefsDesc => isEn
      ? 'Uses headless scrcpy recording with graceful trailer finalization. Inherits the device bitrate, resolution, and FPS settings.'
      : '基于 scrcpy 无窗口独立录屏并优雅封装落盘，无 3 分钟时长限制，自动沿用设备的分辨率、码率与帧率配置。';
  String get recordAudioToggleTitle =>
      isEn ? 'Record Device Audio (Android 11+)' : '同时录制设备音频（Android 11+）';
  String get recordAudioToggleDesc => isEn
      ? 'Disable if your device is below Android 11 or you only need silent video.'
      : 'Android 10 及以下设备或仅需无声录屏时可关闭此项。';
  String get recordFormatLabel => isEn ? 'Container Format' : '视频封装格式';

  String get languageSectionTitle => isEn ? 'Display Language' : '界面语言';
  String get languageSectionDesc => isEn
      ? 'Switch interface language immediately without restarting.'
      : '切换应用界面显示语言，无需重启即可生效。';
  String get langSystem => isEn ? 'Follow System' : '跟随系统';
  String get langZh => '简体中文';
  String get langEn => 'English';

  String get closeBehaviorTitle =>
      isEn ? 'When Closing Control Center' : '关闭主控制中心行为';
  String get closeBehaviorDesc => isEn
      ? 'Control whether clicking the close button asks, minimizes to tray, or exits directly.'
      : '设置在点击主窗口右上角关闭按钮时，是弹出询问面板、最小化到系统托盘还是彻底退出。';
  String get closeAsk => isEn ? 'Ask every time' : '每次弹出操作面板询问';
  String get closeMinimize => isEn
      ? 'Minimize to system tray (hide taskbar)'
      : '最小化到系统托盘（隐藏任务栏，保留投屏）';
  String get closeExit => isEn ? 'Exit application directly' : '直接彻底退出应用';

  String get themeModeTitle => isEn ? 'Theme Mode' : '主题模式';
  String get themeModeDesc => isEn
      ? 'Switch between light, dark, or system theme. Companion toolbar adapts automatically.'
      : '切换浅色、深色或跟随系统主题，伴生右侧工具栏同步适配。';
  String get themeSystem => isEn ? 'System' : '跟随系统';
  String get themeLight => isEn ? 'Light' : '浅色';
  String get themeDark => isEn ? 'Dark' : '深色';

  String get accentColorTitle => isEn ? 'Accent Color Scheme' : '主题配色方案';
  String get accentColorDesc => isEn
      ? 'Customize primary accent colors across buttons, tabs, and highlights.'
      : '自定义按钮、选中态、标签与高亮控件的全局主题色。';

  // Settings Center: Runtime & Updates
  String get runtimeUpdateTitle =>
      isEn ? 'scrcpy Runtime Update & Offline Import' : 'scrcpy 内核更新 / 离线导入';
  String get runtimeUpdateDesc => isEn
      ? 'Lookup order: Custom Path > App Data Dir > Built-in > System PATH. Downloaded versions are isolated in the app data directory for safe rollback.'
      : '查找优先级：自定义路径 > 应用数据目录 > 应用内置目录 > 系统 PATH。在线下载或离线导入的内核会存放在独立数据目录中，支持随时切换与回滚。';
  String get mirrorPrefixLabel =>
      isEn ? 'GitHub Mirror Prefix (optional)' : 'GitHub 镜像加速前缀（可选）';
  String get mirrorPrefixHint =>
      isEn ? 'e.g. https://gh-proxy.com/' : '例如 https://gh-proxy.com/';
  String get customManifestLabel =>
      isEn ? 'Custom Manifest JSON (optional)' : '自定义 Manifest JSON（可选）';
  String get customManifestHint => isEn
      ? 'Leave blank for official GitHub Releases'
      : '留空默认查询官方 GitHub Releases';
  String get checkOnlineUpdateBtn => isEn ? 'Check Updates' : '检查在线更新';
  String get importOfflineBtn =>
      isEn ? 'Import Offline Archive (.zip / .tar.gz)' : '导入离线压缩包 (.zip / .tar.gz)';
  String get cancelDownloadBtn => isEn ? 'Cancel Download' : '取消下载';
  String latestReleaseLabel(String ver, bool newer) => isEn
      ? 'Latest: scrcpy v$ver ${newer ? "(Update available)" : "(Up to date)"}'
      : '最新版本: scrcpy v$ver${newer ? " (可升级)" : " (已是最新)"}';
  String get downloadAndUpgradeBtn =>
      isEn ? 'Download & Hot-Update' : '下载并热升级';
  String get reinstallBtn => isEn ? 'Reinstall' : '重新安装';
  String get installedVersionsTitle =>
      isEn ? 'Installed Isolated Versions (Rollback Ready)' : '已安装的隔离版本（支持回滚）';
  String get resetToBundledBtn => isEn ? 'Use Built-in' : '切换回内置目录';
  String get resetToPathBtn => isEn ? 'Use System PATH' : '切换回系统 PATH';
  String usingBundledHint(String dir) => isEn
      ? 'Currently using built-in runtime ($dir).'
      : '当前使用应用内置目录 ($dir)。';
  String get noManagedVersionsHint => isEn
      ? 'No additional scrcpy versions downloaded to the app data directory yet.'
      : '应用数据目录中暂未下载其他版本的 scrcpy 内核。';
  String get activeTag => isEn ? 'Active' : '当前激活';
  String get switchToVersionBtn => isEn ? 'Activate' : '切换此版本';
  String get originOffline => isEn ? 'Offline' : '离线导入';
  String get originOnline => isEn ? 'Online' : '在线安装';
  String get capAudio => isEn ? 'Audio' : '音频转发';
  String get capCamera => isEn ? 'Camera' : '摄像头投屏';
  String get capVirtualDisplay => isEn ? 'Virtual Display (3.x+)' : '虚拟屏 (3.x+)';
  String get capStartApp => isEn ? 'Start App (3.x+)' : '应用启动 (3.x+)';
  String get capGamepad => isEn ? 'Gamepad (3.x+)' : 'Gamepad (3.x+)';

  // Mirroring polish: hot-restart, auto-reconnect, multi-device tiling
  String get applyAndRestartMirror =>
      isEn ? 'Apply & Restart' : '应用并重启';
  String get applyAndRestartTip => isEn
      ? 'Settings changed since this mirror started — click to apply immediately while preserving window geometry'
      : '参数较当前投屏有变化，点击后保留窗口位置与尺寸一键热重启生效';
  String get tileWindowsBtn => isEn ? 'Tile Windows' : '一键并排平铺';
  String get tileWindowsCompactBtn => isEn ? 'Tile' : '平铺窗口';
  String get tileWindowsTip => isEn
      ? 'Arrange all active mirror windows side-by-side without overlap'
      : '将所有活跃投屏窗口按比例自动并排平铺（保留右侧工具栏间距）';
  String get autoReconnectTitle =>
      isEn ? 'Auto-Reconnect Mirroring' : '意外断连自动重连';
  String get autoReconnectDesc => isEn
      ? 'Automatically relaunch mirroring if a USB cable loosens or Wi-Fi drops and the same device returns online within 20 seconds (manual window close will not trigger).'
      : '当 USB 线松动或无线连接意外中断时，若同一设备在 20 秒内重新上线，将自动恢复投屏窗口（手动关闭窗口不会触发）。';
  String get autoReconnectToggleTitle => isEn
      ? 'Auto-reconnect within 20s after unexpected disconnect'
      : '意外断连后 20 秒内自动恢复投屏';

  // Crash Time Machine
  String get timeMachineTitle =>
      isEn ? 'Crash Time Machine' : '崩溃时光机（自动黑匣子）';
  String get timeMachineDesc => isEn
      ? 'Continuously records Activity lifecycle trails over ADB Server TCP. Whenever the active Android application crashes or hits ANR, automatically saves a full report (stack trace, Activity timeline, Task/Fragment dump, logcat & screenshot) into the same capture folder.'
      : '通过 ADB Server 通道低开销持续记录 Activity 生命周期轨迹；当应用崩溃或 ANR 时，自动将完整异常堆栈、详细 Activity 流转记录、Task/Fragment 任务栈现场、Logcat 及崩溃瞬间截图打包保存到截图同目录下。';
  String get timeMachineEnableTitle => isEn
      ? 'Enable automatic crash recording'
      : '开启崩溃时光机（应用崩溃时自动留档）';
  String get timeMachineForegroundOnlyTitle => isEn
      ? 'Active foreground application only'
      : '仅记录当前前台应用崩溃（推荐）';
  String get timeMachineForegroundOnlyDesc => isEn
      ? 'Filters out unrelated background system or OEM daemon crashes so only crashes of the app you are currently using are recorded.'
      : '自动过滤无关的后台系统/厂商服务杂音，仅在当前操作的前台应用崩溃时触发记录。';
  String timeMachineStatusBadge(int capturedCount) {
    if (capturedCount > 0) {
      return isEn ? 'Time Machine ($capturedCount)' : '时光机 ($capturedCount)';
    }
    return isEn ? 'Time Machine' : '时光机守护';
  }
  String timeMachineStatusTip({
    required int watchedDevices,
    required int capturedCount,
    String? latestPackage,
  }) {
    if (capturedCount > 0 && latestPackage != null) {
      return isEn
          ? 'Time Machine active ($watchedDevices device(s)) · Latest crash: $latestPackage (click to open folder)'
          : '时光机守护中（$watchedDevices 台设备）· 最近捕获: $latestPackage（点击打开现场目录）';
    }
    return isEn
        ? 'Crash Time Machine active on $watchedDevices device(s) (click to configure)'
        : '崩溃时光机正在守护 $watchedDevices 台在线设备（点击前往设置）';
  }
  String timeMachineCapturedMsg(String pkg, int activityCount) => isEn
      ? 'Time Machine saved crash for $pkg ($activityCount Activity events)'
      : '时光机已自动保存 $pkg 崩溃现场（含 $activityCount 条 Activity 轨迹）';
  String get timeMachineOpenFolderAction =>
      isEn ? 'Open Folder' : '打开目录';
}
