// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get coreOpenFolder => '打开目录';

  @override
  String coreTimeMachineSavedCrashFor(Object pkg, Object activityCount) {
    return '时光机已自动保存 $pkg 崩溃现场（含 $activityCount 条 Activity 轨迹）';
  }

  @override
  String coreCrashTimeMachineActiveOn(Object watchedDevices) {
    return '崩溃时光机正在守护 $watchedDevices 台在线设备（点击前往设置）';
  }

  @override
  String coreTimeMachineActiveDeviceS(
    Object watchedDevices,
    Object latestPackage,
  ) {
    return '时光机守护中（$watchedDevices 台设备）· 最近捕获: $latestPackage（点击打开现场目录）';
  }

  @override
  String get coreTimeMachine => '时光机守护';

  @override
  String coreTimeMachine2(Object capturedCount) {
    return '时光机 ($capturedCount)';
  }

  @override
  String get coreFiltersOutUnrelatedBackgroundSystem =>
      '自动过滤无关的后台系统/厂商服务杂音，仅在当前操作的前台应用崩溃时触发记录。';

  @override
  String get coreActiveForegroundApplicationOnly => '仅记录当前前台应用崩溃（推荐）';

  @override
  String get coreEnableAutomaticCrashRecording => '开启崩溃时光机（应用崩溃时自动留档）';

  @override
  String get coreContinuouslyRecordsActivityLifecycleTrails =>
      '通过 ADB Server 通道低开销持续记录 Activity 生命周期轨迹；当应用崩溃或 ANR 时，自动将完整异常堆栈、详细 Activity 流转记录、Task/Fragment 任务栈现场、Logcat 及崩溃瞬间截图打包保存到截图同目录下。';

  @override
  String get coreCrashTimeMachine => '崩溃时光机（自动黑匣子）';

  @override
  String get coreAutoReconnectWithin20sAfter => '意外断连后 20 秒内自动恢复投屏';

  @override
  String get coreAutomaticallyRelaunchMirroringIfA =>
      '当 USB 线松动或无线连接意外中断时，若同一设备在 20 秒内重新上线，将自动恢复投屏窗口（手动关闭窗口不会触发）。';

  @override
  String get coreAutoReconnectMirroring => '意外断连自动重连';

  @override
  String get coreArrangeAllActiveMirrorWindows =>
      '将所有活跃投屏窗口按比例自动并排平铺（保留右侧工具栏间距）';

  @override
  String get coreTile => '平铺窗口';

  @override
  String get coreTileWindows => '一键并排平铺';

  @override
  String get coreSettingsChangedSinceThisMirror =>
      '参数较当前投屏有变化，点击后保留窗口位置与尺寸一键热重启生效';

  @override
  String get coreApplyRestart => '应用并重启';

  @override
  String get coreGamepad3X => 'Gamepad (3.x+)';

  @override
  String get coreStartApp3X => '应用启动 (3.x+)';

  @override
  String get coreVirtualDisplay3X => '虚拟屏 (3.x+)';

  @override
  String get coreCamera => '摄像头投屏';

  @override
  String get coreAudio => '音频转发';

  @override
  String get coreOnline => '在线安装';

  @override
  String get coreOffline => '离线导入';

  @override
  String get coreActivate => '切换此版本';

  @override
  String get coreActive => '当前激活';

  @override
  String get coreNoAdditionalScrcpyVersionsDownloaded =>
      '应用数据目录中暂未下载其他版本的 scrcpy 内核。';

  @override
  String coreCurrentlyUsingBuiltInRuntime(Object dir) {
    return '当前使用应用内置目录 ($dir)。';
  }

  @override
  String get coreUseSystemPath => '切换回系统 PATH';

  @override
  String get coreUseBuiltIn => '切换回内置目录';

  @override
  String get coreInstalledIsolatedVersionsRollbackReady => '已安装的隔离版本（支持回滚）';

  @override
  String get coreReinstall => '重新安装';

  @override
  String get coreDownloadHotUpdate => '下载并热升级';

  @override
  String get coreCancelDownload => '取消下载';

  @override
  String get coreImportOfflineArchiveZipTar => '导入离线压缩包 (.zip / .tar.gz)';

  @override
  String get coreCheckUpdates => '检查在线更新';

  @override
  String get coreLeaveBlankForOfficialGithub => '留空默认查询官方 GitHub Releases';

  @override
  String get coreCustomManifestJsonOptional => '自定义 Manifest JSON（可选）';

  @override
  String get coreEGHttpsGhProxy => '例如 https://gh-proxy.com/';

  @override
  String get coreGithubMirrorPrefixOptional => 'GitHub 镜像加速前缀（可选）';

  @override
  String get coreLookupOrderCustomPathApp =>
      '查找优先级：自定义路径 > 应用数据目录 > 应用内置目录 > 系统 PATH。在线下载或离线导入的内核会存放在独立数据目录中，支持随时切换与回滚。';

  @override
  String get coreScrcpyRuntimeUpdateOfflineImport => 'scrcpy 内核更新 / 离线导入';

  @override
  String get coreCustomizePrimaryAccentColorsAcross =>
      '自定义按钮、选中态、标签与高亮控件的全局主题色。';

  @override
  String get coreAccentColorScheme => '主题配色方案';

  @override
  String get coreDark => '深色';

  @override
  String get coreLight => '浅色';

  @override
  String get coreSystem => '跟随系统';

  @override
  String get coreSwitchBetweenLightDarkOr => '切换浅色、深色或跟随系统主题，伴生右侧工具栏同步适配。';

  @override
  String get coreThemeMode => '主题模式';

  @override
  String get coreExitApplicationDirectly => '直接彻底退出应用';

  @override
  String get coreMinimizeToSystemTrayHide => '最小化到系统托盘（隐藏任务栏，保留投屏）';

  @override
  String get coreAskEveryTime => '每次弹出操作面板询问';

  @override
  String get coreControlWhetherClickingTheClose =>
      '设置在点击主窗口右上角关闭按钮时，是弹出询问面板、最小化到系统托盘还是彻底退出。';

  @override
  String get coreWhenClosingControlCenter => '关闭主控制中心行为';

  @override
  String get coreFollowSystem => '跟随系统';

  @override
  String get coreSwitchInterfaceLanguageImmediatelyWithout =>
      '切换应用界面显示语言，无需重启即可生效。';

  @override
  String get coreDisplayLanguage => '界面语言';

  @override
  String get coreContainerFormat => '视频封装格式';

  @override
  String get coreDisableIfYourDeviceIs => 'Android 10 及以下设备或仅需无声录屏时可关闭此项。';

  @override
  String get coreRecordDeviceAudioAndroid11 => '同时录制设备音频（Android 11+）';

  @override
  String get coreUsesHeadlessScrcpyRecordingWith =>
      '基于 scrcpy 无窗口独立录屏并优雅封装落盘，无 3 分钟时长限制，自动沿用设备的分辨率、码率与帧率配置。';

  @override
  String get coreScreenRecordingOptions => '录屏参数设置';

  @override
  String get coreWhenEnabledCapturingAScreenshot =>
      '开启后，每次截图在保存 PNG 文件的同时，会自动将图片写入系统剪贴板（可直接 Ctrl+V 粘贴到微信、飞书或文档）。';

  @override
  String get coreCopyScreenshotToClipboard => '截图自动复制到剪贴板';

  @override
  String get coreCaptureSaveDirectorySaved => '保存路径已更新';

  @override
  String get coreDefaultDesktop => '恢复默认（桌面）';

  @override
  String get coreBrowseFolder => '选择文件夹...';

  @override
  String coreActiveSavePath(Object path) {
    return '当前生效目录: $path';
  }

  @override
  String get coreCustomSaveFolderBlankDesktop => '自定义保存目录（留空则默认桌面 fScrcpy 文件夹）';

  @override
  String get coreLeaveEmptyToSaveInto =>
      '留空默认保存到桌面的 fScrcpy 文件夹（Desktop/fScrcpy），文件自动带格式化时间戳，也可自定义目录。';

  @override
  String get coreCaptureSaveDirectory => '截图与录屏保存路径';

  @override
  String get corePreviewGuide => '查看引导弹窗';

  @override
  String get coreAutomaticallyShownOnlyOnYour =>
      '仅在首次启动投屏时自动弹出一次，后续可随时在此重新查看完整指引。';

  @override
  String get coreFirstTimeMirroringGuide => '投屏操作引导';

  @override
  String get coreAppliesUniformlyToAllDevices =>
      '全局统一应用于所有设备（基于 scrcpy 原生 --mouse-bind 零延迟映射），修改后在下次启动投屏时生效。';

  @override
  String get coreGlobalMouseNavigationMapping => '全局鼠标快捷映射';

  @override
  String get coreAdbPaths => 'ADB 与路径';

  @override
  String get coreRuntimeUpdates => '运行时与热升级';

  @override
  String get coreAppearanceColor => '外观与配色';

  @override
  String get coreShortcutsControls => '快捷键与操作';

  @override
  String get coreCaptureRecord => '截图与录屏';

  @override
  String get coreGeneralWindow => '通用与窗口';

  @override
  String get coreRememberMyChoiceChangeableAnytime => '记住我的选择（后续可随时在「设置中心」修改）';

  @override
  String get coreStopManagedScrcpySessionsAnd =>
      '关闭所有托管的投屏会话并退出应用（不会杀掉 ADB Server）';

  @override
  String get coreExitApplication => '彻底退出应用';

  @override
  String get coreHideFromTaskbarAndStay => '从任务栏隐藏并驻留右下角托盘，单击托盘图标即可唤回主窗口';

  @override
  String get coreMinimizeToSystemTray => '最小化到系统托盘';

  @override
  String get coreCloseFscrcpy => '关闭 fScrcpy';

  @override
  String get coreMirrorLogsError => '投屏日志 (有异常)';

  @override
  String get coreActiveMirrors => '活跃投屏';

  @override
  String get coreMirrorLogs => '投屏日志';

  @override
  String get coreOnline2 => '在线设备';

  @override
  String coreAdbServerClickToConfigure(Object address, Object source) {
    return 'ADB Server: $address（$source）· 点击配置端口';
  }

  @override
  String get coreAutoFallback => '冲突自动切换';

  @override
  String get coreCustom => '自定义';

  @override
  String get coreEnvAndroidAdbServerPort => '环境变量';

  @override
  String get coreDefault => '默认';

  @override
  String coreAdbDisconnected(Object endpoint) {
    return 'ADB $endpoint 未连接';
  }

  @override
  String coreReconnectingAdb(Object endpoint) {
    return 'ADB $endpoint 重连中...';
  }

  @override
  String coreConnectingAdb(Object endpoint) {
    return '正在连接 ADB $endpoint...';
  }

  @override
  String coreAdbConnected(Object endpoint) {
    return 'ADB $endpoint 已连接';
  }

  @override
  String get coreConnect => '立即连接';

  @override
  String get coreDeviceAddress => '设备地址';

  @override
  String get coreConnectDirectlyViaAdbServer =>
      '通过 ADB Server 协议直接连接已开启无线调试或 tcpip 的设备（省略端口默认 5555）。';

  @override
  String get corePairDevice => '执行配对';

  @override
  String get coreEG1921681 => '例如 192.168.1.25:41589';

  @override
  String get coreWirelessDebugPortOptionalAuto => '无线调试主端口（可选，配对后自动连接）';

  @override
  String get coreEG482910 => '例如 482910';

  @override
  String get core6DigitPairingCode => '6 位 WLAN 配对码';

  @override
  String get coreEG19216812 => '例如 192.168.1.25:37123';

  @override
  String get corePairingIpPort => '配对 IP 和端口';

  @override
  String get coreRefreshQrCode => '刷新二维码';

  @override
  String get coreWaitingForPhoneBroadcastAdb =>
      '等待手机扫码广播 (_adb-tls-pairing._tcp)...';

  @override
  String get coreOnPhoneDeveloperOptionsWireless =>
      '请在手机“开发者选项 -> 无线调试 -> 使用二维码配对设备”扫描上方二维码';

  @override
  String get coreDirectIp => 'IP 直连';

  @override
  String get corePairingCode => '配对码配对';

  @override
  String get coreQrPair11 => '扫码配对 (11+)';

  @override
  String get coreWirelessAdbConnectPairing => '无线 ADB 连接与配对';

  @override
  String get coreWaitingForScrcpyOutput => '等待 scrcpy 输出...';

  @override
  String get coreCollapseConsole => '收起日志面板';

  @override
  String get coreClearFinishedSessions => '清理已结束会话';

  @override
  String get coreMirrorLogsCopied => '已复制当前投屏日志';

  @override
  String get coreCopySessionLogs => '复制当前会话日志';

  @override
  String get coreAutoScrollPaused => '已暂停自动滚底';

  @override
  String get coreAutoScrollEnabled => '已开启自动滚底';

  @override
  String get coreStopAll => '停止全部';

  @override
  String get coreStop => '停止当前';

  @override
  String get coreNoMirroringSessionsYetLive => '暂无投屏会话，启动投屏后将在此实时输出日志';

  @override
  String get coreQuickFixRetry => '一键修复重试';

  @override
  String get coreViewLogs => '查看日志';

  @override
  String coreTotalActiveMirrors(Object count) {
    return '当前全部活跃投屏数: $count';
  }

  @override
  String get coreEGComAndroidSettings => '例如 +com.android.settings';

  @override
  String get coreStartAppPackageOptional => '启动应用包名（可选）';

  @override
  String get coreBlankForAutoOrE => '留空自适应，或如 1080x2400/420';

  @override
  String get coreVirtualDisplaySpecOptional => '虚拟屏规格（可选）';

  @override
  String get coreCurrentScrcpyVersionIsBelow =>
      '当前运行时版本低于 3.0，可在“设置中心 -> 运行时与热升级”一键热升级。';

  @override
  String get coreLaunchAnAppInsideAn => '开启后将在独立虚拟屏运行指定应用，不干扰手机当前主屏。';

  @override
  String get coreVirtualDisplayAppWindowScrcpy =>
      '虚拟屏 / 独立应用窗口模式 (scrcpy 3.x+)';

  @override
  String get coreForceAdbForward => '强制 adb forward';

  @override
  String get corePowerOffOnClose => '关闭时息屏';

  @override
  String get coreBorderless => '无边框窗口';

  @override
  String get coreAlwaysOnTop => '窗口置顶';

  @override
  String get coreShowTouchesT => '显示触摸点 (-t)';

  @override
  String get coreStayAwakeW => '保持唤醒 (-w)';

  @override
  String get coreTurnScreenOffS => '息屏投屏 (-S)';

  @override
  String get coreAudioForwarding => '音频转发';

  @override
  String get coreResetRememberedWindowSizePosition => '重置已记忆的窗口尺寸与位置';

  @override
  String coreSaved(Object w, Object h) {
    return '已记忆 $w×$h';
  }

  @override
  String get coreRememberWindowBounds => '记忆窗口尺寸与位置';

  @override
  String get coreTopEdgeAutoHide => '贴顶自动隐藏';

  @override
  String get coreRightSideToolbar => '右侧快捷工具栏';

  @override
  String get coreUnlimitedNative => '不限制 (跟随原画)';

  @override
  String get coreLarge1000Px => '大屏 (1000 px)';

  @override
  String get coreStandard800Px => '标准 (800 px)';

  @override
  String get coreCompact640Px => '紧凑 (640 px)';

  @override
  String get coreAutoFit72Height => '自适应屏幕 (~72% 屏高)';

  @override
  String get coreHideQuickHintBar => '收起快捷提示条';

  @override
  String get coreGotIt => '知道了';

  @override
  String get coreKeyboardShortcutsInsideMirrorWindow => '常用键盘快捷键（投屏窗口内）';

  @override
  String get coreWindowCompanionBarTricks => '窗口与伴生工具栏技巧';

  @override
  String get coreMouseNavigationZeroLatencyNative => '鼠标快捷导航（原生零延迟）';

  @override
  String get coreQuickTipForYourFirst =>
      '首次投屏小贴士：记住这几个鼠标快捷键，操控流畅度翻倍（后续可随时在「设置中心 -> 快捷键与操作」修改或重看）。';

  @override
  String get coreMirroringControlsMouseShortcuts => '投屏高效操作指南';

  @override
  String get coreControlsGuide => '操作指南';

  @override
  String get corePassthroughGamesShiftNav => '原生透传（游戏 · Shift 导航）';

  @override
  String get core3ButtonRBackM => '三键模式（右返回 · 中多任务）';

  @override
  String get coreStandardRBackMHome => '标准模式（右返回 · 中主页）';

  @override
  String get coreMouseShortcuts => '鼠标快捷映射';

  @override
  String get coreInitialWindowSize => '初始窗口尺寸';

  @override
  String get coreVideoCodec => '视频编码器';

  @override
  String get coreMaxFps => '帧率上限';

  @override
  String get coreVideoBitrate => '视频码率';

  @override
  String get coreNativeResolution => '原始分辨率';

  @override
  String get coreMaxSize => '最大尺寸';

  @override
  String get coreBatterySaver12804mOff => '息屏省电 (1280 · 4M · 息屏)';

  @override
  String get coreHighQualityNative16mH => '高画质演示 (原画 · 16M · H.265)';

  @override
  String get coreDailyDev192012m => '日常开发 (1920 · 12M)';

  @override
  String get corePresets => '快捷预设:';

  @override
  String coreFailed(Object label, Object e) {
    return '$label 失败: $e';
  }

  @override
  String coreRecordingFailed(Object err) {
    return '录屏失败: $err';
  }

  @override
  String coreRecordingSaved(Object path) {
    return '录屏已保存: $path';
  }

  @override
  String coreRecordingStarted(Object path) {
    return '已开始录屏，输出至: $path';
  }

  @override
  String get coreOpenCaptureFolder => '打开截图/录屏目录';

  @override
  String get coreCopyToClipboard => '截图到剪贴板';

  @override
  String get coreSaving => '保存中...';

  @override
  String coreStop2(Object duration) {
    return '停止录屏 ($duration)';
  }

  @override
  String get coreRecord => '开始录屏';

  @override
  String get coreCopied => '已复制';

  @override
  String get coreSaved2 => '已截图';

  @override
  String get coreCapturing => '截图中...';

  @override
  String get coreScreenshot => '一键截图';

  @override
  String get coreRotateScreen => '旋转屏幕';

  @override
  String get corePhoneScreenIsOffClick => '手机已熄屏 · 点击点亮手机屏幕';

  @override
  String get coreTurnPhoneScreenOffWhile => '熄屏投屏（仅关手机屏幕，保持电脑投屏画面）';

  @override
  String get coreScreenOff => '熄屏投屏';

  @override
  String get corePowerWake => '电源 / 亮息屏';

  @override
  String get coreVolume => '音量 -';

  @override
  String get coreVolume2 => '音量 +';

  @override
  String get coreNotifications => '下拉通知栏';

  @override
  String get coreRecents => '最近应用';

  @override
  String get coreHome => '主页';

  @override
  String get coreBack => '返回';

  @override
  String get coreQuickRemote => '快捷遥控:';

  @override
  String get coreInstallScrcpyFirst => '先安装 scrcpy';

  @override
  String get coreStartMirroring => '按当前参数投屏';

  @override
  String coreStopPid(Object pid) {
    return '停止投屏 (PID $pid)';
  }

  @override
  String get coreGlobalProfileWindowBoundsSaved => '全局通用配置（窗口位置按设备独立记忆）';

  @override
  String get coreMirroringConfigPresets => '投屏参数与预设';

  @override
  String get coreOneClickHttpCaptureProxy =>
      '支持抓包代理一键开关、物理按键快捷栏以及自定义 ADB Shell 命令片段。';

  @override
  String get coreShortcutsSnippetsSprint4 => '快捷调试与命令片段 (Sprint 4)';

  @override
  String get coreFixedSizeRingBufferWith =>
      '定长环形缓冲 + 80ms 节流刷新，支持按包名自动跟踪 PID、级别与正则过滤。';

  @override
  String get coreLiveLogcatViewerSprint3 => '实时 Logcat 查看器 (Sprint 3)';

  @override
  String get coreBuiltOnAdbSyncBinary =>
      '基于 ADB sync 二进制协议实现，支持目录浏览、拖拽上传/下载、实时字节进度与随时取消。';

  @override
  String get coreVisualFileExplorerSprint3 => '可视化文件管理 (Sprint 3)';

  @override
  String get corePackageSearchDragAndDrop =>
      '支持第三方/系统包检索、窗口拖拽安装 APK / Split APKs、导出 APK 与前台 Activity 一键探测。';

  @override
  String get coreAppManagerSprint3 => '应用管理 (Sprint 3)';

  @override
  String coreInspectionWarning(Object err) {
    return '属性探测提示: $err';
  }

  @override
  String get coreTransport => '传输方式';

  @override
  String get coreNormalizedUid => '归一化 UID';

  @override
  String get coreDisplay => '屏幕规格';

  @override
  String get coreAndroid => 'Android 版本';

  @override
  String get coreModel => '型号';

  @override
  String get coreManufacturer => '厂商';

  @override
  String get coreConnectionIdentity => '连接与身份标识';

  @override
  String get coreHardwareSystem => '硬件与系统规格';

  @override
  String get coreInstallRuntime => '安装运行时';

  @override
  String get coreDownloadTheLatestOfficialScrcpy =>
      '可点击右侧按钮在“设置中心”中一键下载最新官方 scrcpy，或导入本地离线 zip 压缩包。';

  @override
  String get coreScrcpyRuntimeNotInstalled => 'scrcpy 运行时未安装';

  @override
  String get coreShellCommandsAreCurrentlyUnavailable =>
      '设备当前不可执行 Shell 命令，请检查数据线或无线连接状态。';

  @override
  String get corePleaseTapAllowUsbDebugging => '请在手机屏幕上确认“允许 USB 调试”弹窗后继续。';

  @override
  String coreDeviceStatus(Object stateLabel) {
    return '设备当前状态: $stateLabel';
  }

  @override
  String coreCopied2(Object label, Object val) {
    return '已复制 $label: $val';
  }

  @override
  String coreFailedToLaunchMirror(Object e) {
    return '启动投屏失败: $e';
  }

  @override
  String coreDisconnectFailed(Object e) {
    return '断开失败: $e';
  }

  @override
  String coreSwitchToWiFiFailed(Object e) {
    return '切换无线失败: $e';
  }

  @override
  String coreDisconnected(Object addr) {
    return '已断开 $addr';
  }

  @override
  String coreConnectedTo(Object addr) {
    return '已连接 $addr';
  }

  @override
  String coreEnablingTcpip5555ForAnd(Object name, Object ip) {
    return '正在为 $name 开启 tcpip 5555 并连接 $ip:5555...';
  }

  @override
  String get coreNoWlanIpDetectedConnect =>
      '未检测到设备 WLAN IP，请先连接同一 Wi-Fi 后刷新设备信息';

  @override
  String get coreDeviceAlias => '设备别名';

  @override
  String coreAliasBindsToNormalizedHardware(Object uid) {
    return '别名绑定到归一化硬件标识 ($uid)，切换 USB / Wi-Fi 后自动沿用。留空则恢复默认型号名。';
  }

  @override
  String get coreSetDeviceAlias => '设置设备别名';

  @override
  String get coreRefreshDeviceDetails => '刷新设备信息';

  @override
  String get coreRenameDeviceAlias => '重命名设备别名';

  @override
  String coreDirectUsbCableConnectionSerial(Object serial) {
    return 'USB 数据线直连\n序列号: $serial';
  }

  @override
  String coreDirectTcpIpWirelessConnection(Object serial) {
    return '手动 IP:端口 无线连接通道\n地址: $serial';
  }

  @override
  String coreAutoDiscoveredViaAndroidWireless(Object serial) {
    return '系统自动扫描发现的 Android 无线调试通道（mDNS TLS）\n原始标识: $serial';
  }

  @override
  String get coreAutoDiscoveredMdnsTls => '无线调试自动发现 (mDNS)';

  @override
  String get coreAutoMdns => '自动发现';

  @override
  String get coreWiFiIp => 'IP 直连';

  @override
  String get coreAutoDiscovered => '自动发现';

  @override
  String get coreExpandCollapseConnections => '展开 / 收起连接通道';

  @override
  String get coreCopyDeviceId => '复制设备标识';

  @override
  String coreRemovedOfflineDevice(Object name) {
    return '已删除下线设备: $name';
  }

  @override
  String get coreRemoveOfflineDevice => '删除下线设备';

  @override
  String get coreDisconnectThisWiFiChannel => '断开此无线通道';

  @override
  String coreLinks(Object count) {
    return '$count 路';
  }

  @override
  String get coreDisconnect => '断开无线';

  @override
  String get coreSwitchToWiFi => '切无线';

  @override
  String get coreLive => '投屏中';

  @override
  String get coreInstallScrcpy => '获取 scrcpy';

  @override
  String get coreStopMirroring => '停止投屏';

  @override
  String get coreMirrorNow => '一键投屏';

  @override
  String get coreReconnectAdbServer => '重连 ADB Server';

  @override
  String get coreOpenRuntimeSettings => '打开运行时管理';

  @override
  String get coreInstallTheBundledOnlineScrcpy =>
      '请在“设置中心”中在线安装 scrcpy（内置最新 adb），或手动指定本地 adb 路径。';

  @override
  String get coreAdbEnvironmentNotFound => '未检测到 ADB 环境';

  @override
  String get corePlugInAUsbDevice =>
      '通过 USB 连接已开启调试的设备，或点击下方按钮使用二维码 / 配对码无线连接。';

  @override
  String get coreWaitingForAndroidDevices => '等待连接 Android 设备';

  @override
  String get coreWaitingForAdbServer => '等待 ADB Server 就绪...';

  @override
  String get coreNoDevicesDetectedConnectVia =>
      '未检测到设备\n请插入 USB 并开启调试，或点击上方无线配对';

  @override
  String get coreRetry => '重连';

  @override
  String get coreConnectingToAdbServer => '正在连接 ADB Server...';

  @override
  String coreConnectedDirectlyToAdbServer(Object endpoint) {
    return '已直连 ADB Server ($endpoint)';
  }

  @override
  String get coreShortcuts => '快捷命令';

  @override
  String get coreFiles => '文件';

  @override
  String get coreApps => '应用';

  @override
  String get coreOverviewMirror => '概览与投屏';

  @override
  String get coreH264BestCompat => 'H.264 (兼容性最佳)';

  @override
  String get coreUnknown => '未知';

  @override
  String get coreAuthorizing => '授权中';

  @override
  String get coreUnauthorized => '未授权';

  @override
  String get coreOffline2 => '离线';

  @override
  String get coreOnline3 => '在线';

  @override
  String get coreMissing => '未配置';

  @override
  String get coreSystemPath => '系统 PATH';

  @override
  String get coreBuiltIn => '应用内置目录';

  @override
  String get coreAppDataDir => '应用数据目录';

  @override
  String get coreCustomPath => '自定义路径';

  @override
  String get coreNotReady => '未就绪';

  @override
  String get coreNotFound => '未找到';

  @override
  String get coreNotInstalled => '未安装';

  @override
  String get coreDetecting => '检测中...';

  @override
  String get coreBrowse => '浏览...';

  @override
  String get coreClear => '清空';

  @override
  String get coreDismiss => '忽略';

  @override
  String get coreCopy => '复制';

  @override
  String get coreSave => '保存';

  @override
  String get coreCancel => '取消';

  @override
  String get coreClose => '关闭';

  @override
  String get coreBackToDevices => '返回设备工作台';

  @override
  String get coreSettingsCenter => '设置中心';

  @override
  String get coreDoubleClickToCast => '双击投屏';

  @override
  String get coreDevices => '设备列表';

  @override
  String get coreWirelessQrPair => '无线连接 / 扫码配对';

  @override
  String coreScreenshotCopiedSaved(Object path) {
    return '截图已复制到剪贴板并保存: $path';
  }

  @override
  String coreScreenshotSaved(Object path) {
    return '截图已保存: $path';
  }

  @override
  String coreCloseDialogBodyActive(Object activeMirrors) {
    return '当前还有 $activeMirrors 个正在运行的投屏会话。请选择最小化到系统托盘（隐藏任务栏、保持投屏运行），或彻底退出应用：';
  }

  @override
  String get coreCloseDialogBodyIdle => '请选择关闭主控制中心窗口时的操作方式：';

  @override
  String coreBatteryLevel(Object level) {
    return '电量 $level%';
  }

  @override
  String coreLatestReleaseUpdateAvailable(Object ver) {
    return '最新版本: scrcpy v$ver (可升级)';
  }

  @override
  String coreLatestReleaseUpToDate(Object ver) {
    return '最新版本: scrcpy v$ver (已是最新)';
  }

  @override
  String shellDropApkFilesOrRegular(Object deviceName) {
    return '请拖入 .apk 安装包或普通文件到 $deviceName。';
  }

  @override
  String get shellNothingToTransfer => '没有可传输的文件';

  @override
  String shellDiscoversApkFilesInsideDropped(Object deviceName) {
    return '自动识别文件夹中的 .apk 并安装到 $deviceName。';
  }

  @override
  String shellDropToScanFolderS(Object directoryCount) {
    return '松手扫描 $directoryCount 个文件夹中的 APK';
  }

  @override
  String shellPushToSdcardDownloadPure(Object deviceName) {
    return '推送至 $deviceName · /sdcard/Download（纯 ADB sync 高速通道）';
  }

  @override
  String shellDropToSendFiles(Object regularFileCount) {
    return '松手传输 $regularFileCount 个文件';
  }

  @override
  String shellDropToSend(Object firstRegularFileName) {
    return '松手传输 $firstRegularFileName';
  }

  @override
  String shellTargetDeviceRDOverwrite(Object deviceName) {
    return '目标设备：$deviceName（自动启用覆写与降级参数 -r -d）';
  }

  @override
  String shellDropToInstallApkFiles(Object apkCount) {
    return '松手安装 $apkCount 个 APK 文件';
  }

  @override
  String shellDropToInstall(Object firstApkName) {
    return '松手安装 $firstApkName';
  }

  @override
  String shellTargetDeviceFilesSdcardDownload(Object deviceName) {
    return '目标设备：$deviceName · 普通文件推送至 /sdcard/Download';
  }

  @override
  String shellDropToInstallApkS(Object apkCount, Object regularFileCount) {
    return '松手安装 $apkCount 个 APK 并传输 $regularFileCount 个文件';
  }

  @override
  String get shellApkFilesInstallAutomaticallyOther =>
      '.apk 自动安装到设备 · 其他文件高速推送至 /sdcard/Download';

  @override
  String get shellPleaseWaitUntilTheActive => '请等待当前安装或文件传输完成后再拖入。';

  @override
  String get shellProcessingDroppedItems => '正在处理拖入的任务，请稍候';

  @override
  String get shellAlignAsAdb => '对齐 AS ADB';

  @override
  String get shellAdbConflict => 'ADB 冲突 · 对齐 AS';

  @override
  String shellAdbDiffersFromAndroidStudio(Object activeVer, Object studioVer) {
    return '当前 ADB ($activeVer) 与 Android Studio SDK ADB ($studioVer) 版本不一致，可能导致断点/Logcat 断连。\n点击前往设置中心一键对齐。';
  }

  @override
  String shellAndroidStudioCompanionBridgeReady(Object port) {
    return 'Android Studio 插件未连接（本地端口 $port 已就绪），点击打开一键安装引导。';
  }

  @override
  String shellAndroidStudioCompanionConnectedClick(Object ideName) {
    return '已连接 Android Studio 插件（$ideName），点击查看多项目联动详情。';
  }

  @override
  String get shellDismiss => '暂不提示';

  @override
  String get shellDetails => '详情';

  @override
  String get shellDownload => '后台下载';

  @override
  String get shellRestartUpdate => '立即重启更新';

  @override
  String get shellOpenPackage => '打开安装包';

  @override
  String shellRestartingToApplyV(Object version) {
    return '正在重启并替换至 v$version...';
  }

  @override
  String shellFscrcpyVIsReadyRestart(Object version) {
    return 'fScrcpy v$version 已就绪，点击即可免安装原地更新并重启。';
  }

  @override
  String shellStagingInstallFreeUpdateV(Object version) {
    return '正在解压暂存 v$version 免安装包...';
  }

  @override
  String shellVerifyingSha256ForV(Object version) {
    return '正在校验 v$version SHA-256 完整性...';
  }

  @override
  String shellDownloadingFscrcpyV(Object version, Object pct) {
    return '正在后台下载 fScrcpy v$version... $pct';
  }

  @override
  String get shellInstall => '去安装';

  @override
  String get shellManage => '查看';

  @override
  String get shell1ClickOfflineInstallFor =>
      '离线一键装进本机 AS：工具栏高帧投屏、行号旁拉起页面、PSI 跳源码、一键调试。';

  @override
  String get shellClickToInspectSyncedProjects =>
      '点击查看已同步的多项目上下文、一键对齐 ADB 或管理插件。';

  @override
  String get shellAndroidStudioCompanionPlugin => 'Android Studio 插件一键安装';

  @override
  String shellAndroidStudioConnected(Object ideName) {
    return 'Android Studio 已联动 · $ideName';
  }

  @override
  String get shellDismissForNow => '暂时收起';

  @override
  String get shell1ClickInstall => '一键安装';

  @override
  String get shellUnlockAsToolbar1Click =>
      '安装后即解锁 AS 工具栏一键独立高帧投屏、代码行旁拉起 Activity/DeepLink、跨项目 PSI 精准跳源码与一键附加调试器。';

  @override
  String get shellAndroidStudioCompanionPlugin87 =>
      'Android Studio 伴生插件联动（内置 87 KB · 一键安装）';

  @override
  String get shell1ClickInstallPsiJump => '一键安装 · 投屏/跳源码/调试';

  @override
  String shellConnected(Object ideName) {
    return '已连接 · $ideName';
  }

  @override
  String get shellAsCompanionPlugin => 'Android Studio 插件';

  @override
  String shellCrashTimeMachine(Object length) {
    return '崩溃时光机记录（$length 条 · 点击堆栈 PSI 跳源码）';
  }

  @override
  String get shellInspectPsiJump => '查看 / 跳源码';

  @override
  String get shellText => '，';

  @override
  String get shellCompleted => '处理完成';

  @override
  String shellFailed(Object length, Object first) {
    return '$length 项失败（$first）';
  }

  @override
  String shellSentFileSToSdcard(Object pushedFiles) {
    return '已传输 $pushedFiles 个文件到 /sdcard/Download';
  }

  @override
  String shellInstalledApkS(Object installedApks) {
    return '已安装 $installedApks 个 APK';
  }

  @override
  String shellInstallingApk(Object v0, Object length, Object name) {
    return '正在安装 APK ($v0/$length)：$name...';
  }

  @override
  String shellInstallingSplitApks(Object length) {
    return '正在合并安装 $length 个 Split APKs...';
  }

  @override
  String shellInstalling(Object first) {
    return '正在安装 $first...';
  }

  @override
  String shellTransferringSdcardDownload(
    Object v0,
    Object length,
    Object name,
  ) {
    return '正在传输 ($v0/$length)：$name -> /sdcard/Download...';
  }

  @override
  String get shellPreparingDroppedFiles => '正在准备处理拖入的文件...';

  @override
  String get shellNoInstallableApksOrUploadable => '未检测到可安装的 APK 或可传输的文件。';

  @override
  String get shellADragAndDropTransfer => '当前正在处理拖入任务，请等待完成后再试。';

  @override
  String get settingsProbeFailed => '探测失败';

  @override
  String get settingsReScan => '重新探测';

  @override
  String get settingsRestoreAutoAdb => '恢复自动解析 ADB';

  @override
  String get settingsAlignWithAndroidStudioAdb => '一键对齐 Android Studio ADB';

  @override
  String get settingsAndroidStudioSdkAdb => 'Android Studio SDK ADB';

  @override
  String get settingsFscrcpyActiveAdb => '当前 fScrcpy ADB';

  @override
  String get settingsPreventsAdbServerVersionMismatch =>
      '自动对比 fScrcpy 与本机 Android Studio SDK 的 adb 协议及版本，一键对齐共享同一个 adb，杜绝互相重启导致 AS 断点与 Logcat 断开。';

  @override
  String get settingsAndroidStudioAdbAlignmentGuard =>
      'Android Studio ADB 版本冲突探测与对齐';

  @override
  String get settingsNotAvailable => '不可用';

  @override
  String get settingsNoLocalAndroidStudioSdk => '未探测到本机 Android Studio SDK';

  @override
  String get settingsScanningAndroidStudioSdk => '正在探测 Android Studio SDK...';

  @override
  String get settingsVersionsMatchDifferentBinaryPath => '版本一致（可执行文件路径不同，可选对齐）';

  @override
  String get settingsPlatformToolsVersionDiffersRecommended =>
      'Platform-Tools 版本与 Android Studio 不一致（建议一键对齐）';

  @override
  String get settingsProtocolConflictWillKillShared =>
      'ADB 协议版本冲突（会导致 AS 断点与 Logcat 断连）';

  @override
  String get settingsAlignedWithAndroidStudioConflict =>
      '已对齐 Android Studio（免断连护航）';

  @override
  String get settingsOneClickInstallGuide => '打开一键安装插件引导';

  @override
  String get settingsManageConnectedIdePlugin => '查看联动工程 / 管理插件';

  @override
  String settingsNotConnectedLocalBridgePort(Object port) {
    return '未连接 · 本地 Bridge 端口 $port 已就绪';
  }

  @override
  String get settingsLightweight87KbIdeCompanion =>
      '内置 87 KB 轻量级 Android Studio 插件，零配置同步多工程上下文，支持 AS 工具栏一键独立高帧投屏、行号旁闪电拉起 Activity/DeepLink、PSI 跳源码与一键 Attach 调试器。';

  @override
  String get settingsAndroidStudioCompanionPlugin => 'Android Studio 插件双向联动';

  @override
  String get settingsSaveReProbe => '保存路径并重新检测';

  @override
  String get settingsCustomScrcpyPath => '自定义 scrcpy 路径';

  @override
  String get settingsCustomAdbPath => '自定义 adb 路径';

  @override
  String get settingsLeaveBlankToResolveAutomatically =>
      '留空则自动按优先级查找：应用数据目录 > 应用内置目录 > 系统 PATH。';

  @override
  String get settingsExecutablePathOverrides => '自定义可执行文件路径';

  @override
  String get settingsResetDefault5037 => '恢复默认 (5037)';

  @override
  String get settingsTestConnection => '测试连接';

  @override
  String get settingsSaveReconnect => '保存并重连';

  @override
  String get settingsReusesHealthyAdbServersLike =>
      '遇到 Android Studio 等正常 ADB Server 会自动复用不抢占；仅在端口被非 ADB 进程占死时才自动切往 5038+ 启动干净实例。';

  @override
  String get settingsAutoSwitchToAFree => '本地端口被非 ADB 进程占用时自动切换备用端口';

  @override
  String get settingsAdbServerPort165535 => 'ADB Server 端口（1-65535）';

  @override
  String get settingsAdbServerHostOptional => 'ADB Server 主机地址（可选）';

  @override
  String settingsActiveEndpoint(Object address, Object source) {
    return '当前生效端点：$address（$source）';
  }

  @override
  String get settingsLeaveBlankToInheritAndroid =>
      '留空将自动继承环境变量 ANDROID_ADB_SERVER_PORT（否则默认 127.0.0.1:5037）。保存后同步透传至工作台、无线配对、scrcpy 投屏与录屏子进程。';

  @override
  String get settingsAdbServerHostPort => 'ADB Server 端口与地址';

  @override
  String get settingsSyncClipboard => '电脑手机双向剪贴板';

  @override
  String get settingsNotifications => '展开通知栏';

  @override
  String get settingsVolume => '音量加 / 减';

  @override
  String get settingsToggleFullscreen => '全屏切换';

  @override
  String get settingsWakePhoneScreen => '点亮手机屏幕';

  @override
  String get settingsPhoneScreenOff => '熄屏投屏';

  @override
  String get settingsRecents => '多任务';

  @override
  String get settingsRecentsAppSwitch => '多任务切换 (最近应用)';

  @override
  String get settingsShiftSide4 => 'Shift + 侧键 4';

  @override
  String get settingsHome => '回到桌面 (Home)';

  @override
  String get settingsShiftMiddleClick => 'Shift + 滚轮中键';

  @override
  String get settingsBack => '返回上一页 (Back)';

  @override
  String get settingsShiftRightClick => 'Shift + 鼠标右键';

  @override
  String get settingsForwardDirectlyToAndroidApp => '原样透传给手机游戏或远程 App';

  @override
  String get settingsRightMiddleClick => '右键 / 中键直接点击';

  @override
  String get settingsExpandNotifications => '下拉展开通知栏';

  @override
  String get settingsShiftMiddleSide5 => 'Shift + 中键 / 侧键 5';

  @override
  String get settingsShiftRightSide4 => 'Shift + 右键 / 侧键 4';

  @override
  String get settingsRecentsAppSwitch2 => '多任务切换（三键无侧键单手神器）';

  @override
  String get settingsMiddleClick => '滚轮按下 (中键)';

  @override
  String get settingsBackOrWakeScreen => '返回上一页（熄屏时亮屏）';

  @override
  String get settingsRightClick => '鼠标右键';

  @override
  String get settingsSavesIntoTimemachineDevicePackage =>
      '崩溃现场自动保存在上方截图目录中的 timemachine_<设备>_<包名>_<时间>/ 文件夹内';

  @override
  String get settingsWindowsSupportsUniversalCfDib =>
      'Windows 原生写入 CF_DIB + 无损 PNG 双格式，直接 Ctrl+V 粘贴';

  @override
  String get settingsSavePath => '保存路径';

  @override
  String get settingsHandingOffToUpdaterRestarting => '正在交接原地替换脚本并重启...';

  @override
  String get settingsExtractingIntoIsolatedStagingDirectory => '正在解压至隔离暂存目录...';

  @override
  String get settingsVerifyingSha256Checksum => '正在校验 SHA-256 完整性...';

  @override
  String settingsDownloadingMb(Object rxMb, Object totalMb, Object pct) {
    return '正在下载免安装包... $rxMb / $totalMb MB ($pct%)';
  }

  @override
  String get settingsViewReleaseNotesOnGithub => '在 GitHub 查看更新日志';

  @override
  String get settingsDownloadUpdate => '下载免安装包';

  @override
  String get settingsRestartUpdate => '立即重启并更新';

  @override
  String get settingsCheckForUpdates => '检查更新';

  @override
  String get settingsReceiveEarlyAccessToBeta =>
      '开启后可自动检测 GitHub Releases 中的 -beta / -rc 预发布测试版。';

  @override
  String get settingsIncludeBetaPreReleaseBuilds => '接收 Beta / 预览版更新推送';

  @override
  String get settingsCheckForUpdatesAutomaticallyOn => '启动时在后台静默检查更新';

  @override
  String get settingsAlreadyUpToDate => '已是最新版本';

  @override
  String settingsCurrent(Object display, Object modeBadge) {
    return '当前版本：$display · $modeBadge';
  }

  @override
  String get settingsDownloadsTheVerifiedPortableRelease =>
      '自动下载对应架构免安装包并强校验 SHA-256，重启时自动备份旧版并原地热替换（完整保留 portable.flag 与 portable_data/），异常自动回滚；复用运行时设置中的 GitHub 镜像前缀。';

  @override
  String get settingsAppAutoUpdateInstallFree => '应用免安装自动更新';

  @override
  String get settingsReadOnlyDirFallback => '只读目录降级模式';

  @override
  String get settingsInstallFreeInPlaceSwap => '免安装原地热替换';

  @override
  String settingsCannotReachAdbServerAt(Object address, Object e) {
    return '无法连接 $address：$e';
  }

  @override
  String settingsConnectedToAdbServerAt(Object address, Object version) {
    return '连接成功：$address（ADB 协议版本 v$version）';
  }

  @override
  String get settingsInvalidPortNumber165535 => '端口号无效（请输入 1 ~ 65535）。';

  @override
  String settingsAdbServerEndpointSavedReconnecting(Object address) {
    return 'ADB Server 端口配置已保存（$address），正在重新连接...';
  }

  @override
  String get settingsInvalidPortNumberPleaseEnter =>
      '端口号无效，请输入 1 ~ 65535 之间的整数。';

  @override
  String get settingsRestoredAutomaticAdbResolution =>
      '已恢复 ADB 自动解析（内置 / 应用数据目录 / PATH）。';

  @override
  String settingsAlignedWithAndroidStudioAdb(Object studioAdbPath) {
    return '已一键对齐 Android Studio ADB：$studioAdbPath';
  }

  @override
  String get toolsPressEnterAutomaticallyAfterInput => '输入完成后自动发送回车键（Enter）';

  @override
  String get toolsMaskValueInListClick => '列表中脱敏显示（点小眼睛可查看明文）';

  @override
  String get toolsPasswordOptionalEnablesOneClick =>
      '密码（可选，填写后支持一键连填 账号 → Tab → 密码）';

  @override
  String get toolsSupportsAsciiChineseEmojiAnd => '支持英文、中文、Emoji 与多行文本';

  @override
  String get toolsTextContent => '文本内容';

  @override
  String get toolsAccountPhoneEmail => '账号 / 手机号 / 邮箱';

  @override
  String get toolsEGChineseAddressJson => '例如：中文收货地址 / 测试验证码';

  @override
  String get toolsEGQaMainAccount => '例如：测试环境主账号';

  @override
  String get toolsTemplateName => '模板名称';

  @override
  String get toolsEditTemplate => '编辑模板';

  @override
  String get toolsAddTestTextAccount => '新增测试文本 / 账号模板';

  @override
  String get toolsAdbShellCommand => 'ADB Shell 命令';

  @override
  String get toolsEGClearAppCache => '例如：查看当前进程内存';

  @override
  String get toolsSnippetName => '片段名称';

  @override
  String get toolsSaveShellSnippet => '保存自定义命令片段';

  @override
  String get toolsDelete => '删除';

  @override
  String get toolsEdit => '编辑';

  @override
  String get toolsCopiedToClipboard => '已复制到剪贴板';

  @override
  String get toolsCopyToPcClipboard => '复制到电脑剪贴板';

  @override
  String get toolsReveal => '查看明文';

  @override
  String get toolsHide => '隐藏明文';

  @override
  String get toolsInput => '输入';

  @override
  String get toolsPass => '密码';

  @override
  String get toolsUser => '账号';

  @override
  String get toolsFillBoth => '一键填账密';

  @override
  String get toolsChineseText => '中文测试文本';

  @override
  String get toolsOtp884888 => '验证码 884888';

  @override
  String get toolsQuickSamples => '快捷示例（点击直接输入）：';

  @override
  String get toolsNoTemplatesInThisCategory => '当前分类暂无模板。';

  @override
  String get toolsAll => '全部';

  @override
  String get toolsTipStartMirroringForAutomatic => '提示：含中文/Emoji，开启投屏后可自动同步粘贴';

  @override
  String get toolsSaveAsTemplate => '存为模板';

  @override
  String get toolsClearPhoneField => '清空手机输入框';

  @override
  String get toolsAutoEnter => '发送后回车';

  @override
  String get toolsSend => '发送';

  @override
  String get toolsTestAccountPhoneChineseText => '输入测试账号、手机号、中文内容、验证码或长 URL...';

  @override
  String get toolsInstantInputTypeSendTo => '即时输入（直接发往手机当前焦点输入框）';

  @override
  String get toolsAddTemplate => '新增模板';

  @override
  String get toolsTypeAsciiPasswordsDirectlyEven =>
      'ASCII 账号/密码直打输入（无视禁粘贴框），中文/Emoji/长文本借由投屏剪贴板自动同步粘贴，支持账号→Tab→密码一键连填。';

  @override
  String get toolsQuickTestTextAccountLibrary => '测试文本 / 账号快捷输入库';

  @override
  String get toolsOutputCopied => '输出已复制';

  @override
  String get toolsCopyOutput => '复制输出';

  @override
  String get toolsOutput => '执行输出';

  @override
  String get toolsRun => '执行';

  @override
  String get toolsSaveSnippet => '保存为片段';

  @override
  String get toolsExecuteShellCommandsDirectlyOver =>
      '直接通过 ADB 5037 通道执行常用调试命令，支持将高频命令保存为个人快捷片段。';

  @override
  String get toolsAdbShellCustomSnippets => '自定义 ADB 命令与片段库';

  @override
  String get toolsLaunch => '拉起页面';

  @override
  String get toolsDispatchCustomSchemeOrHttps =>
      '直接向设备发送自定义 Scheme 或 HTTPS App Link 跳转深层页面。';

  @override
  String get toolsDeeplinkIntentLauncher => 'DeepLink 路由发射台';

  @override
  String get toolsAutoClearManagedDeviceProxies =>
      '退出 fScrcpy 时自动清除通过本工具设置的手机代理（推荐）';

  @override
  String get toolsClear => '清除';

  @override
  String get toolsApply => '应用代理';

  @override
  String get toolsPort => '端口';

  @override
  String get toolsProxyHostIp => '代理主机 IP';

  @override
  String get toolsPortPresets => '工具端口：';

  @override
  String get toolsHostLanIp => '本机局域网 IP：';

  @override
  String get toolsDirect => '直连未代理';

  @override
  String get toolsActive => '已开启';

  @override
  String get toolsSetsDeviceGlobalHttpProxy =>
      '自动识别本机局域网 IP 与主流抓包工具端口；退出 fScrcpy 时可自动还原，避免手机断网。';

  @override
  String get toolsSafeHttpCaptureProxy => '一键安全抓包代理';

  @override
  String get toolsAnimation => '动画倍率：';

  @override
  String get toolsAuto => '自动';

  @override
  String get toolsDarkMode => '深色模式：';

  @override
  String get toolsKillForegroundStateRestoreTest => '模拟后台杀进程（测状态恢复）';

  @override
  String get toolsForceRtlLayout => 'RTL 镜像布局';

  @override
  String get toolsShowTouches => '显示触摸点';

  @override
  String get toolsPointerLocation => '指针位置';

  @override
  String get toolsGpuOverdraw => 'GPU 过度绘制';

  @override
  String get toolsLayoutBounds => '布局边界';

  @override
  String get toolsOneClickUiDebuggingLifecycle =>
      '高频 UI 调试与生命周期压测开关，直连 ADB 实时生效。';

  @override
  String get toolsDeveloperOptionsQuickMatrix => '开发者选项秒切矩阵';

  @override
  String get toolsRefresh => '刷新状态';

  @override
  String get toolsCopyActivity => '复制 Activity';

  @override
  String get toolsAttach => '附加调试';

  @override
  String toolsAttachAndroidStudioDebuggerTo(Object foregroundPackage) {
    return '一键让 Android Studio 附加调试器到 $foregroundPackage';
  }

  @override
  String get toolsOpenInAs => '跳源码';

  @override
  String get toolsOpenForegroundActivityViaAndroid =>
      '通过 Android Studio 插件 PSI 索引精准跳转当前页面源码';

  @override
  String get toolsUnknown => '未探测';

  @override
  String get toolsForeground => '当前前台：';

  @override
  String toolsDeviceIsNotReady(Object label) {
    return '设备当前未就绪（$label），连接恢复后可使用快捷工具。';
  }

  @override
  String get toolsAttachDebuggerFailed => '附加调试器失败';

  @override
  String toolsAttachedAndroidStudioDebuggerTo(Object pkg) {
    return '已触发 Android Studio 附加调试器到 $pkg';
  }

  @override
  String get toolsFailedToOpenInIde => '跳源码失败';

  @override
  String get toolsUrl => '测试链接';

  @override
  String get toolsCodeToken => '验证码 / Token';

  @override
  String get toolsText => '常用文本';

  @override
  String get toolsAccount => '测试账号';

  @override
  String get toolsSentSelectAllDeleteTo => '已发送全选清空指令到当前输入框';

  @override
  String get toolsCopiedToPcClipboardStart => '已复制到电脑剪贴板，含中文内容请先开启投屏后再一键填充。';

  @override
  String toolsFilledCredentialsAccountTabPassword(Object name) {
    return '已一键填充账密「$name」（账号 → Tab → 密码）';
  }

  @override
  String toolsCopiedToPcClipboardUnicode(Object tag) {
    return '已复制$tag到电脑剪贴板（中文/特殊字符需开启投屏才能自动同步粘贴，开启投屏后点击即可一键直贴）';
  }

  @override
  String toolsSyncedViaActiveMirroringPasted(Object tag) {
    return '已通过投屏剪贴板同步并粘贴$tag';
  }

  @override
  String toolsPastedViaAndroidClipboard(Object tag) {
    return '已通过设备剪贴板粘贴$tag';
  }

  @override
  String toolsSentViaDirectAdbInput(Object tag) {
    return '已直接输入$tag到手机焦点输入框';
  }

  @override
  String toolsSentToBackgroundKilledProcess(Object pkg) {
    return '已将 $pkg 退至后台并模拟系统回收，切回多任务即可验证状态恢复。';
  }

  @override
  String get toolsNoForegroundPackageDetectedRefresh => '未检测到前台包名，请先点击刷新。';

  @override
  String get toolsDeeplinkDispatched => '已向设备发送 DeepLink';

  @override
  String get toolsHttpProxyClearedDirectConnection => '已清除设备抓包代理，恢复直连';

  @override
  String toolsHttpProxyApplied(Object endpoint) {
    return '已为设备设置抓包代理：$endpoint';
  }

  @override
  String get toolsPleaseEnterAValidProxy => '请输入有效的代理主机 IP 和端口（1 ~ 65535）。';

  @override
  String get appsInternalDir => '内部目录';

  @override
  String get appsExternalDir => '外部目录';

  @override
  String get appsLoadingPackageMetadata => '正在读取版本、SDK 与权限信息...';

  @override
  String appsAllGrantedPermissions(Object length) {
    return '全部已授予权限（$length）';
  }

  @override
  String get appsSystemFixed => '系统锁定';

  @override
  String get appsRevokeAll => '全部撤销';

  @override
  String get appsGrantAll => '全部授予';

  @override
  String appsRuntimePermissions(Object length, Object length1) {
    return '运行时权限一键开关（已授 $length/$length1）';
  }

  @override
  String get appsSupportsSingleApkSplitApks => '自动整理安装包并识别 Split APKs 或批量模式。';

  @override
  String appsDropToInstallApkS(Object apkCount, Object directoryCount) {
    return '松手安装 $apkCount 个 APK 并扫描 $directoryCount 个文件夹';
  }

  @override
  String get appsAutomaticallyDiscoversApkFilesInside =>
      '自动扫描目录内所有 .apk 文件并准备安装。';

  @override
  String get appsAutoDetectsSplitApksVs => '松手后自动识别 Split APKs 合并安装或逐个批量安装。';

  @override
  String get appsInstallsImmediatelyWithOverwriteDowngrade =>
      '松手后立即开始安装（自动启用覆写与降级参数 -r -d）。';

  @override
  String appsNonApkFileSWill(Object otherCount) {
    return '将自动忽略一起拖入的 $otherCount 个非 APK 文件。';
  }

  @override
  String get appsSupportsSingleApkSplitApks2 =>
      '支持单包安装、Split APKs 合并安装、多包批量安装与文件夹扫描。';

  @override
  String get appsDropToInstallApk => '松手即可安装 APK';

  @override
  String get appsDropApkFileSOr => '仅支持 .apk 文件或包含 .apk 的文件夹。';

  @override
  String get appsUnsupportedFileType => '不支持的文件类型';

  @override
  String get appsWaitForTheActiveInstall => '请等待当前安装完成后再拖入新的安装包。';

  @override
  String get appsInstallationInProgress => '正在安装 APK，请稍候';

  @override
  String get appsNoMatchingPackages => '没有匹配的应用包';

  @override
  String get appsClearData => '清数据';

  @override
  String get appsForceStop => '强停';

  @override
  String get appsBrowse => '选择文件';

  @override
  String get appsDragDropApkFilesSplit =>
      '支持直接拖拽 .apk、Split APKs 或 APK 文件夹到此页面任意位置快速安装';

  @override
  String get appsRefresh => '刷新列表';

  @override
  String get appsInstallApk => '安装 APK';

  @override
  String get appsPickOrDragAndDrop => '点击选择或直接拖拽 .apk / Split APKs 到此页面安装';

  @override
  String get appsGridView => '网格布局';

  @override
  String get appsListView => '列表布局';

  @override
  String get appsSystem => '系统应用';

  @override
  String get appsUser => '用户应用';

  @override
  String appsSearchAppNamePackageOr(Object length, Object length1) {
    return '搜索应用名称、包名或 APK 路径（$length/$length1）...';
  }

  @override
  String appsDeviceIsNotReady(Object label) {
    return '设备当前未就绪（$label），连接恢复后可管理应用。';
  }

  @override
  String get appsUninstall => '卸载应用';

  @override
  String get appsClearData2 => '清除数据';

  @override
  String get appsCopyPackage => '复制包名';

  @override
  String get appsInternalDirDebugRoot => '打开内部目录（Debug/Root）';

  @override
  String get appsExternalDataDir => '打开外部目录';

  @override
  String get appsCopied => '已复制包名';

  @override
  String get appsMoreActions => '更多操作';

  @override
  String get appsPackageInfo => '应用详情';

  @override
  String get appsExportApk => '导出 APK';

  @override
  String get appsForceStop2 => '强行停止';

  @override
  String get appsLaunchApp => '启动应用';

  @override
  String get appsUser2 => '用户';

  @override
  String get appsSystem2 => '系统';

  @override
  String get appsTop => '前台';

  @override
  String get appsUninstall2 => '卸载';

  @override
  String get appsInternalDataDirDebugRoot => '内部私有目录（Debug / Root）';

  @override
  String get appsExternalDataDir2 => '外部私有目录';

  @override
  String get appsOpenAppDirectory => '打开应用目录';

  @override
  String appsForceStopped(Object pkg) {
    return '已强行停止 $pkg';
  }

  @override
  String appsLaunched(Object pkg) {
    return '已启动 $pkg';
  }

  @override
  String appsUninstalled(Object pkg) {
    return '已卸载 $pkg';
  }

  @override
  String get appsUninstall3 => '确认卸载';

  @override
  String appsUninstallFrom(Object pkg, Object displayName) {
    return '确定从设备 $displayName 卸载 \"$pkg\" 吗？';
  }

  @override
  String get appsUninstallApp => '卸载应用';

  @override
  String appsClearedDataFor(Object pkg) {
    return '已清除 $pkg 应用数据';
  }

  @override
  String get appsClearData3 => '确认清除';

  @override
  String appsClearAllLocalStorageAnd(Object pkg) {
    return '确定清除应用 \"$pkg\" 的全部本地数据与缓存吗？';
  }

  @override
  String get appsClearAppData => '清除应用数据';

  @override
  String appsExportFailed(Object e) {
    return '导出失败：$e';
  }

  @override
  String appsExportedApkMb(Object packageName, Object mb) {
    return '导出成功：$packageName.apk（$mb MB）';
  }

  @override
  String appsExportingApk(Object packageName) {
    return '正在导出 $packageName.apk...';
  }

  @override
  String get appsApkInstallErrors => 'APK 安装失败详情';

  @override
  String appsInstallFinishedSucceededFailed(Object succeeded, Object length) {
    return '安装完成：成功 $succeeded 个，失败 $length 个。';
  }

  @override
  String appsBatchInstallFinishedApkS(Object succeeded, Object ignoredNote) {
    return '批量安装完成：成功安装 $succeeded 个 APK！$ignoredNote';
  }

  @override
  String appsInstalledSplitApksSuccessfully(Object length, Object ignoredNote) {
    return 'Split APKs 合并安装成功（共 $length 个分包）！$ignoredNote';
  }

  @override
  String appsInstalledSuccessfully(Object first, Object ignoredNote) {
    return '已成功安装 $first！$ignoredNote';
  }

  @override
  String appsIgnoredNonApk(Object ignoredCount) {
    return '（已忽略 $ignoredCount 个非 APK）';
  }

  @override
  String appsStreaming(Object label) {
    return '正在推送 $label...';
  }

  @override
  String appsStreaming2(
    Object label,
    Object pct,
    Object sentBytes,
    Object totalBytes,
    Object speed,
  ) {
    return '正在推送 $label · $pct%（$sentBytes/$totalBytes$speed）';
  }

  @override
  String appsVerifyingInstallingConfirmOnPhone(Object label) {
    return '正在校验并安装 $label（如手机弹窗请点击允许）...';
  }

  @override
  String appsInstalling1(Object length, Object first) {
    return '正在批量安装 (1/$length)：$first...';
  }

  @override
  String appsInstallingSplitApks(Object length) {
    return '正在合并安装 $length 个 Split APK 文件...';
  }

  @override
  String get appsStartInstall => '开始安装';

  @override
  String appsIgnoredNonApkItemS(Object length) {
    return '已自动忽略 $length 个非 APK 文件/空目录。';
  }

  @override
  String get appsUsesAdbInstallRD =>
      '使用 `adb install -r -d` 按顺序逐个安装独立应用，单个失败不影响其余包。';

  @override
  String get appsUsesAdbInstallMultipleR =>
      '使用 `adb install-multiple -r -d` 将所有分包合并安装为同一个应用。';

  @override
  String appsInstallApkFiles(Object length) {
    return '安装 $length 个 APK 文件';
  }

  @override
  String get appsNoInstallableApkFilesFound =>
      '未找到可安装的 .apk 文件（支持拖入 .apk 或包含 APK 的文件夹）。';

  @override
  String get appsAnApkInstallationIsAlready => '当前正在安装 APK，请等待当前任务完成后再试。';

  @override
  String get filesPaneNew => '新增';

  @override
  String get filesPaneRename => '重命名';

  @override
  String get filesPaneCopyPath => '复制路径';

  @override
  String get filesPaneDownloadToPc => '下载到电脑';

  @override
  String get filesPaneSelect => '多选';

  @override
  String get filesPaneDeselect => '取消选中';

  @override
  String get filesPaneQuickPreview => '快速预览';

  @override
  String get filesPaneViewEdit => '查看 / 编辑';

  @override
  String get filesPanePlayVideo => '播放视频';

  @override
  String get filesPanePathCopied => '路径已复制';

  @override
  String get filesPaneActions => '更多操作';

  @override
  String get filesPaneDragSelectedItemSTo => '按住拖动已选项目到对侧栏复制/剪切';

  @override
  String get filesPaneDropOnOppositePaneCopy => '拖到对侧栏可复制或剪切移动';

  @override
  String filesPaneItems(Object count) {
    return '$count 个项目';
  }

  @override
  String filesPaneDropPcFiles(Object paneName) {
    return '松手上传外部文件 → $paneName';
  }

  @override
  String filesPaneDropToUploadFileS(Object totalFiles, Object paneName) {
    return '松手上传 $totalFiles 个文件 → $paneName';
  }

  @override
  String get filesPaneDropFilesNotFolders => '请拖入文件（暂不支持文件夹）';

  @override
  String get filesPaneTransferInProgress => '正在传输中，请稍候';

  @override
  String get filesPaneRightPane => '右栏';

  @override
  String get filesPaneLeftPane => '左栏';

  @override
  String get filesPaneHoldShiftToMove => '  ·  按住 Shift 可直接剪切移动';

  @override
  String filesPaneDropToCopyItemS(Object count, Object paneName) {
    return '松手复制 $count 项到$paneName';
  }

  @override
  String filesPaneDropToCutMoveItem(Object count, Object paneName) {
    return '松手剪切移动 $count 项到$paneName';
  }

  @override
  String get filesPaneDoubleClickOpenDragTo => '双击打开 · 拖动框选 / 跨栏互传';

  @override
  String filesPaneFoldersFiles(Object dirs, Object files) {
    return '$dirs 个文件夹 · $files 个文件';
  }

  @override
  String get filesPaneClearSelectionEsc => '取消选择 (Esc)';

  @override
  String get filesPaneDeleteSelected => '批量删除';

  @override
  String get filesPaneDownloadToPc2 => '批量下载到电脑';

  @override
  String get filesPaneMove => '移动';

  @override
  String get filesPaneAll => '全选';

  @override
  String get filesPaneClear => '取消全选';

  @override
  String filesPaneSelected(Object length) {
    return '已选 $length 项';
  }

  @override
  String get filesPaneEmptyFolder => '当前目录为空';

  @override
  String get filesPaneNoMatchingItems => '没有匹配的项目';

  @override
  String get filesPaneExternal => '外部目录';

  @override
  String get filesPaneDescending => '当前降序';

  @override
  String get filesPaneAscending => '当前升序';

  @override
  String get filesPaneModifiedTime => '按修改时间排序';

  @override
  String get filesPaneSize => '按大小排序';

  @override
  String get filesPaneName => '按名称排序';

  @override
  String get filesPaneSortBy => '排序方式';

  @override
  String get filesPaneToggleHidden => '显示/隐藏隐藏文件';

  @override
  String get filesPaneClearSelectionEsc2 => '取消全选 (Esc)';

  @override
  String filesPaneFilter(Object length) {
    return '筛选（$length）...';
  }

  @override
  String get filesPaneRefresh => '刷新';

  @override
  String get filesPaneUploadPcFilesHere => '上传电脑文件到此目录';

  @override
  String get filesPaneNewFolder => '新建文件夹';

  @override
  String get filesPaneSyncLeftPaneToThis => '同步左栏到此目录';

  @override
  String get filesPaneSyncRightPaneToThis => '同步右栏到此目录';

  @override
  String get filesPaneEditPath => '手动输入路径';

  @override
  String get filesPaneParentFolder => '上级目录';

  @override
  String get filesPaneBack => '后退';

  @override
  String get filesPaneRight => '右栏';

  @override
  String get filesPaneLeft => '左栏';

  @override
  String get filesPaneCopyToLeft => '复制到左栏';

  @override
  String get filesPaneCopyToRight => '复制到右栏';

  @override
  String get filesPaneMoveToLeft => '移动到左栏';

  @override
  String get filesPaneMoveToRight => '移动到右栏';

  @override
  String filesPaneDeletedItemS(Object deleted) {
    return '已批量删除 $deleted 项';
  }

  @override
  String filesPaneDeletedError(Object deleted, Object length, Object lastErr) {
    return '已删除 $deleted/$length 项，部分失败：$lastErr';
  }

  @override
  String get filesPaneDeleteAll => '确认全部删除';

  @override
  String filesPanePermanentlyDeleteSelectedItemS(Object length) {
    return '确定永久删除选中的 $length 个项目吗？此操作不可撤销。';
  }

  @override
  String get filesPaneBatchDelete => '批量删除确认';

  @override
  String filesPaneDeleted(Object name) {
    return '已删除 $name';
  }

  @override
  String get filesPaneDelete => '确认删除';

  @override
  String filesPanePermanentlyDelete(Object fullPath) {
    return '确定永久删除 \"$fullPath\" 吗？此操作不可撤销。';
  }

  @override
  String get filesPaneDeleteItem => '删除确认';

  @override
  String get filesPaneNewName => '新名称';

  @override
  String get filesPaneFolderName => '文件夹名称';

  @override
  String filesPaneMoreOpenFolderToBrowse(Object maxItems) {
    return '还有 $maxItems 个（请进入目录浏览）';
  }

  @override
  String get filesPaneNoSubfolders => '没有子文件夹';

  @override
  String filesPaneCannotList(Object parentDir, Object e) {
    return '无法读取 $parentDir：$e';
  }

  @override
  String filesPaneAndroidBlocksInternalStorageFor(Object clean) {
    return '非 Root 设备的正式版应用受沙盒保护，无法直接访问内部目录 $clean（仅 Debug 包支持 run-as）。';
  }

  @override
  String get filesPaneLargeFolderYouCanGo => '文件较多，可随时返回或切换其它目录';

  @override
  String filesPaneOpening(Object name) {
    return '正在打开「$name」';
  }

  @override
  String get filesPaneReadingFolderContents => '正在读取目录内容...';

  @override
  String filesPaneReadItems(Object loadedCount) {
    return '已读取 $loadedCount 项...';
  }

  @override
  String get filesGuidePrevNextPhoto => '图片上下翻页';

  @override
  String get filesGuideSaveEditToPhone => '保存到手机';

  @override
  String get filesGuideVideosStreamIntoALocal =>
      '视频通过 ADB sync 高速缓存到本地并自动唤起系统默认硬件播放器，再次打开命中缓存秒播。';

  @override
  String get filesGuidePhotosRenderLazyThumbnailsDouble =>
      '照片自动展示缩略图，双击大图支持滚轮缩放与 ← / → 键翻页（HEIC / AVIF / SVG 支持一键调用系统看图器）。';

  @override
  String get filesGuideDoubleClickJsonXmlYaml =>
      '双击 JSON / XML / YAML / Kotlin / 代码 / 配置文件，支持 190+ 语言高亮与行号预览、一键格式化 JSON，并可切换在线编辑直写回手机（含 Debug 应用 run-as 沙盒）。';

  @override
  String get filesGuideVideoCache => '视频缓存硬解';

  @override
  String get filesGuideGallery => '相册缩放翻页';

  @override
  String get filesGuideSyntaxHighlightedCodeEditorRich =>
      '190+ 语言彩色预览编辑 & 图片视频秒开';

  @override
  String get filesGuidePreviewEdit => '预览编辑';

  @override
  String get filesGuideMove => '拖拽剪切';

  @override
  String get filesGuidePaste => '粘贴';

  @override
  String get filesGuideCut => '剪切';

  @override
  String get filesGuideNewlyUploadedCopiedMovedOr =>
      '新增、上传或跨栏传输后的文件会以翠绿重点色 + 「新增」徽章标出，并自动滚动到当前列表可见区域。';

  @override
  String get filesGuideDragFilesFromWindowsMacos =>
      '直接把电脑里的文件拖到左栏或右栏任意一侧，松手即可通过 ADB sync 高速上传到对应目录。';

  @override
  String get filesGuideSelectItemsFirstClickOr =>
      '先单击或拉框选中文件，再将高亮项目水平拖到对侧栏：松手在上方主区直接「复制」，拖到底部热区（或按住 Shift）直接「剪切移动」（手机原地执行，零电脑中转）。';

  @override
  String get filesGuideBottomStripCutMove => '底部热区：剪切移动';

  @override
  String get filesGuideUpperZoneCopyHoldShift => '上方主区：松手复制\n（按住 Shift = 剪切）';

  @override
  String get filesGuideNewAutoScroll => '新增高亮 · 自动定位';

  @override
  String get filesGuideDropPcFilesToLeft => '电脑文件拖入\n左栏或右栏直传';

  @override
  String get filesGuideDragBetweenPanesToCopy => '左右拖拽复制/剪切 & 外部电脑文件精准拖入';

  @override
  String get filesGuideDragDrop => '拖拽互传';

  @override
  String get filesGuideClear => '取消';

  @override
  String get filesGuideDeleteConfirm => '确认删除';

  @override
  String get filesGuideRange => '范围多选';

  @override
  String get filesGuideToggle => '加选';

  @override
  String get filesGuideSelectedItemsShowAClean =>
      '选中条目以高亮底色和边框清晰展示；底部常驻固定高度状态栏会原地切换为批量操作栏，无论双击顶部还是最底部条目都零跳动、零遮挡。';

  @override
  String get filesGuidePressAndDragAnywhereOver =>
      '在未选中的列表区域或空白处直接按住鼠标左键拖动即可拉框多选（不会误触发文件拖拽，拖到边缘自动滚动）。';

  @override
  String get filesGuideMarqueeBox => '拖拽框选器';

  @override
  String get filesGuideDesktopNativeMultiSelectMarquee => '原生桌面多选习惯 + 鼠标拉框选择';

  @override
  String get filesGuideSelect => '框选多选';

  @override
  String get filesGuideBackUp => '返回 / 上级';

  @override
  String get filesGuideOpenPreview => '进入 / 预览';

  @override
  String get filesGuideDoubleClick => '双击条目';

  @override
  String get filesGuideDragTheLeftRailEdge =>
      '最左侧常用位置栏和中间分栏手柄均支持鼠标拖动调节宽度，双击手柄可快速复位。';

  @override
  String get filesGuideClickAnyBreadcrumbSegmentTo =>
      '点地址栏里的任意路径段可快速返回上级，点旁边的「>」箭头可下拉切换同级或下级文件夹。';

  @override
  String get filesGuideUseEachPaneSSync =>
      '点各栏顶部的「同步」可将对侧栏快速切到同一目录，点全局栏「交换左右栏」可一键对调。';

  @override
  String get filesGuideClickEitherPaneToMake =>
      '点击左栏或右栏即可切换「当前激活栏」（高亮边框提示），点击最左侧常用位置轨会自动跳转当前激活栏。';

  @override
  String get filesGuideDrag => '可拖分栏';

  @override
  String get filesGuideLeftActive => '左栏 · 当前激活';

  @override
  String get filesGuideTwoIndependentAndroidFoldersSide => 'MT 经典双栏：左右均为独立手机目录';

  @override
  String get filesGuideDualPane => '双栏目录';

  @override
  String get filesGuideNext => '下一步';

  @override
  String get filesGuideGotIt => '开始使用';

  @override
  String get filesGuidePrevious => '上一步';

  @override
  String get filesGuideSkip => '跳过引导';

  @override
  String get filesGuide4QuickTipsToMaster => '4 个实用小技巧，10 秒上手双栏高效互传与编辑';

  @override
  String get filesGuideFileManagerQuickGuide => '文件管理操作引导';

  @override
  String get filesGuideWelcomeToMtDualPane => '欢迎使用 MT 双栏文件管理';

  @override
  String filesFoldersFiles(Object activeFolders, Object activeFiles) {
    return '$activeFolders 文件夹 · $activeFiles 文件';
  }

  @override
  String get filesActiveRight => '当前激活 · 右栏';

  @override
  String get filesActiveLeft => '当前激活 · 左栏';

  @override
  String get filesDeveloper => '开发调试';

  @override
  String get filesStorage => '存储';

  @override
  String get filesCollapseToIconRailOr => '折叠为紧凑图标栏（也可拖动右侧边缘）';

  @override
  String get filesExpandSidebarOrDragEdge => '展开常用位置（也可拖动右侧边缘）';

  @override
  String get filesPlaces => '常用位置';

  @override
  String get filesQuickGuideShortcuts => '操作引导与快捷键';

  @override
  String get filesSwapPanes => '交换左右栏';

  @override
  String get filesClearClipboard => '清空剪贴板';

  @override
  String get filesMtDualPaneExplorerCopy =>
      'MT 双栏设备文件管理 · 支持左右目录直传复制/移动、语法高亮编辑与媒体预览';

  @override
  String get filesStorage2 => '手机存储';

  @override
  String filesDeviceIsNotReady(Object label) {
    return '设备当前未就绪（$label），连接恢复后可浏览文件。';
  }

  @override
  String filesCopyingItemS(Object length, Object dstDir) {
    return '正在复制 $length 项 → $dstDir';
  }

  @override
  String filesMovingItemS(Object length, Object dstDir) {
    return '正在移动 $length 项 → $dstDir';
  }

  @override
  String filesSourceAndDestinationFoldersAre(Object dstDir) {
    return '左右两栏当前为同一目录（$dstDir），请先切换目标目录。';
  }

  @override
  String filesDownloadFailed(Object e) {
    return '下载失败：$e';
  }

  @override
  String get filesDownloadCancelled => '下载已取消';

  @override
  String filesDownloadedFileSTo(Object done, Object targetDir) {
    return '已批量下载 $done 个文件到 $targetDir';
  }

  @override
  String filesDownloading(Object name) {
    return '正在下载 $name';
  }

  @override
  String filesDownloading2(Object v0, Object length, Object name) {
    return '正在下载 ($v0/$length) $name';
  }

  @override
  String get filesPleaseSelectAtLeastOne => '请至少选择一个文件（暂不支持直接下载整个文件夹）。';

  @override
  String filesDownloaded(Object name, Object bytes) {
    return '下载完成：$name（$bytes）';
  }

  @override
  String filesUploadFailed(Object e) {
    return '上传失败：$e';
  }

  @override
  String get filesUploadCancelled => '上传已取消';

  @override
  String filesUploadedFileSTo(
    Object length,
    Object targetDir,
    Object skippedNote,
  ) {
    return '已上传 $length 个文件到 $targetDir$skippedNote';
  }

  @override
  String filesSkippedFolderS(Object skippedDirs) {
    return '（已跳过 $skippedDirs 个文件夹）';
  }

  @override
  String filesUploading(Object name, Object targetDir) {
    return '正在上传 $name → $targetDir';
  }

  @override
  String filesUploading2(
    Object v0,
    Object length,
    Object name,
    Object targetDir,
  ) {
    return '正在上传 ($v0/$length) $name → $targetDir';
  }

  @override
  String filesCopiedItemSFocusDestination(Object length, Object mod) {
    return '已复制 $length 项，点击目标栏按 $mod+V 即可粘贴。';
  }

  @override
  String filesCutItemSFocusDestination(Object length, Object mod) {
    return '已剪切 $length 项，点击目标栏按 $mod+V 即可移动。';
  }

  @override
  String get filesFolderUploadIsNotSupported => '暂不支持直接拖拽文件夹上传，请拖入文件。';

  @override
  String get filesAFileOperationIsAlready => '当前正在执行文件传输，请等待完成后再拖入。';

  @override
  String get filesPreviewSaveAs => '另存为';

  @override
  String get filesPreviewShowCache => '定位缓存';

  @override
  String get filesPreviewPlayAgain => '再次播放';

  @override
  String get filesPreviewCachedLocallySoReopeningThis =>
      '已缓存到本地临时目录，再次点击可 0 秒直接播放。';

  @override
  String get filesPreviewOpenedInYourSystemVideo => '已调用系统默认播放器打开视频';

  @override
  String get filesPreviewCachingVideoForPlayback => '正在高速缓冲视频以调用系统播放器...';

  @override
  String get filesPreviewOpenWithSystemViewer => '用系统看图器打开';

  @override
  String filesPreviewBuiltInRendererDoesNot(Object ext) {
    return '内置渲染器暂不直接解码 $ext，可直接调用系统默认看图器无损查看。';
  }

  @override
  String filesPreviewImageCachedLocally(Object ext) {
    return '$ext 格式图片已缓存到本地';
  }

  @override
  String get filesPreviewDownload => '下载';

  @override
  String get filesPreviewOpenInSystemApp => '用系统应用打开';

  @override
  String get filesPreviewNext => '下一张 (→)';

  @override
  String get filesPreviewPrevious => '上一张 (←)';

  @override
  String filesPreviewLoadingImage(Object rxBytes, Object totalBytes) {
    return '正在拉取原图（$rxBytes / $totalBytes）...';
  }

  @override
  String get filesPreviewSaveCtrlS => '保存到手机 (Ctrl+S)';

  @override
  String get filesPreviewContentCopied => '内容已复制';

  @override
  String get filesPreviewRevert => '还原';

  @override
  String get filesPreviewFormatJson => '格式化 JSON';

  @override
  String get filesPreviewLargeFile260KbSyntax =>
      '文件较大（>260 KB），已自动切换极速纯文本渲染以保持流畅滚动与编辑。';

  @override
  String get filesPreviewBinaryBytesDetectedEditingIs =>
      '检测到二进制字节内容，已自动锁定为只读预览以防损坏文件。';

  @override
  String get filesPreviewView => '预览';

  @override
  String get filesPreviewEnableWordWrap => '开启自动换行';

  @override
  String get filesPreviewDisableWordWrap => '关闭自动换行（显示行号）';

  @override
  String get filesPreviewSyntaxHighlighting => '切换语法高亮语言';

  @override
  String get filesPreviewLines => '行';

  @override
  String get filesPreviewModified => '未保存';

  @override
  String get filesPreviewDiscard => '放弃修改';

  @override
  String filesPreviewDiscardYourEditsTo(Object name) {
    return '确定放弃对 \"$name\" 的修改吗？';
  }

  @override
  String get filesPreviewUnsavedChanges => '有未保存的修改';

  @override
  String filesPreviewInvalidJson(Object e) {
    return 'JSON 格式无效：$e';
  }

  @override
  String filesPreviewSaveFailed(Object e) {
    return '保存失败：$e';
  }

  @override
  String filesPreviewSavedToDevice(Object name) {
    return '已保存 $name 到手机';
  }

  @override
  String get logcatJumpToBottom => '回到底部';

  @override
  String logcatLatest(Object unseenWhileScrolledUp) {
    return '回到底部 (+$unseenWhileScrolledUp)';
  }

  @override
  String get logcatFullLogLineCopied => '已复制整行日志';

  @override
  String get logcatWaitingForLogcatOutput => '等待 Logcat 日志流...';

  @override
  String get logcatInvalidRegularExpression => '正则表达式语法有误，请修正后查看';

  @override
  String get logcatExportLog => '导出日志';

  @override
  String get logcatClearDeviceLogcatLogcatC => '清空设备缓存 (logcat -c)';

  @override
  String get logcatClearView => '清空面板';

  @override
  String get logcatAutoScroll => '自动滚底';

  @override
  String get logcatWrap => '自动换行';

  @override
  String get logcatPause => '暂停';

  @override
  String get logcatResume => '继续';

  @override
  String get logcatReconnect => '重连流';

  @override
  String logcatLimit(Object maxCapacity) {
    return '上限 $maxCapacity';
  }

  @override
  String logcatLines(Object cap, Object cap1) {
    return '$cap 行（$cap1）';
  }

  @override
  String get logcatAdjustLogcatBufferLineLimit => '调整 Logcat 缓存行上限';

  @override
  String get logcatUseRegex => '启用正则表达式';

  @override
  String get logcatInvalidRegularExpression2 => '正则表达式语法无效';

  @override
  String get logcatFilterByTagOrMessage => '按 Tag 或日志内容搜索...';

  @override
  String get logcatRegexFilter => '正则表达式过滤...';

  @override
  String logcatDeviceIsNotReady(Object label) {
    return '设备当前未就绪（$label），连接恢复后可查看 Logcat。';
  }

  @override
  String get logcatNoLogEntriesToExport => '当前没有可导出的日志';

  @override
  String get logcatClearedDeviceLogcatBuffer => '已清空设备 Logcat 缓冲';

  @override
  String get logcatLockForegroundApp => '一键锁定前台应用';

  @override
  String get logcatClearAppFilter => '清除应用过滤';

  @override
  String get logcatAllAppsPickByName => '全部应用（点击按名称/包名筛选）...';

  @override
  String get logcatClickToSelectAnApp => '点击选择应用（支持按应用名或包名搜索）';

  @override
  String get logcatOffline => ' · 未运行';

  @override
  String logcatTrackingPackage(Object pkg) {
    return '已锁定跟踪包名：$pkg';
  }

  @override
  String logcatTracking(Object shownName, Object pkg) {
    return '已锁定跟踪：$shownName（$pkg）';
  }

  @override
  String get logcatNoForegroundAppDetected => '未检测到前台应用包名';

  @override
  String get logcatCopyAll => '复制全部';

  @override
  String logcatCopiedLines(Object length) {
    return '已复制全部 $length 行上下文';
  }

  @override
  String logcatLogContextLinesFreeMulti(Object length) {
    return '日志上下文（共 $length 行 · 支持自由跨行划选）';
  }

  @override
  String get logcatInspectContext40Lines => '展开上下文（±40 行）';

  @override
  String logcatFilterByTag(Object tag) {
    return '按 Tag「$tag」过滤';
  }

  @override
  String get logcatCopyFullLine => '复制整行';

  @override
  String get logcatCopySelectionCtrlC => '复制选中内容 (Ctrl+C)';

  @override
  String get logcatSelectionCopied => '已复制选中内容';

  @override
  String logcatCopiedSelectedLines(Object lineCount) {
    return '已复制选中的 $lineCount 行日志';
  }

  @override
  String get logcatPickerSys => '系统';

  @override
  String get logcatPickerFg => '前台';

  @override
  String logcatPickerIndexingAppNames(Object hydrateDone, Object hydrateTotal) {
    return '正在缓存应用名称以支持中文/名称搜索（$hydrateDone/$hydrateTotal）...';
  }

  @override
  String logcatPickerTrackCustomPackageProcess(Object query) {
    return '直接按自定义包名/进程追踪：「$query」';
  }

  @override
  String logcatPickerTrackDirectly(Object query) {
    return '直接追踪进程「$query」';
  }

  @override
  String get logcatPickerSearchAllApps => '在全部应用中查找';

  @override
  String get logcatPickerNoMatchingApps => '未找到匹配的应用';

  @override
  String logcatPickerNoMatchInCurrentTab(Object allCount) {
    return '当前分类无匹配，可切换到「全部 ($allCount)」查看';
  }

  @override
  String get logcatPickerLoadingInstalledApps => '正在读取设备应用列表...';

  @override
  String get logcatPickerForeground => '当前前台：';

  @override
  String get logcatPickerAllApps => '不过滤';

  @override
  String logcatPickerAll(Object allCount) {
    return '全部 ($allCount)';
  }

  @override
  String logcatPickerRunning(Object runningCount) {
    return '运行中 ($runningCount)';
  }

  @override
  String logcatPickerUser(Object userCount) {
    return '用户应用 ($userCount)';
  }

  @override
  String get logcatPickerSearchAppNameOrPackage => '输入应用名或包名搜索（回车选中首项）...';

  @override
  String get logcatPickerRefreshAppList => '刷新应用与运行状态';

  @override
  String get logcatPickerSearchByAppDisplayName => '支持按应用名称或包名检索 · 正在运行的应用置顶显示';

  @override
  String get logcatPickerFilterLogcatByApp => '选择要过滤的应用';

  @override
  String get mirrorGuideChangesToMouseMappingApply => '修改鼠标映射模式将在下次启动投屏时生效。';

  @override
  String get mirrorGuideChineseCjkTypingTipUhid =>
      '中文打字与布局测试提示：默认已启用「UHID 实体键盘」模式。Windows 下点击投屏窗口会自动把电脑输入法切为英文防止外部中文输入法抢键，按键直达手机由手机输入法打中/英文（按 Alt+K 可设置手机实体键盘布局）；如需弹出手机屏幕虚拟键盘测试 adjustResize / imePadding 布局变化，直接在投屏配置面板打开「保留手机虚拟键盘」即可实时生效，无需重启投屏。';

  @override
  String get mirrorGuideClickTheMoonButtonOr =>
      '点右侧栏月亮按钮或按 Alt+O 只关手机物理屏幕，电脑画面继续流畅操控，按 Alt+Shift+O 点亮。';

  @override
  String get mirrorGuideScreenOffMirroring => '一键熄屏省电投屏';

  @override
  String get mirrorGuidePushWindowToScreenTop =>
      '把投屏窗口推到屏幕最上方松手即可自动收起，鼠标碰顶边丝滑滑出，往下拖解除。';

  @override
  String get mirrorGuideTopEdgeAutoHide => '拖至屏幕顶边自动隐藏';

  @override
  String get mirrorGuideGamePassthrough => '游戏透传';

  @override
  String get mirrorGuide3ButtonMRecents => '三键（中键多任务）';

  @override
  String get mirrorGuideStandard => '标准模式';

  @override
  String get mirrorGuideNativeScrcpyMouseKeyboardShortcuts =>
      '原生 scrcpy 键鼠映射 + 窗口交互技巧，零延迟更跟手';

  @override
  String get mirrorGuidePhysicalKeyboardSettings => '手机实体键盘设置';

  @override
  String get mirrorGuideRecentsAppSwitch => '多任务切换（无侧键单手神器）';

  @override
  String get mirrorPanel30sBuffer => '30s 回放缓存';

  @override
  String get mirrorPanelKeepALowOverhead30s =>
      '开启低开销 30s 环形缓存录屏（分段循环仅留近 30 秒），遇到偶现 Bug 一键回溯导出视频与日志';

  @override
  String get mirrorPanelStop30sTimeMachineRolling => '关闭 30s 环形缓存录屏';

  @override
  String mirrorPanelSave30sS(Object secs) {
    return '保存近 30s (${secs}s)';
  }

  @override
  String get mirrorPanelSaving30s => '导出近 30s...';

  @override
  String get mirrorPanelSaveTheLast30sRolling =>
      '立即导出最近约 30s 的操作视频与同步 Logcat 日志';

  @override
  String mirrorPanelOpenedPhysicalKeyboardSettingsOn(Object displayName) {
    return '已在 $displayName 打开「实体键盘」设置。';
  }

  @override
  String get mirrorPanelPhoneKeyboardSettings => '打开实体键盘设置';

  @override
  String get mirrorPanelPhoneKeyboardSettings2 => '手机实体键盘设置';

  @override
  String get mirrorPanelOpenAndroidPhysicalKeyboardSettings =>
      '打开手机「实体键盘」设置，配置 UHID 实体键盘的中文/英文输入法（投屏窗口内按 Alt+K 也可直达）。';

  @override
  String get mirrorPanelForceSoftKeyboard => '强制保留手机虚拟键盘';

  @override
  String get mirrorPanelForceAndroidToShowThe =>
      '强制开启手机屏幕完整虚拟键盘（保留真实键盘高度，避免变成小条浮动拼音，方便测试 adjustResize / imePadding 布局变化）；退出投屏自动还原手机原设置。';

  @override
  String get mirrorPanelPreferTextInput => '优先文本注入';

  @override
  String get mirrorPanelAoaHardwareUsb => 'AOA 硬件键盘（仅 USB）';

  @override
  String get mirrorPanelSdkInjectCompat => 'SDK 注入（兼容模式）';

  @override
  String get mirrorPanelUhidPhysicalRecommended => 'UHID 实体键盘（推荐）';

  @override
  String get mirrorPanelKeyboardInput => '键盘输入模式';

  @override
  String mirrorPanelSavedSClipLogcat(
    Object estimatedDurationSeconds,
    Object outputDir,
  ) {
    return '已导出最近约 ${estimatedDurationSeconds}s 操作视频与同步日志：$outputDir';
  }

  @override
  String get mirrorPanelSaveLast30s => '保存近 30s';

  @override
  String get mirrorPanel30sTimeMachineRollingBuffer =>
      '已开启 30s 时光机环形缓存录屏，随时点击「保存近 30s」即可回溯导出';

  @override
  String get mirrorPanelStopped30sRollingBufferAnd => '已停止 30s 环形缓存录屏并清理临时切片';

  @override
  String get mirrorPanel30sTimeMachineBuffer => '30s 环形缓存录屏';

  @override
  String get mirrorPanelSoftKeyboardToggle => '切换手机虚拟键盘';

  @override
  String get mirrorPanelOnScreenSoftKeyboardHidden =>
      '已关闭：实体键盘模式下收起手机虚拟键盘以腾出画面空间（实时生效）。';

  @override
  String get mirrorPanelOnScreenSoftKeyboardForced =>
      '已开启：强制保留手机完整虚拟键盘高度（方便测试布局，实时生效）。';

  @override
  String get bridgeDialogUninstallPlugin => '卸载插件';

  @override
  String get bridgeDialogOpenPluginsFolder => '打开插件目录';

  @override
  String get bridgeDialogRunning => '运行中';

  @override
  String bridgeDialogInstalledV(Object installedVersion) {
    return '已安装 v$installedVersion';
  }

  @override
  String get bridgeDialogDisabledInIde => '已在 AS 中禁用';

  @override
  String get bridgeDialogAfterRestartingAndroidStudioThis =>
      '重启 Android Studio 后约 3 秒内自动连接本地 Bridge，底部状态栏会点亮「AS: 工程名 (分支)」。';

  @override
  String get bridgeDialogConnectedSwitchBetweenMultipleAndroid =>
      '已完成双向握手！切换不同 Android Studio 工程窗口时会自动跟随同步。';

  @override
  String get bridgeDialogRestartAndroidStudioToAuto =>
      '重启 Android Studio，零配置自动握手';

  @override
  String get bridgeDialogSelectAll => '全选版本';

  @override
  String get bridgeDialogDeselectAll => '取消全选';

  @override
  String bridgeDialogOneClickInstallToAndroid(Object length) {
    return '一键安装到所选 Android Studio ($length)';
  }

  @override
  String bridgeDialogReinstallRepair(Object length) {
    return '重新安装 / 修复所选 ($length)';
  }

  @override
  String get bridgeDialogExtractsFscrcpyAndroidStudioCompanion =>
      '自动解压并写入所选 Android Studio 的 plugins 目录，等同于手动 Install Plugin from Disk。';

  @override
  String get bridgeDialogOneClickInstall => '一键写入插件目录';

  @override
  String get bridgeDialogNoStandardAndroidStudioConfig =>
      '未在默认目录探测到 Android Studio 配置文件夹（可能尚未首次运行或使用了便携/自定义目录）。\n点击下方「导出插件 ZIP」，然后在 Android Studio 打开 Settings -> Plugins -> 齿轮图标 -> Install Plugin from Disk... 选中导入即可。';

  @override
  String get bridgeDialogSelectTargetIdeVersionS =>
      '勾选需要安装的目标版本（内置 87 KB 轻量插件包，离线秒装、零额外依赖）。';

  @override
  String get bridgeDialogDetectedLocalAndroidStudio => '自动探测本机 Android Studio';

  @override
  String get bridgeDialogAttachDebugger => '一键附加调试器';

  @override
  String get bridgeDialogPsiJumpToSource => '多项目 PSI 跳源码';

  @override
  String get bridgeDialogGutterActivityDeeplink => '代码行旁拉起页面';

  @override
  String get bridgeDialog1ClickMirror => '工具栏一键高帧投屏';

  @override
  String bridgeDialogAlignedWithAndroidStudioAdb(Object studioAdb) {
    return '已一键对齐 AS 推送的 ADB：$studioAdb';
  }

  @override
  String bridgeDialogOpenProjects(Object length) {
    return '已同步的打开工程（$length 个）';
  }

  @override
  String get bridgeDialogExportPluginZip => '导出插件 ZIP';

  @override
  String get bridgeDialogPluginInstallationMultiIdeManagement =>
      '插件安装管理（安装到其他 AS 版本 / 升级 / 导出 ZIP）';

  @override
  String get bridgeDialogRescanAndroidStudio => '重新扫描本机 Android Studio';

  @override
  String bridgeDialogConnectedToWs1270(
    Object ideName,
    Object ideVersion,
    Object port,
  ) {
    return '已连接 $ideName $ideVersion · 本地端口 $port';
  }

  @override
  String get bridgeDialogAndroidStudioCompanion => 'Android Studio 插件双向联动';

  @override
  String bridgeDialogExportFailed(Object e) {
    return '导出插件 ZIP 失败：$e';
  }

  @override
  String bridgeDialogExportedPluginZipToIn(Object path) {
    return '已导出插件包至 $path。在 Android Studio 打开 Settings -> Plugins -> 齿轮图标 -> Install Plugin from Disk... 选中该 ZIP 即可安装。';
  }

  @override
  String bridgeDialogCannotUninstallWhileIsRunning(Object displayName) {
    return '$displayName 正在运行并锁定插件文件，请先关闭 Android Studio 后再卸载。';
  }

  @override
  String bridgeDialogRemovedPluginFromRestartAndroid(Object displayName) {
    return '已从 $displayName 卸载插件，重启 Android Studio 后生效。';
  }

  @override
  String bridgeDialogOneClickInstallFailed(Object e) {
    return '一键安装失败：$e';
  }

  @override
  String get bridgeDialogCouldNotOverwritePluginWhile =>
      '旧版插件文件正被运行中的 Android Studio 占用，请先关闭 Android Studio 后再点击安装，或点击「导出插件 ZIP」手动覆盖安装。';

  @override
  String get diagUnauthorizedTitle => '设备未完成 USB 调试授权';

  @override
  String get diagUnauthorizedSuggestion => '请在手机屏幕上点击“允许 USB 调试”后重新启动投屏。';

  @override
  String get diagDeviceNotFoundTitle => '未找到目标 ADB 设备';

  @override
  String get diagDeviceNotFoundSuggestion => '设备可能已断开连接，请检查数据线或无线连接状态。';

  @override
  String get diagCodecUnsupportedTitle => '设备视频编码器不支持当前参数';

  @override
  String get diagCodecUnsupportedSuggestion =>
      '部分机型不支持 H.265/AV1 或过高分辨率，建议一键切换为 H.264 并降低最大尺寸重试。';

  @override
  String get diagAudioFailedTitle => '音频转发初始化失败';

  @override
  String get diagAudioFailedSuggestion =>
      'Android 10 及以下或部分 ROM 不支持原生音频转发，建议关闭音频转发后重试。';

  @override
  String get diagReverseFailedTitle => 'ADB 反向隧道建立失败';

  @override
  String get diagReverseFailedSuggestion =>
      '可能是本地端口冲突或设备不支持 adb reverse，建议开启 --force-adb-forward 重试。';

  @override
  String get diagKeyboardInitFailedTitle => '物理键盘模拟初始化失败';

  @override
  String get diagKeyboardInitFailedSuggestion =>
      '当前设备内核不支持 UHID 或无线模式不支持 AOA 键盘，建议一键切换为 SDK 键盘注入模式重试。';

  @override
  String get accentCobalt => '钴蓝';

  @override
  String get accentEmerald => '翡翠绿';

  @override
  String get accentIndigo => '靛青紫';

  @override
  String get accentCyan => '极光青';

  @override
  String get accentAmber => '琥珀橙';

  @override
  String get accentRose => '玫瑰红';

  @override
  String get accentSlate => '石墨灰';

  @override
  String wirelessFoundPairingService(String address) {
    return '发现配对服务 $address，正在执行 TLS 配对...';
  }

  @override
  String get wirelessPairedWaitingConnect => '配对成功！正在发现无线调试连接端口...';

  @override
  String wirelessPairingFailed(String detail) {
    return '配对未成功：$detail';
  }

  @override
  String wirelessConnectedTarget(String target) {
    return '已连接设备：$target';
  }

  @override
  String get wirelessEnterIpPort => '请输入设备的 IP:Port（例如 192.168.1.25:5555）';

  @override
  String get wirelessConnectionRequestSent => '已发送连接请求';

  @override
  String get wirelessEnterPairIpAndCode => '请输入配对 IP:端口 与 6 位配对码';

  @override
  String get wirelessPairFailedVerify => '配对失败，请确认配对码和端口未过期';

  @override
  String wirelessPairedAndConnected(String detail) {
    return '配对并连接成功：$detail';
  }

  @override
  String get wirelessPairedManualConnectHint =>
      '配对成功！如未自动上线，请在“IP 直连”中输入无线调试主端口连接。';

  @override
  String get mirrorToastDropBusy => '正在处理上一组拖入文件，请稍候...';

  @override
  String get mirrorToastDropEmpty => '未检测到可安装的 APK 或可传输的文件';

  @override
  String mirrorToastSendingInit(String label) {
    return '正在传输 $label (0%)...';
  }

  @override
  String mirrorToastSendingProgress(String label, int pct, String speedEta) {
    return '正在传输 $label · $pct%$speedEta';
  }

  @override
  String mirrorToastVerifyingInstall(String label) {
    return '正在校验并安装 $label（如手机弹窗请点击允许）...';
  }

  @override
  String mirrorToastStreamingInit(String label) {
    return '正在推送 $label (0%)...';
  }

  @override
  String mirrorToastStreamingProgress(String label, int pct, String speedEta) {
    return '正在推送 $label · $pct%$speedEta';
  }

  @override
  String mirrorToastSplitApks(int count) {
    return '$count 个 Split APKs';
  }

  @override
  String mirrorToastInstalledApks(int count) {
    return '已安装 $count 个 APK';
  }

  @override
  String mirrorToastSentFiles(int count) {
    return '已传输 $count 个文件到 /sdcard/Download';
  }

  @override
  String mirrorToastFailedItems(int count, String firstError) {
    return '$count 项失败（$firstError）';
  }

  @override
  String get mirrorToastDone => '✓ 完成';

  @override
  String mirrorToastEta(String eta) {
    return '剩余 $eta';
  }

  @override
  String mirrorToastInstallingApk(String name) {
    return '正在安装 $name...';
  }

  @override
  String get mirrorToastApkInstalled => '✓ APK 安装成功';

  @override
  String mirrorToastSendingFile(String name) {
    return '正在传输 $name...';
  }

  @override
  String get mirrorToastFilePushed => '✓ 文件已传输到手机';

  @override
  String mirrorToastTransferFailed(String detail) {
    return '✕ 传输/安装失败：$detail';
  }

  @override
  String recordToastSaved(String fileName) {
    return '录屏已保存: $fileName';
  }

  @override
  String recordToastFailed(String error) {
    return '录屏失败: $error';
  }

  @override
  String get recordErrTooShort => '录屏时间过短，尚未捕获到视频帧';

  @override
  String recordErrAbnormalExit(int exitCode) {
    return 'scrcpy 录屏异常退出 (exitCode=$exitCode)';
  }

  @override
  String timeMachineToastSaved(String packageName) {
    return '时光机已保存崩溃现场: $packageName';
  }

  @override
  String shellJumpedInAs(String project) {
    return '已在 Android Studio 定位源码（$project）';
  }

  @override
  String get shellJumpedInAsSimple => '已在 Android Studio 定位源码';

  @override
  String shellNewVersionAvailable(String version) {
    return '发现新版本 fScrcpy v$version（支持免安装原地更新）';
  }

  @override
  String shellNewVersionBetaAvailable(String version) {
    return '发现新版本 fScrcpy v$version（预览版）（支持免安装原地更新）';
  }

  @override
  String shellDropInstallOrSendTo(String deviceName) {
    return '松手安装 APK 或传输文件到 $deviceName';
  }

  @override
  String get appsBatchInstallRecommended => '逐个批量安装（推荐）';

  @override
  String get appsBatchInstallIndependent => '逐个批量安装';

  @override
  String get appsSplitApksRecommended => 'Split APKs 合并安装（推荐）';

  @override
  String get appsSplitApksSingleApp => 'Split APKs 合并安装';

  @override
  String appsSkippedProtectedPermissions(String permissions) {
    return '部分系统受限权限无法修改：$permissions';
  }

  @override
  String bridgeInstalledSuccess(String version, String names) {
    return '已成功安装 v$version 到 $names。请重启 Android Studio，重启后即可零配置自动握手！';
  }

  @override
  String bridgeInstalledSuccessReEnabled(String version, String names) {
    return '已成功安装 v$version 到 $names（并已自动解除禁用状态）。请重启 Android Studio，重启后即可零配置自动握手！';
  }

  @override
  String bridgeInstalledPartialLocked(int okCount, int totalCount) {
    return '已安装 $okCount/$totalCount 个版本。部分版本正在运行并锁定了旧版插件 JAR，请先关闭 Android Studio 后重试，或使用「导出插件 ZIP」。';
  }

  @override
  String bridgeInstalledPartialError(
    int okCount,
    int totalCount,
    String error,
  ) {
    return '已安装 $okCount/$totalCount 个版本。$error';
  }

  @override
  String bridgeLocalReady(String port) {
    return '本地 Bridge 已就绪（127.0.0.1:$port）';
  }

  @override
  String bridgeLocalReadyWithBundled(String port, String version) {
    return '本地 Bridge 已就绪（127.0.0.1:$port）· 内置插件 v$version';
  }

  @override
  String bridgeAlignAsAdb(String name) {
    return '一键对齐 AS 推送的 SDK ADB ($name)';
  }

  @override
  String bridgeUpdateAvailableOld(String version) {
    return '可升级（当前 $version）';
  }

  @override
  String get bridgeOldVersionFallback => '旧版';

  @override
  String filesPaneSelectAllShortcut(String shortcut) {
    return '全选当前栏 ($shortcut)';
  }

  @override
  String filesPaneDropCutMoveTo(int count, String paneName) {
    return '拖到这里剪切移动 $count 项到 $paneName';
  }

  @override
  String get filesBookmarkStorage => '内部存储';

  @override
  String get filesBookmarkDownload => '下载';

  @override
  String get filesBookmarkDcim => '相册';

  @override
  String get filesBookmarkPictures => '图片';

  @override
  String get filesBookmarkDocuments => '文档';

  @override
  String get filesBookmarkAppData => '应用数据';

  @override
  String get filesBookmarkLocalTmp => '临时目录';

  @override
  String filesCannotMoveIntoSelf(String name) {
    return '不能将文件夹 \"$name\" 移动到其自身子目录中。';
  }

  @override
  String filesCannotCopyIntoSelf(String name) {
    return '不能将文件夹 \"$name\" 复制到其自身子目录中。';
  }

  @override
  String filesMovedPartial(int okCount, int totalCount, String error) {
    return '已移动 $okCount/$totalCount 项，部分失败：$error';
  }

  @override
  String filesCopiedPartial(int okCount, int totalCount, String error) {
    return '已复制 $okCount/$totalCount 项，部分失败：$error';
  }

  @override
  String filesMovedItemsTo(int count, String dstDir) {
    return '已移动 $count 项到 $dstDir';
  }

  @override
  String filesCopiedItemsTo(int count, String dstDir) {
    return '已复制 $count 项到 $dstDir';
  }

  @override
  String filesPasteMoveToLeft(int count) {
    return '粘贴移动 $count项→左';
  }

  @override
  String filesPasteMoveToRight(int count) {
    return '粘贴移动 $count项→右';
  }

  @override
  String filesPasteCopyToLeft(int count) {
    return '粘贴 $count项→左';
  }

  @override
  String filesPasteCopyToRight(int count) {
    return '粘贴 $count项→右';
  }

  @override
  String filesActiveLeftSummary(int folders, int files) {
    return '当前激活（左栏）：$folders 个文件夹 · $files 个文件';
  }

  @override
  String filesActiveRightSummary(int folders, int files) {
    return '当前激活（右栏）：$folders 个文件夹 · $files 个文件';
  }

  @override
  String filesGuideShortcutsFullMac(String mod) {
    return '支持 $mod+单击 离散加选、Shift+单击 范围多选、$mod+A 全选、Delete（或 Cmd+Backspace）安全二次确认删除及 Esc 取消。';
  }

  @override
  String filesGuideShortcutsFull(String mod) {
    return '支持 $mod+单击 离散加选、Shift+单击 范围多选、$mod+A 全选、Delete 安全二次确认删除及 Esc 取消。';
  }

  @override
  String logcatExportedLines(String count) {
    return '已导出 $count 条日志';
  }

  @override
  String get logcatOpenContextTooltip => '展开上下文（±40 行）';

  @override
  String logcatFilterByTagTooltip(String tag) {
    return '按 Tag「$tag」过滤';
  }

  @override
  String get logcatCopyFullLineTooltip => '复制整行';

  @override
  String settingsNewVersionAvailable(String version) {
    return '发现新版本：v$version';
  }

  @override
  String settingsNewVersionPrerelease(String version) {
    return '发现新版本：v$version（预览版）';
  }

  @override
  String get settingsMouseStandard => '标准模式（推荐）';

  @override
  String get settingsMouseThreeButton => '三键（中键多任务）';

  @override
  String get settingsMouseGamePassthrough => '游戏透传';

  @override
  String get settingsShortcutsKeyboardDesc => '投屏窗口获得焦点时直接生效的常用键盘快捷键。';

  @override
  String toolsOpenedInAs(String project) {
    return '已在 Android Studio 打开源码（$project）';
  }

  @override
  String get toolsOpenedInAsSimple => '已在 Android Studio 打开源码';

  @override
  String get toolsProbeTopActivity => '前台 Activity';

  @override
  String get toolsProbeDisplayDpi => '屏幕分辨率 / DPI';

  @override
  String get toolsProbeWlanIp => 'WLAN IP';

  @override
  String get toolsProbeBatteryInfo => '电池状态';

  @override
  String get toolsSampleTestPhone => '测试手机号';

  @override
  String get toolsSampleOtpCode => '验证码';

  @override
  String get toolsSampleChineseText => '中文测试文本';

  @override
  String toolsSnippetAccountLabel(String name) {
    return '$name·账号';
  }

  @override
  String toolsSnippetPasswordLabel(String name) {
    return '$name·密码';
  }

  @override
  String get mirrorToastScreenshotSavedCopied => '截图已保存并复制到剪贴板';

  @override
  String get mirrorToastScreenshotSaved => '截图已保存';

  @override
  String get mirrorToastRecordingStarted => '开始录屏...';

  @override
  String get mirrorToastScreenOff => '已熄屏投屏（Alt+Shift+O 亮屏）';

  @override
  String get mirrorToastScreenOn => '已点亮手机屏幕';

  @override
  String mirrorToastActionFailed(String error) {
    return '操作失败: $error';
  }

  @override
  String get iosNavTitle => 'iOS / iPadOS';

  @override
  String get iosNavSubtitleDefault => 'AirPlay 2 投屏 + WDA 操控';

  @override
  String get iosNavSubtitleMirroring => 'AirPlay 投屏中';

  @override
  String get iosNavSubtitleListening => 'AirPlay 等待连接...';

  @override
  String get iosNavSubtitleControlled => 'WDA 操控已连接';

  @override
  String get iosWorkspaceTitle => 'iOS / iPadOS 投屏与操控工作台';

  @override
  String get iosWorkspaceSubtitle =>
      '与 Android 完全解耦：AirPlay 2 零门槛高清无线投屏 + 纯软件 WebDriverAgent (WDA) 精准键鼠操控。';

  @override
  String get iosRefreshEnv => '刷新环境';

  @override
  String get iosAirPlayCardTitle => 'AirPlay 2 无线投屏（开箱即用）';

  @override
  String get iosAirPlayCardDesc =>
      '无需数据线、无需签名与越狱，通过 UxPlay 为 iPhone 和 iPad 提供 60fps 高清画面与音频同步。';

  @override
  String get iosAirPlayStart => '启动 AirPlay 接收端';

  @override
  String get iosAirPlayStop => '停止接收端';

  @override
  String get iosAirPlayStatusStopped => '未启动';

  @override
  String get iosAirPlayStatusStarting => '启动中...';

  @override
  String get iosAirPlayStatusListening => '等待 iPhone / iPad 镜像连接';

  @override
  String get iosAirPlayStatusMirroring => '正在投屏';

  @override
  String get iosAirPlayStatusError => '异常';

  @override
  String iosEnvUxPlayReady(String source) {
    return 'UxPlay 已就绪（$source）';
  }

  @override
  String get iosEnvUxPlayMissing => '未检测到 UxPlay';

  @override
  String get iosEnvUxPlayMissingHint =>
      '请安装 UxPlay（Windows 可用 uxplay-windows / MSYS2；macOS 执行 brew install uxplay；Linux 执行 apt install uxplay），或点击下方手动指定 uxplay 可执行文件。';

  @override
  String get iosEnvBrowseUxPlay => '选择 uxplay';

  @override
  String get iosEnvClearUxPlay => '重置';

  @override
  String get iosEnvBonjourNative => 'mDNS：macOS 原生支持';

  @override
  String get iosEnvBonjourRunning => 'Bonjour 服务：运行中';

  @override
  String get iosEnvBonjourStopped => 'Bonjour 服务：未启动';

  @override
  String get iosEnvBonjourMissing => 'Bonjour：未安装（Windows AirPlay 发现必需）';

  @override
  String iosEnvUsbBridgeReady(String tool) {
    return 'USB 转发工具：$tool';
  }

  @override
  String get iosEnvUsbBridgeMissing => 'USB 转发：未安装（仍可直连局域网 WDA）';

  @override
  String get iosReceiverNameLabel => 'AirPlay 接收端名称';

  @override
  String get iosResolutionLabel => '最大分辨率';

  @override
  String get iosFpsLabel => '帧率';

  @override
  String get iosAudioToggle => '同步转发设备音频';

  @override
  String get iosLowLatencyToggle => '低延迟模式';

  @override
  String get iosPinToggle => '启用 4 位 PIN 码保护';

  @override
  String get iosPinCodeHint => '4 位数字（留空随机生成）';

  @override
  String iosActivePinBanner(String pin) {
    return '当前投屏 PIN 码：$pin';
  }

  @override
  String iosConnectedDeviceLabel(String name) {
    return '已连接设备：$name';
  }

  @override
  String get iosAirPlayGuideTitle => '连接步骤（iPhone 与 iPad 通用）';

  @override
  String iosAirPlayGuideSteps(String name) {
    return '1. 确保电脑与 iPhone / iPad 处于同一局域网 Wi-Fi。\n2. 点击上方「启动 AirPlay 接收端」。\n3. 在 iPhone / iPad 下拉控制中心 → 点击「屏幕镜像」→ 选择「$name」即可投屏。';
  }

  @override
  String get iosAirPlayConsoleTitle => 'AirPlay 接收端日志';

  @override
  String get iosWdaCardTitle => '纯软件键鼠操控（WebDriverAgent）';

  @override
  String get iosWdaCardDesc =>
      '无需额外蓝牙硬件，支持 iOS / iPadOS 像素级点击、长按、拖拽滑动、滚轮、键盘打字与物理快捷键。';

  @override
  String get iosWdaEndpointLabel => 'WDA 服务地址';

  @override
  String get iosWdaMjpegPortLabel => 'MJPEG 端口';

  @override
  String get iosWdaAutoForwardUsb => '自动 USB 端口转发（8100 / 9100）';

  @override
  String get iosWdaConnect => '连接 WDA 操控';

  @override
  String get iosWdaConnecting => '连接中...';

  @override
  String get iosWdaDisconnect => '断开操控';

  @override
  String get iosWdaStatusConnected => 'WDA 已连接';

  @override
  String get iosWdaStatusDisconnected => '未连接';

  @override
  String get iosWdaTransportMjpeg => '实时 MJPEG 流';

  @override
  String get iosWdaTransportPoll => '截帧同步画面';

  @override
  String get iosWdaUsbForwardedBadge => 'USB 隧道';

  @override
  String get iosWdaCanvasEmptyTitle => 'iOS / iPadOS 交互式实时操控画布';

  @override
  String get iosWdaCanvasEmptyHint =>
      '点击上方「连接 WDA 操控」后，即可在此画布上直接对 iPhone / iPad 进行点击、长按、拖拽滑动、滚轮翻页和键盘打字。\n提示：搭配左侧 AirPlay 2 可同时获得 60fps 原生音画 + WDA 精准操控！';

  @override
  String get iosWdaCanvasInteractionHint =>
      '单击 = 点按 · 长按 = 触发菜单 · 拖拽 = 滑动 · 滚轮 = 上下滚动';

  @override
  String get iosWdaActionHome => '主页';

  @override
  String get iosWdaActionLock => '锁屏';

  @override
  String get iosWdaActionUnlock => '唤醒';

  @override
  String get iosWdaActionVolDown => '音量 -';

  @override
  String get iosWdaActionVolUp => '音量 +';

  @override
  String get iosWdaActionRefreshSize => '同步横竖屏';

  @override
  String get iosWdaActionScreenshot => '截图';

  @override
  String iosWdaScreenshotSaved(String path) {
    return 'iOS 截图已保存：$path';
  }

  @override
  String get iosWdaTypeHint => '输入文本发送到 iPhone / iPad（支持中英文直接输入）...';

  @override
  String get iosWdaSendTextBtn => '发送';

  @override
  String get iosWdaSetupGuideTitle => '如何启用 WDA 操控（首次配置说明）';

  @override
  String get iosWdaSetupGuideBody =>
      '1. 在 iPhone / iPad 开启「开发者模式」（设置 → 隐私与安全性 → 开发者模式）。\n2. 在设备上安装并启动 Appium WebDriverAgent (WDA)。\n3. 通过 USB 连接（本机已安装 iproxy / pymobiledevice3 / go-ios 时将自动转发到 127.0.0.1:8100），或直接填写手机局域网 WDA 地址。';

  @override
  String get iosTabAirPlay => 'iPhone / iPad';

  @override
  String get iosDownloadUxPlay => '一键下载 UxPlay';

  @override
  String get iosInstallUxPlayBrew => '通过 Homebrew 安装';

  @override
  String get iosImportUxPlayZip => '导入离线 ZIP';

  @override
  String get iosRuntimeCardTitle => 'iOS / iPadOS AirPlay 运行时（UxPlay）';

  @override
  String get iosRuntimeCardDesc =>
      'Windows 发行版已内置，也支持随时在线一键下载或导入离线 ZIP（优先级：自定义 → 应用托管 → 内置 → 系统 PATH）。';

  @override
  String get iosAirPlayListeningTileTitle => 'AirPlay 等待投屏';

  @override
  String iosAirPlayListeningTileSubtitle(String name) {
    return '屏幕镜像选择「$name」';
  }

  @override
  String get iosSourceBundled => '应用内置';

  @override
  String get iosSourceManaged => '已下载托管';

  @override
  String get iosSourceCustom => '自定义';

  @override
  String get iosOpenIosPanel => '打开操控面板';

  @override
  String get iosOnboardingBtn => '投屏 iPhone / iPad';

  @override
  String get iosOnboardingCardTitle => '支持 iOS / iPadOS 投屏与操控';

  @override
  String get iosOnboardingCardSubtitle =>
      '零签名 AirPlay 2 高清音画投屏 + 纯软件 WDA 键鼠精准操控；插上 USB 或开启 AirPlay 后自动出现在左侧设备列表。';

  @override
  String get guideBtnTooltip => '快速上手与功能引导';

  @override
  String get guideDialogTitle => 'fScrcpy 功能引导与快速上手';

  @override
  String get guideDialogSubtitle =>
      '随时回顾核心功能并一键直达 Android、iOS / iPadOS、Android Studio 插件与双栏文件管理引导。';

  @override
  String get guideAndroidTitle => 'Android 投屏与无线调试';

  @override
  String get guideAndroidDesc =>
      '插上 USB 或使用 Android 11+ 扫码/配对码直连；双击左侧任意设备即享高帧投屏、UHID 键盘输入与伴生工具栏。';

  @override
  String get guideAndroidShortcutsBtn => '投屏快捷键';

  @override
  String get guideIosSettingsBtn => 'iOS 设置';

  @override
  String get guideFilesTitle => '双栏文件管理、Logcat 与崩溃时光机';

  @override
  String get guideFilesDesc =>
      '支持双栏框选与跨栏拖拽互传、按应用名搜索的 60fps Logcat、30s 环形录屏与崩溃现场自动取证打包。';

  @override
  String get guideFilesBtn => '文件管理引导';
}

