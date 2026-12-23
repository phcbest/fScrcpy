import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/material.dart';

import '../core/adb/adb_server_endpoint.dart';
import '../core/adb/models/adb_device.dart';
import '../core/binary/binary_info.dart';
import '../core/scrcpy/scrcpy_error_diagnoser.dart';
import '../core/scrcpy/scrcpy_launch_config.dart';
import '../core/storage/app_settings_store.dart';
import '../l10n/generated/app_localizations.dart';

/// Multi-language localization facade backed by generated Flutter [AppLocalizations].
class AppStrings {
  const AppStrings(this.t, this.locale);

  final AppLocalizations t;
  final Locale locale;

  /// True when the active locale is non-Chinese (used only for legacy helpers
  /// and native Win32 fallback labels).
  bool get isEn => locale.languageCode.toLowerCase() != 'zh';

  static Locale resolveSupportedLocale(Locale? locale) {
    if (locale == null) return const Locale('en');
    final lang = locale.languageCode.toLowerCase();
    if (lang == 'zh') {
      final script = locale.scriptCode?.toLowerCase();
      final country = locale.countryCode?.toUpperCase();
      if (script == 'hant' ||
          country == 'TW' ||
          country == 'HK' ||
          country == 'MO') {
        return const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant');
      }
      return const Locale('zh');
    }
    if (lang == 'ja') return const Locale('ja');
    if (lang == 'ko') return const Locale('ko');
    if (lang == 'es') return const Locale('es');
    return const Locale('en');
  }

  static AppStrings of(BuildContext context) {
    final locale = Localizations.maybeLocaleOf(context) ?? const Locale('en');
    final resolved = resolveSupportedLocale(locale);
    final l10n = AppLocalizations.of(context);
    return AppStrings(l10n, resolved);
  }

  static AppStrings fromLocale(Locale? locale) {
    final resolved = resolveSupportedLocale(locale);
    return AppStrings(lookupAppLocalizations(resolved), resolved);
  }

  static AppStrings fromLanguage(AppLanguage language) {
    final configured = language.toLocale();
    if (configured != null) return fromLocale(configured);
    return fromLocale(PlatformDispatcher.instance.locale);
  }

  // General
  String get wirelessConnect => t.coreWirelessQrPair;
  String get devicesTitle => t.coreDevices;
  String get doubleClickToCast => t.coreDoubleClickToCast;
  String get settingsCenter => t.coreSettingsCenter;
  String get backToWorkspace => t.coreBackToDevices;
  String get close => t.coreClose;
  String get cancel => t.coreCancel;
  String get save => t.coreSave;
  String get copy => t.coreCopy;
  String get dismiss => t.coreDismiss;
  String get clear => t.coreClear;
  String get browse => t.coreBrowse;
  String get detecting => t.coreDetecting;
  String get notInstalled => t.coreNotInstalled;
  String get notFound => t.coreNotFound;
  String get notReady => t.coreNotReady;

  // Enum labels (describe where the executable is located clearly)
  String binarySourceLabel(BinarySource source) => switch (source) {
        BinarySource.custom => t.coreCustomPath,
        BinarySource.managed => t.coreAppDataDir,
        BinarySource.bundled => t.coreBuiltIn,
        BinarySource.systemPath => t.coreSystemPath,
        BinarySource.missing => t.coreMissing,
      };

  String deviceStateLabel(DeviceConnectionState state) => switch (state) {
        DeviceConnectionState.device => t.coreOnline3,
        DeviceConnectionState.offline => t.coreOffline2,
        DeviceConnectionState.unauthorized => t.coreUnauthorized,
        DeviceConnectionState.authorizing => t.coreAuthorizing,
        DeviceConnectionState.bootloader => 'Bootloader',
        DeviceConnectionState.recovery => 'Recovery',
        DeviceConnectionState.sideload => 'Sideload',
        DeviceConnectionState.unknown => t.coreUnknown,
      };

  String codecLabel(ScrcpyVideoCodec codec) => switch (codec) {
        ScrcpyVideoCodec.h264 =>
          t.coreH264BestCompat,
        ScrcpyVideoCodec.h265 => 'H.265 / HEVC',
        ScrcpyVideoCodec.av1 => 'AV1',
      };

