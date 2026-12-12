import 'package:flutter/material.dart';

/// Lightweight bilingual (Simplified Chinese / English) string provider.
class AppStrings {
  const AppStrings(this.isEn);

  final bool isEn;

  static AppStrings of(BuildContext context) {
    final locale = Localizations.maybeLocaleOf(context);
    final isEn = locale?.languageCode.toLowerCase() == 'en';
    return AppStrings(isEn);
  }

  // General & Navigation
  String get wirelessConnect => isEn ? 'Wireless / QR Pair' : '无线连接 / 扫码配对';
  String get devicesTitle => isEn ? 'Devices' : '设备列表';
  String get doubleClickToCast => isEn ? 'Double-click to cast' : '双击投屏';
  String get settingsCenter => isEn ? 'Settings Center' : '设置中心';
  String get backToWorkspace => isEn ? 'Back to Devices' : '返回设备工作台';
  String get close => isEn ? 'Close' : '关闭';
  String get cancel => isEn ? 'Cancel' : '取消';
  String get save => isEn ? 'Save' : '保存';

  // Tabs
  String get tabOverview => isEn ? 'Overview & Mirror' : '概览与投屏';
  String get tabApps => isEn ? 'Apps' : '应用';
  String get tabFiles => isEn ? 'Files' : '文件';
  String get tabLogcat => isEn ? 'Logcat' : 'Logcat';
  String get tabTools => isEn ? 'Shortcuts' : '快捷命令';

  // Device status & actions
  String get noDevicesHint => isEn
      ? 'No devices detected\nConnect via USB debugging or use wireless pairing above'
      : '未检测到设备\n请插入 USB 并开启调试，或点击上方无线配对';
  String get waitingAdb => isEn ? 'Waiting for ADB Server...' : '等待 ADB Server 就绪...';
  String get waitingConnectTitle => isEn ? 'Waiting for Android Devices' : '等待连接 Android 设备';
  String get adbMissingTitle => isEn ? 'ADB Environment Not Found' : '未检测到 ADB 环境';
  String get reconnectAdb => isEn ? 'Reconnect ADB Server' : '重连 ADB Server';
  String get oneClickCast => isEn ? 'Mirror Now' : '一键投屏';
  String get stopCast => isEn ? 'Stop Mirroring' : '停止投屏';
  String get getScrcpy => isEn ? 'Install scrcpy' : '获取 scrcpy';
  String get mirroringBadge => isEn ? 'Live' : '投屏中';
  String get switchToWifi => isEn ? 'Switch to Wi-Fi' : '切无线';
  String get disconnectWifi => isEn ? 'Disconnect' : '断开无线';

  // Bottom status bar
  String get adbConnected => isEn ? 'ADB 5037 Connected' : 'ADB 5037 已连接';
  String get adbConnecting => isEn ? 'Connecting ADB 5037...' : '正在连接 ADB 5037...';
  String get adbReconnecting => isEn ? 'Reconnecting ADB 5037...' : 'ADB 5037 重连中...';
  String get adbDisconnected => isEn ? 'ADB 5037 Disconnected' : 'ADB 5037 未连接';
  String get onlineDevices => isEn ? 'Online' : '在线设备';
  String get mirrorLogs => isEn ? 'Mirror Logs' : '投屏日志';
  String get activeSessionsLabel => isEn ? 'Active Mirrors' : '活跃投屏';
  String get logsWithError => isEn ? 'Mirror Logs (Error)' : '投屏日志 (有异常)';

  // Close confirmation panel
  String get closeDialogTitle => isEn ? 'Close fScrcpy' : '关闭 fScrcpy';
  String closeDialogBody(int activeMirrors) {
    if (isEn) {
      return activeMirrors > 0
          ? 'There are $activeMirrors active mirroring session(s). Choose whether to minimize the main window (keeping mirroring alive) or exit completely.'
          : 'Choose how fScrcpy should behave when closing the main window:';
    }
    return activeMirrors > 0
        ? '当前还有 $activeMirrors 个正在运行的投屏会话。请选择最小化主窗口（保持投屏继续运行），或彻底退出应用：'
        : '请选择点击关闭按钮时的操作方式：';
  }

  String get minimizeOptionTitle =>
      isEn ? 'Minimize Window' : '最小化到后台';
  String get minimizeOptionSubtitle => isEn
      ? 'Keep active scrcpy sessions and ADB tracking running'
      : '最小化主窗口，保持当前投屏会话与设备监听继续运行';
  String get exitOptionTitle => isEn ? 'Exit Application' : '彻底退出应用';
  String get exitOptionSubtitle => isEn
      ? 'Stop managed scrcpy sessions and close fScrcpy (ADB server stays alive)'
      : '关闭所有托管的投屏会话并退出应用（不会杀掉 ADB Server）';
  String get rememberChoice =>
      isEn ? 'Remember my choice (changeable anytime in Settings Center)' : '记住我的选择（后续可随时在「设置中心」修改）';

  // Settings Center sections
  String get navGeneral => isEn ? 'General & Window' : '通用与窗口';
  String get navAppearance => isEn ? 'Appearance & Color' : '外观与配色';
  String get navRuntime => isEn ? 'Runtime & Updates' : '运行时与热升级';
  String get navPaths => isEn ? 'Custom Paths' : '自定义路径';

  String get languageSectionTitle => isEn ? 'Display Language' : '界面语言';
  String get languageSectionDesc => isEn
      ? 'Switch interface language immediately without restarting.'
      : '切换应用界面显示语言，无需重启即可生效。';
  String get langSystem => isEn ? 'Follow System' : '跟随系统';
  String get langZh => '简体中文';
  String get langEn => 'English';

  String get closeBehaviorTitle => isEn ? 'When Closing Main Window' : '关闭主窗口行为';
  String get closeBehaviorDesc => isEn
      ? 'Control whether clicking the close button asks, minimizes, or exits directly.'
      : '设置在点击主窗口右上角关闭按钮时，是弹出询问面板、直接最小化还是彻底退出。';
  String get closeAsk => isEn ? 'Ask every time' : '每次弹出操作面板询问';
  String get closeMinimize =>
      isEn ? 'Minimize window (keep mirroring active)' : '最小化窗口（保留后台投屏）';
  String get closeExit => isEn ? 'Exit application directly' : '直接彻底退出应用';

  String get themeModeTitle => isEn ? 'Theme Mode' : '主题模式';
  String get themeSystem => isEn ? 'System' : '跟随系统';
  String get themeLight => isEn ? 'Light' : '浅色';
  String get themeDark => isEn ? 'Dark' : '深色';

  String get accentColorTitle => isEn ? 'Accent Color Scheme' : '主题配色方案';
  String get accentColorDesc => isEn
      ? 'Customize primary accent colors across buttons, tabs, and highlights.'
      : '自定义按钮、选中态、标签与高亮控件的全局主题色。';
}