/// The translations for Chinese, using the Han script (`zh_Hant`).
class AppLocalizationsZhHant extends AppLocalizationsZh {
  AppLocalizationsZhHant() : super('zh_Hant');

  @override
  String get coreOpenFolder => '開啟資料夾';

  @override
  String coreTimeMachineSavedCrashFor(Object pkg, Object activityCount) {
    return '時光機已自動儲存 $pkg 崩潰現場（含 $activityCount 筆 Activity 軌跡）';
  }

  @override
  String coreCrashTimeMachineActiveOn(Object watchedDevices) {
    return '崩潰時光機正在守護 $watchedDevices 台線上裝置（點擊前往設定）';
  }

  @override
  String coreTimeMachineActiveDeviceS(
    Object watchedDevices,
    Object latestPackage,
  ) {
    return '時光機守護中（$watchedDevices 台裝置）· 最近捕獲: $latestPackage（點擊開啟現場資料夾）';
  }

  @override
  String get coreTimeMachine => '時光機守護';

  @override
  String coreTimeMachine2(Object capturedCount) {
    return '時光機 ($capturedCount)';
  }

  @override
  String get coreFiltersOutUnrelatedBackgroundSystem =>
      '自動過濾無關的背景系統／廠商服務雜訊，僅在目前操作的前景應用程式崩潰時觸發記錄。';