  // Tabs
  String get tabOverview => t.coreOverviewMirror;
  String get tabApps => t.coreApps;
  String get tabFiles => t.coreFiles;
  String get tabLogcat => 'Logcat';
  String get tabTools => t.coreShortcuts;

  // Sidebar & Device Header
  String adbBadgeConnectedTipAt(String endpoint) => t.coreConnectedDirectlyToAdbServer(endpoint);
  String get adbBadgeConnectedTip => adbBadgeConnectedTipAt('127.0.0.1:5037');
  String get adbBadgeConnectingTip =>
      t.coreConnectingToAdbServer;
  String get adbReconnectShort => t.coreRetry;
  String get noDevicesHint => t.coreNoDevicesDetectedConnectVia;
  String get waitingAdb => t.coreWaitingForAdbServer;
  String get waitingConnectTitle =>
      t.coreWaitingForAndroidDevices;
  String get waitingConnectSubtitle => t.corePlugInAUsbDevice;
  String get adbMissingTitle => t.coreAdbEnvironmentNotFound;
  String get adbMissingSubtitle => t.coreInstallTheBundledOnlineScrcpy;
  String get openRuntimeManager => t.coreOpenRuntimeSettings;
  String get reconnectAdb => t.coreReconnectAdbServer;
  String get oneClickCast => t.coreMirrorNow;
  String get stopCast => t.coreStopMirroring;
  String get getScrcpy => t.coreInstallScrcpy;
  String get mirroringBadge => t.coreLive;
  String get switchToWifi => t.coreSwitchToWiFi;
  String get disconnectWifi => t.coreDisconnect;
  String connectionCountBadge(int count) => t.coreLinks(count);
  String get disconnectChannelTip =>
      t.coreDisconnectThisWiFiChannel;
  String get removeOfflineDevice =>
      t.coreRemoveOfflineDevice;
  String removedOfflineDeviceMsg(String name) =>
      t.coreRemovedOfflineDevice(name);
  String get copyDeviceSerial => t.coreCopyDeviceId;
  String get expandConnectionsTip =>
      t.coreExpandCollapseConnections;
  String get autoDiscoveredBadge => t.coreAutoDiscovered;
  String connectionKindTag(DeviceConnectionKind kind) => switch (kind) {
        DeviceConnectionKind.usb => 'USB',
        DeviceConnectionKind.wifiIp => t.coreWiFiIp,
        DeviceConnectionKind.wifiTls => t.coreAutoMdns,
      };
  String connectionEndpointSummary(ManagedDevice device) {
    if (!device.state.isReady) return device.state.label;
    if (device.connectionKind == DeviceConnectionKind.wifiTls) {
      return t.coreAutoDiscoveredMdnsTls;
    }
    return device.serial;
  }
  String connectionTooltip(ManagedDevice device) => switch (device.connectionKind) {
        DeviceConnectionKind.wifiTls => t.coreAutoDiscoveredViaAndroidWireless(device.serial),
        DeviceConnectionKind.wifiIp => t.coreDirectTcpIpWirelessConnection(device.serial),
        DeviceConnectionKind.usb => t.coreDirectUsbCableConnectionSerial(device.serial),
      };
  String get renameDeviceTip => t.coreRenameDeviceAlias;
  String get refreshDeviceTip => t.coreRefreshDeviceDetails;
  String get renameDialogTitle => t.coreSetDeviceAlias;
  String renameDialogHint(String uid) => t.coreAliasBindsToNormalizedHardware(uid);
  String get aliasLabel => t.coreDeviceAlias;
  String batteryText(int level, bool charging) =>
      '${t.coreBatteryLevel(level)}${charging ? " ⚡" : ""}';
  String get noWifiIpWarning => t.coreNoWlanIpDetectedConnect;
  String switchingToWifiMsg(String name, String ip) => t.coreEnablingTcpip5555ForAnd(name, ip);
  String connectedToAddr(String addr) => t.coreConnectedTo(addr);
  String disconnectedFromAddr(String addr) =>
      t.coreDisconnected(addr);
  String switchWifiFailed(Object e) => t.coreSwitchToWiFiFailed(e);
  String disconnectFailed(Object e) => t.coreDisconnectFailed(e);
  String launchMirrorFailed(Object e) => t.coreFailedToLaunchMirror(e);
  String copiedFeedback(String label, String val) =>
      t.coreCopied2(label, val);

  // Overview cards
  String deviceNotReadyTitle(String stateLabel) =>
      t.coreDeviceStatus(stateLabel);
  String get deviceUnauthorizedDesc => t.corePleaseTapAllowUsbDebugging;
  String get deviceUnavailableDesc => t.coreShellCommandsAreCurrentlyUnavailable;
  String get scrcpyMissingBannerTitle =>
      t.coreScrcpyRuntimeNotInstalled;
  String get scrcpyMissingBannerDesc => t.coreDownloadTheLatestOfficialScrcpy;
  String get installRuntimeBtn => t.coreInstallRuntime;
  String get hardwareSpecTitle => t.coreHardwareSystem;
  String get connectionIdTitle => t.coreConnectionIdentity;
  String get manufacturerLabel => t.coreManufacturer;
  String get modelLabel => t.coreModel;
  String get androidVersionLabel => t.coreAndroid;
  String get abiLabel => 'CPU ABI';
  String get screenSpecLabel => t.coreDisplay;
  String get normalizedUidLabel => t.coreNormalizedUid;
  String get adbSerialLabel => 'ADB Serial';
  String get transportLabel => t.coreTransport;
  String get wlanIpLabel => 'WLAN IP';
  String get transportIdLabel => 'Transport ID';
  String inspectErrorTip(String err) =>
      t.coreInspectionWarning(err);

  // Planned Sprint 3/4 Tabs
  String get plannedAppsTitle => t.coreAppManagerSprint3;
  String get plannedAppsDesc => t.corePackageSearchDragAndDrop;
  String get plannedFilesTitle =>
      t.coreVisualFileExplorerSprint3;
  String get plannedFilesDesc => t.coreBuiltOnAdbSyncBinary;
  String get plannedLogcatTitle =>
      t.coreLiveLogcatViewerSprint3;
  String get plannedLogcatDesc => t.coreFixedSizeRingBufferWith;
  String get plannedToolsTitle =>
      t.coreShortcutsSnippetsSprint4;
  String get plannedToolsDesc => t.coreOneClickHttpCaptureProxy;