  @override
  String get coreActiveForegroundApplicationOnly => '僅記錄目前前景應用程式崩潰（推薦）';

  @override
  String get coreEnableAutomaticCrashRecording => '開啟崩潰時光機（應用程式崩潰時自動留檔）';

  @override
  String get coreContinuouslyRecordsActivityLifecycleTrails =>
      '透過 ADB Server 通道以低負擔持續記錄 Activity 生命週期軌跡；當應用程式崩潰或發生 ANR 時，自動將完整異常堆疊、詳細 Activity 流轉記錄、Task/Fragment 任務堆疊現場、Logcat 及崩潰瞬間截圖打包儲存至截圖同資料夾中。';

  @override
  String get coreCrashTimeMachine => '崩潰時光機（自動黑盒子）';

  @override
  String get coreAutoReconnectWithin20sAfter => '意外斷線後 20 秒內自動恢復畫面投射';

  @override
  String get coreAutomaticallyRelaunchMirroringIfA =>
      '當 USB 連接線鬆動或無線連線意外中斷時，若同一裝置在 20 秒內重新上線，將自動恢復投射視窗（手動關閉視窗不會觸發）。';

  @override
  String get coreAutoReconnectMirroring => '意外斷線自動重連';

  @override
  String get coreArrangeAllActiveMirrorWindows =>
      '將所有作用中投射視窗按比例自動並排（保留右側工具列間距）';