  // Mirror Config Panel & Quick Remote
  String get mirrorPanelTitle =>
      t.coreMirroringConfigPresets;
  String get mirrorGlobalScopeHint => t.coreGlobalProfileWindowBoundsSaved;
  String stopMirrorPid(int? pid) =>
      t.coreStopPid(pid ?? "...");
  String get startWithCurrentConfig =>
      t.coreStartMirroring;
  String get installScrcpyFirst => t.coreInstallScrcpyFirst;
  String get quickRemoteLabel => t.coreQuickRemote;
  String get actBack => t.coreBack;
  String get actHome => t.coreHome;
  String get actRecent => t.coreRecents;
  String get actNotifications => t.coreNotifications;
  String get actVolUp => t.coreVolume2;
  String get actVolDown => t.coreVolume;
  String get actPower => t.corePowerWake;
  String get actScreenOff => t.coreScreenOff;
  String get actScreenOffTip => t.coreTurnPhoneScreenOffWhile;
  String get actScreenOnTip => t.corePhoneScreenIsOffClick;
  String get actRotate => t.coreRotateScreen;
  String get actScreenshot => t.coreScreenshot;
  String get actScreenshotCapturing => t.coreCapturing;
  String get actScreenshotSaved => t.coreSaved2;
  String get actScreenshotCopied => t.coreCopied;
  String get actRecordStart => t.coreRecord;
  String actRecordStop(String duration) =>
      t.coreStop2(duration);
  String get actRecordStopping => t.coreSaving;
  String get actCopyClipboardToggle => t.coreCopyToClipboard;
  String get actOpenCaptureDir =>
      t.coreOpenCaptureFolder;
  String screenshotSavedMsg(String path, {bool copied = false}) {
    return copied ? t.coreScreenshotCopiedSaved(path) : t.coreScreenshotSaved(path);
  }
  String recordingStartedMsg(String path) =>
      t.coreRecordingStarted(path);
  String recordingSavedMsg(String path) =>
      t.coreRecordingSaved(path);
  String recordingFailedMsg(String err) =>
      t.coreRecordingFailed(err);
  String actionFailedMsg(String label, Object e) =>
      t.coreFailed(label, e);
  String get quickPresetsLabel => t.corePresets;
  String get presetDaily =>
      t.coreDailyDev192012m;
  String get presetHighQuality =>
      t.coreHighQualityNative16mH;
  String get presetBattery =>
      t.coreBatterySaver12804mOff;
  String get maxSizeLabel => t.coreMaxSize;
  String get nativeResolution => t.coreNativeResolution;
  String get bitrateLabel => t.coreVideoBitrate;
  String get maxFpsLabel => t.coreMaxFps;
  String get codecFieldLabel => t.coreVideoCodec;
  String get initialWindowSizeLabel => t.coreInitialWindowSize;
  String get mouseBindLabel => t.coreMouseShortcuts;
  String mouseBindPresetTitle(ScrcpyMouseBindPreset preset) => switch (preset) {
        ScrcpyMouseBindPreset.standard =>
          t.coreStandardRBackMHome,
        ScrcpyMouseBindPreset.recentsOnMiddle =>
          t.core3ButtonRBackM,
        ScrcpyMouseBindPreset.passthrough =>
          t.corePassthroughGamesShiftNav,
      };
  String get shortcutsGuideBtn => t.coreControlsGuide;
  String get shortcutsGuideTitle =>
      t.coreMirroringControlsMouseShortcuts;
  String get shortcutsFirstTimeBanner => t.coreQuickTipForYourFirst;
  String get shortcutsMouseSection =>
      t.coreMouseNavigationZeroLatencyNative;
  String get shortcutsWindowSection =>
      t.coreWindowCompanionBarTricks;
  String get shortcutsKeyboardSection =>
      t.coreKeyboardShortcutsInsideMirrorWindow;
  String get gotItBtn => t.coreGotIt;
  String get dismissHintTip => t.coreHideQuickHintBar;
  String get autoFitDisplay =>
      t.coreAutoFit72Height;
  String get compactWindow => t.coreCompact640Px;
  String get standardWindow => t.coreStandard800Px;
  String get largeWindow => t.coreLarge1000Px;
  String get nativeWindow => t.coreUnlimitedNative;
  String get chipSideToolbar => t.coreRightSideToolbar;
  String get chipAutoHideTop =>
      t.coreTopEdgeAutoHide;
  String get chipRememberWindow =>
      t.coreRememberWindowBounds;
  String savedBoundsChip(int w, int h) =>
      t.coreSaved(w, h);
  String get resetSavedBoundsTip =>
      t.coreResetRememberedWindowSizePosition;
  String get chipAudio => t.coreAudioForwarding;
  String get chipTurnScreenOff => t.coreTurnScreenOffS;
  String get chipStayAwake => t.coreStayAwakeW;
  String get chipShowTouches => t.coreShowTouchesT;
  String get chipAlwaysOnTop => t.coreAlwaysOnTop;
  String get chipBorderless => t.coreBorderless;
  String get chipPowerOffOnClose => t.corePowerOffOnClose;
  String get chipForceForward => t.coreForceAdbForward;
  String get virtualDisplayTitle =>
      t.coreVirtualDisplayAppWindowScrcpy;
  String get virtualDisplayEnabledDesc => t.coreLaunchAnAppInsideAn;
  String get virtualDisplayDisabledDesc => t.coreCurrentScrcpyVersionIsBelow;
  String get vdSpecLabel => t.coreVirtualDisplaySpecOptional;
  String get vdSpecHint =>
      t.coreBlankForAutoOrE;
  String get startAppLabel => t.coreStartAppPackageOptional;
  String get startAppHint =>
      t.coreEGComAndroidSettings;
  String totalActiveMirrors(int count) =>
      t.coreTotalActiveMirrors(count);
  String get viewLogsBtn => t.coreViewLogs;
  String get quickFixRetryBtn => t.coreQuickFixRetry;

  // Docked Mirror Console Panel
  String get consoleEmptyHint => t.coreNoMirroringSessionsYetLive;
  String get stopCurrent => t.coreStop;
  String get stopAll => t.coreStopAll;
  String get autoScrollOnTip => t.coreAutoScrollEnabled;
  String get autoScrollOffTip => t.coreAutoScrollPaused;
  String get copySessionLogsTip => t.coreCopySessionLogs;
  String get copiedSessionLogs => t.coreMirrorLogsCopied;
  String get clearFinishedTip =>
      t.coreClearFinishedSessions;
  String get collapseConsoleTip => t.coreCollapseConsole;
  String get waitingScrcpyOutput =>
      t.coreWaitingForScrcpyOutput;