  @override
  String get coreTile => '並排視窗';

  @override
  String get coreTileWindows => '一鍵並排視窗';

  @override
  String get coreSettingsChangedSinceThisMirror =>
      '參數較目前投射有變更，點擊後保留視窗位置與尺寸一鍵熱重啟生效';

  @override
  String get coreApplyRestart => '套用並重啟';

  @override
  String get coreGamepad3X => 'Gamepad (3.x+)';

  @override
  String get coreStartApp3X => '啟動應用 (3.x+)';

  @override
  String get coreVirtualDisplay3X => '虛擬螢幕 (3.x+)';

  @override
  String get coreCamera => '相機投射';

  @override
  String get coreAudio => '音訊轉發';

  @override
  String get coreOnline => '線上安裝';

  @override
  String get coreOffline => '離線匯入';

  @override
  String get coreActivate => '切換此版本';

  @override
  String get coreActive => '目前啟用';

  @override
  String get coreNoAdditionalScrcpyVersionsDownloaded =>
      '應用程式資料目錄中尚未下載其他版本的 scrcpy 核心。';

  @override
  String coreCurrentlyUsingBuiltInRuntime(Object dir) {
    return '目前使用應用程式內建目錄 ($dir)。';
  }

  @override
  String get coreUseSystemPath => '切換回系統 PATH';

  @override
  String get coreUseBuiltIn => '切換回內建目錄';

  @override
  String get coreInstalledIsolatedVersionsRollbackReady => '已安裝的隔離版本（支援回復）';

  @override
  String get coreReinstall => '重新安裝';

  @override
  String get coreDownloadHotUpdate => '下載並熱更新';

  @override
  String get coreCancelDownload => '取消下載';

  @override
  String get coreImportOfflineArchiveZipTar => '匯入離線壓縮檔 (.zip / .tar.gz)';

  @override
  String get coreCheckUpdates => '檢查線上更新';

  @override
  String get coreLeaveBlankForOfficialGithub => '留空預設查詢官方 GitHub Releases';

  @override
  String get coreCustomManifestJsonOptional => '自訂 Manifest JSON（選填）';

  @override
  String get coreEGHttpsGhProxy => '例如 https://gh-proxy.com/';

  @override
  String get coreGithubMirrorPrefixOptional => 'GitHub 鏡像加速前綴（選填）';

  @override
  String get coreLookupOrderCustomPathApp =>
      '尋找優先順序：自訂路徑 > 應用程式資料目錄 > 應用程式內建目錄 > 系統 PATH。線上下載或離線匯入的核心會存放於獨立資料目錄中，支援隨時切換與回復。';

  @override
  String get coreScrcpyRuntimeUpdateOfflineImport => 'scrcpy 核心更新／離線匯入';

  @override
  String get coreCustomizePrimaryAccentColorsAcross =>
      '自訂按鈕、選取狀態、分頁與強調元件的全域主題色彩。';

  @override
  String get coreAccentColorScheme => '主題配色方案';

  @override
  String get coreDark => '深色';

  @override
  String get coreLight => '淺色';

  @override
  String get coreSystem => '跟隨系統';

  @override
  String get coreSwitchBetweenLightDarkOr => '切換淺色、深色或跟隨系統主題，隨附右側工具列將同步適配。';

  @override
  String get coreThemeMode => '主題模式';

  @override
  String get coreExitApplicationDirectly => '直接徹底結束應用程式';

  @override
  String get coreMinimizeToSystemTrayHide => '最小化至系統匣（隱藏工作列，保留投射）';

  @override
  String get coreAskEveryTime => '每次彈出操作面板詢問';

  @override
  String get coreControlWhetherClickingTheClose =>
      '設定在點擊主視窗右上角關閉按鈕時，要彈出詢問面板、最小化至系統匣，還是徹底結束。';

  @override
  String get coreWhenClosingControlCenter => '關閉主控制中心行為';

  @override
  String get coreFollowSystem => '跟隨系統';

  @override
  String get coreSwitchInterfaceLanguageImmediatelyWithout =>
      '切換介面顯示語言，無需重啟即可生效。';

  @override
  String get coreDisplayLanguage => '介面語言';

  @override
  String get coreContainerFormat => '影片封裝格式';

  @override
  String get coreDisableIfYourDeviceIs => 'Android 10 及以下裝置或僅需無聲錄影時可關閉此項。';

  @override
  String get coreRecordDeviceAudioAndroid11 => '同時錄製裝置音訊（Android 11+）';

  @override
  String get coreUsesHeadlessScrcpyRecordingWith =>
      '基於 scrcpy 無視窗獨立錄影並正常寫入檔尾封裝，無 3 分鐘時長限制，自動沿用裝置的解析度、位元率與影格率設定。';

  @override
  String get coreScreenRecordingOptions => '螢幕錄影參數設定';

  @override
  String get coreWhenEnabledCapturingAScreenshot =>
      '開啟後，每次截圖在儲存 PNG 檔案的同時，會自動將圖片複製至系統剪貼簿（可直接 Ctrl+V 貼上）。';

  @override
  String get coreCopyScreenshotToClipboard => '截圖自動複製至剪貼簿';

  @override
  String get coreCaptureSaveDirectorySaved => '儲存路徑已更新';

  @override
  String get coreDefaultDesktop => '恢復預設（桌面）';

  @override
  String get coreBrowseFolder => '選擇資料夾...';

  @override
  String coreActiveSavePath(Object path) {
    return '目前生效資料夾: $path';
  }

  @override
  String get coreCustomSaveFolderBlankDesktop => '自訂儲存資料夾（留空則預設桌面 fScrcpy 資料夾）';

  @override
  String get coreLeaveEmptyToSaveInto =>
      '留空預設儲存至桌面的 fScrcpy 資料夾（Desktop/fScrcpy），檔名自動帶格式化時間戳記（YYYY-MM-DD_HH-mm-ss），亦可自訂資料夾。';

  @override
  String get coreCaptureSaveDirectory => '截圖與錄影儲存路徑';

  @override
  String get corePreviewGuide => '檢視引導視窗';

  @override
  String get coreAutomaticallyShownOnlyOnYour =>
      '僅於首次啟動畫面投射時自動顯示一次，後續可隨時在此重新檢視完整指引。';

  @override
  String get coreFirstTimeMirroringGuide => '畫面投射操作引導';

  @override
  String get coreAppliesUniformlyToAllDevices =>
      '全域統一套用於所有裝置（基於 scrcpy 原生 --mouse-bind 零延遲對應），修改後於下次啟動投射時生效。';

  @override
  String get coreGlobalMouseNavigationMapping => '全域滑鼠快捷對應';

  @override
  String get coreAdbPaths => 'ADB 與路徑';

  @override
  String get coreRuntimeUpdates => '執行環境與熱更新';

  @override
  String get coreAppearanceColor => '外觀與配色';

  @override
  String get coreShortcutsControls => '快速鍵與操作';

  @override
  String get coreCaptureRecord => '截圖與錄影';

  @override
  String get coreGeneralWindow => '一般與視窗';

  @override
  String get coreRememberMyChoiceChangeableAnytime => '記住我的選擇（後續可隨時於「設定中心」修改）';

  @override
  String get coreStopManagedScrcpySessionsAnd =>
      '關閉所有受管的投射工作階段並結束 fScrcpy（不會中止 ADB Server）';

  @override
  String get coreExitApplication => '徹底結束應用程式';

  @override
  String get coreHideFromTaskbarAndStay => '自工作列隱藏並駐留於系統匣，點擊系統匣圖示即可還原主視窗';

  @override
  String get coreMinimizeToSystemTray => '最小化至系統匣';

  @override
  String get coreCloseFscrcpy => '關閉 fScrcpy';

  @override
  String get coreMirrorLogsError => '投射日誌 (有異常)';

  @override
  String get coreActiveMirrors => '作用中投射';

  @override
  String get coreMirrorLogs => '投射日誌';

  @override
  String get coreOnline2 => '線上裝置';

  @override
  String coreAdbServerClickToConfigure(Object address, Object source) {
    return 'ADB Server: $address（$source）· 點擊設定連接埠';
  }

  @override
  String get coreAutoFallback => '衝突自動切換';

  @override
  String get coreCustom => '自訂';

  @override
  String get coreEnvAndroidAdbServerPort => '環境變數 (ANDROID_ADB_SERVER_PORT)';

  @override
  String get coreDefault => '預設';

  @override
  String coreAdbDisconnected(Object endpoint) {
    return 'ADB $endpoint 未連線';
  }

  @override
  String coreReconnectingAdb(Object endpoint) {
    return 'ADB $endpoint 重新連線中...';
  }

  @override
  String coreConnectingAdb(Object endpoint) {
    return '正在連線 ADB $endpoint...';
  }

  @override
  String coreAdbConnected(Object endpoint) {
    return 'ADB $endpoint 已連線';
  }

  @override
  String get coreConnect => '立即連線';

  @override
  String get coreDeviceAddress => '裝置位址';

  @override
  String get coreConnectDirectlyViaAdbServer =>
      '透過 ADB Server 協定直接連線已開啟無線偵錯或 tcpip 的裝置（省略連接埠預設 5555）。';

  @override
  String get corePairDevice => '執行配對';

  @override
  String get coreEG1921681 => '例如 192.168.1.25:41589';

  @override
  String get coreWirelessDebugPortOptionalAuto => '無線偵錯主連接埠（選填，配對後自動連線）';

  @override
  String get coreEG482910 => '例如 482910';

  @override
  String get core6DigitPairingCode => '6 位數 WLAN 配對碼';

  @override
  String get coreEG19216812 => '例如 192.168.1.25:37123';

  @override
  String get corePairingIpPort => '配對 IP 與連接埠';

  @override
  String get coreRefreshQrCode => '重新產生 QR Code';

  @override
  String get coreWaitingForPhoneBroadcastAdb =>
      '等待手機掃碼廣播 (_adb-tls-pairing._tcp)...';

  @override
  String get coreOnPhoneDeveloperOptionsWireless =>
      '請於手機「開發人員選項 -> 無線偵錯 -> 使用 QR 碼配對裝置」掃描上方 QR Code';

  @override
  String get coreDirectIp => 'IP 直連';

  @override
  String get corePairingCode => '配對碼配對';

  @override
  String get coreQrPair11 => '掃碼配對 (11+)';

  @override
  String get coreWirelessAdbConnectPairing => '無線 ADB 連線與配對';

  @override
  String get coreWaitingForScrcpyOutput => '等待 scrcpy 輸出...';

  @override
  String get coreCollapseConsole => '收合日誌面板';

  @override
  String get coreClearFinishedSessions => '清除已結束工作階段';

  @override
  String get coreMirrorLogsCopied => '已複製目前投射日誌';

  @override
  String get coreCopySessionLogs => '複製目前工作階段日誌';

  @override
  String get coreAutoScrollPaused => '已暫停自動捲動至底部';

  @override
  String get coreAutoScrollEnabled => '已開啟自動捲動至底部';

  @override
  String get coreStopAll => '全部停止';

  @override
  String get coreStop => '停止目前';

  @override
  String get coreNoMirroringSessionsYetLive => '尚無投射工作階段，啟動畫面投射後將在此即時輸出日誌';

  @override
  String get coreQuickFixRetry => '一鍵修復並重試';

  @override
  String get coreViewLogs => '檢視日誌';

  @override
  String coreTotalActiveMirrors(Object count) {
    return '目前所有作用中投射數: $count';
  }

  @override
  String get coreEGComAndroidSettings => '例如 +com.android.settings';

  @override
  String get coreStartAppPackageOptional => '啟動應用程式套件名稱（選填）';

  @override
  String get coreBlankForAutoOrE => '留空自適應，或如 1080x2400/420';

  @override
  String get coreVirtualDisplaySpecOptional => '虛擬螢幕規格（選填）';

  @override
  String get coreCurrentScrcpyVersionIsBelow =>
      '目前 scrcpy 版本低於 3.0，可於「設定中心 -> 執行環境與熱更新」一鍵熱更新。';

  @override
  String get coreLaunchAnAppInsideAn => '開啟後將在獨立虛擬螢幕中執行指定應用程式，不干擾手機目前主螢幕。';

  @override
  String get coreVirtualDisplayAppWindowScrcpy => '虛擬螢幕／獨立應用視窗模式 (scrcpy 3.x+)';

  @override
  String get coreForceAdbForward => '強制 adb forward';

  @override
  String get corePowerOffOnClose => '關閉時關閉螢幕';

  @override
  String get coreBorderless => '無邊框視窗';

  @override
  String get coreAlwaysOnTop => '視窗置頂';

  @override
  String get coreShowTouchesT => '顯示觸控點 (-t)';

  @override
  String get coreStayAwakeW => '保持喚醒 (-w)';

  @override
  String get coreTurnScreenOffS => '關閉螢幕投射 (-S)';

  @override
  String get coreAudioForwarding => '音訊轉發';

  @override
  String get coreResetRememberedWindowSizePosition => '重設已記憶的視窗尺寸與位置';

  @override
  String coreSaved(Object w, Object h) {
    return '已記憶 $w×$h';
  }

  @override
  String get coreRememberWindowBounds => '記憶視窗尺寸與位置';

  @override
  String get coreTopEdgeAutoHide => '靠頂自動隱藏';

  @override
  String get coreRightSideToolbar => '右側快捷工具列';

  @override
  String get coreUnlimitedNative => '不限制 (跟隨原畫)';

  @override
  String get coreLarge1000Px => '大尺寸 (1000 px)';

  @override
  String get coreStandard800Px => '標準 (800 px)';

  @override
  String get coreCompact640Px => '精簡 (640 px)';

  @override
  String get coreAutoFit72Height => '自適應螢幕 (~72% 螢幕高度)';

  @override
  String get coreHideQuickHintBar => '收合快捷提示列';

  @override
  String get coreGotIt => '知道了';

  @override
  String get coreKeyboardShortcutsInsideMirrorWindow => '常用鍵盤快速鍵（投射視窗內）';

  @override
  String get coreWindowCompanionBarTricks => '視窗與隨附工具列技巧';

  @override
  String get coreMouseNavigationZeroLatencyNative => '滑鼠快捷導覽（原生零延遲）';

  @override
  String get coreQuickTipForYourFirst =>
      '首次畫面投射小提示：記住這幾個滑鼠快速鍵，操控流暢度倍增（後續可隨時在「設定中心 -> 快速鍵與操作」修改或重看）。';

  @override
  String get coreMirroringControlsMouseShortcuts => '畫面投射控制與滑鼠快速鍵';

  @override
  String get coreControlsGuide => '操作指南';

  @override
  String get corePassthroughGamesShiftNav => '原生透傳（遊戲 · Shift 導覽）';

  @override
  String get core3ButtonRBackM => '三鍵模式（右返回 · 中多工）';

  @override
  String get coreStandardRBackMHome => '標準模式（右返回 · 中主畫面）';

  @override
  String get coreMouseShortcuts => '滑鼠快捷對應';

  @override
  String get coreInitialWindowSize => '初始視窗尺寸';

  @override
  String get coreVideoCodec => '影片編碼器';

  @override
  String get coreMaxFps => '影格率上限';

  @override
  String get coreVideoBitrate => '影片位元率';

  @override
  String get coreNativeResolution => '原始解析度';

  @override
  String get coreMaxSize => '最大尺寸';

  @override
  String get coreBatterySaver12804mOff => '省電模式 (1280 · 4M · 關螢幕)';

  @override
  String get coreHighQualityNative16mH => '高畫質展示 (原畫 · 16M · H.265)';

  @override
  String get coreDailyDev192012m => '日常開發 (1920 · 12M)';

  @override
  String get corePresets => '快捷預設:';

  @override
  String coreFailed(Object label, Object e) {
    return '$label 失敗: $e';
  }

  @override
  String coreRecordingFailed(Object err) {
    return '錄影失敗: $err';
  }

  @override
  String coreRecordingSaved(Object path) {
    return '錄影已儲存: $path';
  }

  @override
  String coreRecordingStarted(Object path) {
    return '已開始錄影，輸出至: $path';
  }

  @override
  String get coreOpenCaptureFolder => '開啟截圖／錄影資料夾';

  @override
  String get coreCopyToClipboard => '截圖至剪貼簿';

  @override
  String get coreSaving => '儲存中...';

  @override
  String coreStop2(Object duration) {
    return '停止錄影 ($duration)';
  }

  @override
  String get coreRecord => '開始錄影';

  @override
  String get coreCopied => '已複製';

  @override
  String get coreSaved2 => '已截圖';

  @override
  String get coreCapturing => '截圖中...';

  @override
  String get coreScreenshot => '一鍵截圖';

  @override
  String get coreRotateScreen => '旋轉螢幕';

  @override
  String get corePhoneScreenIsOffClick => '手機螢幕已關閉 · 點擊喚醒手機螢幕';

  @override
  String get coreTurnPhoneScreenOffWhile => '關閉手機螢幕並保持電腦投射畫面運作';

  @override
  String get coreScreenOff => '關閉螢幕';

  @override
  String get corePowerWake => '電源／喚醒';

  @override
  String get coreVolume => '音量 -';

  @override
  String get coreVolume2 => '音量 +';

  @override
  String get coreNotifications => '展開通知列';

  @override
  String get coreRecents => '最近使用';

  @override
  String get coreHome => '主畫面';

  @override
  String get coreBack => '返回';

  @override
  String get coreQuickRemote => '快捷遙控:';

  @override
  String get coreInstallScrcpyFirst => '請先安裝 scrcpy';

  @override
  String get coreStartMirroring => '以目前參數投射';

  @override
  String coreStopPid(Object pid) {
    return '停止投射 (PID $pid)';
  }

  @override
  String get coreGlobalProfileWindowBoundsSaved => '全域通用設定（視窗位置依裝置獨立記憶）';

  @override
  String get coreMirroringConfigPresets => '投射參數與預設';

  @override
  String get coreOneClickHttpCaptureProxy =>
      '支援 HTTP 代理一鍵開關、硬體按鍵快捷列以及自訂 ADB Shell 命令片段。';

  @override
  String get coreShortcutsSnippetsSprint4 => '快捷偵錯與命令片段 (Sprint 4)';

  @override
  String get coreFixedSizeRingBufferWith =>
      '定長環形緩衝區搭配節流 UI 重新整理，支援依套件名稱自動追蹤 PID、層級與正規表示式篩選。';

  @override
  String get coreLiveLogcatViewerSprint3 => '即時 Logcat 檢視器 (Sprint 3)';

  @override
  String get coreBuiltOnAdbSyncBinary =>
      '基於 ADB sync 二進位協定實作，支援資料夾瀏覽、拖曳上傳／下載、即時位元組進度與隨時取消。';

  @override
  String get coreVisualFileExplorerSprint3 => '視覺化檔案管理 (Sprint 3)';

  @override
  String get corePackageSearchDragAndDrop =>
      '支援第三方／系統套件搜尋、視窗拖曳安裝 APK / Split APKs、匯出 APK 與前景 Activity 一鍵偵測。';

  @override
  String get coreAppManagerSprint3 => '應用程式管理 (Sprint 3)';

  @override
  String coreInspectionWarning(Object err) {
    return '屬性偵測提示: $err';
  }

  @override
  String get coreTransport => '傳輸方式';

  @override
  String get coreNormalizedUid => '正規化 UID';

  @override
  String get coreDisplay => '螢幕規格';

  @override
  String get coreAndroid => 'Android 版本';

  @override
  String get coreModel => '型號';

  @override
  String get coreManufacturer => '製造商';

  @override
  String get coreConnectionIdentity => '連線與身分識別';

  @override
  String get coreHardwareSystem => '硬體與系統規格';

  @override
  String get coreInstallRuntime => '安裝執行環境';

  @override
  String get coreDownloadTheLatestOfficialScrcpy =>
      '可點擊右側按鈕在「設定中心」一鍵下載最新官方 scrcpy，或匯入本機離線 zip 壓縮檔。';

  @override
  String get coreScrcpyRuntimeNotInstalled => '尚未安裝 scrcpy 執行環境';

  @override
  String get coreShellCommandsAreCurrentlyUnavailable =>
      '裝置目前無法執行 Shell 命令，請檢查 USB 連接線或無線連線狀態。';

  @override
  String get corePleaseTapAllowUsbDebugging => '請在手機螢幕上確認「允許 USB 偵錯」提示後繼續。';

  @override
  String coreDeviceStatus(Object stateLabel) {
    return '裝置目前狀態: $stateLabel';
  }

  @override
  String coreCopied2(Object label, Object val) {
    return '已複製 $label: $val';
  }

  @override
  String coreFailedToLaunchMirror(Object e) {
    return '啟動畫面投射失敗: $e';
  }

  @override
  String coreDisconnectFailed(Object e) {
    return '中斷連線失敗: $e';
  }

  @override
  String coreSwitchToWiFiFailed(Object e) {
    return '切換無線連線失敗: $e';
  }

  @override
  String coreDisconnected(Object addr) {
    return '已中斷連線 $addr';
  }

  @override
  String coreConnectedTo(Object addr) {
    return '已連線至 $addr';
  }

  @override
  String coreEnablingTcpip5555ForAnd(Object name, Object ip) {
    return '正在為 $name 開啟 tcpip 5555 並連線至 $ip:5555...';
  }

  @override
  String get coreNoWlanIpDetectedConnect =>
      '未偵測到裝置 WLAN IP，請先連線至同一 Wi-Fi 後重新整理裝置資訊。';

  @override
  String get coreDeviceAlias => '裝置別名';

  @override
  String coreAliasBindsToNormalizedHardware(Object uid) {
    return '別名繫結至正規化硬體識別碼 ($uid)，切換 USB / Wi-Fi 後自動沿用。留空則恢復預設型號名稱。';
  }

  @override
  String get coreSetDeviceAlias => '設定裝置別名';

  @override
  String get coreRefreshDeviceDetails => '重新整理裝置資訊';

  @override
  String get coreRenameDeviceAlias => '重新命名裝置別名';

  @override
  String coreDirectUsbCableConnectionSerial(Object serial) {
    return 'USB 傳輸線直連\n序號: $serial';
  }

  @override
  String coreDirectTcpIpWirelessConnection(Object serial) {
    return '手動 IP:Port 無線連線通道\n位址: $serial';
  }

  @override
  String coreAutoDiscoveredViaAndroidWireless(Object serial) {
    return '透過 Android 無線偵錯自動探索（mDNS TLS）\nADB ID: $serial';
  }

  @override
  String get coreAutoDiscoveredMdnsTls => '無線偵錯自動探索 (mDNS TLS)';

  @override
  String get coreAutoMdns => '自動探索';

  @override
  String get coreWiFiIp => 'IP 直連';

  @override
  String get coreAutoDiscovered => '自動探索';

  @override
  String get coreExpandCollapseConnections => '展開／收合連線通道';

  @override
  String get coreCopyDeviceId => '複製裝置識別碼';

  @override
  String coreRemovedOfflineDevice(Object name) {
    return '已移除離線裝置: $name';
  }

  @override
  String get coreRemoveOfflineDevice => '移除離線裝置';

  @override
  String get coreDisconnectThisWiFiChannel => '中斷此無線通道';

  @override
  String coreLinks(Object count) {
    return '$count 條連線';
  }

  @override
  String get coreDisconnect => '中斷無線';

  @override
  String get coreSwitchToWiFi => '切換無線';

  @override
  String get coreLive => '投射中';

  @override
  String get coreInstallScrcpy => '安裝 scrcpy';

  @override
  String get coreStopMirroring => '停止投射';

  @override
  String get coreMirrorNow => '立即投射';

  @override
  String get coreReconnectAdbServer => '重新連線 ADB Server';

  @override
  String get coreOpenRuntimeSettings => '開啟執行環境設定';

  @override
  String get coreInstallTheBundledOnlineScrcpy =>
      '請在「設定中心」線上安裝 scrcpy（內建最新 adb），或手動指定本機 adb 路徑。';

  @override
  String get coreAdbEnvironmentNotFound => '未偵測到 ADB 環境';

  @override
  String get corePlugInAUsbDevice => '請插入已開啟 USB 偵錯的裝置，或透過 QR Code／配對碼進行無線配對。';

  @override
  String get coreWaitingForAndroidDevices => '等待連線 Android 裝置';

  @override
  String get coreWaitingForAdbServer => '等待 ADB Server 就緒...';

  @override
  String get coreNoDevicesDetectedConnectVia =>
      '未偵測到裝置\n請插入 USB 並開啟偵錯，或點擊上方無線配對';

  @override
  String get coreRetry => '重連';

  @override
  String get coreConnectingToAdbServer => '正在連線 ADB Server...';

  @override
  String coreConnectedDirectlyToAdbServer(Object endpoint) {
    return '已直連 ADB Server ($endpoint)';
  }

  @override
  String get coreShortcuts => '快捷命令';

  @override
  String get coreFiles => '檔案';

  @override
  String get coreApps => '應用程式';

  @override
  String get coreOverviewMirror => '概覽與投射';

  @override
  String get coreH264BestCompat => 'H.264 (相容性最佳)';

  @override
  String get coreUnknown => '未知';

  @override
  String get coreAuthorizing => '授權中';

  @override
  String get coreUnauthorized => '未授權';

  @override
  String get coreOffline2 => '離線';

  @override
  String get coreOnline3 => '線上';

  @override
  String get coreMissing => '未設定';

  @override
  String get coreSystemPath => '系統 PATH';

  @override
  String get coreBuiltIn => '應用程式內建目錄';

  @override
  String get coreAppDataDir => '應用程式資料目錄';

  @override
  String get coreCustomPath => '自訂路徑';

  @override
  String get coreNotReady => '未就緒';

  @override
  String get coreNotFound => '未找到';

  @override
  String get coreNotInstalled => '未安裝';

  @override
  String get coreDetecting => '偵測中...';

  @override
  String get coreBrowse => '瀏覽...';

  @override
  String get coreClear => '清空';

  @override
  String get coreDismiss => '忽略';

  @override
  String get coreCopy => '複製';

  @override
  String get coreSave => '儲存';

  @override
  String get coreCancel => '取消';

  @override
  String get coreClose => '關閉';

  @override
  String get coreBackToDevices => '返回裝置工作台';

  @override
  String get coreSettingsCenter => '設定中心';

  @override
  String get coreDoubleClickToCast => '按兩下投射';

  @override
  String get coreDevices => '裝置列表';

  @override
  String get coreWirelessQrPair => '無線連線／掃碼配對';

  @override
  String coreScreenshotCopiedSaved(Object path) {
    return '截圖已複製至剪貼簿並儲存: $path';
  }

  @override
  String coreScreenshotSaved(Object path) {
    return '截圖已儲存: $path';
  }

  @override
  String coreCloseDialogBodyActive(Object activeMirrors) {
    return '目前仍有 $activeMirrors 個作用中的畫面投射工作階段。請選擇最小化至系統匣（隱藏工作列、維持投射運作），或徹底結束應用程式：';
  }

  @override
  String get coreCloseDialogBodyIdle => '請選擇關閉主控制中心視窗時的操作方式：';

  @override
  String coreBatteryLevel(Object level) {
    return '電量 $level%';
  }

  @override
  String coreLatestReleaseUpdateAvailable(Object ver) {
    return '最新版本: scrcpy v$ver (可更新)';
  }

  @override
  String coreLatestReleaseUpToDate(Object ver) {
    return '最新版本: scrcpy v$ver (已是最新)';
  }

  @override
  String shellDropApkFilesOrRegular(Object deviceName) {
    return '請拖入 .apk 安裝檔或一般檔案至 $deviceName。';
  }

  @override
  String get shellNothingToTransfer => '沒有可傳輸的檔案';

  @override
  String shellDiscoversApkFilesInsideDropped(Object deviceName) {
    return '自動識別資料夾中的 .apk 並安裝至 $deviceName。';
  }

  @override
  String shellDropToScanFolderS(Object directoryCount) {
    return '放開以掃描 $directoryCount 個資料夾中的 APK';
  }

  @override
  String shellPushToSdcardDownloadPure(Object deviceName) {
    return '推送至 $deviceName · /sdcard/Download（純 ADB sync 高速通道）';
  }

  @override
  String shellDropToSendFiles(Object regularFileCount) {
    return '放開以傳輸 $regularFileCount 個檔案';
  }

  @override
  String shellDropToSend(Object firstRegularFileName) {
    return '放開以傳輸 $firstRegularFileName';
  }

  @override
  String shellTargetDeviceRDOverwrite(Object deviceName) {
    return '目標裝置：$deviceName（自動啟用覆寫與降級參數 -r -d）';
  }

  @override
  String shellDropToInstallApkFiles(Object apkCount) {
    return '放開以安裝 $apkCount 個 APK 檔案';
  }

  @override
  String shellDropToInstall(Object firstApkName) {
    return '放開以安裝 $firstApkName';
  }

  @override
  String shellTargetDeviceFilesSdcardDownload(Object deviceName) {
    return '目標裝置：$deviceName · 一般檔案推送至 /sdcard/Download';
  }

  @override
  String shellDropToInstallApkS(Object apkCount, Object regularFileCount) {
    return '放開以安裝 $apkCount 個 APK 並傳輸 $regularFileCount 個檔案';
  }

  @override
  String get shellApkFilesInstallAutomaticallyOther =>
      '.apk 檔案自動安裝至裝置 · 其他檔案高速推送至 /sdcard/Download';

  @override
  String get shellPleaseWaitUntilTheActive => '請等待目前安裝或檔案傳輸完成後再拖入。';