  // Wireless Connect Dialog
  String get wirelessDialogTitle =>
      t.coreWirelessAdbConnectPairing;
  String get wirelessTabQr => t.coreQrPair11;
  String get wirelessTabCode => t.corePairingCode;
  String get wirelessTabIp => t.coreDirectIp;
  String get qrWaitingHint => t.coreOnPhoneDeveloperOptionsWireless;
  String get qrWaitingMdns => t.coreWaitingForPhoneBroadcastAdb;
  String get refreshQrBtn => t.coreRefreshQrCode;
  String get pairAddrLabel => t.corePairingIpPort;
  String get pairAddrHint => t.coreEG19216812;
  String get pairCodeLabel => t.core6DigitPairingCode;
  String get pairCodeHint => t.coreEG482910;
  String get connectPortLabel =>
      t.coreWirelessDebugPortOptionalAuto;
  String get connectPortHint =>
      t.coreEG1921681;
  String get runPairBtn => t.corePairDevice;
  String get directIpDesc => t.coreConnectDirectlyViaAdbServer;
  String get deviceAddrLabel => t.coreDeviceAddress;
  String get connectNowBtn => t.coreConnect;

  // Bottom status bar
  String adbConnectedAt(String endpoint) =>
      t.coreAdbConnected(endpoint);
  String adbConnectingAt(String endpoint) =>
      t.coreConnectingAdb(endpoint);
  String adbReconnectingAt(String endpoint) =>
      t.coreReconnectingAdb(endpoint);
  String adbDisconnectedAt(String endpoint) =>
      t.coreAdbDisconnected(endpoint);
  String adbEndpointSourceLabel(AdbEndpointSource source) => switch (source) {
        AdbEndpointSource.defaultPort => t.coreDefault,
        AdbEndpointSource.environment =>
          t.coreEnvAndroidAdbServerPort,
        AdbEndpointSource.custom => t.coreCustom,
        AdbEndpointSource.fallback => t.coreAutoFallback,
      };
  String adbStatusTooltip(AdbServerEndpoint endpoint) => t.coreAdbServerClickToConfigure(endpoint.address, adbEndpointSourceLabel(endpoint.source));
  String get adbConnected => adbConnectedAt('5037');
  String get adbConnecting => adbConnectingAt('5037');
  String get adbReconnecting => adbReconnectingAt('5037');
  String get adbDisconnected => adbDisconnectedAt('5037');
  String get onlineDevices => t.coreOnline2;
  String get mirrorLogs => t.coreMirrorLogs;
  String get activeSessionsLabel => t.coreActiveMirrors;
  String get logsWithError => t.coreMirrorLogsError;

  // Close confirmation panel
  String get closeDialogTitle => t.coreCloseFscrcpy;
  String closeDialogBody(int activeMirrors) {
    return activeMirrors > 0
        ? t.coreCloseDialogBodyActive(activeMirrors)
        : t.coreCloseDialogBodyIdle;
  }

  String get minimizeOptionTitle =>
      t.coreMinimizeToSystemTray;
  String get minimizeOptionSubtitle => t.coreHideFromTaskbarAndStay;
  String get exitOptionTitle => t.coreExitApplication;
  String get exitOptionSubtitle => t.coreStopManagedScrcpySessionsAnd;
  String get rememberChoice => t.coreRememberMyChoiceChangeableAnytime;

  // Settings Center
  String get navGeneral => t.coreGeneralWindow;
  String get navCapture => t.coreCaptureRecord;
  String get navShortcuts => t.coreShortcutsControls;
  String get navAppearance => t.coreAppearanceColor;
  String get navRuntime => t.coreRuntimeUpdates;
  String get navPaths => t.coreAdbPaths;

  // Settings Center: Shortcuts & Controls
  String get shortcutsMouseSettingsTitle =>
      t.coreGlobalMouseNavigationMapping;
  String get shortcutsMouseSettingsDesc => t.coreAppliesUniformlyToAllDevices;
  String get shortcutsReopenGuideTitle =>
      t.coreFirstTimeMirroringGuide;
  String get shortcutsReopenGuideDesc => t.coreAutomaticallyShownOnlyOnYour;
  String get reopenGuideBtn => t.corePreviewGuide;

  // Settings Center: Capture & Recording
  String get captureDirTitle => t.coreCaptureSaveDirectory;
  String get captureDirDesc => t.coreLeaveEmptyToSaveInto;
  String get captureDirFieldLabel =>
      t.coreCustomSaveFolderBlankDesktop;
  String captureDirEffectiveHint(String path) =>
      t.coreActiveSavePath(path);
  String get browseFolderBtn => t.coreBrowseFolder;
  String get openFolderBtn => t.coreOpenFolder;
  String get restoreDefaultPathBtn =>
      t.coreDefaultDesktop;
  String get saveDirSavedMsg => t.coreCaptureSaveDirectorySaved;
  String get clipboardOptionTitle =>
      t.coreCopyScreenshotToClipboard;
  String get clipboardOptionDesc => t.coreWhenEnabledCapturingAScreenshot;
  String get recordingPrefsTitle => t.coreScreenRecordingOptions;
  String get recordingPrefsDesc => t.coreUsesHeadlessScrcpyRecordingWith;
  String get recordAudioToggleTitle =>
      t.coreRecordDeviceAudioAndroid11;
  String get recordAudioToggleDesc => t.coreDisableIfYourDeviceIs;
  String get recordFormatLabel => t.coreContainerFormat;

  String get languageSectionTitle => t.coreDisplayLanguage;
  String get languageSectionDesc => t.coreSwitchInterfaceLanguageImmediatelyWithout;
  String get langSystem => t.coreFollowSystem;
  String get langZh => '简体中文';
  String get langEn => 'English';

  String get closeBehaviorTitle =>
      t.coreWhenClosingControlCenter;
  String get closeBehaviorDesc => t.coreControlWhetherClickingTheClose;
  String get closeAsk => t.coreAskEveryTime;
  String get closeMinimize => t.coreMinimizeToSystemTrayHide;
  String get closeExit => t.coreExitApplicationDirectly;

  String get themeModeTitle => t.coreThemeMode;
  String get themeModeDesc => t.coreSwitchBetweenLightDarkOr;
  String get themeSystem => t.coreSystem;
  String get themeLight => t.coreLight;
  String get themeDark => t.coreDark;

  String get accentColorTitle => t.coreAccentColorScheme;
  String get accentColorDesc => t.coreCustomizePrimaryAccentColorsAcross;

  String accentColorLabel(AppAccentColor color) => switch (color) {
        AppAccentColor.cobalt => t.accentCobalt,
        AppAccentColor.emerald => t.accentEmerald,
        AppAccentColor.indigo => t.accentIndigo,
        AppAccentColor.cyan => t.accentCyan,
        AppAccentColor.amber => t.accentAmber,
        AppAccentColor.rose => t.accentRose,
        AppAccentColor.slate => t.accentSlate,
      };

  String scrcpyDiagnosisTitle(ScrcpyDiagnosis d) => switch (d.code) {
        ScrcpyDiagnosisCode.unauthorized => t.diagUnauthorizedTitle,
        ScrcpyDiagnosisCode.deviceNotFound => t.diagDeviceNotFoundTitle,
        ScrcpyDiagnosisCode.codecUnsupported => t.diagCodecUnsupportedTitle,
        ScrcpyDiagnosisCode.audioFailed => t.diagAudioFailedTitle,
        ScrcpyDiagnosisCode.reverseFailed => t.diagReverseFailedTitle,
        ScrcpyDiagnosisCode.keyboardInitFailed => t.diagKeyboardInitFailedTitle,
        ScrcpyDiagnosisCode.unknown => d.title,
      };

  String scrcpyDiagnosisSuggestion(ScrcpyDiagnosis d) => switch (d.code) {
        ScrcpyDiagnosisCode.unauthorized => t.diagUnauthorizedSuggestion,
        ScrcpyDiagnosisCode.deviceNotFound => t.diagDeviceNotFoundSuggestion,
        ScrcpyDiagnosisCode.codecUnsupported =>
          t.diagCodecUnsupportedSuggestion,
        ScrcpyDiagnosisCode.audioFailed => t.diagAudioFailedSuggestion,
        ScrcpyDiagnosisCode.reverseFailed => t.diagReverseFailedSuggestion,
        ScrcpyDiagnosisCode.keyboardInitFailed =>
          t.diagKeyboardInitFailedSuggestion,
        ScrcpyDiagnosisCode.unknown => d.suggestion,
      };