  @override
  String get shellProcessingDroppedItems => '正在處理拖入的項目，請稍候...';

  @override
  String get shellAlignAsAdb => '對齊 AS ADB';

  @override
  String get shellAdbConflict => 'ADB 衝突 · 對齊 AS';

  @override
  String shellAdbDiffersFromAndroidStudio(Object activeVer, Object studioVer) {
    return '目前 ADB ($activeVer) 與 Android Studio SDK ADB ($studioVer) 版本不一致，可能導致中斷點／Logcat 斷線。\n點擊前往設定中心一鍵對齊。';
  }

  @override
  String shellAndroidStudioCompanionBridgeReady(Object port) {
    return 'Android Studio 外掛程式未連線（本機連接埠 $port 已就緒），點擊開啟一鍵安裝引導。';
  }

  @override
  String shellAndroidStudioCompanionConnectedClick(Object ideName) {
    return '已連線 Android Studio 外掛程式（$ideName），點擊檢視多專案連動詳情。';
  }

  @override
  String get shellDismiss => '暫不提示';

  @override
  String get shellDetails => '詳情';

  @override
  String get shellDownload => '背景下載';

  @override
  String get shellRestartUpdate => '立即重啟並更新';

  @override
  String get shellOpenPackage => '開啟安裝檔';

  @override
  String shellRestartingToApplyV(Object version) {
    return '正在重啟並套用 v$version...';
  }

  @override
  String shellFscrcpyVIsReadyRestart(Object version) {
    return 'fScrcpy v$version 已就緒，點擊即可免安裝原地更新並重啟。';
  }

  @override
  String shellStagingInstallFreeUpdateV(Object version) {
    return '正在解壓暫存 v$version 免安裝包...';
  }

  @override
  String shellVerifyingSha256ForV(Object version) {
    return '正在驗證 v$version SHA-256 完整性...';
  }

  @override
  String shellDownloadingFscrcpyV(Object version, Object pct) {
    return '正在背景下載 fScrcpy v$version... $pct';
  }

  @override
  String get shellInstall => '前往安裝';

  @override
  String get shellManage => '檢視';

  @override
  String get shell1ClickOfflineInstallFor =>
      '離線一鍵安裝至本機 AS：工具列高影格率投射、行號旁啟動頁面、PSI 跳轉原始碼、一鍵偵錯。';

  @override
  String get shellClickToInspectSyncedProjects =>
      '點擊檢視已同步的多專案上下文、一鍵對齊 ADB 或管理外掛程式。';

  @override
  String get shellAndroidStudioCompanionPlugin => 'Android Studio 外掛程式一鍵安裝';

  @override
  String shellAndroidStudioConnected(Object ideName) {
    return 'Android Studio 已連動 · $ideName';
  }

  @override
  String get shellDismissForNow => '暫時收合';

  @override
  String get shell1ClickInstall => '一鍵安裝';

  @override
  String get shellUnlockAsToolbar1Click =>
      '安裝後立即解鎖 AS 工具列一鍵獨立高影格率投射、編輯器行號旁啟動 Activity/DeepLink、跨專案 PSI 精準跳轉原始碼與一鍵附加偵錯器。';

  @override
  String get shellAndroidStudioCompanionPlugin87 =>
      'Android Studio 隨附外掛程式連動（內建 87 KB · 離線一鍵安裝）';

  @override
  String get shell1ClickInstallPsiJump => '一鍵安裝 · 投射／跳轉原始碼／偵錯';

  @override
  String shellConnected(Object ideName) {
    return '已連線 · $ideName';
  }

  @override
  String get shellAsCompanionPlugin => 'Android Studio 外掛';

  @override
  String shellCrashTimeMachine(Object length) {
    return '崩潰時光機記錄（$length 筆 · 點擊堆疊 PSI 跳轉原始碼）';
  }

  @override
  String get shellInspectPsiJump => '檢視／跳轉原始碼';

  @override
  String get shellText => '，';

  @override
  String get shellCompleted => '處理完成';

  @override
  String shellFailed(Object length, Object first) {
    return '$length 項失敗（$first）';
  }

  @override
  String shellSentFileSToSdcard(Object pushedFiles) {
    return '已傳輸 $pushedFiles 個檔案至 /sdcard/Download';
  }

  @override
  String shellInstalledApkS(Object installedApks) {
    return '已安裝 $installedApks 個 APK';
  }

  @override
  String shellInstallingApk(Object v0, Object length, Object name) {
    return '正在安裝 APK ($v0/$length)：$name...';
  }

  @override
  String shellInstallingSplitApks(Object length) {
    return '正在合併安裝 $length 個 Split APKs...';
  }

  @override
  String shellInstalling(Object first) {
    return '正在安裝 $first...';
  }

  @override
  String shellTransferringSdcardDownload(
    Object v0,
    Object length,
    Object name,
  ) {
    return '正在傳輸 ($v0/$length)：$name -> /sdcard/Download...';
  }

  @override
  String get shellPreparingDroppedFiles => '正在準備處理拖入的檔案...';

  @override
  String get shellNoInstallableApksOrUploadable => '未偵測到可安裝的 APK 或可傳輸的檔案。';

  @override
  String get shellADragAndDropTransfer => '目前正在處理拖曳傳輸任務，請等待完成後再試。';

  @override
  String get settingsProbeFailed => '偵測失敗';

  @override
  String get settingsReScan => '重新偵測';

  @override
  String get settingsRestoreAutoAdb => '恢復自動解析 ADB';

  @override
  String get settingsAlignWithAndroidStudioAdb => '一鍵對齊 Android Studio ADB';

  @override
  String get settingsAndroidStudioSdkAdb => 'Android Studio SDK ADB';

  @override
  String get settingsFscrcpyActiveAdb => '目前 fScrcpy ADB';

  @override
  String get settingsPreventsAdbServerVersionMismatch =>
      '自動比對 fScrcpy 與本機 Android Studio SDK 的 adb 協定及版本，一鍵對齊共用同一個 adb，避免互相重啟導致 AS 中斷點與 Logcat 斷線。';

  @override
  String get settingsAndroidStudioAdbAlignmentGuard =>
      'Android Studio ADB 版本衝突偵測與對齊';

  @override
  String get settingsNotAvailable => '無法使用';

  @override
  String get settingsNoLocalAndroidStudioSdk => '未偵測到本機 Android Studio SDK';

  @override
  String get settingsScanningAndroidStudioSdk => '正在偵測 Android Studio SDK...';

  @override
  String get settingsVersionsMatchDifferentBinaryPath => '版本一致（執行檔路徑不同，可選擇對齊）';

  @override
  String get settingsPlatformToolsVersionDiffersRecommended =>
      'Platform-Tools 版本與 Android Studio 不一致（建議一鍵對齊）';

  @override
  String get settingsProtocolConflictWillKillShared =>
      'ADB 協定版本衝突（會導致 AS 中斷點與 Logcat 斷線）';

  @override
  String get settingsAlignedWithAndroidStudioConflict =>
      '已對齊 Android Studio（免斷線護航）';

  @override
  String get settingsOneClickInstallGuide => '開啟一鍵安裝外掛引導';

  @override
  String get settingsManageConnectedIdePlugin => '檢視連動專案／管理外掛程式';

  @override
  String settingsNotConnectedLocalBridgePort(Object port) {
    return '未連線 · 本機 Bridge 連接埠 $port 已就緒';
  }

  @override
  String get settingsLightweight87KbIdeCompanion =>
      '內建 87 KB 輕量級 Android Studio 外掛程式，零設定同步多專案上下文，支援 AS 工具列一鍵獨立高影格率投射、行號旁快速啟動 Activity/DeepLink、PSI 跳轉原始碼與一鍵 Attach 偵錯器。';

  @override
  String get settingsAndroidStudioCompanionPlugin => 'Android Studio 外掛程式雙向連動';

  @override
  String get settingsSaveReProbe => '儲存路徑並重新偵測';

  @override
  String get settingsCustomScrcpyPath => '自訂 scrcpy 路徑';

  @override
  String get settingsCustomAdbPath => '自訂 adb 路徑';

  @override
  String get settingsLeaveBlankToResolveAutomatically =>
      '留空則自動依優先順序尋找：應用程式資料目錄 > 應用程式內建目錄 > 系統 PATH。';

  @override
  String get settingsExecutablePathOverrides => '自訂執行檔路徑';

  @override
  String get settingsResetDefault5037 => '恢復預設 (5037)';

  @override
  String get settingsTestConnection => '測試連線';

  @override
  String get settingsSaveReconnect => '儲存並重連';

  @override
  String get settingsReusesHealthyAdbServersLike =>
      '遇到 Android Studio 等正常 ADB Server 會自動重複使用而不搶佔；僅在連接埠被非 ADB 處理程序佔用時，才自動切換至 5038+ 啟動乾淨執行個體。';

  @override
  String get settingsAutoSwitchToAFree => '本機連接埠被非 ADB 處理程序佔用時自動切換備用連接埠';

  @override
  String get settingsAdbServerPort165535 => 'ADB Server 連接埠（1-65535）';

  @override
  String get settingsAdbServerHostOptional => 'ADB Server 主機位址（選填）';

  @override
  String settingsActiveEndpoint(Object address, Object source) {
    return '目前生效端點：$address（$source）';
  }

  @override
  String get settingsLeaveBlankToInheritAndroid =>
      '留空將自動繼承環境變數 ANDROID_ADB_SERVER_PORT（否則預設 127.0.0.1:5037）。儲存後自動套用至 adb CLI、scrcpy 畫面投射與螢幕錄影子程序。';

  @override
  String get settingsAdbServerHostPort => 'ADB Server 連接埠與位址';

  @override
  String get settingsSyncClipboard => '電腦手機雙向剪貼簿';

  @override
  String get settingsNotifications => '展開通知列';

  @override
  String get settingsVolume => '音量加／減';

  @override
  String get settingsToggleFullscreen => '全螢幕切換';

  @override
  String get settingsWakePhoneScreen => '喚醒手機螢幕';

  @override
  String get settingsPhoneScreenOff => '關閉手機螢幕';

  @override
  String get settingsRecents => '多工';

  @override
  String get settingsRecentsAppSwitch => '多工切換 (最近應用程式)';

  @override
  String get settingsShiftSide4 => 'Shift + 側鍵 4';

  @override
  String get settingsHome => '回到主畫面 (Home)';

  @override
  String get settingsShiftMiddleClick => 'Shift + 滾輪中鍵';

  @override
  String get settingsBack => '返回上一頁 (Back)';

  @override
  String get settingsShiftRightClick => 'Shift + 滑鼠右鍵';

  @override
  String get settingsForwardDirectlyToAndroidApp => '原樣透傳給手機遊戲或遠端應用程式';

  @override
  String get settingsRightMiddleClick => '右鍵／中鍵直接點擊';

  @override
  String get settingsExpandNotifications => '下拉展開通知列';

  @override
  String get settingsShiftMiddleSide5 => 'Shift + 中鍵／側鍵 5';

  @override
  String get settingsShiftRightSide4 => 'Shift + 右鍵／側鍵 4';

  @override
  String get settingsRecentsAppSwitch2 => '多工切換（三鍵無側鍵單手神器）';

  @override
  String get settingsMiddleClick => '滾輪按下 (中鍵)';

  @override
  String get settingsBackOrWakeScreen => '返回上一頁（關螢幕時喚醒）';

  @override
  String get settingsRightClick => '滑鼠右鍵';

  @override
  String get settingsSavesIntoTimemachineDevicePackage =>
      '崩潰現場自動儲存於上方截圖資料夾內的 timemachine_<裝置>_<套件名稱>_<時間>/ 資料夾';

  @override
  String get settingsWindowsSupportsUniversalCfDib =>
      'Windows 原生支援通用 CF_DIB + 無損 PNG 雙格式貼上';

  @override
  String get settingsSavePath => '儲存路徑';

  @override
  String get settingsHandingOffToUpdaterRestarting => '正在交接原地替換更新程式並重啟...';

  @override
  String get settingsExtractingIntoIsolatedStagingDirectory =>
      '正在解壓縮至隔離暫存資料夾...';

  @override
  String get settingsVerifyingSha256Checksum => '正在驗證 SHA-256 雜湊值...';

  @override
  String settingsDownloadingMb(Object rxMb, Object totalMb, Object pct) {
    return '正在下載免安裝包... $rxMb / $totalMb MB ($pct%)';
  }

  @override
  String get settingsViewReleaseNotesOnGithub => '在 GitHub 檢視發行說明';

  @override
  String get settingsDownloadUpdate => '下載更新檔';

  @override
  String get settingsRestartUpdate => '立即重啟並更新';

  @override
  String get settingsCheckForUpdates => '檢查更新';

  @override
  String get settingsReceiveEarlyAccessToBeta =>
      '開啟後可搶先偵測 GitHub Releases 中的 -beta / -rc 預先發行測試版。';

  @override
  String get settingsIncludeBetaPreReleaseBuilds => '包含 Beta／預覽版更新';

  @override
  String get settingsCheckForUpdatesAutomaticallyOn => '啟動時於背景自動檢查更新';

  @override
  String get settingsAlreadyUpToDate => '已是最新版本';

  @override
  String settingsCurrent(Object display, Object modeBadge) {
    return '目前版本：$display · $modeBadge';
  }

  @override
  String get settingsDownloadsTheVerifiedPortableRelease =>
      '自動下載對應架構的可攜版發行檔並驗證 SHA-256，重啟時原地熱替換（完整保留 portable.flag 與 portable_data/），發生錯誤時自動回復。';

  @override
  String get settingsAppAutoUpdateInstallFree => '應用程式自動更新（免安裝）';

  @override
  String get settingsReadOnlyDirFallback => '唯讀目錄降級模式';

  @override
  String get settingsInstallFreeInPlaceSwap => '免安裝原地熱替換';

  @override
  String settingsCannotReachAdbServerAt(Object address, Object e) {
    return '無法連線至 ADB Server ($address)：$e';
  }

  @override
  String settingsConnectedToAdbServerAt(Object address, Object version) {
    return '已連線至 ADB Server ($address)（協定版本 v$version）';
  }

  @override
  String get settingsInvalidPortNumber165535 => '無效的連接埠號碼（請輸入 1 ~ 65535）。';

  @override
  String settingsAdbServerEndpointSavedReconnecting(Object address) {
    return 'ADB Server 連接埠設定已儲存（$address），正在重新連線...';
  }

  @override
  String get settingsInvalidPortNumberPleaseEnter =>
      '無效的連接埠號碼，請輸入 1 至 65535 之間的整數。';

  @override
  String get settingsRestoredAutomaticAdbResolution =>
      '已恢復 ADB 自動解析（內建／應用程式資料目錄／PATH）。';

  @override
  String settingsAlignedWithAndroidStudioAdb(Object studioAdbPath) {
    return '已一鍵對齊 Android Studio ADB：$studioAdbPath';
  }

  @override
  String get toolsPressEnterAutomaticallyAfterInput => '輸入完成後自動按下 Enter 鍵';

  @override
  String get toolsMaskValueInListClick => '在列表中遮罩顯示（點擊眼睛圖示可顯示明文）';

  @override
  String get toolsPasswordOptionalEnablesOneClick =>
      '密碼（選填，填寫後支援一鍵連填 帳號 → Tab → 密碼）';

  @override
  String get toolsSupportsAsciiChineseEmojiAnd => '支援 ASCII、中文、Emoji 與多行文字';

  @override
  String get toolsTextContent => '文字內容';

  @override
  String get toolsAccountPhoneEmail => '帳號／手機號碼／電子郵件';

  @override
  String get toolsEGChineseAddressJson => '例如：中文地址／JSON 負載';

  @override
  String get toolsEGQaMainAccount => '例如：QA 測試主帳號';

  @override
  String get toolsTemplateName => '範本名稱';

  @override
  String get toolsEditTemplate => '編輯範本';

  @override
  String get toolsAddTestTextAccount => '新增測試文字／帳號範本';

  @override
  String get toolsAdbShellCommand => 'ADB Shell 命令';

  @override
  String get toolsEGClearAppCache => '例如：清除應用程式快取';

  @override
  String get toolsSnippetName => '片段名稱';

  @override
  String get toolsSaveShellSnippet => '儲存自訂命令片段';

  @override
  String get toolsDelete => '刪除';

  @override
  String get toolsEdit => '編輯';

  @override
  String get toolsCopiedToClipboard => '已複製至剪貼簿';

  @override
  String get toolsCopyToPcClipboard => '複製至電腦剪貼簿';

  @override
  String get toolsReveal => '顯示明文';

  @override
  String get toolsHide => '隱藏明文';

  @override
  String get toolsInput => '輸入';

  @override
  String get toolsPass => '密碼';

  @override
  String get toolsUser => '帳號';

  @override
  String get toolsFillBoth => '一鍵填帳密';

  @override
  String get toolsChineseText => '中文測試文字';

  @override
  String get toolsOtp884888 => '驗證碼 884888';

  @override
  String get toolsQuickSamples => '快捷範例：';

  @override
  String get toolsNoTemplatesInThisCategory => '此分類尚無範本。';

  @override
  String get toolsAll => '全部';

  @override
  String get toolsTipStartMirroringForAutomatic =>
      '提示：含中文／Emoji，開啟畫面投射後可自動同步貼上';

  @override
  String get toolsSaveAsTemplate => '存為範本';

  @override
  String get toolsClearPhoneField => '清空手機輸入欄';

  @override
  String get toolsAutoEnter => '自動按 Enter';

  @override
  String get toolsSend => '傳送';

  @override
  String get toolsTestAccountPhoneChineseText =>
      '輸入測試帳號、手機號碼、中文內容、JSON 或 URL...';

  @override
  String get toolsInstantInputTypeSendTo => '即時輸入（直接傳送至手機目前焦點輸入欄）';

  @override
  String get toolsAddTemplate => '新增範本';

  @override
  String get toolsTypeAsciiPasswordsDirectlyEven =>
      '直接輸入 ASCII／密碼（即使在禁止貼上的欄位），或透過作用中的投射剪貼簿自動貼上中文／Emoji。';

  @override
  String get toolsQuickTestTextAccountLibrary => '測試文字與帳號快捷輸入庫';

  @override
  String get toolsOutputCopied => '輸出已複製';

  @override
  String get toolsCopyOutput => '複製輸出';

  @override
  String get toolsOutput => '執行輸出';

  @override
  String get toolsRun => '執行';

  @override
  String get toolsSaveSnippet => '儲存片段';

  @override
  String get toolsExecuteShellCommandsDirectlyOver =>
      '直接透過 ADB 5037 執行 Shell 命令並儲存可重複使用的命令片段。';

  @override
  String get toolsAdbShellCustomSnippets => 'ADB Shell 與自訂命令片段';

  @override
  String get toolsLaunch => '啟動頁面';

  @override
  String get toolsDispatchCustomSchemeOrHttps =>
      '直接向手機發送自訂 Scheme 或 HTTPS App Links 以跳轉深層頁面。';

  @override
  String get toolsDeeplinkIntentLauncher => 'DeepLink / Intent 發射台';

  @override
  String get toolsAutoClearManagedDeviceProxies =>
      '結束 fScrcpy 時自動清除透過本工具設定的裝置代理（推薦）';

  @override
  String get toolsClear => '清除';

  @override
  String get toolsApply => '套用代理';

  @override
  String get toolsPort => '連接埠';

  @override
  String get toolsProxyHostIp => '代理主機 IP';

  @override
  String get toolsPortPresets => '連接埠預設：';

  @override
  String get toolsHostLanIp => '本機區域網路 IP：';

  @override
  String get toolsDirect => '直連未代理';

  @override
  String get toolsActive => '已啟用';

  @override
  String get toolsSetsDeviceGlobalHttpProxy =>
      '自動偵測本機區域網路 IP 並設定裝置全域 HTTP 代理；結束 fScrcpy 時可自動清除，避免手機斷網。';

  @override
  String get toolsSafeHttpCaptureProxy => '安全 HTTP 封包擷取代理';

  @override
  String get toolsAnimation => '動畫倍率：';

  @override
  String get toolsAuto => '自動';

  @override
  String get toolsDarkMode => '深色模式：';

  @override
  String get toolsKillForegroundStateRestoreTest => '終止前景行程（測試狀態還原）';

  @override
  String get toolsForceRtlLayout => '強制 RTL 版面配置';

  @override
  String get toolsShowTouches => '顯示觸控點';

  @override
  String get toolsPointerLocation => '指標位置';

  @override
  String get toolsGpuOverdraw => 'GPU 過度繪製';

  @override
  String get toolsLayoutBounds => '版面配置邊界';

  @override
  String get toolsOneClickUiDebuggingLifecycle =>
      '透過 ADB 5037 一鍵切換 UI 偵錯與生命週期測試開關。';

  @override
  String get toolsDeveloperOptionsQuickMatrix => '開發人員選項快捷矩陣';

  @override
  String get toolsRefresh => '重新整理';

  @override
  String get toolsCopyActivity => '複製 Activity';

  @override
  String get toolsAttach => '附加偵錯';

  @override
  String toolsAttachAndroidStudioDebuggerTo(Object foregroundPackage) {
    return '一鍵將 Android Studio 偵錯器附加至 $foregroundPackage';
  }

  @override
  String get toolsOpenInAs => '在 AS 中開啟';

  @override
  String get toolsOpenForegroundActivityViaAndroid =>
      '透過 Android Studio PSI 索引精準跳轉目前前景 Activity 原始碼';

  @override
  String get toolsUnknown => '未知';

  @override
  String get toolsForeground => '目前前景：';

  @override
  String toolsDeviceIsNotReady(Object label) {
    return '裝置目前未就緒（$label），連線恢復後可使用快捷工具。';
  }

  @override
  String get toolsAttachDebuggerFailed => '附加偵錯器失敗';

  @override
  String toolsAttachedAndroidStudioDebuggerTo(Object pkg) {
    return '已將 Android Studio 偵錯器附加至 $pkg';
  }

  @override
  String get toolsFailedToOpenInIde => '無法在 IDE 中開啟';

  @override
  String get toolsUrl => 'URL';

  @override
  String get toolsCodeToken => '驗證碼／Token';

  @override
  String get toolsText => '常用文字';

  @override
  String get toolsAccount => '測試帳號';

  @override
  String get toolsSentSelectAllDeleteTo => '已傳送全選清除指令至目前焦點輸入欄';

  @override
  String get toolsCopiedToPcClipboardStart =>
      '已複製至電腦剪貼簿，請先開啟畫面投射以自動貼上 Unicode 憑證。';

  @override
  String toolsFilledCredentialsAccountTabPassword(Object name) {
    return '已一鍵填充帳密「$name」（帳號 → Tab → 密碼）';
  }

  @override
  String toolsCopiedToPcClipboardUnicode(Object tag) {
    return '已複製$tag至電腦剪貼簿（Unicode 字元需開啟畫面投射才能自動同步貼上；請開啟投射或在投射視窗按 Ctrl+V）';
  }

  @override
  String toolsSyncedViaActiveMirroringPasted(Object tag) {
    return '已透過投射剪貼簿同步並貼上$tag';
  }

  @override
  String toolsPastedViaAndroidClipboard(Object tag) {
    return '已透過 Android 剪貼簿貼上$tag';
  }

  @override
  String toolsSentViaDirectAdbInput(Object tag) {
    return '已透過 ADB 直接輸入$tag';
  }

  @override
  String toolsSentToBackgroundKilledProcess(Object pkg) {
    return '已將 $pkg 移至背景並終止行程，從多工清單重新開啟即可測試狀態還原。';
  }

  @override
  String get toolsNoForegroundPackageDetectedRefresh => '未偵測到前景套件名稱，請先重新整理。';

  @override
  String get toolsDeeplinkDispatched => '已向裝置發送 DeepLink';

  @override
  String get toolsHttpProxyClearedDirectConnection => '已清除裝置 HTTP 代理（恢復直連）';

  @override
  String toolsHttpProxyApplied(Object endpoint) {
    return '已套用 HTTP 代理：$endpoint';
  }

  @override
  String get toolsPleaseEnterAValidProxy => '請輸入有效的代理主機 IP 與連接埠（1-65535）。';

  @override
  String get appsInternalDir => '內部目錄';

  @override
  String get appsExternalDir => '外部目錄';

  @override
  String get appsLoadingPackageMetadata => '正在讀取版本、SDK 與權限資訊...';

  @override
  String appsAllGrantedPermissions(Object length) {
    return '所有已授予權限（$length）';
  }

  @override
  String get appsSystemFixed => '系統鎖定';

  @override
  String get appsRevokeAll => '全部撤銷';

  @override
  String get appsGrantAll => '全部授予';

  @override
  String appsRuntimePermissions(Object length, Object length1) {
    return '執行時期權限一鍵開關（已授 $length/$length1）';
  }

  @override
  String get appsSupportsSingleApkSplitApks => '支援單一 APK、Split APKs 與批次安裝。';

  @override
  String appsDropToInstallApkS(Object apkCount, Object directoryCount) {
    return '放開以安裝 $apkCount 個 APK 並掃描 $directoryCount 個資料夾';
  }

  @override
  String get appsAutomaticallyDiscoversApkFilesInside =>
      '自動搜尋拖入資料夾內的所有 .apk 檔案。';

  @override
  String get appsAutoDetectsSplitApksVs => '放開後自動識別 Split APKs 合併安裝或逐一安裝。';

  @override
  String get appsInstallsImmediatelyWithOverwriteDowngrade =>
      '放開後立即開始安裝（自動啟用覆寫與降級參數 -r -d）。';

  @override
  String appsNonApkFileSWill(Object otherCount) {
    return '將自動略過一併拖入的 $otherCount 個非 APK 檔案。';
  }

  @override
  String get appsSupportsSingleApkSplitApks2 =>
      '支援單一 APK、Split APKs、多檔批次安裝或 APK 資料夾。';

  @override
  String get appsDropToInstallApk => '放開以安裝 APK';

  @override
  String get appsDropApkFileSOr => '請拖入 .apk 檔案或包含 .apk 檔案的資料夾。';

  @override
  String get appsUnsupportedFileType => '不支援的檔案類型';

  @override
  String get appsWaitForTheActiveInstall => '請等待目前安裝完成後再拖入新檔案。';

  @override
  String get appsInstallationInProgress => '正在安裝 APK，請稍候';

  @override
  String get appsNoMatchingPackages => '找不到符合的應用程式套件';

  @override
  String get appsClearData => '清資料';

  @override
  String get appsForceStop => '強制停止';

  @override
  String get appsBrowse => '選擇檔案';

  @override
  String get appsDragDropApkFilesSplit =>
      '直接將 .apk 檔案、Split APKs 或 APK 資料夾拖曳至此頁面任意處即可安裝';

  @override
  String get appsRefresh => '重新整理';

  @override
  String get appsInstallApk => '安裝 APK';

  @override
  String get appsPickOrDragAndDrop => '點擊選擇或直接拖放 .apk / Split APKs 至此分頁安裝';

  @override
  String get appsGridView => '格狀檢視';

  @override
  String get appsListView => '清單檢視';

  @override
  String get appsSystem => '系統應用';

  @override
  String get appsUser => '使用者應用';

  @override
  String appsSearchAppNamePackageOr(Object length, Object length1) {
    return '搜尋應用程式名稱、套件名稱或 APK 路徑（$length/$length1）...';
  }

  @override
  String appsDeviceIsNotReady(Object label) {
    return '裝置目前未就緒（$label），連線恢復後可管理應用程式。';
  }

  @override
  String get appsUninstall => '解除安裝';

  @override
  String get appsClearData2 => '清除資料';

  @override
  String get appsCopyPackage => '複製套件名稱';

  @override
  String get appsInternalDirDebugRoot => '內部目錄（Debug/Root）';

  @override
  String get appsExternalDataDir => '外部資料目錄';

  @override
  String get appsCopied => '已複製';

  @override
  String get appsMoreActions => '更多操作';

  @override
  String get appsPackageInfo => '套件詳情';

  @override
  String get appsExportApk => '匯出 APK';

  @override
  String get appsForceStop2 => '強制停止';

  @override
  String get appsLaunchApp => '啟動應用程式';

  @override
  String get appsUser2 => '使用者';

  @override
  String get appsSystem2 => '系統';

  @override
  String get appsTop => '前景';

  @override
  String get appsUninstall2 => '解除安裝';

  @override
  String get appsInternalDataDirDebugRoot => '內部私有資料目錄（Debug / Root）';

  @override
  String get appsExternalDataDir2 => '外部私有資料目錄';

  @override
  String get appsOpenAppDirectory => '開啟應用程式目錄';

  @override
  String appsForceStopped(Object pkg) {
    return '已強制停止 $pkg';
  }

  @override
  String appsLaunched(Object pkg) {
    return '已啟動 $pkg';
  }

  @override
  String appsUninstalled(Object pkg) {
    return '已解除安裝 $pkg';
  }

  @override
  String get appsUninstall3 => '確認解除安裝';

  @override
  String appsUninstallFrom(Object pkg, Object displayName) {
    return '確定要從 $displayName 解除安裝 \"$pkg\" 嗎？';
  }

  @override
  String get appsUninstallApp => '解除安裝應用程式';

  @override
  String appsClearedDataFor(Object pkg) {
    return '已清除 $pkg 的應用程式資料';
  }

  @override
  String get appsClearData3 => '確認清除';

  @override
  String appsClearAllLocalStorageAnd(Object pkg) {
    return '確定要清除 \"$pkg\" 的所有本機資料與快取嗎？';
  }

  @override
  String get appsClearAppData => '清除應用程式資料';

  @override
  String appsExportFailed(Object e) {
    return '匯出失敗：$e';
  }

  @override
  String appsExportedApkMb(Object packageName, Object mb) {
    return '匯出成功：$packageName.apk（$mb MB）';
  }

  @override
  String appsExportingApk(Object packageName) {
    return '正在匯出 $packageName.apk...';
  }

  @override
  String get appsApkInstallErrors => 'APK 安裝失敗詳情';

  @override
  String appsInstallFinishedSucceededFailed(Object succeeded, Object length) {
    return '安裝完成：成功 $succeeded 個，失敗 $length 個。';
  }