  // Settings Center: Runtime & Updates
  String get runtimeUpdateTitle =>
      t.coreScrcpyRuntimeUpdateOfflineImport;
  String get runtimeUpdateDesc => t.coreLookupOrderCustomPathApp;
  String get mirrorPrefixLabel =>
      t.coreGithubMirrorPrefixOptional;
  String get mirrorPrefixHint =>
      t.coreEGHttpsGhProxy;
  String get customManifestLabel =>
      t.coreCustomManifestJsonOptional;
  String get customManifestHint => t.coreLeaveBlankForOfficialGithub;
  String get checkOnlineUpdateBtn => t.coreCheckUpdates;
  String get importOfflineBtn =>
      t.coreImportOfflineArchiveZipTar;
  String get cancelDownloadBtn => t.coreCancelDownload;
  String latestReleaseLabel(String ver, bool newer) => newer
      ? t.coreLatestReleaseUpdateAvailable(ver)
      : t.coreLatestReleaseUpToDate(ver);
  String get downloadAndUpgradeBtn =>
      t.coreDownloadHotUpdate;
  String get reinstallBtn => t.coreReinstall;
  String get installedVersionsTitle =>
      t.coreInstalledIsolatedVersionsRollbackReady;
  String get resetToBundledBtn => t.coreUseBuiltIn;
  String get resetToPathBtn => t.coreUseSystemPath;
  String usingBundledHint(String dir) => t.coreCurrentlyUsingBuiltInRuntime(dir);
  String get noManagedVersionsHint => t.coreNoAdditionalScrcpyVersionsDownloaded;
  String get activeTag => t.coreActive;
  String get switchToVersionBtn => t.coreActivate;
  String get originOffline => t.coreOffline;
  String get originOnline => t.coreOnline;
  String get capAudio => t.coreAudio;
  String get capCamera => t.coreCamera;
  String get capVirtualDisplay => t.coreVirtualDisplay3X;
  String get capStartApp => t.coreStartApp3X;
  String get capGamepad => t.coreGamepad3X;

  // Mirroring polish: hot-restart, auto-reconnect, multi-device tiling
  String get applyAndRestartMirror =>
      t.coreApplyRestart;
  String get applyAndRestartTip => t.coreSettingsChangedSinceThisMirror;
  String get tileWindowsBtn => t.coreTileWindows;
  String get tileWindowsCompactBtn => t.coreTile;
  String get tileWindowsTip => t.coreArrangeAllActiveMirrorWindows;
  String get autoReconnectTitle =>
      t.coreAutoReconnectMirroring;
  String get autoReconnectDesc => t.coreAutomaticallyRelaunchMirroringIfA;
  String get autoReconnectToggleTitle => t.coreAutoReconnectWithin20sAfter;

  // Crash Time Machine
  String get timeMachineTitle =>
      t.coreCrashTimeMachine;
  String get timeMachineDesc => t.coreContinuouslyRecordsActivityLifecycleTrails;
  String get timeMachineEnableTitle => t.coreEnableAutomaticCrashRecording;
  String get timeMachineForegroundOnlyTitle => t.coreActiveForegroundApplicationOnly;
  String get timeMachineForegroundOnlyDesc => t.coreFiltersOutUnrelatedBackgroundSystem;
  String timeMachineStatusBadge(int capturedCount) {
    if (capturedCount > 0) {
      return t.coreTimeMachine2(capturedCount);
    }
    return t.coreTimeMachine;
  }
  String timeMachineStatusTip({
    required int watchedDevices,
    required int capturedCount,
    String? latestPackage,
  }) {
    if (capturedCount > 0 && latestPackage != null) {
      return t.coreTimeMachineActiveDeviceS(watchedDevices, latestPackage);
    }
    return t.coreCrashTimeMachineActiveOn(watchedDevices);
  }
  String timeMachineCapturedMsg(String pkg, int activityCount) => t.coreTimeMachineSavedCrashFor(pkg, activityCount);
  String get timeMachineOpenFolderAction =>
      t.coreOpenFolder;
}