  @override
  String appsBatchInstallFinishedApkS(Object succeeded, Object ignoredNote) {
    return '批次安裝完成：成功安裝 $succeeded 個 APK！$ignoredNote';
  }

  @override
  String appsInstalledSplitApksSuccessfully(Object length, Object ignoredNote) {
    return 'Split APKs 合併安裝成功（共 $length 個分包）！$ignoredNote';
  }

  @override
  String appsInstalledSuccessfully(Object first, Object ignoredNote) {
    return '已成功安裝 $first！$ignoredNote';
  }

  @override
  String appsIgnoredNonApk(Object ignoredCount) {
    return '（已略過 $ignoredCount 個非 APK）';
  }

  @override
  String appsStreaming(Object label) {
    return '正在推送 $label...';
  }

  @override
  String appsStreaming2(
    Object label,
    Object pct,
    Object sentBytes,
    Object totalBytes,
    Object speed,
  ) {
    return '正在推送 $label · $pct%（$sentBytes/$totalBytes$speed）';
  }

  @override
  String appsVerifyingInstallingConfirmOnPhone(Object label) {
    return '正在驗證並安裝 $label（若手機彈出確認視窗請點擊允許）...';
  }

  @override
  String appsInstalling1(Object length, Object first) {
    return '正在批次安裝 (1/$length)：$first...';
  }

  @override
  String appsInstallingSplitApks(Object length) {
    return '正在合併安裝 $length 個 Split APKs...';
  }

  @override
  String get appsStartInstall => '開始安裝';

  @override
  String appsIgnoredNonApkItemS(Object length) {
    return '已自動略過 $length 個非 APK 項目。';
  }

  @override
  String get appsUsesAdbInstallRD => '使用 `adb install -r -d` 依序逐個安裝每個 APK。';

  @override
  String get appsUsesAdbInstallMultipleR =>
      '使用 `adb install-multiple -r -d` 將所有分包合併安裝為單一應用程式。';

  @override
  String appsInstallApkFiles(Object length) {
    return '安裝 $length 個 APK 檔案';
  }

  @override
  String get appsNoInstallableApkFilesFound =>
      '找不到可安裝的 .apk 檔案。請拖入 .apk 檔案或包含 APK 的資料夾。';

  @override
  String get appsAnApkInstallationIsAlready => '目前正在安裝 APK，請等待完成後再試。';

  @override
  String get filesPaneNew => '新增';

  @override
  String get filesPaneRename => '重新命名';

  @override
  String get filesPaneCopyPath => '複製路徑';

  @override
  String get filesPaneDownloadToPc => '下載至電腦';

  @override
  String get filesPaneSelect => '選取';

  @override
  String get filesPaneDeselect => '取消選取';

  @override
  String get filesPaneQuickPreview => '快速預覽';

  @override
  String get filesPaneViewEdit => '檢視／編輯';

  @override
  String get filesPanePlayVideo => '播放影片';

  @override
  String get filesPanePathCopied => '已複製路徑';

  @override
  String get filesPaneActions => '更多操作';

  @override
  String get filesPaneDragSelectedItemSTo => '拖曳已選取項目至對側窗格';

  @override
  String get filesPaneDropOnOppositePaneCopy => '拖放至對側窗格（複製／剪下）';

  @override
  String filesPaneItems(Object count) {
    return '$count 個項目';
  }

  @override
  String filesPaneDropPcFiles(Object paneName) {
    return '放開上傳電腦檔案 → $paneName';
  }

  @override
  String filesPaneDropToUploadFileS(Object totalFiles, Object paneName) {
    return '放開上傳 $totalFiles 個檔案 → $paneName';
  }

  @override
  String get filesPaneDropFilesNotFolders => '請拖入檔案（暫不支援資料夾）';

  @override
  String get filesPaneTransferInProgress => '正在傳輸中，請稍候';

  @override
  String get filesPaneRightPane => '右側窗格';

  @override
  String get filesPaneLeftPane => '左側窗格';

  @override
  String get filesPaneHoldShiftToMove => '  ·  按住 Shift 鍵可剪下移動';

  @override
  String filesPaneDropToCopyItemS(Object count, Object paneName) {
    return '放開以「複製」$count 個項目至$paneName';
  }

  @override
  String filesPaneDropToCutMoveItem(Object count, Object paneName) {
    return '放開以「剪下並移動」$count 個項目至$paneName';
  }

  @override
  String get filesPaneDoubleClickOpenDragTo => '按兩下開啟 · 拖曳框選／跨欄互傳';

  @override
  String filesPaneFoldersFiles(Object dirs, Object files) {
    return '$dirs 個資料夾 · $files 個檔案';
  }

  @override
  String get filesPaneClearSelectionEsc => '取消選取 (Esc)';

  @override
  String get filesPaneDeleteSelected => '刪除已選取';

  @override
  String get filesPaneDownloadToPc2 => '批次下載至電腦';

  @override
  String get filesPaneMove => '移動';

  @override
  String get filesPaneAll => '全選';

  @override
  String get filesPaneClear => '取消全選';

  @override
  String filesPaneSelected(Object length) {
    return '已選取 $length 項';
  }

  @override
  String get filesPaneEmptyFolder => '空白資料夾';

  @override
  String get filesPaneNoMatchingItems => '找不到符合的項目';

  @override
  String get filesPaneExternal => '外部目錄';

  @override
  String get filesPaneDescending => '降冪排列';

  @override
  String get filesPaneAscending => '升冪排列';

  @override
  String get filesPaneModifiedTime => '修改時間';

  @override
  String get filesPaneSize => '檔案大小';

  @override
  String get filesPaneName => '名稱';

  @override
  String get filesPaneSortBy => '排序方式';

  @override
  String get filesPaneToggleHidden => '顯示／隱藏隱藏檔案';

  @override
  String get filesPaneClearSelectionEsc2 => '取消全選 (Esc)';

  @override
  String filesPaneFilter(Object length) {
    return '篩選（$length）...';
  }

  @override
  String get filesPaneRefresh => '重新整理';

  @override
  String get filesPaneUploadPcFilesHere => '上傳電腦檔案至此資料夾';

  @override
  String get filesPaneNewFolder => '新增資料夾';

  @override
  String get filesPaneSyncLeftPaneToThis => '同步左側窗格至此資料夾';

  @override
  String get filesPaneSyncRightPaneToThis => '同步右側窗格至此資料夾';

  @override
  String get filesPaneEditPath => '編輯路徑';

  @override
  String get filesPaneParentFolder => '上一層資料夾';

  @override
  String get filesPaneBack => '返回';

  @override
  String get filesPaneRight => '右欄';

  @override
  String get filesPaneLeft => '左欄';

  @override
  String get filesPaneCopyToLeft => '複製至左欄';

  @override
  String get filesPaneCopyToRight => '複製至右欄';

  @override
  String get filesPaneMoveToLeft => '移動至左欄';

  @override
  String get filesPaneMoveToRight => '移動至右欄';

  @override
  String filesPaneDeletedItemS(Object deleted) {
    return '已刪除 $deleted 個項目';
  }

  @override
  String filesPaneDeletedError(Object deleted, Object length, Object lastErr) {
    return '已刪除 $deleted/$length 項。錯誤：$lastErr';
  }

  @override
  String get filesPaneDeleteAll => '全部刪除';

  @override
  String filesPanePermanentlyDeleteSelectedItemS(Object length) {
    return '確定要永久刪除已選取的 $length 個項目嗎？此操作無法復原。';
  }

  @override
  String get filesPaneBatchDelete => '批次刪除確認';

  @override
  String filesPaneDeleted(Object name) {
    return '已刪除 $name';
  }

  @override
  String get filesPaneDelete => '刪除';

  @override
  String filesPanePermanentlyDelete(Object fullPath) {
    return '確定要永久刪除 \"$fullPath\" 嗎？此操作無法復原。';
  }

  @override
  String get filesPaneDeleteItem => '刪除項目';

  @override
  String get filesPaneNewName => '新名稱';

  @override
  String get filesPaneFolderName => '資料夾名稱';

  @override
  String filesPaneMoreOpenFolderToBrowse(Object maxItems) {
    return '還有 $maxItems 個（請進入資料夾瀏覽）';
  }

  @override
  String get filesPaneNoSubfolders => '沒有子資料夾';

  @override
  String filesPaneCannotList(Object parentDir, Object e) {
    return '無法讀取 $parentDir：$e';
  }

  @override
  String filesPaneAndroidBlocksInternalStorageFor(Object clean) {
    return '非 Root 裝置上的正式版應用程式受沙箱保護，Android 禁止直接存取內部儲存空間（$clean）。';
  }

  @override
  String get filesPaneLargeFolderYouCanGo => '大型資料夾，您可以隨時返回或切換至其他資料夾。';

  @override
  String filesPaneOpening(Object name) {
    return '正在開啟「$name」';
  }

  @override
  String get filesPaneReadingFolderContents => '正在讀取資料夾內容...';

  @override
  String filesPaneReadItems(Object loadedCount) {
    return '已讀取 $loadedCount 個項目...';
  }

  @override
  String get filesGuidePrevNextPhoto => '上一張／下一張相片';

  @override
  String get filesGuideSaveEditToPhone => '儲存編輯回手機';

  @override
  String get filesGuideVideosStreamIntoALocal =>
      '影片透過高速 ADB sync 串流至本機快取，並自動啟動系統預設硬體影片播放器。';

  @override
  String get filesGuidePhotosRenderLazyThumbnailsDouble =>
      '相片自動載入縮圖，按兩下可放大檢視並使用 ← / → 鍵翻頁（HEIC/AVIF/SVG 可用系統檢視器開啟）。';

  @override
  String get filesGuideDoubleClickJsonXmlYaml =>
      '按兩下 JSON、XML、YAML、Kotlin、Dart、日誌或設定檔，支援語法標色與行號預覽、一鍵美化 JSON，並可直接線上編輯寫回手機。';

  @override
  String get filesGuideVideoCache => '影片快取硬解';

  @override
  String get filesGuideGallery => '相簿縮放翻頁 ← →';

  @override
  String get filesGuideSyntaxHighlightedCodeEditorRich => '語法標色程式碼編輯器與多媒體預覽';

  @override
  String get filesGuidePreviewEdit => '預覽與編輯';

  @override
  String get filesGuideMove => '移動';

  @override
  String get filesGuidePaste => '貼上';

  @override
  String get filesGuideCut => '剪下';

  @override
  String get filesGuideNewlyUploadedCopiedMovedOr =>
      '新上傳、複製、移動或建立的檔案會以翠綠色光暈與「新增」徽章標示，並自動捲動至可見範圍。';

  @override
  String get filesGuideDragFilesFromWindowsMacos =>
      '直接從 Windows/macOS/Linux 檔案總管將檔案拖曳至左欄或右欄，即可精準上傳至該資料夾。';

  @override
  String get filesGuideSelectItemsFirstClickOr =>
      '先選取項目（點擊或框選），再將醒目顯示的項目拖曳至對側窗格：放開於上方主區進行「複製」，拖至底部區域（或按住 Shift）則直接在裝置端「剪下並移動」。';

  @override
  String get filesGuideBottomStripCutMove => '底部區域：剪下並移動';

  @override
  String get filesGuideUpperZoneCopyHoldShift => '上方主區：複製\n（按住 Shift = 移動）';

  @override
  String get filesGuideNewAutoScroll => '新增標示 · 自動定位';

  @override
  String get filesGuideDropPcFilesToLeft => '拖放電腦檔案至\n左欄或右欄';

  @override
  String get filesGuideDragBetweenPanesToCopy => '窗格間拖曳複製／剪下，或直接拖放電腦檔案';

  @override
  String get filesGuideDragDrop => '拖放互傳';

  @override
  String get filesGuideClear => '取消';

  @override
  String get filesGuideDeleteConfirm => '確認刪除';

  @override
  String get filesGuideRange => '範圍選取';

  @override
  String get filesGuideToggle => '切換選取';

  @override
  String get filesGuideSelectedItemsShowAClean =>
      '已選取項目會顯示清晰高亮與拖曳柄；底部固定高度狀態列會原地切換為批次操作列，無論按兩下頂部或底部項目都不會跳動或遮擋。';

  @override
  String get filesGuidePressAndDragAnywhereOver =>
      '在未選取的列表區域或空白處按下滑鼠左鍵並拖曳即可繪製框選區域（不會誤觸檔案拖曳，拖至邊緣時自動捲動）。';

  @override
  String get filesGuideMarqueeBox => '拖曳框選';

  @override
  String get filesGuideDesktopNativeMultiSelectMarquee => '原生桌面多選習慣與滑鼠框選';

  @override
  String get filesGuideSelect => '框選多選';

  @override
  String get filesGuideBackUp => '返回／上一層';

  @override
  String get filesGuideOpenPreview => '開啟／預覽';

  @override
  String get filesGuideDoubleClick => '按兩下';

  @override
  String get filesGuideDragTheLeftRailEdge =>
      '拖曳最左側常用位置列邊緣可展開／收合圖示，拖曳中央調整桿可縮放左右窗格寬度。';

  @override
  String get filesGuideClickAnyBreadcrumbSegmentTo =>
      '點擊路徑列中的任意區段可快速返回上層，點擊其旁的「>」分隔符號可展開下拉選單切換同層或子資料夾。';

  @override
  String get filesGuideUseEachPaneSSync =>
      '使用各窗格的「同步」按鈕可將對側窗格切換至相同資料夾，或點擊頂部工具列的「交換左右欄」。';

  @override
  String get filesGuideClickEitherPaneToMake =>
      '點擊左欄或右欄可將其設為作用中窗格（醒目邊框提示），點擊左側常用位置書籤將導覽目前作用中的窗格。';

  @override
  String get filesGuideDrag => '可拖曳分隔';

  @override
  String get filesGuideLeftActive => '左欄 · 作用中';

  @override
  String get filesGuideTwoIndependentAndroidFoldersSide =>
      '左右並排兩個獨立的 Android 資料夾';

  @override
  String get filesGuideDualPane => '雙欄目錄';

  @override
  String get filesGuideNext => '下一步';

  @override
  String get filesGuideGotIt => '開始使用';

  @override
  String get filesGuidePrevious => '上一步';

  @override
  String get filesGuideSkip => '略過引導';

  @override
  String get filesGuide4QuickTipsToMaster => '4 個實用小技巧，快速掌握雙欄互傳與線上編輯';

  @override
  String get filesGuideFileManagerQuickGuide => '檔案管理快速指南';

  @override
  String get filesGuideWelcomeToMtDualPane => '歡迎使用 MT 雙欄檔案管理';

  @override
  String filesFoldersFiles(Object activeFolders, Object activeFiles) {
    return '$activeFolders 個資料夾 · $activeFiles 個檔案';
  }

  @override
  String get filesActiveRight => '作用中 · 右欄';

  @override
  String get filesActiveLeft => '作用中 · 左欄';

  @override
  String get filesDeveloper => '開發偵錯';

  @override
  String get filesStorage => '儲存空間';

  @override
  String get filesCollapseToIconRailOr => '收合為圖示列（或拖曳邊緣）';

  @override
  String get filesExpandSidebarOrDragEdge => '展開側邊欄（或拖曳邊緣）';

  @override
  String get filesPlaces => '常用位置';

  @override
  String get filesQuickGuideShortcuts => '操作指南與快速鍵';

  @override
  String get filesSwapPanes => '交換左右欄';

  @override
  String get filesClearClipboard => '清空剪貼簿';

  @override
  String get filesMtDualPaneExplorerCopy => 'MT 雙欄檔案總管 · 裝置端直接複製與移動';

  @override
  String get filesStorage2 => '手機儲存空間';

  @override
  String filesDeviceIsNotReady(Object label) {
    return '裝置目前未就緒（$label），連線恢復後可瀏覽檔案。';
  }

  @override
  String filesCopyingItemS(Object length, Object dstDir) {
    return '正在複製 $length 個項目 → $dstDir';
  }

  @override
  String filesMovingItemS(Object length, Object dstDir) {
    return '正在移動 $length 個項目 → $dstDir';
  }

  @override
  String filesSourceAndDestinationFoldersAre(Object dstDir) {
    return '來源與目的資料夾相同（$dstDir），請先切換目的資料夾。';
  }

  @override
  String filesDownloadFailed(Object e) {
    return '下載失敗：$e';
  }

  @override
  String get filesDownloadCancelled => '下載已取消';

  @override
  String filesDownloadedFileSTo(Object done, Object targetDir) {
    return '已下載 $done 個檔案至 $targetDir';
  }

  @override
  String filesDownloading(Object name) {
    return '正在下載 $name';
  }

  @override
  String filesDownloading2(Object v0, Object length, Object name) {
    return '正在下載 ($v0/$length) $name';
  }

  @override
  String get filesPleaseSelectAtLeastOne => '請至少選取一個檔案（暫不支援直接下載資料夾）。';

  @override
  String filesDownloaded(Object name, Object bytes) {
    return '下載完成：$name（$bytes）';
  }

  @override
  String filesUploadFailed(Object e) {
    return '上傳失敗：$e';
  }

  @override
  String get filesUploadCancelled => '上傳已取消';

  @override
  String filesUploadedFileSTo(
    Object length,
    Object targetDir,
    Object skippedNote,
  ) {
    return '已上傳 $length 個檔案至 $targetDir$skippedNote';
  }

  @override
  String filesSkippedFolderS(Object skippedDirs) {
    return '（已略過 $skippedDirs 個資料夾）';
  }

  @override
  String filesUploading(Object name, Object targetDir) {
    return '正在上傳 $name → $targetDir';
  }

  @override
  String filesUploading2(
    Object v0,
    Object length,
    Object name,
    Object targetDir,
  ) {
    return '正在上傳 ($v0/$length) $name → $targetDir';
  }

  @override
  String filesCopiedItemSFocusDestination(Object length, Object mod) {
    return '已複製 $length 個項目。請點擊目標窗格並按 $mod+V 貼上。';
  }

  @override
  String filesCutItemSFocusDestination(Object length, Object mod) {
    return '已剪下 $length 個項目。請點擊目標窗格並按 $mod+V 移動。';
  }

  @override
  String get filesFolderUploadIsNotSupported => '暫不支援直接拖曳資料夾上傳，請拖入檔案。';

  @override
  String get filesAFileOperationIsAlready => '目前正在執行檔案操作，請等待完成後再試。';

  @override
  String get filesPreviewSaveAs => '另存新檔...';

  @override
  String get filesPreviewShowCache => '顯示快取位置';

  @override
  String get filesPreviewPlayAgain => '再次播放';

  @override
  String get filesPreviewCachedLocallySoReopeningThis =>
      '已快取至本機，再次開啟此影片即可瞬間播放。';

  @override
  String get filesPreviewOpenedInYourSystemVideo => '已於系統預設影片播放器開啟';

  @override
  String get filesPreviewCachingVideoForPlayback => '正在快取影片以進行播放...';

  @override
  String get filesPreviewOpenWithSystemViewer => '使用系統檢視器開啟';

  @override
  String filesPreviewBuiltInRendererDoesNot(Object ext) {
    return '內建算繪器暫不直接解碼 $ext，請使用系統預設圖片檢視器無損檢視。';
  }

  @override
  String filesPreviewImageCachedLocally(Object ext) {
    return '$ext 圖片已快取至本機';
  }

  @override
  String get filesPreviewDownload => '下載';

  @override
  String get filesPreviewOpenInSystemApp => '使用系統應用程式開啟';

  @override
  String get filesPreviewNext => '下一張 (→)';

  @override
  String get filesPreviewPrevious => '上一張 (←)';

  @override
  String filesPreviewLoadingImage(Object rxBytes, Object totalBytes) {
    return '正在載入圖片（$rxBytes / $totalBytes）...';
  }

  @override
  String get filesPreviewSaveCtrlS => '儲存至手機 (Ctrl+S)';

  @override
  String get filesPreviewContentCopied => '已複製內容';

  @override
  String get filesPreviewRevert => '還原';

  @override
  String get filesPreviewFormatJson => '格式化 JSON';

  @override
  String get filesPreviewLargeFile260KbSyntax =>
      '大型檔案（>260 KB）：已暫停語法標色以維持 60fps 流暢捲動與編輯。';

  @override
  String get filesPreviewBinaryBytesDetectedEditingIs =>
      '偵測到二進位位元組內容，已停用編輯以防止檔案損毀。';

  @override
  String get filesPreviewView => '預覽';

  @override
  String get filesPreviewEnableWordWrap => '開啟自動換行';

  @override
  String get filesPreviewDisableWordWrap => '關閉自動換行（顯示行號）';

  @override
  String get filesPreviewSyntaxHighlighting => '語法標色';

  @override
  String get filesPreviewLines => '行';

  @override
  String get filesPreviewModified => '未儲存';

  @override
  String get filesPreviewDiscard => '捨棄修改';

  @override
  String filesPreviewDiscardYourEditsTo(Object name) {
    return '確定要捨棄對 \"$name\" 的編輯嗎？';
  }

  @override
  String get filesPreviewUnsavedChanges => '有未儲存的變更';

  @override
  String filesPreviewInvalidJson(Object e) {
    return '無效的 JSON：$e';
  }

  @override
  String filesPreviewSaveFailed(Object e) {
    return '儲存失敗：$e';
  }

  @override
  String filesPreviewSavedToDevice(Object name) {
    return '已儲存 $name 至裝置';
  }

  @override
  String get logcatJumpToBottom => '跳至底部';

  @override
  String logcatLatest(Object unseenWhileScrolledUp) {
    return '最新 (+$unseenWhileScrolledUp)';
  }

  @override
  String get logcatFullLogLineCopied => '已複製整行日誌';

  @override
  String get logcatWaitingForLogcatOutput => '等待 Logcat 日誌輸出...';

  @override
  String get logcatInvalidRegularExpression => '正規表示式語法無效';

  @override
  String get logcatExportLog => '匯出 .log';

  @override
  String get logcatClearDeviceLogcatLogcatC => '清空裝置緩衝區 (logcat -c)';

  @override
  String get logcatClearView => '清空畫面';

  @override
  String get logcatAutoScroll => '自動捲動';

  @override
  String get logcatWrap => '自動換行';

  @override
  String get logcatPause => '暫停';

  @override
  String get logcatResume => '繼續';

  @override
  String get logcatReconnect => '重新連線';

  @override
  String logcatLimit(Object maxCapacity) {
    return '上限 $maxCapacity';
  }

  @override
  String logcatLines(Object cap, Object cap1) {
    return '$cap 行（$cap1）';
  }

  @override
  String get logcatAdjustLogcatBufferLineLimit => '調整 Logcat 緩衝區行數上限';

  @override
  String get logcatUseRegex => '使用正規表示式';

  @override
  String get logcatInvalidRegularExpression2 => '正規表示式語法無效';

  @override
  String get logcatFilterByTagOrMessage => '依 Tag 或訊息內容篩選...';

  @override
  String get logcatRegexFilter => '正規表示式篩選...';

  @override
  String logcatDeviceIsNotReady(Object label) {
    return '裝置目前未就緒（$label），連線恢復後可檢視 Logcat。';
  }

  @override
  String get logcatNoLogEntriesToExport => '目前沒有可匯出的日誌項目';

  @override
  String get logcatClearedDeviceLogcatBuffer => '已清空裝置 Logcat 緩衝區';

  @override
  String get logcatLockForegroundApp => '鎖定前景應用程式';

  @override
  String get logcatClearAppFilter => '清除應用程式篩選';

  @override
  String get logcatAllAppsPickByName => '全部應用程式（依名稱選取）...';

  @override
  String get logcatClickToSelectAnApp => '點擊依名稱或套件名稱選取應用程式';

  @override
  String get logcatOffline => ' · 未執行';

  @override
  String logcatTrackingPackage(Object pkg) {
    return '正在追蹤套件：$pkg';
  }

  @override
  String logcatTracking(Object shownName, Object pkg) {
    return '正在追蹤：$shownName（$pkg）';
  }

  @override
  String get logcatNoForegroundAppDetected => '未偵測到前景應用程式';

  @override
  String get logcatCopyAll => '全部複製';

  @override
  String logcatCopiedLines(Object length) {
    return '已複製 $length 行';
  }

  @override
  String logcatLogContextLinesFreeMulti(Object length) {
    return '日誌上下文（共 $length 行 · 支援自由跨行選取）';
  }

  @override
  String get logcatInspectContext40Lines => '檢視上下文（±40 行）';

  @override
  String logcatFilterByTag(Object tag) {
    return '依 Tag「$tag」篩選';
  }

  @override
  String get logcatCopyFullLine => '複製整行';

  @override
  String get logcatCopySelectionCtrlC => '複製選取內容 (Ctrl+C)';

  @override
  String get logcatSelectionCopied => '已複製選取內容';

  @override
  String logcatCopiedSelectedLines(Object lineCount) {
    return '已複製選取的 $lineCount 行日誌';
  }

  @override
  String get logcatPickerSys => '系統';

  @override
  String get logcatPickerFg => '前景';

  @override
  String logcatPickerIndexingAppNames(Object hydrateDone, Object hydrateTotal) {
    return '正在建立應用程式名稱索引以支援搜尋（$hydrateDone/$hydrateTotal）...';
  }

  @override
  String logcatPickerTrackCustomPackageProcess(Object query) {
    return '追蹤自訂套件／行程：「$query」';
  }

  @override
  String logcatPickerTrackDirectly(Object query) {
    return '直接追蹤「$query」';
  }

  @override
  String get logcatPickerSearchAllApps => '在全部應用程式中搜尋';

  @override
  String get logcatPickerNoMatchingApps => '找不到符合的應用程式';

  @override
  String logcatPickerNoMatchInCurrentTab(Object allCount) {
    return '目前分頁無符合項目，要試試「全部 ($allCount)」嗎？';
  }

  @override
  String get logcatPickerLoadingInstalledApps => '正在載入已安裝的應用程式...';

  @override
  String get logcatPickerForeground => '目前前景：';

  @override
  String get logcatPickerAllApps => '全部應用程式';

  @override
  String logcatPickerAll(Object allCount) {
    return '全部 ($allCount)';
  }

  @override
  String logcatPickerRunning(Object runningCount) {
    return '執行中 ($runningCount)';
  }

  @override
  String logcatPickerUser(Object userCount) {
    return '使用者應用 ($userCount)';
  }

  @override
  String get logcatPickerSearchAppNameOrPackage =>
      '搜尋應用程式名稱或套件名稱（按 Enter 選取）...';

  @override
  String get logcatPickerRefreshAppList => '重新整理應用程式清單';

  @override
  String get logcatPickerSearchByAppDisplayName =>
      '依應用程式顯示名稱或套件名稱搜尋 · 執行中的應用程式置頂顯示';

  @override
  String get logcatPickerFilterLogcatByApp => '依應用程式篩選 Logcat';

  @override
  String get mirrorGuideChangesToMouseMappingApply => '滑鼠對應模式的變更將於下次啟動畫面投射時生效。';

  @override
  String get mirrorGuideChineseCjkTypingTipUhid =>
      '中文輸入與版面測試提示：預設已啟用「UHID 實體鍵盤」模式。在 Windows 上點擊投射視窗時會自動將電腦輸入法切換為英文，避免本機輸入法搶鍵，請直接使用手機輸入法輸入中／英文（按 Alt+K 可設定鍵盤配置）。若需顯示手機螢幕虛擬鍵盤以測試 adjustResize / imePadding 版面配置變化，可在投射面板即時切換「強制保留虛擬鍵盤」，無需重啟投射。';

  @override
  String get mirrorGuideClickTheMoonButtonOr =>
      '點擊右側工具列的月亮按鈕或按 Alt+O，即可僅關閉手機背光同時維持畫面投射運作（按 Alt+Shift+O 喚醒）。';

  @override
  String get mirrorGuideScreenOffMirroring => '關閉螢幕投射';

  @override
  String get mirrorGuidePushWindowToScreenTop =>
      '將投射視窗拖曳至螢幕頂端即可自動收合隱藏，滑鼠觸碰頂端邊緣即滑出。';

  @override
  String get mirrorGuideTopEdgeAutoHide => '靠頂自動隱藏';

  @override
  String get mirrorGuideGamePassthrough => '遊戲透傳';

  @override
  String get mirrorGuide3ButtonMRecents => '三鍵（中鍵多工）';

  @override
  String get mirrorGuideStandard => '標準模式';

  @override
  String get mirrorGuideNativeScrcpyMouseKeyboardShortcuts =>
      '零延遲原生 scrcpy 滑鼠與鍵盤快速鍵';

  @override
  String get mirrorGuidePhysicalKeyboardSettings => '手機實體鍵盤設定';

  @override
  String get mirrorGuideRecentsAppSwitch => '多工切換（無側鍵單手神器）';

  @override
  String get mirrorPanel30sBuffer => '30s 回放緩衝';

  @override
  String get mirrorPanelKeepALowOverhead30s =>
      '維持低負擔的 30 秒循環錄影緩衝，遇到偶發 Bug 時可隨時回溯匯出影片與日誌';

  @override
  String get mirrorPanelStop30sTimeMachineRolling => '停止 30 秒時光機循環緩衝';

  @override
  String mirrorPanelSave30sS(Object secs) {
    return '儲存近 30s (${secs}s)';
  }

  @override
  String get mirrorPanelSaving30s => '正在匯出 30s...';

  @override
  String get mirrorPanelSaveTheLast30sRolling =>
      '立即匯出最近約 30 秒的循環影片與同步 Logcat 日誌';

  @override
  String mirrorPanelOpenedPhysicalKeyboardSettingsOn(Object displayName) {
    return '已在 $displayName 上開啟「實體鍵盤」設定。';
  }

  @override
  String get mirrorPanelPhoneKeyboardSettings => '手機鍵盤設定';

  @override
  String get mirrorPanelPhoneKeyboardSettings2 => '手機實體鍵盤設定';

  @override
  String get mirrorPanelOpenAndroidPhysicalKeyboardSettings =>
      '開啟 Android「實體鍵盤」設定，以設定 UHID 輸入所使用的手機輸入法（或在投射視窗內按 Alt+K）。';

  @override
  String get mirrorPanelForceSoftKeyboard => '強制保留虛擬鍵盤';

  @override
  String get mirrorPanelForceAndroidToShowThe =>
      '強制 Android 顯示完整螢幕虛擬鍵盤（保留真實鍵盤高度以測試 adjustResize / imePadding 版面變化），避免縮成浮動輸入列。中斷連線時將自動還原手機原始設定。';

  @override
  String get mirrorPanelPreferTextInput => '優先文字注入';

  @override
  String get mirrorPanelAoaHardwareUsb => 'AOA 硬體鍵盤（僅 USB）';

  @override
  String get mirrorPanelSdkInjectCompat => 'SDK 注入（相容模式）';

  @override
  String get mirrorPanelUhidPhysicalRecommended => 'UHID 實體鍵盤（推薦）';

  @override
  String get mirrorPanelKeyboardInput => '鍵盤輸入模式';

  @override
  String mirrorPanelSavedSClipLogcat(
    Object estimatedDurationSeconds,
    Object outputDir,
  ) {
    return '已匯出最近約 $estimatedDurationSeconds 秒影片與同步日誌：$outputDir';
  }

  @override
  String get mirrorPanelSaveLast30s => '儲存近 30s';

  @override
  String get mirrorPanel30sTimeMachineRollingBuffer =>
      '已啟動 30 秒時光機循環緩衝（每 15 秒分段循環）';

  @override
  String get mirrorPanelStopped30sRollingBufferAnd => '已停止 30 秒循環緩衝並清理暫存片段';

  @override
  String get mirrorPanel30sTimeMachineBuffer => '30 秒時光機循環緩衝';

  @override
  String get mirrorPanelSoftKeyboardToggle => '切換手機虛擬鍵盤';

  @override
  String get mirrorPanelOnScreenSoftKeyboardHidden =>
      '已關閉：UHID/AOA 實體鍵盤啟用時隱藏螢幕虛擬鍵盤（即時生效）。';

  @override
  String get mirrorPanelOnScreenSoftKeyboardForced =>
      '已開啟：強制顯示完整螢幕虛擬鍵盤以利版面配置測試（即時生效）。';

  @override
  String get bridgeDialogUninstallPlugin => '解除安裝外掛程式';

  @override
  String get bridgeDialogOpenPluginsFolder => '開啟外掛程式資料夾';

  @override
  String get bridgeDialogRunning => '執行中';

  @override
  String bridgeDialogInstalledV(Object installedVersion) {
    return '已安裝 v$installedVersion';
  }

  @override
  String get bridgeDialogDisabledInIde => '已在 IDE 中停用';

  @override
  String get bridgeDialogAfterRestartingAndroidStudioThis =>
      '重新啟動 Android Studio 後，此對話方塊與底部狀態列的 AS 徽章將於 3 秒內自動連線啟用。';

  @override
  String get bridgeDialogConnectedSwitchBetweenMultipleAndroid =>
      '已連線！隨時切換不同的 Android Studio 專案視窗即可自動跟隨同步。';

  @override
  String get bridgeDialogRestartAndroidStudioToAuto =>
      '重啟 Android Studio，零設定自動連線';

  @override
  String get bridgeDialogSelectAll => '全選';

  @override
  String get bridgeDialogDeselectAll => '取消全選';

  @override
  String bridgeDialogOneClickInstallToAndroid(Object length) {
    return '一鍵安裝至所選 Android Studio ($length)';
  }

  @override
  String bridgeDialogReinstallRepair(Object length) {
    return '重新安裝／修復 ($length)';
  }

  @override
  String get bridgeDialogExtractsFscrcpyAndroidStudioCompanion =>
      '自動將 fscrcpy-android-studio-companion 解壓縮至所選的 plugins 資料夾。';

  @override
  String get bridgeDialogOneClickInstall => '一鍵安裝';

  @override
  String get bridgeDialogNoStandardAndroidStudioConfig =>
      '未自動偵測到標準 Android Studio 設定資料夾。請點擊下方「匯出外掛 ZIP」，接著於 Android Studio 開啟 Settings -> Plugins -> 齒輪圖示 -> Install Plugin from Disk...';

  @override
  String get bridgeDialogSelectTargetIdeVersionS =>
      '請勾選目標 IDE 版本以離線安裝內建的 87 KB 外掛程式。';

  @override
  String get bridgeDialogDetectedLocalAndroidStudio => '已偵測到本機 Android Studio';

  @override
  String get bridgeDialogAttachDebugger => '附加偵錯器';

  @override
  String get bridgeDialogPsiJumpToSource => 'PSI 跳轉原始碼';

  @override
  String get bridgeDialogGutterActivityDeeplink => '行號旁啟動 Activity/DeepLink';

  @override
  String get bridgeDialog1ClickMirror => '一鍵投射';

  @override
  String bridgeDialogAlignedWithAndroidStudioAdb(Object studioAdb) {
    return '已對齊 Android Studio ADB：$studioAdb';
  }

  @override
  String bridgeDialogOpenProjects(Object length) {
    return '已開啟的專案（$length 個）';
  }

  @override
  String get bridgeDialogExportPluginZip => '匯出外掛 ZIP';

  @override
  String get bridgeDialogPluginInstallationMultiIdeManagement =>
      '外掛程式安裝與多 IDE 版本管理';

  @override
  String get bridgeDialogRescanAndroidStudio => '重新掃描本機 Android Studio';

  @override
  String bridgeDialogConnectedToWs1270(
    Object ideName,
    Object ideVersion,
    Object port,
  ) {
    return '已連線至 $ideName $ideVersion · ws://127.0.0.1:$port';
  }

  @override
  String get bridgeDialogAndroidStudioCompanion => 'Android Studio 隨附外掛';

  @override
  String bridgeDialogExportFailed(Object e) {
    return '匯出失敗：$e';
  }

  @override
  String bridgeDialogExportedPluginZipToIn(Object path) {
    return '已匯出外掛 ZIP 至 $path。請於 Android Studio 執行：Settings -> Plugins -> 齒輪圖示 -> Install Plugin from Disk...';
  }

  @override
  String bridgeDialogCannotUninstallWhileIsRunning(Object displayName) {
    return '$displayName 正在執行並鎖定 JAR 檔案，無法解除安裝。請先關閉 Android Studio 後再重試。';
  }

  @override
  String bridgeDialogRemovedPluginFromRestartAndroid(Object displayName) {
    return '已從 $displayName 移除外掛程式，請重新啟動 Android Studio 使變更生效。';
  }

  @override
  String bridgeDialogOneClickInstallFailed(Object e) {
    return '一鍵安裝失敗：$e';
  }

  @override
  String get bridgeDialogCouldNotOverwritePluginWhile =>
      'Android Studio 執行中並鎖定了舊版外掛 JAR，無法覆寫。請關閉 Android Studio 後重試，或點擊「匯出外掛 ZIP」。';

  @override
  String get diagUnauthorizedTitle => '裝置尚未授權 USB 偵錯';

  @override
  String get diagUnauthorizedSuggestion => '請在手機螢幕上點擊「允許 USB 偵錯」，然後重新啟動畫面投射。';

  @override
  String get diagDeviceNotFoundTitle => '找不到目標 ADB 裝置';

  @override
  String get diagDeviceNotFoundSuggestion => '裝置可能已中斷連線，請檢查 USB 連接線或無線連線狀態。';

  @override
  String get diagCodecUnsupportedTitle => '裝置影片編碼器不支援目前參數';

  @override
  String get diagCodecUnsupportedSuggestion =>
      '部分機型不支援 H.265/AV1 或過高解析度，建議切換為 H.264 並調降最大尺寸後重試。';

  @override
  String get diagAudioFailedTitle => '音訊轉發初始化失敗';

  @override
  String get diagAudioFailedSuggestion =>
      'Android 10 或更舊版本及部分 ROM 不支援原生音訊轉發，建議關閉音訊後重試。';

  @override
  String get diagReverseFailedTitle => 'ADB 反向通道建立失敗';

  @override
  String get diagReverseFailedSuggestion =>
      '可能發生本機連接埠衝突或裝置不支援 adb reverse，建議啟用 --force-adb-forward 後重試。';

  @override
  String get diagKeyboardInitFailedTitle => '實體鍵盤模擬初始化失敗';

  @override
  String get diagKeyboardInitFailedSuggestion =>
      '裝置核心不支援 UHID 或無線模式不支援 AOA 鍵盤，建議切換為 SDK 鍵盤注入模式後重試。';

  @override
  String get accentCobalt => '鈷藍';

  @override
  String get accentEmerald => '翡翠綠';

  @override
  String get accentIndigo => '靛青紫';

  @override
  String get accentCyan => '極光青';

  @override
  String get accentAmber => '琥珀橙';

  @override
  String get accentRose => '玫瑰紅';

  @override
  String get accentSlate => '石墨灰';

  @override
  String wirelessFoundPairingService(String address) {
    return '發現配對服務 $address，正在執行 TLS 配對...';
  }

  @override
  String get wirelessPairedWaitingConnect => '配對成功！正在等待無線偵錯連線連接埠...';

  @override
  String wirelessPairingFailed(String detail) {
    return '配對失敗：$detail';
  }

  @override
  String wirelessConnectedTarget(String target) {
    return '已連線：$target';
  }

  @override
  String get wirelessEnterIpPort => '請輸入裝置的 IP:Port（例如 192.168.1.25:5555）';

  @override
  String get wirelessConnectionRequestSent => '已發送連線請求';

  @override
  String get wirelessEnterPairIpAndCode => '請輸入配對 IP:Port 與 6 位數配對碼';

  @override
  String get wirelessPairFailedVerify => '配對失敗，請確認配對碼與連接埠尚未失效。';

  @override
  String wirelessPairedAndConnected(String detail) {
    return '配對並連線成功：$detail';
  }

  @override
  String get wirelessPairedManualConnectHint =>
      '配對成功！若裝置未自動上線，請至「IP 直連」分頁手動連線。';

  @override
  String get mirrorToastDropBusy => '檔案傳輸或 APK 安裝正在進行中...';

  @override
  String get mirrorToastDropEmpty => '找不到可安裝的 APK 或可上傳的檔案';

  @override
  String mirrorToastSendingInit(String label) {
    return '正在傳輸 $label (0%)...';
  }

  @override
  String mirrorToastSendingProgress(String label, int pct, String speedEta) {
    return '正在傳輸 $label · $pct%$speedEta';
  }

  @override
  String mirrorToastVerifyingInstall(String label) {
    return '正在驗證並安裝 $label（若手機彈出提示請點擊允許）...';
  }

  @override
  String mirrorToastStreamingInit(String label) {
    return '正在推送 $label (0%)...';
  }

  @override
  String mirrorToastStreamingProgress(String label, int pct, String speedEta) {
    return '正在推送 $label · $pct%$speedEta';
  }

  @override
  String mirrorToastSplitApks(int count) {
    return '$count 個 Split APKs';
  }

  @override
  String mirrorToastInstalledApks(int count) {
    return '已安裝 $count 個 APK';
  }

  @override
  String mirrorToastSentFiles(int count) {
    return '已傳輸 $count 個檔案 -> /sdcard/Download';
  }

  @override
  String mirrorToastFailedItems(int count, String firstError) {
    return '$count 項失敗（$firstError）';
  }

  @override
  String get mirrorToastDone => '✓ 完成';

  @override
  String mirrorToastEta(String eta) {
    return '剩餘 $eta';
  }

  @override
  String mirrorToastInstallingApk(String name) {
    return '正在安裝 $name...';
  }

  @override
  String get mirrorToastApkInstalled => '✓ APK 安裝成功';

  @override
  String mirrorToastSendingFile(String name) {
    return '正在傳輸 $name...';
  }

  @override
  String get mirrorToastFilePushed => '✓ 檔案已推送至裝置';

  @override
  String mirrorToastTransferFailed(String detail) {
    return '✕ 傳輸／安裝失敗：$detail';
  }

  @override
  String recordToastSaved(String fileName) {
    return '錄影已儲存: $fileName';
  }

  @override
  String recordToastFailed(String error) {
    return '錄影失敗: $error';
  }

  @override
  String get recordErrTooShort => '錄影時間過短，尚未擷取到影片影格。';

  @override
  String recordErrAbnormalExit(int exitCode) {
    return 'scrcpy 錄影異常結束 (exitCode=$exitCode)';
  }

  @override
  String timeMachineToastSaved(String packageName) {
    return '時光機已儲存崩潰快照: $packageName';
  }

  @override
  String shellJumpedInAs(String project) {
    return '已在 Android Studio 跳轉原始碼（$project）';
  }

  @override
  String get shellJumpedInAsSimple => '已在 Android Studio 跳轉原始碼';

  @override
  String shellNewVersionAvailable(String version) {
    return '發現新版本 fScrcpy v$version（支援免安裝原地更新）。';
  }

  @override
  String shellNewVersionBetaAvailable(String version) {
    return '發現新版本 fScrcpy v$version（Beta）（支援免安裝原地更新）。';
  }

  @override
  String shellDropInstallOrSendTo(String deviceName) {
    return '放開以安裝 APK 或傳輸檔案至 $deviceName';
  }

  @override
  String get appsBatchInstallRecommended => '批次安裝（推薦）';

  @override
  String get appsBatchInstallIndependent => '批次安裝（獨立套件）';

  @override
  String get appsSplitApksRecommended => 'Split APKs 合併安裝（推薦）';

  @override
  String get appsSplitApksSingleApp => 'Split APKs（單一應用）';

  @override
  String appsSkippedProtectedPermissions(String permissions) {
    return '已略過系統受保護權限：$permissions';
  }

  @override
  String bridgeInstalledSuccess(String version, String names) {
    return '已成功安裝 v$version 至 $names。請重啟 Android Studio 以啟用自動連線！';
  }

  @override
  String bridgeInstalledSuccessReEnabled(String version, String names) {
    return '已成功安裝 v$version 至 $names（並已從 disabled_plugins.txt 自動重新啟用）。請重啟 Android Studio 以啟用自動連線！';
  }

  @override
  String bridgeInstalledPartialLocked(int okCount, int totalCount) {
    return '已安裝至 $okCount/$totalCount 個 IDE。請先關閉執行中的 Android Studio 以更新鎖定的 JAR，或匯出 ZIP。';
  }

  @override
  String bridgeInstalledPartialError(
    int okCount,
    int totalCount,
    String error,
  ) {
    return '已安裝至 $okCount/$totalCount 個 IDE。$error';
  }

  @override
  String bridgeLocalReady(String port) {
    return '本機 Bridge 已就緒（127.0.0.1:$port）';
  }

  @override
  String bridgeLocalReadyWithBundled(String port, String version) {
    return '本機 Bridge 已就緒（127.0.0.1:$port）· 內建外掛 v$version';
  }

  @override
  String bridgeAlignAsAdb(String name) {
    return '對齊 AS ADB ($name)';
  }

  @override
  String bridgeUpdateAvailableOld(String version) {
    return '可更新（目前 $version）';
  }

  @override
  String get bridgeOldVersionFallback => '舊版';

  @override
  String filesPaneSelectAllShortcut(String shortcut) {
    return '全選 ($shortcut)';
  }

  @override
  String filesPaneDropCutMoveTo(int count, String paneName) {
    return '拖放至此處以「剪下並移動」$count 個項目至 $paneName';
  }

  @override
  String get filesBookmarkStorage => '內部儲存空間';

  @override
  String get filesBookmarkDownload => '下載';

  @override
  String get filesBookmarkDcim => '相簿';

  @override
  String get filesBookmarkPictures => '圖片';

  @override
  String get filesBookmarkDocuments => '文件';

  @override
  String get filesBookmarkAppData => '應用程式資料';

  @override
  String get filesBookmarkLocalTmp => '本機暫存';

  @override
  String filesCannotMoveIntoSelf(String name) {
    return '無法將資料夾 \"$name\" 移動至其自身子目錄中。';
  }

  @override
  String filesCannotCopyIntoSelf(String name) {
    return '無法將資料夾 \"$name\" 複製至其自身子目錄中。';
  }

  @override
  String filesMovedPartial(int okCount, int totalCount, String error) {
    return '已移動 $okCount/$totalCount 項。錯誤：$error';
  }

  @override
  String filesCopiedPartial(int okCount, int totalCount, String error) {
    return '已複製 $okCount/$totalCount 項。錯誤：$error';
  }

  @override
  String filesMovedItemsTo(int count, String dstDir) {
    return '已移動 $count 個項目至 $dstDir';
  }

  @override
  String filesCopiedItemsTo(int count, String dstDir) {
    return '已複製 $count 個項目至 $dstDir';
  }

  @override
  String filesPasteMoveToLeft(int count) {
    return '移動 $count → 左';
  }

  @override
  String filesPasteMoveToRight(int count) {
    return '移動 $count → 右';
  }

  @override
  String filesPasteCopyToLeft(int count) {
    return '貼上 $count → 左';
  }

  @override
  String filesPasteCopyToRight(int count) {
    return '貼上 $count → 右';
  }

  @override
  String filesActiveLeftSummary(int folders, int files) {
    return '作用中（左欄）：$folders 個資料夾 · $files 個檔案';
  }

  @override
  String filesActiveRightSummary(int folders, int files) {
    return '作用中（右欄）：$folders 個資料夾 · $files 個檔案';
  }

  @override
  String filesGuideShortcutsFullMac(String mod) {
    return '支援 $mod+點擊 切換選取、Shift+點擊 範圍選取、$mod+A 全選、Delete（或 Cmd+Backspace）二次確認刪除，以及 Esc 取消選取。';
  }

  @override
  String filesGuideShortcutsFull(String mod) {
    return '支援 $mod+點擊 切換選取、Shift+點擊 範圍選取、$mod+A 全選、Delete（二次確認刪除），以及 Esc 取消選取。';
  }

  @override
  String logcatExportedLines(String count) {
    return '已匯出 $count 行日誌';
  }

  @override
  String get logcatOpenContextTooltip => '展開上下文（±40 行）';

  @override
  String logcatFilterByTagTooltip(String tag) {
    return '依 Tag「$tag」篩選';
  }

  @override
  String get logcatCopyFullLineTooltip => '複製整行';

  @override
  String settingsNewVersionAvailable(String version) {
    return '發現新版本：v$version';
  }

  @override
  String settingsNewVersionPrerelease(String version) {
    return '發現新版本：v$version（預覽版）';
  }

  @override
  String get settingsMouseStandard => '標準模式（推薦）';

  @override
  String get settingsMouseThreeButton => '三鍵（中鍵多工）';

  @override
  String get settingsMouseGamePassthrough => '遊戲透傳';

  @override
  String get settingsShortcutsKeyboardDesc => '當投射視窗獲得焦點時立即生效的內建 scrcpy 鍵盤快速鍵。';

  @override
  String toolsOpenedInAs(String project) {
    return '已在 Android Studio 開啟原始碼（$project）';
  }

  @override
  String get toolsOpenedInAsSimple => '已在 Android Studio 開啟原始碼';

  @override
  String get toolsProbeTopActivity => '前景 Activity';

  @override
  String get toolsProbeDisplayDpi => '螢幕解析度與 DPI';

  @override
  String get toolsProbeWlanIp => 'WLAN IP';

  @override
  String get toolsProbeBatteryInfo => '電池資訊';

  @override
  String get toolsSampleTestPhone => '測試手機號碼';

  @override
  String get toolsSampleOtpCode => '驗證碼';

  @override
  String get toolsSampleChineseText => '中文測試文字';

  @override
  String toolsSnippetAccountLabel(String name) {
    return '$name · 帳號';
  }

  @override
  String toolsSnippetPasswordLabel(String name) {
    return '$name · 密碼';
  }

  @override
  String get mirrorToastScreenshotSavedCopied => '截圖已儲存並複製至剪貼簿';

  @override
  String get mirrorToastScreenshotSaved => '截圖已儲存';

  @override
  String get mirrorToastRecordingStarted => '開始錄影...';

  @override
  String get mirrorToastScreenOff => '已關閉手機螢幕（按 Alt+Shift+O 喚醒）';

  @override
  String get mirrorToastScreenOn => '已喚醒手機螢幕';

  @override
  String mirrorToastActionFailed(String error) {
    return '操作失敗: $error';
  }

  @override
  String get iosNavTitle => 'iOS / iPadOS';

  @override
  String get iosNavSubtitleDefault => 'AirPlay 2 投屏 + WDA 操控';

  @override
  String get iosNavSubtitleMirroring => 'AirPlay 投屏中';

  @override
  String get iosNavSubtitleListening => 'AirPlay 等待連線...';

  @override
  String get iosNavSubtitleControlled => 'WDA 操控已連線';

  @override
  String get iosWorkspaceTitle => 'iOS / iPadOS 投屏與操控工作台';

  @override
  String get iosWorkspaceSubtitle =>
      '與 Android 完全解耦：AirPlay 2 零門檻高畫質無線投屏 + 純軟體 WebDriverAgent (WDA) 精準鍵鼠操控。';

  @override
  String get iosRefreshEnv => '重新整理環境';

  @override
  String get iosAirPlayCardTitle => 'AirPlay 2 無線投屏（開箱即用）';

  @override
  String get iosAirPlayCardDesc =>
      '無需傳輸線、無需簽名與越獄，透過 UxPlay 為 iPhone 和 iPad 提供 60fps 高畫質畫面與音訊同步。';

  @override
  String get iosAirPlayStart => '啟動 AirPlay 接收端';

  @override
  String get iosAirPlayStop => '停止接收端';

  @override
  String get iosAirPlayStatusStopped => '未啟動';

  @override
  String get iosAirPlayStatusStarting => '啟動中...';

  @override
  String get iosAirPlayStatusListening => '等待 iPhone / iPad 鏡像連線';

  @override
  String get iosAirPlayStatusMirroring => '正在投屏';

  @override
  String get iosAirPlayStatusError => '異常';

  @override
  String iosEnvUxPlayReady(String source) {
    return 'UxPlay 已就緒（$source）';
  }

  @override
  String get iosEnvUxPlayMissing => '未偵測到 UxPlay';

  @override
  String get iosEnvUxPlayMissingHint =>
      '請安裝 UxPlay（Windows 可用 uxplay-windows / MSYS2；macOS 執行 brew install uxplay；Linux 執行 apt install uxplay），或點擊下方手動指定 uxplay 執行檔。';

  @override
  String get iosEnvBrowseUxPlay => '選擇 uxplay';

  @override
  String get iosEnvClearUxPlay => '重設';

  @override
  String get iosEnvBonjourNative => 'mDNS：macOS 原生支援';

  @override
  String get iosEnvBonjourRunning => 'Bonjour 服務：執行中';

  @override
  String get iosEnvBonjourStopped => 'Bonjour 服務：未啟動';

  @override
  String get iosEnvBonjourMissing => 'Bonjour：未安裝（Windows AirPlay 探索必需）';

  @override
  String iosEnvUsbBridgeReady(String tool) {
    return 'USB 轉發工具：$tool';
  }

  @override
  String get iosEnvUsbBridgeMissing => 'USB 轉發：未安裝（仍可直連區域網路 WDA）';

  @override
  String get iosReceiverNameLabel => 'AirPlay 接收端名稱';

  @override
  String get iosResolutionLabel => '最大解析度';

  @override
  String get iosFpsLabel => '幀率';

  @override
  String get iosAudioToggle => '同步轉發裝置音訊';

  @override
  String get iosLowLatencyToggle => '低延遲模式';

  @override
  String get iosPinToggle => '啟用 4 位數 PIN 碼保護';

  @override
  String get iosPinCodeHint => '4 位數字（留空隨機產生）';

  @override
  String iosActivePinBanner(String pin) {
    return '目前投屏 PIN 碼：$pin';
  }

  @override
  String iosConnectedDeviceLabel(String name) {
    return '已連線裝置：$name';
  }

  @override
  String get iosAirPlayGuideTitle => '連線步驟（iPhone 與 iPad 通用）';

  @override
  String iosAirPlayGuideSteps(String name) {
    return '1. 確保電腦與 iPhone / iPad 位於同一區域網路 Wi-Fi。\n2. 點擊上方「啟動 AirPlay 接收端」。\n3. 在 iPhone / iPad 下拉控制中心 → 點擊「螢幕鏡像輸出」→ 選擇「$name」即可投屏。';
  }

  @override
  String get iosAirPlayConsoleTitle => 'AirPlay 接收端日誌';

  @override
  String get iosWdaCardTitle => '純軟體鍵鼠操控（WebDriverAgent）';

  @override
  String get iosWdaCardDesc =>
      '無需額外藍牙硬體，支援 iOS / iPadOS 像素級點擊、長按、拖曳滑動、滾輪、鍵盤打字與實體快速鍵。';

  @override
  String get iosWdaEndpointLabel => 'WDA 服務位址';

  @override
  String get iosWdaMjpegPortLabel => 'MJPEG 連接埠';

  @override
  String get iosWdaAutoForwardUsb => '自動 USB 連接埠轉發（8100 / 9100）';

  @override
  String get iosWdaConnect => '連線 WDA 操控';

  @override
  String get iosWdaConnecting => '連線中...';

  @override
  String get iosWdaDisconnect => '中斷連線';

  @override
  String get iosWdaStatusConnected => 'WDA 已連線';

  @override
  String get iosWdaStatusDisconnected => '未連線';

  @override
  String get iosWdaTransportMjpeg => '即時 MJPEG 串流';

  @override
  String get iosWdaTransportPoll => '截幀同步畫面';

  @override
  String get iosWdaUsbForwardedBadge => 'USB 通道';

  @override
  String get iosWdaCanvasEmptyTitle => 'iOS / iPadOS 互動式即時操控畫布';

  @override
  String get iosWdaCanvasEmptyHint =>
      '點擊上方「連線 WDA 操控」後，即可在此畫布上直接對 iPhone / iPad 進行點擊、長按、拖曳滑動、滾輪翻頁與鍵盤打字。\n提示：搭配左側 AirPlay 2 可同時獲得 60fps 原生音畫 + WDA 精準操控！';

  @override
  String get iosWdaCanvasInteractionHint =>
      '單擊 = 點按 · 長按 = 觸發選單 · 拖曳 = 滑動 · 滾輪 = 上下捲動';

  @override
  String get iosWdaActionHome => '主畫面';

  @override
  String get iosWdaActionLock => '鎖定螢幕';

  @override
  String get iosWdaActionUnlock => '喚醒';

  @override
  String get iosWdaActionVolDown => '音量 -';

  @override
  String get iosWdaActionVolUp => '音量 +';

  @override
  String get iosWdaActionRefreshSize => '同步橫直向';

  @override
  String get iosWdaActionScreenshot => '截圖';

  @override
  String iosWdaScreenshotSaved(String path) {
    return 'iOS 截圖已儲存：$path';
  }

  @override
  String get iosWdaTypeHint => '輸入文字傳送到 iPhone / iPad（支援中英文直接輸入）...';

  @override
  String get iosWdaSendTextBtn => '傳送';

  @override
  String get iosWdaSetupGuideTitle => '如何啟用 WDA 操控（首次設定說明）';

  @override
  String get iosWdaSetupGuideBody =>
      '1. 在 iPhone / iPad 開啟「開發者模式」（設定 → 隱私權與安全性 → 開發者模式）。\n2. 在裝置上安裝並啟動 Appium WebDriverAgent (WDA)。\n3. 透過 USB 連線（本機已安裝 iproxy / pymobiledevice3 / go-ios 時將自動轉發到 127.0.0.1:8100），或直接填寫裝置區域網路 WDA 位址。';

  @override
  String get iosTabAirPlay => 'iPhone / iPad';

  @override
  String get iosDownloadUxPlay => '一鍵下載 UxPlay';

  @override
  String get iosInstallUxPlayBrew => '透過 Homebrew 安裝';

  @override
  String get iosImportUxPlayZip => '匯入離線 ZIP';

  @override
  String get iosRuntimeCardTitle => 'iOS / iPadOS AirPlay 執行環境（UxPlay）';

  @override
  String get iosRuntimeCardDesc =>
      'Windows 發行版已內建，也支援隨時線上免費一鍵下載或匯入離線 ZIP（優先順序：自訂 → 應用託管 → 內建 → 系統 PATH）。';

  @override
  String get iosAirPlayListeningTileTitle => 'AirPlay 等待投屏';

  @override
  String iosAirPlayListeningTileSubtitle(String name) {
    return '螢幕鏡像選擇「$name」';
  }

  @override
  String get iosSourceBundled => '應用內建';

  @override
  String get iosSourceManaged => '已下載託管';

  @override
  String get iosSourceCustom => '自訂';

  @override
  String get iosOpenIosPanel => '開啟操控面板';

  @override
  String get iosOnboardingBtn => '投屏 iPhone / iPad';

  @override
  String get iosOnboardingCardTitle => '支援 iOS / iPadOS 投屏與操控';

  @override
  String get iosOnboardingCardSubtitle =>
      '零簽名 AirPlay 2 高畫質音畫投屏 + 純軟體 WDA 鍵鼠精準操控；插上 USB 或開啟 AirPlay 後自動出現在左側裝置列表。';

  @override
  String get guideBtnTooltip => '快速上手與功能引導';

  @override
  String get guideDialogTitle => 'fScrcpy 功能引導與快速上手';

  @override
  String get guideDialogSubtitle =>
      '隨時回顧核心功能並一鍵直達 Android、iOS / iPadOS、Android Studio 外掛與雙欄檔案管理引導。';

  @override
  String get guideAndroidTitle => 'Android 投屏與無線偵錯';

  @override
  String get guideAndroidDesc =>
      '插上 USB 或使用 Android 11+ 掃碼/配對碼直連；雙擊左側任意裝置即享高幀投屏、UHID 鍵盤輸入與伴生工具列。';

  @override
  String get guideAndroidShortcutsBtn => '投屏快速鍵';

  @override
  String get guideIosSettingsBtn => 'iOS 設定';

  @override
  String get guideFilesTitle => '雙欄檔案管理、Logcat 與崩潰時光機';

  @override
  String get guideFilesDesc =>
      '支援雙欄框選與跨欄拖曳互傳、依應用名稱搜尋的 60fps Logcat、30s 環形錄影與崩潰現場自動打包。';

  @override
  String get guideFilesBtn => '檔案管理引導';
}
