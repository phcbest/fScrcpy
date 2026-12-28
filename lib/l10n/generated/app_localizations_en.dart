// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get coreOpenFolder => 'Open Folder';

  @override
  String coreTimeMachineSavedCrashFor(Object pkg, Object activityCount) {
    return 'Time Machine saved crash for $pkg ($activityCount Activity events)';
  }

  @override
  String coreCrashTimeMachineActiveOn(Object watchedDevices) {
    return 'Crash Time Machine active on $watchedDevices device(s) (click to configure)';
  }

  @override
  String coreTimeMachineActiveDeviceS(
    Object watchedDevices,
    Object latestPackage,
  ) {
    return 'Time Machine active ($watchedDevices device(s)) · Latest crash: $latestPackage (click to open folder)';
  }

  @override
  String get coreTimeMachine => 'Time Machine';

  @override
  String coreTimeMachine2(Object capturedCount) {
    return 'Time Machine ($capturedCount)';
  }

  @override
  String get coreFiltersOutUnrelatedBackgroundSystem =>
      'Filters out unrelated background system or OEM daemon crashes so only crashes of the app you are currently using are recorded.';

  @override
  String get coreActiveForegroundApplicationOnly =>
      'Active foreground application only';

  @override
  String get coreEnableAutomaticCrashRecording =>
      'Enable automatic crash recording';

  @override
  String get coreContinuouslyRecordsActivityLifecycleTrails =>
      'Continuously records Activity lifecycle trails over ADB Server TCP. Whenever the active Android application crashes or hits ANR, automatically saves a full report (stack trace, Activity timeline, Task/Fragment dump, logcat & screenshot) into the same capture folder.';

  @override
  String get coreCrashTimeMachine => 'Crash Time Machine';

  @override
  String get coreAutoReconnectWithin20sAfter =>
      'Auto-reconnect within 20s after unexpected disconnect';

  @override
  String get coreAutomaticallyRelaunchMirroringIfA =>
      'Automatically relaunch mirroring if a USB cable loosens or Wi-Fi drops and the same device returns online within 20 seconds (manual window close will not trigger).';

  @override
  String get coreAutoReconnectMirroring => 'Auto-Reconnect Mirroring';

  @override
  String get coreArrangeAllActiveMirrorWindows =>
      'Arrange all active mirror windows side-by-side without overlap';

  @override
  String get coreTile => 'Tile';

  @override
  String get coreTileWindows => 'Tile Windows';

  @override
  String get coreSettingsChangedSinceThisMirror =>
      'Settings changed since this mirror started — click to apply immediately while preserving window geometry';

  @override
  String get coreApplyRestart => 'Apply & Restart';

  @override
  String get coreGamepad3X => 'Gamepad (3.x+)';

  @override
  String get coreStartApp3X => 'Start App (3.x+)';

  @override
  String get coreVirtualDisplay3X => 'Virtual Display (3.x+)';

  @override
  String get coreCamera => 'Camera';

  @override
  String get coreAudio => 'Audio';

  @override
  String get coreOnline => 'Online';

  @override
  String get coreOffline => 'Offline';

  @override
  String get coreActivate => 'Activate';

  @override
  String get coreActive => 'Active';

  @override
  String get coreNoAdditionalScrcpyVersionsDownloaded =>
      'No additional scrcpy versions downloaded to the app data directory yet.';

  @override
  String coreCurrentlyUsingBuiltInRuntime(Object dir) {
    return 'Currently using built-in runtime ($dir).';
  }

  @override
  String get coreUseSystemPath => 'Use System PATH';

  @override
  String get coreUseBuiltIn => 'Use Built-in';

  @override
  String get coreInstalledIsolatedVersionsRollbackReady =>
      'Installed Isolated Versions (Rollback Ready)';

  @override
  String get coreReinstall => 'Reinstall';

  @override
  String get coreDownloadHotUpdate => 'Download & Hot-Update';

  @override
  String get coreCancelDownload => 'Cancel Download';

  @override
  String get coreImportOfflineArchiveZipTar =>
      'Import Offline Archive (.zip / .tar.gz)';

  @override
  String get coreCheckUpdates => 'Check Updates';

  @override
  String get coreLeaveBlankForOfficialGithub =>
      'Leave blank for official GitHub Releases';

  @override
  String get coreCustomManifestJsonOptional =>
      'Custom Manifest JSON (optional)';

  @override
  String get coreEGHttpsGhProxy => 'e.g. https://gh-proxy.com/';

  @override
  String get coreGithubMirrorPrefixOptional =>
      'GitHub Mirror Prefix (optional)';

  @override
  String get coreLookupOrderCustomPathApp =>
      'Lookup order: Custom Path > App Data Dir > Built-in > System PATH. Downloaded versions are isolated in the app data directory for safe rollback.';

  @override
  String get coreScrcpyRuntimeUpdateOfflineImport =>
      'scrcpy Runtime Update & Offline Import';

  @override
  String get coreCustomizePrimaryAccentColorsAcross =>
      'Customize primary accent colors across buttons, tabs, and highlights.';

  @override
  String get coreAccentColorScheme => 'Accent Color Scheme';

  @override
  String get coreDark => 'Dark';

  @override
  String get coreLight => 'Light';

  @override
  String get coreSystem => 'System';

  @override
  String get coreSwitchBetweenLightDarkOr =>
      'Switch between light, dark, or system theme. Companion toolbar adapts automatically.';

  @override
  String get coreThemeMode => 'Theme Mode';

  @override
  String get coreExitApplicationDirectly => 'Exit application directly';

  @override
  String get coreMinimizeToSystemTrayHide =>
      'Minimize to system tray (hide taskbar)';

  @override
  String get coreAskEveryTime => 'Ask every time';

  @override
  String get coreControlWhetherClickingTheClose =>
      'Control whether clicking the close button asks, minimizes to tray, or exits directly.';

  @override
  String get coreWhenClosingControlCenter => 'When Closing Control Center';

  @override
  String get coreFollowSystem => 'Follow System';

  @override
  String get coreSwitchInterfaceLanguageImmediatelyWithout =>
      'Switch interface language immediately without restarting.';

  @override
  String get coreDisplayLanguage => 'Display Language';

  @override
  String get coreContainerFormat => 'Container Format';

  @override
  String get coreDisableIfYourDeviceIs =>
      'Disable if your device is below Android 11 or you only need silent video.';

  @override
  String get coreRecordDeviceAudioAndroid11 =>
      'Record Device Audio (Android 11+)';

  @override
  String get coreUsesHeadlessScrcpyRecordingWith =>
      'Uses headless scrcpy recording with graceful trailer finalization. Inherits the device bitrate, resolution, and FPS settings.';

  @override
  String get coreScreenRecordingOptions => 'Screen Recording Options';

  @override
  String get coreWhenEnabledCapturingAScreenshot =>
      'When enabled, capturing a screenshot saves the PNG file and copies the image directly to the system clipboard (Ctrl+V ready).';

  @override
  String get coreCopyScreenshotToClipboard => 'Copy Screenshot to Clipboard';

  @override
  String get coreCaptureSaveDirectorySaved => 'Capture save directory saved';

  @override
  String get coreDefaultDesktop => 'Default (Desktop)';

  @override
  String get coreBrowseFolder => 'Browse Folder...';

  @override
  String coreActiveSavePath(Object path) {
    return 'Active save path: $path';
  }

  @override
  String get coreCustomSaveFolderBlankDesktop =>
      'Custom save folder (blank = Desktop/fScrcpy)';

  @override
  String get coreLeaveEmptyToSaveInto =>
      'Leave empty to save into the Desktop/fScrcpy folder with formatted timestamps (YYYY-MM-DD_HH-mm-ss).';

  @override
  String get coreCaptureSaveDirectory => 'Capture Save Directory';

  @override
  String get corePreviewGuide => 'Preview Guide';

  @override
  String get coreAutomaticallyShownOnlyOnYour =>
      'Automatically shown only on your first mirror session. You can reopen it here anytime.';

  @override
  String get coreFirstTimeMirroringGuide => 'First-Time Mirroring Guide';

  @override
  String get coreAppliesUniformlyToAllDevices =>
      'Applies uniformly to all devices via native scrcpy --mouse-bind. Changes take effect on the next mirror launch.';

  @override
  String get coreGlobalMouseNavigationMapping =>
      'Global Mouse Navigation Mapping';

  @override
  String get coreAdbPaths => 'ADB & Paths';

  @override
  String get coreRuntimeUpdates => 'Runtime & Updates';

  @override
  String get coreAppearanceColor => 'Appearance & Color';

  @override
  String get coreShortcutsControls => 'Shortcuts & Controls';

  @override
  String get coreCaptureRecord => 'Capture & Record';

  @override
  String get coreGeneralWindow => 'General & Window';

  @override
  String get coreRememberMyChoiceChangeableAnytime =>
      'Remember my choice (changeable anytime in Settings Center)';

  @override
  String get coreStopManagedScrcpySessionsAnd =>
      'Stop managed scrcpy sessions and close fScrcpy (ADB server stays alive)';

  @override
  String get coreExitApplication => 'Exit Application';

  @override
  String get coreHideFromTaskbarAndStay =>
      'Hide from taskbar and stay in system tray; click tray icon to restore';

  @override
  String get coreMinimizeToSystemTray => 'Minimize to System Tray';

  @override
  String get coreCloseFscrcpy => 'Close fScrcpy';

  @override
  String get coreMirrorLogsError => 'Mirror Logs (Error)';

  @override
  String get coreActiveMirrors => 'Active Mirrors';

  @override
  String get coreMirrorLogs => 'Mirror Logs';

  @override
  String get coreOnline2 => 'Online';

  @override
  String coreAdbServerClickToConfigure(Object address, Object source) {
    return 'ADB Server: $address ($source) · Click to configure';
  }

  @override
  String get coreAutoFallback => 'Auto-Fallback';

  @override
  String get coreCustom => 'Custom';

  @override
  String get coreEnvAndroidAdbServerPort => 'Env (ANDROID_ADB_SERVER_PORT)';

  @override
  String get coreDefault => 'Default';

  @override
  String coreAdbDisconnected(Object endpoint) {
    return 'ADB $endpoint Disconnected';
  }

  @override
  String coreReconnectingAdb(Object endpoint) {
    return 'Reconnecting ADB $endpoint...';
  }

  @override
  String coreConnectingAdb(Object endpoint) {
    return 'Connecting ADB $endpoint...';
  }

  @override
  String coreAdbConnected(Object endpoint) {
    return 'ADB $endpoint Connected';
  }

  @override
  String get coreConnect => 'Connect';

  @override
  String get coreDeviceAddress => 'Device Address';

  @override
  String get coreConnectDirectlyViaAdbServer =>
      'Connect directly via ADB Server protocol (defaults to port 5555 when omitted).';

  @override
  String get corePairDevice => 'Pair Device';

  @override
  String get coreEG1921681 => 'e.g. 192.168.1.25:41589';

  @override
  String get coreWirelessDebugPortOptionalAuto =>
      'Wireless Debug Port (optional auto-connect)';

  @override
  String get coreEG482910 => 'e.g. 482910';

  @override
  String get core6DigitPairingCode => '6-Digit Pairing Code';

  @override
  String get coreEG19216812 => 'e.g. 192.168.1.25:37123';

  @override
  String get corePairingIpPort => 'Pairing IP & Port';

  @override
  String get coreRefreshQrCode => 'Refresh QR Code';

  @override
  String get coreWaitingForPhoneBroadcastAdb =>
      'Waiting for phone broadcast (_adb-tls-pairing._tcp)...';

  @override
  String get coreOnPhoneDeveloperOptionsWireless =>
      'On phone: Developer Options -> Wireless Debugging -> Pair device with QR code';

  @override
  String get coreDirectIp => 'Direct IP';

  @override
  String get corePairingCode => 'Pairing Code';

  @override
  String get coreQrPair11 => 'QR Pair (11+)';

  @override
  String get coreWirelessAdbConnectPairing => 'Wireless ADB Connect & Pairing';

  @override
  String get coreWaitingForScrcpyOutput => 'Waiting for scrcpy output...';

  @override
  String get coreCollapseConsole => 'Collapse console';

  @override
  String get coreClearFinishedSessions => 'Clear finished sessions';

  @override
  String get coreMirrorLogsCopied => 'Mirror logs copied';

  @override
  String get coreCopySessionLogs => 'Copy session logs';

  @override
  String get coreAutoScrollPaused => 'Auto-scroll paused';

  @override
  String get coreAutoScrollEnabled => 'Auto-scroll enabled';

  @override
  String get coreStopAll => 'Stop All';

  @override
  String get coreStop => 'Stop';

  @override
  String get coreNoMirroringSessionsYetLive =>
      'No mirroring sessions yet. Live scrcpy logs will stream here once started.';

  @override
  String get coreQuickFixRetry => 'Quick Fix & Retry';

  @override
  String get coreViewLogs => 'View Logs';

  @override
  String coreTotalActiveMirrors(Object count) {
    return 'Total active mirrors: $count';
  }

  @override
  String get coreEGComAndroidSettings => 'e.g. +com.android.settings';

  @override
  String get coreStartAppPackageOptional => 'Start App Package (optional)';

  @override
  String get coreBlankForAutoOrE => 'Blank for auto, or e.g. 1080x2400/420';

  @override
  String get coreVirtualDisplaySpecOptional =>
      'Virtual Display Spec (optional)';

  @override
  String get coreCurrentScrcpyVersionIsBelow =>
      'Current scrcpy version is below 3.0. Upgrade in Settings Center -> Runtime & Updates.';

  @override
  String get coreLaunchAnAppInsideAn =>
      'Launch an app inside an isolated virtual display without disturbing the main phone screen.';

  @override
  String get coreVirtualDisplayAppWindowScrcpy =>
      'Virtual Display / App Window (scrcpy 3.x+)';

  @override
  String get coreForceAdbForward => 'Force adb forward';

  @override
  String get corePowerOffOnClose => 'Power Off on Close';

  @override
  String get coreBorderless => 'Borderless';

  @override
  String get coreAlwaysOnTop => 'Always on Top';

  @override
  String get coreShowTouchesT => 'Show Touches (-t)';

  @override
  String get coreStayAwakeW => 'Stay Awake (-w)';

  @override
  String get coreTurnScreenOffS => 'Turn Screen Off (-S)';

  @override
  String get coreAudioForwarding => 'Audio Forwarding';

  @override
  String get coreResetRememberedWindowSizePosition =>
      'Reset remembered window size & position';

  @override
  String coreSaved(Object w, Object h) {
    return 'Saved $w×$h';
  }

  @override
  String get coreRememberWindowBounds => 'Remember Window Bounds';

  @override
  String get coreTopEdgeAutoHide => 'Top-Edge Auto-Hide';

  @override
  String get coreRightSideToolbar => 'Right Side Toolbar';

  @override
  String get coreUnlimitedNative => 'Unlimited (Native)';

  @override
  String get coreLarge1000Px => 'Large (1000 px)';

  @override
  String get coreStandard800Px => 'Standard (800 px)';

  @override
  String get coreCompact640Px => 'Compact (640 px)';

  @override
  String get coreAutoFit72Height => 'Auto-fit (~72% height)';

  @override
  String get coreHideQuickHintBar => 'Hide quick hint bar';

  @override
  String get coreGotIt => 'Got It';

  @override
  String get coreKeyboardShortcutsInsideMirrorWindow =>
      'Keyboard Shortcuts (Inside Mirror Window)';

  @override
  String get coreWindowCompanionBarTricks => 'Window & Companion Bar Tricks';

  @override
  String get coreMouseNavigationZeroLatencyNative =>
      'Mouse Navigation (Zero-Latency Native)';

  @override
  String get coreQuickTipForYourFirst =>
      'Quick tip for your first mirror session — adjust anytime in Settings Center -> Shortcuts & Controls.';

  @override
  String get coreMirroringControlsMouseShortcuts =>
      'Mirroring Controls & Mouse Shortcuts';

  @override
  String get coreControlsGuide => 'Controls Guide';

  @override
  String get corePassthroughGamesShiftNav => 'Passthrough (Games / Shift+Nav)';

  @override
  String get core3ButtonRBackM => '3-Button (R:Back · M:Recents)';

  @override
  String get coreStandardRBackMHome => 'Standard (R:Back · M:Home)';

  @override
  String get coreMouseShortcuts => 'Mouse Shortcuts';

  @override
  String get coreInitialWindowSize => 'Initial Window Size';

  @override
  String get coreVideoCodec => 'Video Codec';

  @override
  String get coreMaxFps => 'Max FPS';

  @override
  String get coreVideoBitrate => 'Video Bitrate';

  @override
  String get coreNativeResolution => 'Native Resolution';

  @override
  String get coreMaxSize => 'Max Size';

  @override
  String get coreBatterySaver12804mOff => 'Battery Saver (1280 · 4M · Off)';

  @override
  String get coreHighQualityNative16mH => 'High Quality (Native · 16M · H.265)';

  @override
  String get coreDailyDev192012m => 'Daily Dev (1920 · 12M)';

  @override
  String get corePresets => 'Presets:';

  @override
  String coreFailed(Object label, Object e) {
    return '$label failed: $e';
  }

  @override
  String coreRecordingFailed(Object err) {
    return 'Recording failed: $err';
  }

  @override
  String coreRecordingSaved(Object path) {
    return 'Recording saved: $path';
  }

  @override
  String coreRecordingStarted(Object path) {
    return 'Recording started: $path';
  }

  @override
  String get coreOpenCaptureFolder => 'Open capture folder';

  @override
  String get coreCopyToClipboard => 'Copy to Clipboard';

  @override
  String get coreSaving => 'Saving...';

  @override
  String coreStop2(Object duration) {
    return 'Stop ($duration)';
  }

  @override
  String get coreRecord => 'Record';

  @override
  String get coreCopied => 'Copied';

  @override
  String get coreSaved2 => 'Saved';

  @override
  String get coreCapturing => 'Capturing...';

  @override
  String get coreScreenshot => 'Screenshot';

  @override
  String get coreRotateScreen => 'Rotate Screen';

  @override
  String get corePhoneScreenIsOffClick =>
      'Phone screen is off · Click to wake phone display';

  @override
  String get coreTurnPhoneScreenOffWhile =>
      'Turn phone screen off while keeping mirroring active';

  @override
  String get coreScreenOff => 'Screen Off';

  @override
  String get corePowerWake => 'Power / Wake';

  @override
  String get coreVolume => 'Volume -';

  @override
  String get coreVolume2 => 'Volume +';

  @override
  String get coreNotifications => 'Notifications';

  @override
  String get coreRecents => 'Recents';

  @override
  String get coreHome => 'Home';

  @override
  String get coreBack => 'Back';

  @override
  String get coreQuickRemote => 'Quick Remote:';

  @override
  String get coreInstallScrcpyFirst => 'Install scrcpy First';

  @override
  String get coreStartMirroring => 'Start Mirroring';

  @override
  String coreStopPid(Object pid) {
    return 'Stop (PID $pid)';
  }

  @override
  String get coreGlobalProfileWindowBoundsSaved =>
      'Global profile (window bounds saved per device)';

  @override
  String get coreMirroringConfigPresets => 'Mirroring Config & Presets';

  @override
  String get coreOneClickHttpCaptureProxy =>
      'One-click HTTP capture proxy toggle, hardware control bar, and custom ADB shell command snippets.';

  @override
  String get coreShortcutsSnippetsSprint4 => 'Shortcuts & Snippets (Sprint 4)';

  @override
  String get coreFixedSizeRingBufferWith =>
      'Fixed-size ring buffer with throttled UI refresh, package-to-PID auto tracking, level and regex filtering.';

  @override
  String get coreLiveLogcatViewerSprint3 => 'Live Logcat Viewer (Sprint 3)';

  @override
  String get coreBuiltOnAdbSyncBinary =>
      'Built on ADB sync binary protocol with directory browsing, drag-and-drop transfers, live byte progress, and cancellation.';

  @override
  String get coreVisualFileExplorerSprint3 => 'Visual File Explorer (Sprint 3)';

  @override
  String get corePackageSearchDragAndDrop =>
      'Package search, drag-and-drop APK / Split APKs installation, APK export, and foreground Activity inspector.';

  @override
  String get coreAppManagerSprint3 => 'App Manager (Sprint 3)';

  @override
  String coreInspectionWarning(Object err) {
    return 'Inspection warning: $err';
  }

  @override
  String get coreTransport => 'Transport';

  @override
  String get coreNormalizedUid => 'Normalized UID';

  @override
  String get coreDisplay => 'Display';

  @override
  String get coreAndroid => 'Android';

  @override
  String get coreModel => 'Model';

  @override
  String get coreManufacturer => 'Manufacturer';

  @override
  String get coreConnectionIdentity => 'Connection & Identity';

  @override
  String get coreHardwareSystem => 'Hardware & System';

  @override
  String get coreInstallRuntime => 'Install Runtime';

  @override
  String get coreDownloadTheLatestOfficialScrcpy =>
      'Download the latest official scrcpy or import a local zip archive in Settings Center.';

  @override
  String get coreScrcpyRuntimeNotInstalled => 'scrcpy Runtime Not Installed';

  @override
  String get coreShellCommandsAreCurrentlyUnavailable =>
      'Shell commands are currently unavailable. Check your USB cable or Wi-Fi connection.';

  @override
  String get corePleaseTapAllowUsbDebugging =>
      'Please tap \"Allow USB debugging\" on your Android device to continue.';

  @override
  String coreDeviceStatus(Object stateLabel) {
    return 'Device status: $stateLabel';
  }

  @override
  String coreCopied2(Object label, Object val) {
    return 'Copied $label: $val';
  }

  @override
  String coreFailedToLaunchMirror(Object e) {
    return 'Failed to launch mirror: $e';
  }

  @override
  String coreDisconnectFailed(Object e) {
    return 'Disconnect failed: $e';
  }

  @override
  String coreSwitchToWiFiFailed(Object e) {
    return 'Switch to Wi-Fi failed: $e';
  }

  @override
  String coreDisconnected(Object addr) {
    return 'Disconnected $addr';
  }

  @override
  String coreConnectedTo(Object addr) {
    return 'Connected to $addr';
  }

  @override
  String coreEnablingTcpip5555ForAnd(Object name, Object ip) {
    return 'Enabling tcpip 5555 for $name and connecting to $ip:5555...';
  }

  @override
  String get coreNoWlanIpDetectedConnect =>
      'No WLAN IP detected. Connect the phone to the same Wi-Fi and refresh device details.';

  @override
  String get coreDeviceAlias => 'Device Alias';

  @override
  String coreAliasBindsToNormalizedHardware(Object uid) {
    return 'Alias binds to normalized hardware UID ($uid) and persists across USB / Wi-Fi. Leave empty to restore default model name.';
  }

  @override
  String get coreSetDeviceAlias => 'Set Device Alias';

  @override
  String get coreRefreshDeviceDetails => 'Refresh device details';

  @override
  String get coreRenameDeviceAlias => 'Rename device alias';

  @override
  String coreDirectUsbCableConnectionSerial(Object serial) {
    return 'Direct USB cable connection\nSerial: $serial';
  }

  @override
  String coreDirectTcpIpWirelessConnection(Object serial) {
    return 'Direct TCP/IP wireless connection\nAddress: $serial';
  }

  @override
  String coreAutoDiscoveredViaAndroidWireless(Object serial) {
    return 'Auto-discovered via Android Wireless Debugging (mDNS TLS)\nADB ID: $serial';
  }

  @override
  String get coreAutoDiscoveredMdnsTls => 'Auto-discovered (mDNS TLS)';

  @override
  String get coreAutoMdns => 'Auto mDNS';

  @override
  String get coreWiFiIp => 'Wi-Fi IP';

  @override
  String get coreAutoDiscovered => 'Auto-discovered';

  @override
  String get coreExpandCollapseConnections => 'Expand / collapse connections';

  @override
  String get coreCopyDeviceId => 'Copy Device ID';

  @override
  String coreRemovedOfflineDevice(Object name) {
    return 'Removed offline device: $name';
  }

  @override
  String get coreRemoveOfflineDevice => 'Remove Offline Device';

  @override
  String get coreDisconnectThisWiFiChannel => 'Disconnect this Wi-Fi channel';

  @override
  String coreLinks(Object count) {
    return '$count links';
  }

  @override
  String get coreDisconnect => 'Disconnect';

  @override
  String get coreSwitchToWiFi => 'Switch to Wi-Fi';

  @override
  String get coreLive => 'Live';

  @override
  String get coreInstallScrcpy => 'Install scrcpy';

  @override
  String get coreStopMirroring => 'Stop Mirroring';

  @override
  String get coreMirrorNow => 'Mirror Now';

  @override
  String get coreReconnectAdbServer => 'Reconnect ADB Server';

  @override
  String get coreOpenRuntimeSettings => 'Open Runtime Settings';

  @override
  String get coreInstallTheBundledOnlineScrcpy =>
      'Install the bundled/online scrcpy runtime (includes adb) in Settings Center, or configure a custom adb path.';

  @override
  String get coreAdbEnvironmentNotFound => 'ADB Environment Not Found';

  @override
  String get corePlugInAUsbDevice =>
      'Plug in a USB device with debugging enabled, or pair wirelessly via QR code / pairing code.';

  @override
  String get coreWaitingForAndroidDevices => 'Waiting for Android Devices';

  @override
  String get coreWaitingForAdbServer => 'Waiting for ADB Server...';

  @override
  String get coreNoDevicesDetectedConnectVia =>
      'No devices detected\nConnect via USB debugging or use wireless pairing above';

  @override
  String get coreRetry => 'Retry';

  @override
  String get coreConnectingToAdbServer => 'Connecting to ADB Server...';

  @override
  String coreConnectedDirectlyToAdbServer(Object endpoint) {
    return 'Connected directly to ADB Server ($endpoint)';
  }

  @override
  String get coreShortcuts => 'Shortcuts';

  @override
  String get coreFiles => 'Files';

  @override
  String get coreApps => 'Apps';

  @override
  String get coreOverviewMirror => 'Overview & Mirror';

  @override
  String get coreH264BestCompat => 'H.264 (Best Compat)';

  @override
  String get coreUnknown => 'Unknown';

  @override
  String get coreAuthorizing => 'Authorizing';

  @override
  String get coreUnauthorized => 'Unauthorized';

  @override
  String get coreOffline2 => 'Offline';

  @override
  String get coreOnline3 => 'Online';

  @override
  String get coreMissing => 'Missing';

  @override
  String get coreSystemPath => 'System PATH';

  @override
  String get coreBuiltIn => 'Built-in';

  @override
  String get coreAppDataDir => 'App Data Dir';

  @override
  String get coreCustomPath => 'Custom Path';

  @override
  String get coreNotReady => 'Not ready';

  @override
  String get coreNotFound => 'Not found';

  @override
  String get coreNotInstalled => 'Not installed';

  @override
  String get coreDetecting => 'Detecting...';

  @override
  String get coreBrowse => 'Browse...';

  @override
  String get coreClear => 'Clear';

  @override
  String get coreDismiss => 'Dismiss';

  @override
  String get coreCopy => 'Copy';

  @override
  String get coreSave => 'Save';

  @override
  String get coreCancel => 'Cancel';

  @override
  String get coreClose => 'Close';

  @override
  String get coreBackToDevices => 'Back to Devices';

  @override
  String get coreSettingsCenter => 'Settings Center';

  @override
  String get coreDoubleClickToCast => 'Double-click to cast';

  @override
  String get coreDevices => 'Devices';

  @override
  String get coreWirelessQrPair => 'Wireless / QR Pair';

  @override
  String coreScreenshotCopiedSaved(Object path) {
    return 'Screenshot copied to clipboard & saved: $path';
  }

  @override
  String coreScreenshotSaved(Object path) {
    return 'Screenshot saved: $path';
  }

  @override
  String coreCloseDialogBodyActive(Object activeMirrors) {
    return 'There are $activeMirrors active mirroring session(s). Choose whether to minimize to the system tray (keeping mirroring alive) or exit completely.';
  }

  @override
  String get coreCloseDialogBodyIdle =>
      'Choose how fScrcpy should behave when closing the main control center:';

  @override
  String coreBatteryLevel(Object level) {
    return 'Battery $level%';
  }

  @override
  String coreLatestReleaseUpdateAvailable(Object ver) {
    return 'Latest: scrcpy v$ver (Update available)';
  }

  @override
  String coreLatestReleaseUpToDate(Object ver) {
    return 'Latest: scrcpy v$ver (Up to date)';
  }

  @override
  String shellDropApkFilesOrRegular(Object deviceName) {
    return 'Drop .apk files or regular files to send to $deviceName.';
  }

  @override
  String get shellNothingToTransfer => 'Nothing to transfer';

  @override
  String shellDiscoversApkFilesInsideDropped(Object deviceName) {
    return 'Discovers .apk files inside dropped folder(s) for $deviceName.';
  }

  @override
  String shellDropToScanFolderS(Object directoryCount) {
    return 'Drop to scan $directoryCount folder(s) for APKs';
  }

  @override
  String shellPushToSdcardDownloadPure(Object deviceName) {
    return 'Push to $deviceName · /sdcard/Download (pure ADB sync)';
  }

  @override
  String shellDropToSendFiles(Object regularFileCount) {
    return 'Drop to send $regularFileCount files';
  }

  @override
  String shellDropToSend(Object firstRegularFileName) {
    return 'Drop to send $firstRegularFileName';
  }

  @override
  String shellTargetDeviceRDOverwrite(Object deviceName) {
    return 'Target device: $deviceName (-r -d overwrite & downgrade)';
  }

  @override
  String shellDropToInstallApkFiles(Object apkCount) {
    return 'Drop to install $apkCount APK files';
  }

  @override
  String shellDropToInstall(Object firstApkName) {
    return 'Drop to install $firstApkName';
  }

  @override
  String shellTargetDeviceFilesSdcardDownload(Object deviceName) {
    return 'Target device: $deviceName · files -> /sdcard/Download';
  }

  @override
  String shellDropToInstallApkS(Object apkCount, Object regularFileCount) {
    return 'Drop to install $apkCount APK(s) & send $regularFileCount file(s)';
  }

  @override
  String get shellApkFilesInstallAutomaticallyOther =>
      '.apk files install automatically · other files push to /sdcard/Download';

  @override
  String get shellPleaseWaitUntilTheActive =>
      'Please wait until the active install or transfer completes.';

  @override
  String get shellProcessingDroppedItems => 'Processing dropped items...';

  @override
  String get shellAlignAsAdb => 'Align AS ADB';

  @override
  String get shellAdbConflict => 'ADB Conflict';

  @override
  String shellAdbDiffersFromAndroidStudio(Object activeVer, Object studioVer) {
    return 'ADB differs from Android Studio ($activeVer vs $studioVer).\nClick to open Settings and align with one click.';
  }

  @override
  String shellAndroidStudioCompanionBridgeReady(Object port) {
    return 'Android Studio Companion bridge ready (port $port). Click to one-click install the AS plugin.';
  }

  @override
  String shellAndroidStudioCompanionConnectedClick(Object ideName) {
    return 'Android Studio Companion connected ($ideName). Click for details.';
  }

  @override
  String get shellDismiss => 'Dismiss';

  @override
  String get shellDetails => 'Details';

  @override
  String get shellDownload => 'Download';

  @override
  String get shellRestartUpdate => 'Restart & Update';

  @override
  String get shellOpenPackage => 'Open Package';

  @override
  String shellRestartingToApplyV(Object version) {
    return 'Restarting to apply v$version...';
  }

  @override
  String shellFscrcpyVIsReadyRestart(Object version) {
    return 'fScrcpy v$version is ready — restart to swap in-place.';
  }

  @override
  String shellStagingInstallFreeUpdateV(Object version) {
    return 'Staging install-free update v$version...';
  }

  @override
  String shellVerifyingSha256ForV(Object version) {
    return 'Verifying SHA-256 for v$version...';
  }

  @override
  String shellDownloadingFscrcpyV(Object version, Object pct) {
    return 'Downloading fScrcpy v$version... $pct';
  }

  @override
  String get shellInstall => 'Install';

  @override
  String get shellManage => 'Manage';

  @override
  String get shell1ClickOfflineInstallFor =>
      '1-click offline install for toolbar mirror, gutter DeepLink, PSI jump & Attach Debugger.';

  @override
  String get shellClickToInspectSyncedProjects =>
      'Click to inspect synced projects or manage plugin installations.';

  @override
  String get shellAndroidStudioCompanionPlugin =>
      'Android Studio Companion Plugin';

  @override
  String shellAndroidStudioConnected(Object ideName) {
    return 'Android Studio Connected · $ideName';
  }

  @override
  String get shellDismissForNow => 'Dismiss for now';

  @override
  String get shell1ClickInstall => '1-Click Install';

  @override
  String get shellUnlockAsToolbar1Click =>
      'Unlock AS toolbar 1-click high-FPS mirror, editor gutter Activity/DeepLink launch, PSI jump-to-source, and 1-click Attach Debugger.';

  @override
  String get shellAndroidStudioCompanionPlugin87 =>
      'Android Studio Companion Plugin (87 KB · Offline 1-Click Install)';

  @override
  String get shell1ClickInstallPsiJump => '1-click install · PSI jump & debug';

  @override
  String shellConnected(Object ideName) {
    return 'Connected · $ideName';
  }

  @override
  String get shellAsCompanionPlugin => 'AS Companion Plugin';

  @override
  String shellCrashTimeMachine(Object length) {
    return 'Crash Time Machine ($length)';
  }

  @override
  String get shellInspectPsiJump => 'Inspect / PSI Jump';

  @override
  String get shellText => '; ';

  @override
  String get shellCompleted => 'Completed';

  @override
  String shellFailed(Object length, Object first) {
    return '$length failed ($first)';
  }

  @override
  String shellSentFileSToSdcard(Object pushedFiles) {
    return 'sent $pushedFiles file(s) to /sdcard/Download';
  }

  @override
  String shellInstalledApkS(Object installedApks) {
    return 'installed $installedApks APK(s)';
  }

  @override
  String shellInstallingApk(Object v0, Object length, Object name) {
    return 'Installing APK ($v0/$length): $name...';
  }

  @override
  String shellInstallingSplitApks(Object length) {
    return 'Installing $length Split APKs...';
  }

  @override
  String shellInstalling(Object first) {
    return 'Installing $first...';
  }

  @override
  String shellTransferringSdcardDownload(
    Object v0,
    Object length,
    Object name,
  ) {
    return 'Transferring ($v0/$length): $name -> /sdcard/Download...';
  }

  @override
  String get shellPreparingDroppedFiles => 'Preparing dropped files...';

  @override
  String get shellNoInstallableApksOrUploadable =>
      'No installable APKs or uploadable files found.';

  @override
  String get shellADragAndDropTransfer =>
      'A drag-and-drop transfer is already in progress.';

  @override
  String get settingsProbeFailed => 'Probe failed';

  @override
  String get settingsReScan => 'Re-scan';

  @override
  String get settingsRestoreAutoAdb => 'Restore Auto ADB';

  @override
  String get settingsAlignWithAndroidStudioAdb =>
      'Align with Android Studio ADB';

  @override
  String get settingsAndroidStudioSdkAdb => 'Android Studio SDK ADB';

  @override
  String get settingsFscrcpyActiveAdb => 'fScrcpy Active ADB';

  @override
  String get settingsPreventsAdbServerVersionMismatch =>
      'Prevents \"adb server version mismatch; killing...\" from dropping Android Studio debugger, Logcat, and Profiler sessions.';

  @override
  String get settingsAndroidStudioAdbAlignmentGuard =>
      'Android Studio ADB Alignment Guard';

  @override
  String get settingsNotAvailable => 'Not available';

  @override
  String get settingsNoLocalAndroidStudioSdk =>
      'No local Android Studio SDK detected';

  @override
  String get settingsScanningAndroidStudioSdk =>
      'Scanning Android Studio SDK...';

  @override
  String get settingsVersionsMatchDifferentBinaryPath =>
      'Versions Match (Different Binary Path)';

  @override
  String get settingsPlatformToolsVersionDiffersRecommended =>
      'Platform-Tools Version Differs (Recommended to Align)';

  @override
  String get settingsProtocolConflictWillKillShared =>
      'Protocol Conflict (Will Kill Shared ADB Server)';

  @override
  String get settingsAlignedWithAndroidStudioConflict =>
      'Aligned with Android Studio (Conflict-Free)';

  @override
  String get settingsOneClickInstallGuide => 'One-Click Install Guide';

  @override
  String get settingsManageConnectedIdePlugin =>
      'Manage Connected IDE & Plugin';

  @override
  String settingsNotConnectedLocalBridgePort(Object port) {
    return 'Not connected · Local bridge port $port';
  }

  @override
  String get settingsLightweight87KbIdeCompanion =>
      'Lightweight 87 KB IDE companion for multi-project auto-sync, toolbar 1-click high-FPS mirror, Activity/DeepLink gutter launch, PSI jump-to-source, and 1-click Attach Debugger.';

  @override
  String get settingsAndroidStudioCompanionPlugin =>
      'Android Studio Companion Plugin';

  @override
  String get settingsSaveReProbe => 'Save & Re-probe';

  @override
  String get settingsCustomScrcpyPath => 'Custom scrcpy path';

  @override
  String get settingsCustomAdbPath => 'Custom adb path';

  @override
  String get settingsLeaveBlankToResolveAutomatically =>
      'Leave blank to resolve automatically: App Data Dir -> Built-in -> System PATH.';

  @override
  String get settingsExecutablePathOverrides => 'Executable Path Overrides';

  @override
  String get settingsResetDefault5037 => 'Reset Default (5037)';

  @override
  String get settingsTestConnection => 'Test Connection';

  @override
  String get settingsSaveReconnect => 'Save & Reconnect';

  @override
  String get settingsReusesHealthyAdbServersLike =>
      'Reuses healthy ADB servers (like Android Studio) automatically; only switches to 5038+ when a non-ADB process squats on the port.';

  @override
  String get settingsAutoSwitchToAFree =>
      'Auto-switch to a free port if local port is occupied';

  @override
  String get settingsAdbServerPort165535 => 'ADB Server Port (1-65535)';

  @override
  String get settingsAdbServerHostOptional => 'ADB Server Host (optional)';

  @override
  String settingsActiveEndpoint(Object address, Object source) {
    return 'Active endpoint: $address ($source)';
  }

  @override
  String get settingsLeaveBlankToInheritAndroid =>
      'Leave blank to inherit ANDROID_ADB_SERVER_PORT (or default 127.0.0.1:5037). Automatically propagated to adb CLI, scrcpy mirroring, and screen recording.';

  @override
  String get settingsAdbServerHostPort => 'ADB Server Host & Port';

  @override
  String get settingsSyncClipboard => 'Sync Clipboard';

  @override
  String get settingsNotifications => 'Notifications';

  @override
  String get settingsVolume => 'Volume + / -';

  @override
  String get settingsToggleFullscreen => 'Toggle Fullscreen';

  @override
  String get settingsWakePhoneScreen => 'Wake Phone Screen';

  @override
  String get settingsPhoneScreenOff => 'Phone Screen Off';

  @override
  String get settingsRecents => 'Recents';

  @override
  String get settingsRecentsAppSwitch => 'Recents / App Switch';

  @override
  String get settingsShiftSide4 => 'Shift + Side 4';

  @override
  String get settingsHome => 'Home';

  @override
  String get settingsShiftMiddleClick => 'Shift + Middle Click';

  @override
  String get settingsBack => 'Back';

  @override
  String get settingsShiftRightClick => 'Shift + Right Click';

  @override
  String get settingsForwardDirectlyToAndroidApp =>
      'Forward directly to Android app/game';

  @override
  String get settingsRightMiddleClick => 'Right / Middle Click';

  @override
  String get settingsExpandNotifications => 'Expand Notifications';

  @override
  String get settingsShiftMiddleSide5 => 'Shift + Middle / Side 5';

  @override
  String get settingsShiftRightSide4 => 'Shift + Right / Side 4';

  @override
  String get settingsRecentsAppSwitch2 => 'Recents / App Switch';

  @override
  String get settingsMiddleClick => 'Middle Click';

  @override
  String get settingsBackOrWakeScreen => 'Back (or wake screen)';

  @override
  String get settingsRightClick => 'Right Click';

  @override
  String get settingsSavesIntoTimemachineDevicePackage =>
      'Saves into timemachine_<Device>_<Package>_<Time>/ inside the capture folder above';

  @override
  String get settingsWindowsSupportsUniversalCfDib =>
      'Windows supports universal CF_DIB + lossless PNG paste';

  @override
  String get settingsSavePath => 'Save Path';

  @override
  String get settingsHandingOffToUpdaterRestarting =>
      'Handing off to updater & restarting...';

  @override
  String get settingsExtractingIntoIsolatedStagingDirectory =>
      'Extracting into isolated staging directory...';

  @override
  String get settingsVerifyingSha256Checksum => 'Verifying SHA-256 checksum...';

  @override
  String settingsDownloadingMb(Object rxMb, Object totalMb, Object pct) {
    return 'Downloading... $rxMb / $totalMb MB ($pct%)';
  }

  @override
  String get settingsViewReleaseNotesOnGithub => 'View Release Notes on GitHub';

  @override
  String get settingsDownloadUpdate => 'Download Update';

  @override
  String get settingsRestartUpdate => 'Restart & Update';

  @override
  String get settingsCheckForUpdates => 'Check for Updates';

  @override
  String get settingsReceiveEarlyAccessToBeta =>
      'Receive early access to -beta and -rc tags published on GitHub Releases.';

  @override
  String get settingsIncludeBetaPreReleaseBuilds =>
      'Include Beta / Pre-release builds';

  @override
  String get settingsCheckForUpdatesAutomaticallyOn =>
      'Check for updates automatically on startup';

  @override
  String get settingsAlreadyUpToDate => 'Already up to date';

  @override
  String settingsCurrent(Object display, Object modeBadge) {
    return 'Current: $display · $modeBadge';
  }

  @override
  String get settingsDownloadsTheVerifiedPortableRelease =>
      'Downloads the verified portable release archive with SHA-256 check, swaps files in-place on restart (preserving portable.flag & portable_data/), and rolls back automatically on error.';

  @override
  String get settingsAppAutoUpdateInstallFree =>
      'App Auto-Update (Install-Free)';

  @override
  String get settingsReadOnlyDirFallback => 'Read-Only Dir Fallback';

  @override
  String get settingsInstallFreeInPlaceSwap => 'Install-Free In-Place Swap';

  @override
  String settingsCannotReachAdbServerAt(Object address, Object e) {
    return 'Cannot reach ADB Server at $address: $e';
  }

  @override
  String settingsConnectedToAdbServerAt(Object address, Object version) {
    return 'Connected to ADB Server at $address (protocol v$version)';
  }

  @override
  String get settingsInvalidPortNumber165535 =>
      'Invalid port number (1-65535).';

  @override
  String settingsAdbServerEndpointSavedReconnecting(Object address) {
    return 'ADB Server endpoint saved ($address), reconnecting...';
  }

  @override
  String get settingsInvalidPortNumberPleaseEnter =>
      'Invalid port number. Please enter an integer between 1 and 65535.';

  @override
  String get settingsRestoredAutomaticAdbResolution =>
      'Restored automatic ADB resolution.';

  @override
  String settingsAlignedWithAndroidStudioAdb(Object studioAdbPath) {
    return 'Aligned with Android Studio ADB: $studioAdbPath';
  }

  @override
  String get toolsPressEnterAutomaticallyAfterInput =>
      'Press Enter automatically after input';

  @override
  String get toolsMaskValueInListClick =>
      'Mask value in list (click eye icon to reveal)';

  @override
  String get toolsPasswordOptionalEnablesOneClick =>
      'Password (optional, enables one-click Account -> Tab -> Password)';

  @override
  String get toolsSupportsAsciiChineseEmojiAnd =>
      'Supports ASCII, Chinese, Emoji, and multi-line text';

  @override
  String get toolsTextContent => 'Text Content';

  @override
  String get toolsAccountPhoneEmail => 'Account / Phone / Email';

  @override
  String get toolsEGChineseAddressJson => 'e.g. Chinese Address / JSON Payload';

  @override
  String get toolsEGQaMainAccount => 'e.g. QA Main Account';

  @override
  String get toolsTemplateName => 'Template Name';

  @override
  String get toolsEditTemplate => 'Edit Template';

  @override
  String get toolsAddTestTextAccount => 'Add Test Text / Account';

  @override
  String get toolsAdbShellCommand => 'ADB Shell Command';

  @override
  String get toolsEGClearAppCache => 'e.g. Clear App Cache';

  @override
  String get toolsSnippetName => 'Snippet Name';

  @override
  String get toolsSaveShellSnippet => 'Save Shell Snippet';

  @override
  String get toolsDelete => 'Delete';

  @override
  String get toolsEdit => 'Edit';

  @override
  String get toolsCopiedToClipboard => 'Copied to clipboard';

  @override
  String get toolsCopyToPcClipboard => 'Copy to PC Clipboard';

  @override
  String get toolsReveal => 'Reveal';

  @override
  String get toolsHide => 'Hide';

  @override
  String get toolsInput => 'Input';

  @override
  String get toolsPass => 'Pass';

  @override
  String get toolsUser => 'User';

  @override
  String get toolsFillBoth => 'Fill Both';

  @override
  String get toolsChineseText => 'Chinese Text';

  @override
  String get toolsOtp884888 => 'OTP 884888';

  @override
  String get toolsQuickSamples => 'Quick Samples:';

  @override
  String get toolsNoTemplatesInThisCategory => 'No templates in this category.';

  @override
  String get toolsAll => 'All';

  @override
  String get toolsTipStartMirroringForAutomatic =>
      'Tip: Start mirroring for automatic Chinese/Emoji paste';

  @override
  String get toolsSaveAsTemplate => 'Save as Template';

  @override
  String get toolsClearPhoneField => 'Clear Phone Field';

  @override
  String get toolsAutoEnter => 'Auto Enter';

  @override
  String get toolsSend => 'Send';

  @override
  String get toolsTestAccountPhoneChineseText =>
      'Test account, phone, Chinese text, JSON, or URL...';

  @override
  String get toolsInstantInputTypeSendTo =>
      'Instant Input (type & send to focused phone field)';

  @override
  String get toolsAddTemplate => 'Add Template';

  @override
  String get toolsTypeAsciiPasswordsDirectlyEven =>
      'Type ASCII/passwords directly (even in paste-blocked fields) or auto-paste Chinese/Emoji via active mirroring clipboard.';

  @override
  String get toolsQuickTestTextAccountLibrary =>
      'Quick Test Text & Account Library';

  @override
  String get toolsOutputCopied => 'Output copied';

  @override
  String get toolsCopyOutput => 'Copy Output';

  @override
  String get toolsOutput => 'Output';

  @override
  String get toolsRun => 'Run';

  @override
  String get toolsSaveSnippet => 'Save Snippet';

  @override
  String get toolsExecuteShellCommandsDirectlyOver =>
      'Execute shell commands directly over ADB 5037 and save reusable snippets.';

  @override
  String get toolsAdbShellCustomSnippets => 'ADB Shell & Custom Snippets';

  @override
  String get toolsLaunch => 'Launch';

  @override
  String get toolsDispatchCustomSchemeOrHttps =>
      'Dispatch custom scheme or HTTPS App Links directly to the phone.';

  @override
  String get toolsDeeplinkIntentLauncher => 'DeepLink / Intent Launcher';

  @override
  String get toolsAutoClearManagedDeviceProxies =>
      'Auto-clear managed device proxies when fScrcpy exits';

  @override
  String get toolsClear => 'Clear';

  @override
  String get toolsApply => 'Apply';

  @override
  String get toolsPort => 'Port';

  @override
  String get toolsProxyHostIp => 'Proxy Host IP';

  @override
  String get toolsPortPresets => 'Port Presets:';

  @override
  String get toolsHostLanIp => 'Host LAN IP:';

  @override
  String get toolsDirect => 'Direct';

  @override
  String get toolsActive => 'Active';

  @override
  String get toolsSetsDeviceGlobalHttpProxy =>
      'Sets device global HTTP proxy with host LAN IP detection and optional auto-clear on app exit.';

  @override
  String get toolsSafeHttpCaptureProxy => 'Safe HTTP Capture Proxy';

  @override
  String get toolsAnimation => 'Animation:';

  @override
  String get toolsAuto => 'Auto';

  @override
  String get toolsDarkMode => 'Dark Mode:';

  @override
  String get toolsKillForegroundStateRestoreTest =>
      'Kill Foreground (State Restore Test)';

  @override
  String get toolsForceRtlLayout => 'Force RTL Layout';

  @override
  String get toolsShowTouches => 'Show Touches';

  @override
  String get toolsPointerLocation => 'Pointer Location';

  @override
  String get toolsGpuOverdraw => 'GPU Overdraw';

  @override
  String get toolsLayoutBounds => 'Layout Bounds';

  @override
  String get toolsOneClickUiDebuggingLifecycle =>
      'One-click UI debugging & lifecycle testing over ADB 5037.';

  @override
  String get toolsDeveloperOptionsQuickMatrix =>
      'Developer Options Quick Matrix';

  @override
  String get toolsRefresh => 'Refresh';

  @override
  String get toolsCopyActivity => 'Copy Activity';

  @override
  String get toolsAttach => 'Attach';

  @override
  String toolsAttachAndroidStudioDebuggerTo(Object foregroundPackage) {
    return 'Attach Android Studio debugger to $foregroundPackage';
  }

  @override
  String get toolsOpenInAs => 'Open in AS';

  @override
  String get toolsOpenForegroundActivityViaAndroid =>
      'Open foreground Activity via Android Studio PSI index';

  @override
  String get toolsUnknown => 'Unknown';

  @override
  String get toolsForeground => 'Foreground: ';

  @override
  String toolsDeviceIsNotReady(Object label) {
    return 'Device is not ready ($label).';
  }

  @override
  String get toolsAttachDebuggerFailed => 'Attach Debugger failed';

  @override
  String toolsAttachedAndroidStudioDebuggerTo(Object pkg) {
    return 'Attached Android Studio debugger to $pkg';
  }

  @override
  String get toolsFailedToOpenInIde => 'Failed to open in IDE';

  @override
  String get toolsUrl => 'URL';

  @override
  String get toolsCodeToken => 'Code / Token';

  @override
  String get toolsText => 'Text';

  @override
  String get toolsAccount => 'Account';

  @override
  String get toolsSentSelectAllDeleteTo =>
      'Sent select-all & delete to focused input';

  @override
  String get toolsCopiedToPcClipboardStart =>
      'Copied to PC clipboard. Start mirroring to auto-paste Unicode credentials.';

  @override
  String toolsFilledCredentialsAccountTabPassword(Object name) {
    return 'Filled credentials \"$name\" (Account -> Tab -> Password)';
  }

  @override
  String toolsCopiedToPcClipboardUnicode(Object tag) {
    return 'Copied $tag to PC clipboard (Unicode needs active mirroring to auto-paste; start mirroring or press Ctrl+V in mirror window)';
  }

  @override
  String toolsSyncedViaActiveMirroringPasted(Object tag) {
    return 'Synced via active mirroring & pasted $tag';
  }

  @override
  String toolsPastedViaAndroidClipboard(Object tag) {
    return 'Pasted $tag via Android clipboard';
  }

  @override
  String toolsSentViaDirectAdbInput(Object tag) {
    return 'Sent $tag via direct ADB input';
  }

  @override
  String toolsSentToBackgroundKilledProcess(Object pkg) {
    return 'Sent $pkg to background & killed process. Reopen from Recents to test restore.';
  }

  @override
  String get toolsNoForegroundPackageDetectedRefresh =>
      'No foreground package detected. Refresh first.';

  @override
  String get toolsDeeplinkDispatched => 'DeepLink dispatched';

  @override
  String get toolsHttpProxyClearedDirectConnection =>
      'HTTP proxy cleared (direct connection)';

  @override
  String toolsHttpProxyApplied(Object endpoint) {
    return 'HTTP proxy applied: $endpoint';
  }

  @override
  String get toolsPleaseEnterAValidProxy =>
      'Please enter a valid proxy host and port (1-65535).';

  @override
  String get appsInternalDir => 'Internal Dir';

  @override
  String get appsExternalDir => 'External Dir';

  @override
  String get appsLoadingPackageMetadata => 'Loading package metadata...';

  @override
  String appsAllGrantedPermissions(Object length) {
    return 'All Granted Permissions ($length)';
  }

  @override
  String get appsSystemFixed => 'System Fixed';

  @override
  String get appsRevokeAll => 'Revoke All';

  @override
  String get appsGrantAll => 'Grant All';

  @override
  String appsRuntimePermissions(Object length, Object length1) {
    return 'Runtime Permissions ($length/$length1)';
  }

  @override
  String get appsSupportsSingleApkSplitApks =>
      'Supports single APK, Split APKs, and batch installation.';

  @override
  String appsDropToInstallApkS(Object apkCount, Object directoryCount) {
    return 'Drop to install $apkCount APK(s) + $directoryCount folder(s)';
  }

  @override
  String get appsAutomaticallyDiscoversApkFilesInside =>
      'Automatically discovers .apk files inside the dropped folder(s).';

  @override
  String get appsAutoDetectsSplitApksVs =>
      'Auto-detects Split APKs vs batch sequential install.';

  @override
  String get appsInstallsImmediatelyWithOverwriteDowngrade =>
      'Installs immediately with overwrite & downgrade (-r -d).';

  @override
  String appsNonApkFileSWill(Object otherCount) {
    return '$otherCount non-APK file(s) will be ignored automatically.';
  }

  @override
  String get appsSupportsSingleApkSplitApks2 =>
      'Supports single APK, Split APKs, batch APKs, or APK folders.';

  @override
  String get appsDropToInstallApk => 'Drop to install APK';

  @override
  String get appsDropApkFileSOr =>
      'Drop .apk file(s) or a folder containing .apk files.';

  @override
  String get appsUnsupportedFileType => 'Unsupported file type';

  @override
  String get appsWaitForTheActiveInstall =>
      'Wait for the active install to finish before dropping new files.';

  @override
  String get appsInstallationInProgress => 'Installation in progress';

  @override
  String get appsNoMatchingPackages => 'No matching packages';

  @override
  String get appsClearData => 'Clear Data';

  @override
  String get appsForceStop => 'Force Stop';

  @override
  String get appsBrowse => 'Browse...';

  @override
  String get appsDragDropApkFilesSplit =>
      'Drag & drop .apk files, Split APKs, or an APK folder anywhere here to install';

  @override
  String get appsRefresh => 'Refresh';

  @override
  String get appsInstallApk => 'Install APK';

  @override
  String get appsPickOrDragAndDrop =>
      'Pick or drag-and-drop .apk / Split APKs anywhere onto this tab';

  @override
  String get appsGridView => 'Grid view';

  @override
  String get appsListView => 'List view';

  @override
  String get appsSystem => 'System';

  @override
  String get appsUser => 'User';

  @override
  String appsSearchAppNamePackageOr(Object length, Object length1) {
    return 'Search app name, package or APK path ($length/$length1)...';
  }

  @override
  String appsDeviceIsNotReady(Object label) {
    return 'Device is not ready ($label).';
  }

  @override
  String get appsUninstall => 'Uninstall';

  @override
  String get appsClearData2 => 'Clear Data';

  @override
  String get appsCopyPackage => 'Copy Package';

  @override
  String get appsInternalDirDebugRoot => 'Internal Dir (Debug/Root)';

  @override
  String get appsExternalDataDir => 'External Data Dir';

  @override
  String get appsCopied => 'Copied';

  @override
  String get appsMoreActions => 'More actions';

  @override
  String get appsPackageInfo => 'Package Info';

  @override
  String get appsExportApk => 'Export APK';

  @override
  String get appsForceStop2 => 'Force Stop';

  @override
  String get appsLaunchApp => 'Launch App';

  @override
  String get appsUser2 => 'User';

  @override
  String get appsSystem2 => 'System';

  @override
  String get appsTop => 'TOP';

  @override
  String get appsUninstall2 => 'Uninstall';

  @override
  String get appsInternalDataDirDebugRoot => 'Internal Data Dir (Debug / Root)';

  @override
  String get appsExternalDataDir2 => 'External Data Dir';

  @override
  String get appsOpenAppDirectory => 'Open App Directory';

  @override
  String appsForceStopped(Object pkg) {
    return 'Force-stopped $pkg';
  }

  @override
  String appsLaunched(Object pkg) {
    return 'Launched $pkg';
  }

  @override
  String appsUninstalled(Object pkg) {
    return 'Uninstalled $pkg';
  }

  @override
  String get appsUninstall3 => 'Uninstall';

  @override
  String appsUninstallFrom(Object pkg, Object displayName) {
    return 'Uninstall \"$pkg\" from $displayName?';
  }

  @override
  String get appsUninstallApp => 'Uninstall App';

  @override
  String appsClearedDataFor(Object pkg) {
    return 'Cleared data for $pkg';
  }

  @override
  String get appsClearData3 => 'Clear Data';

  @override
  String appsClearAllLocalStorageAnd(Object pkg) {
    return 'Clear all local storage and cache for \"$pkg\"?';
  }

  @override
  String get appsClearAppData => 'Clear App Data';

  @override
  String appsExportFailed(Object e) {
    return 'Export failed: $e';
  }

  @override
  String appsExportedApkMb(Object packageName, Object mb) {
    return 'Exported $packageName.apk ($mb MB)';
  }

  @override
  String appsExportingApk(Object packageName) {
    return 'Exporting $packageName.apk...';
  }

  @override
  String get appsApkInstallErrors => 'APK Install Errors';

  @override
  String appsInstallFinishedSucceededFailed(Object succeeded, Object length) {
    return 'Install finished: $succeeded succeeded, $length failed.';
  }

  @override
  String appsBatchInstallFinishedApkS(Object succeeded, Object ignoredNote) {
    return 'Batch install finished: $succeeded APK(s) installed!$ignoredNote';
  }

  @override
  String appsInstalledSplitApksSuccessfully(Object length, Object ignoredNote) {
    return 'Installed $length Split APKs successfully!$ignoredNote';
  }

  @override
  String appsInstalledSuccessfully(Object first, Object ignoredNote) {
    return 'Installed $first successfully!$ignoredNote';
  }

  @override
  String appsIgnoredNonApk(Object ignoredCount) {
    return ' (ignored $ignoredCount non-APK)';
  }

  @override
  String appsStreaming(Object label) {
    return 'Streaming $label...';
  }

  @override
  String appsStreaming2(
    Object label,
    Object pct,
    Object sentBytes,
    Object totalBytes,
    Object speed,
  ) {
    return 'Streaming $label · $pct% ($sentBytes/$totalBytes$speed)';
  }

  @override
  String appsVerifyingInstallingConfirmOnPhone(Object label) {
    return 'Verifying & installing $label (confirm on phone if prompted)...';
  }

  @override
  String appsInstalling1(Object length, Object first) {
    return 'Installing (1/$length): $first...';
  }

  @override
  String appsInstallingSplitApks(Object length) {
    return 'Installing $length Split APKs...';
  }

  @override
  String get appsStartInstall => 'Start Install';

  @override
  String appsIgnoredNonApkItemS(Object length) {
    return 'Ignored $length non-APK item(s).';
  }

  @override
  String get appsUsesAdbInstallRD =>
      'Uses `adb install -r -d` to install each APK sequentially.';

  @override
  String get appsUsesAdbInstallMultipleR =>
      'Uses `adb install-multiple -r -d` to install all splits as one app.';

  @override
  String appsInstallApkFiles(Object length) {
    return 'Install $length APK Files';
  }

  @override
  String get appsNoInstallableApkFilesFound =>
      'No installable .apk files found. Drop .apk file(s) or a folder containing APKs.';

  @override
  String get appsAnApkInstallationIsAlready =>
      'An APK installation is already in progress. Please wait.';

  @override
  String get filesPaneNew => 'NEW';

  @override
  String get filesPaneRename => 'Rename';

  @override
  String get filesPaneCopyPath => 'Copy Path';

  @override
  String get filesPaneDownloadToPc => 'Download to PC';

  @override
  String get filesPaneSelect => 'Select';

  @override
  String get filesPaneDeselect => 'Deselect';

  @override
  String get filesPaneQuickPreview => 'Quick Preview';

  @override
  String get filesPaneViewEdit => 'View / Edit';

  @override
  String get filesPanePlayVideo => 'Play Video';

  @override
  String get filesPanePathCopied => 'Path copied';

  @override
  String get filesPaneActions => 'Actions';

  @override
  String get filesPaneDragSelectedItemSTo =>
      'Drag selected item(s) to opposite pane';

  @override
  String get filesPaneDropOnOppositePaneCopy =>
      'Drop on opposite pane (Copy / Cut)';

  @override
  String filesPaneItems(Object count) {
    return '$count items';
  }

  @override
  String filesPaneDropPcFiles(Object paneName) {
    return 'Drop PC files → $paneName';
  }

  @override
  String filesPaneDropToUploadFileS(Object totalFiles, Object paneName) {
    return 'Drop to upload $totalFiles file(s) → $paneName';
  }

  @override
  String get filesPaneDropFilesNotFolders => 'Drop files (not folders)';

  @override
  String get filesPaneTransferInProgress => 'Transfer in progress';

  @override
  String get filesPaneRightPane => 'Right Pane';

  @override
  String get filesPaneLeftPane => 'Left Pane';

  @override
  String get filesPaneHoldShiftToMove => '  ·  Hold Shift to Move';

  @override
  String filesPaneDropToCopyItemS(Object count, Object paneName) {
    return 'Drop to COPY $count item(s) to $paneName';
  }

  @override
  String filesPaneDropToCutMoveItem(Object count, Object paneName) {
    return 'Drop to CUT & MOVE $count item(s) to $paneName';
  }

  @override
  String get filesPaneDoubleClickOpenDragTo =>
      'Double-click open · Drag to select';

  @override
  String filesPaneFoldersFiles(Object dirs, Object files) {
    return '$dirs folders · $files files';
  }

  @override
  String get filesPaneClearSelectionEsc => 'Clear selection (Esc)';

  @override
  String get filesPaneDeleteSelected => 'Delete Selected';

  @override
  String get filesPaneDownloadToPc2 => 'Download to PC';

  @override
  String get filesPaneMove => 'Move';

  @override
  String get filesPaneAll => 'All';

  @override
  String get filesPaneClear => 'Clear';

  @override
  String filesPaneSelected(Object length) {
    return '$length selected';
  }

  @override
  String get filesPaneEmptyFolder => 'Empty folder';

  @override
  String get filesPaneNoMatchingItems => 'No matching items';

  @override
  String get filesPaneExternal => 'External';

  @override
  String get filesPaneDescending => 'Descending';

  @override
  String get filesPaneAscending => 'Ascending';

  @override
  String get filesPaneModifiedTime => 'Modified Time';

  @override
  String get filesPaneSize => 'Size';

  @override
  String get filesPaneName => 'Name';

  @override
  String get filesPaneSortBy => 'Sort by';

  @override
  String get filesPaneToggleHidden => 'Toggle hidden';

  @override
  String get filesPaneClearSelectionEsc2 => 'Clear selection (Esc)';

  @override
  String filesPaneFilter(Object length) {
    return 'Filter ($length)...';
  }

  @override
  String get filesPaneRefresh => 'Refresh';

  @override
  String get filesPaneUploadPcFilesHere => 'Upload PC files here';

  @override
  String get filesPaneNewFolder => 'New Folder';

  @override
  String get filesPaneSyncLeftPaneToThis => 'Sync left pane to this folder';

  @override
  String get filesPaneSyncRightPaneToThis => 'Sync right pane to this folder';

  @override
  String get filesPaneEditPath => 'Edit Path';

  @override
  String get filesPaneParentFolder => 'Parent folder';

  @override
  String get filesPaneBack => 'Back';

  @override
  String get filesPaneRight => 'Right';

  @override
  String get filesPaneLeft => 'Left';

  @override
  String get filesPaneCopyToLeft => 'Copy to Left';

  @override
  String get filesPaneCopyToRight => 'Copy to Right';

  @override
  String get filesPaneMoveToLeft => 'Move to Left';

  @override
  String get filesPaneMoveToRight => 'Move to Right';

  @override
  String filesPaneDeletedItemS(Object deleted) {
    return 'Deleted $deleted item(s)';
  }

  @override
  String filesPaneDeletedError(Object deleted, Object length, Object lastErr) {
    return 'Deleted $deleted/$length. Error: $lastErr';
  }

  @override
  String get filesPaneDeleteAll => 'Delete All';

  @override
  String filesPanePermanentlyDeleteSelectedItemS(Object length) {
    return 'Permanently delete $length selected item(s)?';
  }

  @override
  String get filesPaneBatchDelete => 'Batch Delete';

  @override
  String filesPaneDeleted(Object name) {
    return 'Deleted $name';
  }

  @override
  String get filesPaneDelete => 'Delete';

  @override
  String filesPanePermanentlyDelete(Object fullPath) {
    return 'Permanently delete \"$fullPath\"?';
  }

  @override
  String get filesPaneDeleteItem => 'Delete Item';

  @override
  String get filesPaneNewName => 'New Name';

  @override
  String get filesPaneFolderName => 'Folder Name';

  @override
  String filesPaneMoreOpenFolderToBrowse(Object maxItems) {
    return '+$maxItems more (open folder to browse)';
  }

  @override
  String get filesPaneNoSubfolders => 'No subfolders';

  @override
  String filesPaneCannotList(Object parentDir, Object e) {
    return 'Cannot list $parentDir: $e';
  }

  @override
  String filesPaneAndroidBlocksInternalStorageFor(Object clean) {
    return 'Android blocks internal storage ($clean) for release apps on non-rooted devices.';
  }

  @override
  String get filesPaneLargeFolderYouCanGo =>
      'Large folder. You can go back or switch anytime.';

  @override
  String filesPaneOpening(Object name) {
    return 'Opening \"$name\"';
  }

  @override
  String get filesPaneReadingFolderContents => 'Reading folder contents...';

  @override
  String filesPaneReadItems(Object loadedCount) {
    return 'Read $loadedCount items...';
  }

  @override
  String get filesGuidePrevNextPhoto => 'Prev / next photo';

  @override
  String get filesGuideSaveEditToPhone => 'Save edit to phone';

  @override
  String get filesGuideVideosStreamIntoALocal =>
      'Videos stream into a local cache via high-speed ADB sync and auto-launch your system hardware video player.';

  @override
  String get filesGuidePhotosRenderLazyThumbnailsDouble =>
      'Photos render lazy thumbnails; double-click to zoom & flip with ← / → keys (HEIC/AVIF/SVG can open in your system viewer).';

  @override
  String get filesGuideDoubleClickJsonXmlYaml =>
      'Double-click JSON, XML, YAML, Kotlin, Dart, logs, or config files for syntax-colored preview with line numbers, JSON pretty-format, and live editing saved directly back to the phone.';

  @override
  String get filesGuideVideoCache => 'Video Cache';

  @override
  String get filesGuideGallery => 'Gallery ← →';

  @override
  String get filesGuideSyntaxHighlightedCodeEditorRich =>
      'Syntax-highlighted code editor & rich media preview';

  @override
  String get filesGuidePreviewEdit => 'Preview & Edit';

  @override
  String get filesGuideMove => 'Move';

  @override
  String get filesGuidePaste => 'Paste';

  @override
  String get filesGuideCut => 'Cut';

  @override
  String get filesGuideNewlyUploadedCopiedMovedOr =>
      'Newly uploaded, copied, moved, or created files glow in emerald with a NEW badge and auto-scroll into view.';

  @override
  String get filesGuideDragFilesFromWindowsMacos =>
      'Drag files from Windows/macOS/Linux Explorer directly over the Left or Right pane to upload straight into that exact folder.';

  @override
  String get filesGuideSelectItemsFirstClickOr =>
      'Select items first (click or marquee box), then drag highlighted items to the opposite pane: upper zone to Copy, bottom strip (or hold Shift) to Cut & Move on-device.';

  @override
  String get filesGuideBottomStripCutMove => 'Bottom Strip: CUT & MOVE';

  @override
  String get filesGuideUpperZoneCopyHoldShift =>
      'Upper Zone: COPY\n(Hold Shift = Move)';

  @override
  String get filesGuideNewAutoScroll => 'NEW · Auto-scroll';

  @override
  String get filesGuideDropPcFilesToLeft => 'Drop PC files\nto Left or Right';

  @override
  String get filesGuideDragBetweenPanesToCopy =>
      'Drag between panes to Copy/Cut, or drop PC files directly';

  @override
  String get filesGuideDragDrop => 'Drag & Drop';

  @override
  String get filesGuideClear => 'Clear';

  @override
  String get filesGuideDeleteConfirm => 'Delete (confirm)';

  @override
  String get filesGuideRange => 'Range';

  @override
  String get filesGuideToggle => 'Toggle';

  @override
  String get filesGuideSelectedItemsShowAClean =>
      'Selected items show a clean highlight and grab handle; the fixed bottom footer switches in-place to batch actions so double-clicking any row never shifts or overlaps.';

  @override
  String get filesGuidePressAndDragAnywhereOver =>
      'Press and drag anywhere over unselected rows or empty space to draw a marquee box (never triggers accidental drag; auto-scrolls at edges).';

  @override
  String get filesGuideMarqueeBox => 'Marquee Box';

  @override
  String get filesGuideDesktopNativeMultiSelectMarquee =>
      'Desktop-native multi-select & marquee box selection';

  @override
  String get filesGuideSelect => 'Select';

  @override
  String get filesGuideBackUp => 'Back / Up';

  @override
  String get filesGuideOpenPreview => 'Open / preview';

  @override
  String get filesGuideDoubleClick => 'Double-click';

  @override
  String get filesGuideDragTheLeftRailEdge =>
      'Drag the left rail edge to expand/collapse icons, or drag the center handle to resize Left/Right panes.';

  @override
  String get filesGuideClickAnyBreadcrumbSegmentTo =>
      'Click any breadcrumb segment to jump up, or click the \">\" separator next to it to drop down sibling/subfolders.';

  @override
  String get filesGuideUseEachPaneSSync =>
      'Use each pane\'s Sync button to mirror its folder to the other pane, or click Swap Panes on the top bar.';

  @override
  String get filesGuideClickEitherPaneToMake =>
      'Click either pane to make it Active (highlighted border). Bookmarks in the left Places Rail navigate the active pane.';

  @override
  String get filesGuideDrag => 'Drag';

  @override
  String get filesGuideLeftActive => 'Left · Active';

  @override
  String get filesGuideTwoIndependentAndroidFoldersSide =>
      'Two independent Android folders side by side';

  @override
  String get filesGuideDualPane => 'Dual Pane';

  @override
  String get filesGuideNext => 'Next';

  @override
  String get filesGuideGotIt => 'Got It';

  @override
  String get filesGuidePrevious => 'Previous';

  @override
  String get filesGuideSkip => 'Skip';

  @override
  String get filesGuide4QuickTipsToMaster =>
      '4 quick tips to master dual-pane transfers & editing';

  @override
  String get filesGuideFileManagerQuickGuide => 'File Manager Quick Guide';

  @override
  String get filesGuideWelcomeToMtDualPane => 'Welcome to MT Dual-Pane Files';

  @override
  String filesFoldersFiles(Object activeFolders, Object activeFiles) {
    return '$activeFolders folders · $activeFiles files';
  }

  @override
  String get filesActiveRight => 'Active · Right';

  @override
  String get filesActiveLeft => 'Active · Left';

  @override
  String get filesDeveloper => 'DEVELOPER';

  @override
  String get filesStorage => 'STORAGE';

  @override
  String get filesCollapseToIconRailOr =>
      'Collapse to icon rail (or drag edge)';

  @override
  String get filesExpandSidebarOrDragEdge => 'Expand sidebar (or drag edge)';

  @override
  String get filesPlaces => 'PLACES';

  @override
  String get filesQuickGuideShortcuts => 'Quick Guide & Shortcuts';

  @override
  String get filesSwapPanes => 'Swap Panes';

  @override
  String get filesClearClipboard => 'Clear clipboard';

  @override
  String get filesMtDualPaneExplorerCopy =>
      'MT Dual-Pane Explorer · Copy & Move directly on device';

  @override
  String get filesStorage2 => 'Storage';

  @override
  String filesDeviceIsNotReady(Object label) {
    return 'Device is not ready ($label).';
  }

  @override
  String filesCopyingItemS(Object length, Object dstDir) {
    return 'Copying $length item(s) → $dstDir';
  }

  @override
  String filesMovingItemS(Object length, Object dstDir) {
    return 'Moving $length item(s) → $dstDir';
  }

  @override
  String filesSourceAndDestinationFoldersAre(Object dstDir) {
    return 'Source and destination folders are the same ($dstDir).';
  }

  @override
  String filesDownloadFailed(Object e) {
    return 'Download failed: $e';
  }

  @override
  String get filesDownloadCancelled => 'Download cancelled';

  @override
  String filesDownloadedFileSTo(Object done, Object targetDir) {
    return 'Downloaded $done file(s) to $targetDir';
  }

  @override
  String filesDownloading(Object name) {
    return 'Downloading $name';
  }

  @override
  String filesDownloading2(Object v0, Object length, Object name) {
    return 'Downloading ($v0/$length) $name';
  }

  @override
  String get filesPleaseSelectAtLeastOne =>
      'Please select at least one file (folder download not supported yet).';

  @override
  String filesDownloaded(Object name, Object bytes) {
    return 'Downloaded $name ($bytes)';
  }

  @override
  String filesUploadFailed(Object e) {
    return 'Upload failed: $e';
  }

  @override
  String get filesUploadCancelled => 'Upload cancelled';

  @override
  String filesUploadedFileSTo(
    Object length,
    Object targetDir,
    Object skippedNote,
  ) {
    return 'Uploaded $length file(s) to $targetDir$skippedNote';
  }

  @override
  String filesSkippedFolderS(Object skippedDirs) {
    return ' (skipped $skippedDirs folder(s))';
  }

  @override
  String filesUploading(Object name, Object targetDir) {
    return 'Uploading $name → $targetDir';
  }

  @override
  String filesUploading2(
    Object v0,
    Object length,
    Object name,
    Object targetDir,
  ) {
    return 'Uploading ($v0/$length) $name → $targetDir';
  }

  @override
  String filesCopiedItemSFocusDestination(Object length, Object mod) {
    return 'Copied $length item(s). Focus destination pane and press $mod+V.';
  }

  @override
  String filesCutItemSFocusDestination(Object length, Object mod) {
    return 'Cut $length item(s). Focus destination pane and press $mod+V.';
  }

  @override
  String get filesFolderUploadIsNotSupported =>
      'Folder upload is not supported directly yet. Please drop files.';

  @override
  String get filesAFileOperationIsAlready =>
      'A file operation is already in progress. Please wait.';

  @override
  String get filesPreviewSaveAs => 'Save As...';

  @override
  String get filesPreviewShowCache => 'Show Cache';

  @override
  String get filesPreviewPlayAgain => 'Play Again';

  @override
  String get filesPreviewCachedLocallySoReopeningThis =>
      'Cached locally so reopening this video is instant.';

  @override
  String get filesPreviewOpenedInYourSystemVideo =>
      'Opened in your system video player';

  @override
  String get filesPreviewCachingVideoForPlayback =>
      'Caching video for playback...';

  @override
  String get filesPreviewOpenWithSystemViewer => 'Open with System Viewer';

  @override
  String filesPreviewBuiltInRendererDoesNot(Object ext) {
    return 'Built-in renderer does not decode $ext directly. Open it cleanly with your system image viewer.';
  }

  @override
  String filesPreviewImageCachedLocally(Object ext) {
    return '$ext image cached locally';
  }

  @override
  String get filesPreviewDownload => 'Download';

  @override
  String get filesPreviewOpenInSystemApp => 'Open in System App';

  @override
  String get filesPreviewNext => 'Next (→)';

  @override
  String get filesPreviewPrevious => 'Previous (←)';

  @override
  String filesPreviewLoadingImage(Object rxBytes, Object totalBytes) {
    return 'Loading image ($rxBytes / $totalBytes)...';
  }

  @override
  String get filesPreviewSaveCtrlS => 'Save (Ctrl+S)';

  @override
  String get filesPreviewContentCopied => 'Content copied';

  @override
  String get filesPreviewRevert => 'Revert';

  @override
  String get filesPreviewFormatJson => 'Format JSON';

  @override
  String get filesPreviewLargeFile260KbSyntax =>
      'Large file (>260 KB): syntax coloring paused to keep scrolling & editing at 60fps.';

  @override
  String get filesPreviewBinaryBytesDetectedEditingIs =>
      'Binary bytes detected — editing is disabled to prevent file corruption.';

  @override
  String get filesPreviewView => 'View';

  @override
  String get filesPreviewEnableWordWrap => 'Enable word wrap';

  @override
  String get filesPreviewDisableWordWrap => 'Disable word wrap';

  @override
  String get filesPreviewSyntaxHighlighting => 'Syntax highlighting';

  @override
  String get filesPreviewLines => 'lines';

  @override
  String get filesPreviewModified => 'Modified';

  @override
  String get filesPreviewDiscard => 'Discard';

  @override
  String filesPreviewDiscardYourEditsTo(Object name) {
    return 'Discard your edits to \"$name\"?';
  }

  @override
  String get filesPreviewUnsavedChanges => 'Unsaved Changes';

  @override
  String filesPreviewInvalidJson(Object e) {
    return 'Invalid JSON: $e';
  }

  @override
  String filesPreviewSaveFailed(Object e) {
    return 'Save failed: $e';
  }

  @override
  String filesPreviewSavedToDevice(Object name) {
    return 'Saved $name to device';
  }

  @override
  String get logcatJumpToBottom => 'Jump to bottom';

  @override
  String logcatLatest(Object unseenWhileScrolledUp) {
    return 'Latest (+$unseenWhileScrolledUp)';
  }

  @override
  String get logcatFullLogLineCopied => 'Full log line copied';

  @override
  String get logcatWaitingForLogcatOutput => 'Waiting for Logcat output...';

  @override
  String get logcatInvalidRegularExpression => 'Invalid regular expression';

  @override
  String get logcatExportLog => 'Export .log';

  @override
  String get logcatClearDeviceLogcatLogcatC =>
      'Clear device logcat (logcat -c)';

  @override
  String get logcatClearView => 'Clear view';

  @override
  String get logcatAutoScroll => 'Auto-scroll';

  @override
  String get logcatWrap => 'Wrap';

  @override
  String get logcatPause => 'Pause';

  @override
  String get logcatResume => 'Resume';

  @override
  String get logcatReconnect => 'Reconnect';

  @override
  String logcatLimit(Object maxCapacity) {
    return 'Limit $maxCapacity';
  }

  @override
  String logcatLines(Object cap, Object cap1) {
    return '$cap lines ($cap1)';
  }

  @override
  String get logcatAdjustLogcatBufferLineLimit =>
      'Adjust Logcat buffer line limit';

  @override
  String get logcatUseRegex => 'Use Regex';

  @override
  String get logcatInvalidRegularExpression2 => 'Invalid regular expression';

  @override
  String get logcatFilterByTagOrMessage => 'Filter by tag or message...';

  @override
  String get logcatRegexFilter => 'Regex filter...';

  @override
  String logcatDeviceIsNotReady(Object label) {
    return 'Device is not ready ($label).';
  }

  @override
  String get logcatNoLogEntriesToExport => 'No log entries to export';

  @override
  String get logcatClearedDeviceLogcatBuffer => 'Cleared device logcat buffer';

  @override
  String get logcatLockForegroundApp => 'Lock foreground app';

  @override
  String get logcatClearAppFilter => 'Clear app filter';

  @override
  String get logcatAllAppsPickByName => 'All apps (pick by name)...';

  @override
  String get logcatClickToSelectAnApp =>
      'Click to select an app by name or package';

  @override
  String get logcatOffline => ' · offline';

  @override
  String logcatTrackingPackage(Object pkg) {
    return 'Tracking package: $pkg';
  }

  @override
  String logcatTracking(Object shownName, Object pkg) {
    return 'Tracking: $shownName ($pkg)';
  }

  @override
  String get logcatNoForegroundAppDetected => 'No foreground app detected';

  @override
  String get logcatCopyAll => 'Copy All';

  @override
  String logcatCopiedLines(Object length) {
    return 'Copied $length lines';
  }

  @override
  String logcatLogContextLinesFreeMulti(Object length) {
    return 'Log Context ($length lines · Free Multi-Line Select)';
  }

  @override
  String get logcatInspectContext40Lines => 'Inspect context (±40 lines)';

  @override
  String logcatFilterByTag(Object tag) {
    return 'Filter by tag \"$tag\"';
  }

  @override
  String get logcatCopyFullLine => 'Copy full line';

  @override
  String get logcatCopySelectionCtrlC => 'Copy selection (Ctrl+C)';

  @override
  String get logcatSelectionCopied => 'Selection copied';

  @override
  String logcatCopiedSelectedLines(Object lineCount) {
    return 'Copied $lineCount selected lines';
  }

  @override
  String get logcatPickerSys => 'SYS';

  @override
  String get logcatPickerFg => 'FG';

  @override
  String logcatPickerIndexingAppNames(Object hydrateDone, Object hydrateTotal) {
    return 'Indexing app names ($hydrateDone/$hydrateTotal)...';
  }

  @override
  String logcatPickerTrackCustomPackageProcess(Object query) {
    return 'Track custom package/process: \"$query\"';
  }

  @override
  String logcatPickerTrackDirectly(Object query) {
    return 'Track \"$query\" directly';
  }

  @override
  String get logcatPickerSearchAllApps => 'Search All Apps';

  @override
  String get logcatPickerNoMatchingApps => 'No matching apps';

  @override
  String logcatPickerNoMatchInCurrentTab(Object allCount) {
    return 'No match in current tab. Try \"All ($allCount)\"?';
  }

  @override
  String get logcatPickerLoadingInstalledApps => 'Loading installed apps...';

  @override
  String get logcatPickerForeground => 'Foreground:';

  @override
  String get logcatPickerAllApps => 'All apps';

  @override
  String logcatPickerAll(Object allCount) {
    return 'All ($allCount)';
  }

  @override
  String logcatPickerRunning(Object runningCount) {
    return 'Running ($runningCount)';
  }

  @override
  String logcatPickerUser(Object userCount) {
    return 'User ($userCount)';
  }

  @override
  String get logcatPickerSearchAppNameOrPackage =>
      'Search app name or package (Enter to pick)...';

  @override
  String get logcatPickerRefreshAppList => 'Refresh app list';

  @override
  String get logcatPickerSearchByAppDisplayName =>
      'Search by app display name or package name · running apps pinned first';

  @override
  String get logcatPickerFilterLogcatByApp => 'Filter Logcat by App';

  @override
  String get mirrorGuideChangesToMouseMappingApply =>
      'Changes to mouse mapping apply to the next mirror session.';

  @override
  String get mirrorGuideChineseCjkTypingTipUhid =>
      'Chinese/CJK Typing Tip: UHID Physical Keyboard mode is enabled by default. On Windows, focusing the mirror window automatically switches the host IME to English so external IMEs will not hijack keys — type directly with your phone IME (press Alt+K to configure layout). Need the on-screen soft keyboard for adjustResize / imePadding layout testing? Toggle \"Keep Soft Keyboard\" live in the Mirroring panel without restarting.';

  @override
  String get mirrorGuideClickTheMoonButtonOr =>
      'Click the Moon button or press Alt+O to turn off only the phone backlight while keeping mirroring live.';

  @override
  String get mirrorGuideScreenOffMirroring => 'Screen-Off Mirroring';

  @override
  String get mirrorGuidePushWindowToScreenTop =>
      'Push window to screen top to tuck away like classic QQ; touch top edge to slide out.';

  @override
  String get mirrorGuideTopEdgeAutoHide => 'Top-Edge Auto-Hide';

  @override
  String get mirrorGuideGamePassthrough => 'Game Passthrough';

  @override
  String get mirrorGuide3ButtonMRecents => '3-Button (M=Recents)';

  @override
  String get mirrorGuideStandard => 'Standard';

  @override
  String get mirrorGuideNativeScrcpyMouseKeyboardShortcuts =>
      'Native scrcpy mouse & keyboard shortcuts with zero latency';

  @override
  String get mirrorGuidePhysicalKeyboardSettings =>
      'Physical Keyboard Settings';

  @override
  String get mirrorGuideRecentsAppSwitch => 'Recents / App Switch';

  @override
  String get mirrorPanel30sBuffer => '30s Buffer';

  @override
  String get mirrorPanelKeepALowOverhead30s =>
      'Keep a low-overhead 30s rolling video buffer so you can retroactively save sporadic bugs';

  @override
  String get mirrorPanelStop30sTimeMachineRolling =>
      'Stop 30s Time Machine rolling buffer';

  @override
  String mirrorPanelSave30sS(Object secs) {
    return 'Save 30s (${secs}s)';
  }

  @override
  String get mirrorPanelSaving30s => 'Saving 30s...';

  @override
  String get mirrorPanelSaveTheLast30sRolling =>
      'Save the last ~30s rolling clip + synchronized logcat';

  @override
  String mirrorPanelOpenedPhysicalKeyboardSettingsOn(Object displayName) {
    return 'Opened Physical Keyboard settings on $displayName.';
  }

  @override
  String get mirrorPanelPhoneKeyboardSettings => 'Phone Keyboard Settings';

  @override
  String get mirrorPanelPhoneKeyboardSettings2 => 'Phone Keyboard Settings';

  @override
  String get mirrorPanelOpenAndroidPhysicalKeyboardSettings =>
      'Open Android Physical Keyboard settings to configure phone IME for UHID typing (or press Alt+K in mirror window).';

  @override
  String get mirrorPanelForceSoftKeyboard => 'Force Soft Keyboard';

  @override
  String get mirrorPanelForceAndroidToShowThe =>
      'Force Android to show the full on-screen virtual keyboard (preserving real keyboard height for adjustResize / imePadding layout testing) instead of collapsing to a floating Pinyin bar. Auto-restores phone setting on disconnect.';

  @override
  String get mirrorPanelPreferTextInput => 'Prefer Text Input';

  @override
  String get mirrorPanelAoaHardwareUsb => 'AOA Hardware (USB)';

  @override
  String get mirrorPanelSdkInjectCompat => 'SDK Inject (Compat)';

  @override
  String get mirrorPanelUhidPhysicalRecommended =>
      'UHID Physical (Recommended)';

  @override
  String get mirrorPanelKeyboardInput => 'Keyboard Input';

  @override
  String mirrorPanelSavedSClipLogcat(
    Object estimatedDurationSeconds,
    Object outputDir,
  ) {
    return 'Saved ~${estimatedDurationSeconds}s clip + logcat: $outputDir';
  }

  @override
  String get mirrorPanelSaveLast30s => 'Save Last 30s';

  @override
  String get mirrorPanel30sTimeMachineRollingBuffer =>
      '30s Time Machine rolling buffer started (15s rolling segments)';

  @override
  String get mirrorPanelStopped30sRollingBufferAnd =>
      'Stopped 30s rolling buffer and cleaned temp clips';

  @override
  String get mirrorPanel30sTimeMachineBuffer => '30s Time Machine Buffer';

  @override
  String get mirrorPanelSoftKeyboardToggle => 'Soft Keyboard Toggle';

  @override
  String get mirrorPanelOnScreenSoftKeyboardHidden =>
      'On-screen soft keyboard hidden while UHID/AOA keyboard is active (applied live).';

  @override
  String get mirrorPanelOnScreenSoftKeyboardForced =>
      'On-screen soft keyboard forced ON (full keyboard height preserved for layout testing, applied live).';

  @override
  String get bridgeDialogUninstallPlugin => 'Uninstall plugin';

  @override
  String get bridgeDialogOpenPluginsFolder => 'Open plugins folder';

  @override
  String get bridgeDialogRunning => 'Running';

  @override
  String bridgeDialogInstalledV(Object installedVersion) {
    return 'Installed v$installedVersion';
  }

  @override
  String get bridgeDialogDisabledInIde => 'Disabled in IDE';

  @override
  String get bridgeDialogAfterRestartingAndroidStudioThis =>
      'After restarting Android Studio, this dialog and the bottom AS badge will automatically turn active within 3 seconds.';

  @override
  String get bridgeDialogConnectedSwitchBetweenMultipleAndroid =>
      'Connected! Switch between multiple Android Studio windows anytime.';

  @override
  String get bridgeDialogRestartAndroidStudioToAuto =>
      'Restart Android Studio to Auto-Connect';

  @override
  String get bridgeDialogSelectAll => 'Select All';

  @override
  String get bridgeDialogDeselectAll => 'Deselect All';

  @override
  String bridgeDialogOneClickInstallToAndroid(Object length) {
    return 'One-Click Install to Android Studio ($length)';
  }

  @override
  String bridgeDialogReinstallRepair(Object length) {
    return 'Reinstall / Repair ($length)';
  }

  @override
  String get bridgeDialogExtractsFscrcpyAndroidStudioCompanion =>
      'Extracts fscrcpy-android-studio-companion directly into the selected plugins folder.';

  @override
  String get bridgeDialogOneClickInstall => 'One-Click Install';

  @override
  String get bridgeDialogNoStandardAndroidStudioConfig =>
      'No standard Android Studio config directory was found automatically. Click \"Export Plugin ZIP\" below, then open Android Studio -> Settings -> Plugins -> gear icon -> Install Plugin from Disk...';

  @override
  String get bridgeDialogSelectTargetIdeVersionS =>
      'Select target IDE version(s) to install the bundled 87 KB plugin offline.';

  @override
  String get bridgeDialogDetectedLocalAndroidStudio =>
      'Detected Local Android Studio';

  @override
  String get bridgeDialogAttachDebugger => 'Attach Debugger';

  @override
  String get bridgeDialogPsiJumpToSource => 'PSI Jump to Source';

  @override
  String get bridgeDialogGutterActivityDeeplink => 'Gutter Activity/DeepLink';

  @override
  String get bridgeDialog1ClickMirror => '1-Click Mirror';

  @override
  String bridgeDialogAlignedWithAndroidStudioAdb(Object studioAdb) {
    return 'Aligned with Android Studio ADB: $studioAdb';
  }

  @override
  String bridgeDialogOpenProjects(Object length) {
    return 'Open Projects ($length)';
  }

  @override
  String get bridgeDialogExportPluginZip => 'Export Plugin ZIP';

  @override
  String get bridgeDialogPluginInstallationMultiIdeManagement =>
      'Plugin installation & multi-IDE management';

  @override
  String get bridgeDialogRescanAndroidStudio => 'Rescan Android Studio';

  @override
  String bridgeDialogConnectedToWs1270(
    Object ideName,
    Object ideVersion,
    Object port,
  ) {
    return 'Connected to $ideName $ideVersion · ws://127.0.0.1:$port';
  }

  @override
  String get bridgeDialogAndroidStudioCompanion => 'Android Studio Companion';

  @override
  String bridgeDialogExportFailed(Object e) {
    return 'Export failed: $e';
  }

  @override
  String bridgeDialogExportedPluginZipToIn(Object path) {
    return 'Exported plugin ZIP to $path. In Android Studio: Settings -> Plugins -> gear icon -> Install Plugin from Disk...';
  }

  @override
  String bridgeDialogCannotUninstallWhileIsRunning(Object displayName) {
    return 'Cannot uninstall while $displayName is running and locking the JAR. Close it first and retry.';
  }

  @override
  String bridgeDialogRemovedPluginFromRestartAndroid(Object displayName) {
    return 'Removed plugin from $displayName. Restart Android Studio to take effect.';
  }

  @override
  String bridgeDialogOneClickInstallFailed(Object e) {
    return 'One-click install failed: $e';
  }

  @override
  String get bridgeDialogCouldNotOverwritePluginWhile =>
      'Could not overwrite plugin while Android Studio is locking the old JAR. Close Android Studio and retry, or click \"Export Plugin ZIP\".';

  @override
  String get diagUnauthorizedTitle => 'Device USB debugging not authorized';

  @override
  String get diagUnauthorizedSuggestion =>
      'Tap \"Allow USB debugging\" on your phone screen, then retry mirroring.';

  @override
  String get diagDeviceNotFoundTitle => 'Target ADB device not found';

  @override
  String get diagDeviceNotFoundSuggestion =>
      'The device may have disconnected. Check the USB cable or wireless connection.';

  @override
  String get diagCodecUnsupportedTitle =>
      'Device video encoder does not support these settings';

  @override
  String get diagCodecUnsupportedSuggestion =>
      'Some devices do not support H.265/AV1 or high resolutions. Try switching to H.264 with a lower max size.';

  @override
  String get diagAudioFailedTitle => 'Audio forwarding initialization failed';

  @override
  String get diagAudioFailedSuggestion =>
      'Android 10 or older and some ROMs do not support native audio forwarding. Disable audio and retry.';

  @override
  String get diagReverseFailedTitle => 'ADB reverse tunnel failed';

  @override
  String get diagReverseFailedSuggestion =>
      'A local port conflict occurred or the device does not support adb reverse. Enable --force-adb-forward and retry.';

  @override
  String get diagKeyboardInitFailedTitle =>
      'Physical keyboard emulation failed to initialize';

  @override
  String get diagKeyboardInitFailedSuggestion =>
      'The device kernel does not support UHID or wireless mode does not support AOA keyboard. Switch to SDK keyboard injection and retry.';

  @override
  String get accentCobalt => 'Cobalt Blue';

  @override
  String get accentEmerald => 'Emerald';

  @override
  String get accentIndigo => 'Indigo';

  @override
  String get accentCyan => 'Cyan';

  @override
  String get accentAmber => 'Amber';

  @override
  String get accentRose => 'Rose';

  @override
  String get accentSlate => 'Slate';

  @override
  String wirelessFoundPairingService(String address) {
    return 'Found pairing service $address, pairing...';
  }

  @override
  String get wirelessPairedWaitingConnect =>
      'Paired! Waiting for wireless debug connect port...';

  @override
  String wirelessPairingFailed(String detail) {
    return 'Pairing failed: $detail';
  }

  @override
  String wirelessConnectedTarget(String target) {
    return 'Connected: $target';
  }

  @override
  String get wirelessEnterIpPort =>
      'Please enter device IP:Port (e.g. 192.168.1.25:5555)';

  @override
  String get wirelessConnectionRequestSent => 'Connection request sent';

  @override
  String get wirelessEnterPairIpAndCode =>
      'Please enter pairing IP:Port and 6-digit code';

  @override
  String get wirelessPairFailedVerify =>
      'Pairing failed. Verify code and port are still valid.';

  @override
  String wirelessPairedAndConnected(String detail) {
    return 'Paired & connected: $detail';
  }

  @override
  String get wirelessPairedManualConnectHint =>
      'Paired! If device does not appear automatically, connect via Direct IP tab.';

  @override
  String get mirrorToastDropBusy =>
      'Transfer or APK install already running...';

  @override
  String get mirrorToastDropEmpty =>
      'No installable APK or uploadable file found';

  @override
  String mirrorToastSendingInit(String label) {
    return 'Sending $label (0%)...';
  }

  @override
  String mirrorToastSendingProgress(String label, int pct, String speedEta) {
    return 'Sending $label · $pct%$speedEta';
  }

  @override
  String mirrorToastVerifyingInstall(String label) {
    return 'Verifying & installing $label (confirm on phone if prompted)...';
  }

  @override
  String mirrorToastStreamingInit(String label) {
    return 'Streaming $label (0%)...';
  }

  @override
  String mirrorToastStreamingProgress(String label, int pct, String speedEta) {
    return 'Streaming $label · $pct%$speedEta';
  }

  @override
  String mirrorToastSplitApks(int count) {
    return '$count Split APKs';
  }

  @override
  String mirrorToastInstalledApks(int count) {
    return 'Installed $count APK(s)';
  }

  @override
  String mirrorToastSentFiles(int count) {
    return 'Sent $count file(s) -> /sdcard/Download';
  }

  @override
  String mirrorToastFailedItems(int count, String firstError) {
    return '$count failed ($firstError)';
  }

  @override
  String get mirrorToastDone => '✓ Done';

  @override
  String mirrorToastEta(String eta) {
    return 'ETA $eta';
  }

  @override
  String mirrorToastInstallingApk(String name) {
    return 'Installing $name...';
  }

  @override
  String get mirrorToastApkInstalled => '✓ APK installed successfully';

  @override
  String mirrorToastSendingFile(String name) {
    return 'Sending $name...';
  }

  @override
  String get mirrorToastFilePushed => '✓ File pushed to device';

  @override
  String mirrorToastTransferFailed(String detail) {
    return '✕ Transfer/install failed: $detail';
  }

  @override
  String recordToastSaved(String fileName) {
    return 'Recording saved: $fileName';
  }

  @override
  String recordToastFailed(String error) {
    return 'Recording failed: $error';
  }

  @override
  String get recordErrTooShort =>
      'Recording too short; no video frames captured yet.';

  @override
  String recordErrAbnormalExit(int exitCode) {
    return 'scrcpy recording exited abnormally (exitCode=$exitCode)';
  }

  @override
  String timeMachineToastSaved(String packageName) {
    return 'Crash snapshot saved: $packageName';
  }

  @override
  String shellJumpedInAs(String project) {
    return 'Jumped in Android Studio ($project)';
  }

  @override
  String get shellJumpedInAsSimple => 'Jumped in Android Studio';

  @override
  String shellNewVersionAvailable(String version) {
    return 'fScrcpy v$version is available (install-free update).';
  }

  @override
  String shellNewVersionBetaAvailable(String version) {
    return 'fScrcpy v$version (Beta) is available (install-free update).';
  }

  @override
  String shellDropInstallOrSendTo(String deviceName) {
    return 'Drop to install APK or send files to $deviceName';
  }

  @override
  String get appsBatchInstallRecommended => 'Batch (Recommended)';

  @override
  String get appsBatchInstallIndependent => 'Batch (Independent)';

  @override
  String get appsSplitApksRecommended => 'Split APKs (Recommended)';

  @override
  String get appsSplitApksSingleApp => 'Split APKs (Single App)';

  @override
  String appsSkippedProtectedPermissions(String permissions) {
    return 'Skipped system-protected permissions: $permissions';
  }

  @override
  String bridgeInstalledSuccess(String version, String names) {
    return 'Installed v$version into $names. Restart Android Studio to activate automatic handshake!';
  }

  @override
  String bridgeInstalledSuccessReEnabled(String version, String names) {
    return 'Installed v$version into $names and re-enabled it from disabled_plugins.txt. Restart Android Studio to activate automatic handshake!';
  }

  @override
  String bridgeInstalledPartialLocked(int okCount, int totalCount) {
    return 'Installed to $okCount/$totalCount IDE(s). Close running Android Studio to update locked JARs or export ZIP.';
  }

  @override
  String bridgeInstalledPartialError(
    int okCount,
    int totalCount,
    String error,
  ) {
    return 'Installed to $okCount/$totalCount IDE(s). $error';
  }

  @override
  String bridgeLocalReady(String port) {
    return 'Local Bridge ready (127.0.0.1:$port)';
  }

  @override
  String bridgeLocalReadyWithBundled(String port, String version) {
    return 'Local Bridge ready (127.0.0.1:$port) · Bundled Plugin v$version';
  }

  @override
  String bridgeAlignAsAdb(String name) {
    return 'Align with AS ADB ($name)';
  }

  @override
  String bridgeUpdateAvailableOld(String version) {
    return 'Update available ($version)';
  }

  @override
  String get bridgeOldVersionFallback => 'old';

  @override
  String filesPaneSelectAllShortcut(String shortcut) {
    return 'Select all ($shortcut)';
  }

  @override
  String filesPaneDropCutMoveTo(int count, String paneName) {
    return 'Drop here to CUT & MOVE $count item(s) to $paneName';
  }

  @override
  String get filesBookmarkStorage => 'Storage';

  @override
  String get filesBookmarkDownload => 'Download';

  @override
  String get filesBookmarkDcim => 'DCIM';

  @override
  String get filesBookmarkPictures => 'Pictures';

  @override
  String get filesBookmarkDocuments => 'Documents';

  @override
  String get filesBookmarkAppData => 'App Data';

  @override
  String get filesBookmarkLocalTmp => 'Local tmp';

  @override
  String filesCannotMoveIntoSelf(String name) {
    return 'Cannot move \"$name\" into itself.';
  }

  @override
  String filesCannotCopyIntoSelf(String name) {
    return 'Cannot copy \"$name\" into itself.';
  }

  @override
  String filesMovedPartial(int okCount, int totalCount, String error) {
    return 'Moved $okCount/$totalCount. Error: $error';
  }

  @override
  String filesCopiedPartial(int okCount, int totalCount, String error) {
    return 'Copied $okCount/$totalCount. Error: $error';
  }

  @override
  String filesMovedItemsTo(int count, String dstDir) {
    return 'Moved $count item(s) to $dstDir';
  }

  @override
  String filesCopiedItemsTo(int count, String dstDir) {
    return 'Copied $count item(s) to $dstDir';
  }

  @override
  String filesPasteMoveToLeft(int count) {
    return 'Move $count → L';
  }

  @override
  String filesPasteMoveToRight(int count) {
    return 'Move $count → R';
  }

  @override
  String filesPasteCopyToLeft(int count) {
    return 'Paste $count → L';
  }

  @override
  String filesPasteCopyToRight(int count) {
    return 'Paste $count → R';
  }

  @override
  String filesActiveLeftSummary(int folders, int files) {
    return 'Active (Left): $folders folders · $files files';
  }

  @override
  String filesActiveRightSummary(int folders, int files) {
    return 'Active (Right): $folders folders · $files files';
  }

  @override
  String filesGuideShortcutsFullMac(String mod) {
    return 'Supports $mod+Click toggle, Shift+Click range, $mod+A select all, Delete (or Cmd+Backspace) with confirmation, and Esc to clear.';
  }

  @override
  String filesGuideShortcutsFull(String mod) {
    return 'Supports $mod+Click toggle, Shift+Click range, $mod+A select all, Delete (with confirmation), and Esc to clear.';
  }

  @override
  String logcatExportedLines(String count) {
    return 'Exported $count log lines';
  }

  @override
  String get logcatOpenContextTooltip => 'Open context (±40 lines)';

  @override
  String logcatFilterByTagTooltip(String tag) {
    return 'Filter by tag \"$tag\"';
  }

  @override
  String get logcatCopyFullLineTooltip => 'Copy full line';

  @override
  String settingsNewVersionAvailable(String version) {
    return 'New version available: v$version';
  }

  @override
  String settingsNewVersionPrerelease(String version) {
    return 'New version available: v$version (Pre-release)';
  }

  @override
  String get settingsMouseStandard => 'Standard';

  @override
  String get settingsMouseThreeButton => '3-Button (M=Recents)';

  @override
  String get settingsMouseGamePassthrough => 'Game Passthrough';

  @override
  String get settingsShortcutsKeyboardDesc =>
      'Built-in scrcpy shortcuts active whenever the mirroring window is focused.';

  @override
  String toolsOpenedInAs(String project) {
    return 'Opened in Android Studio ($project)';
  }

  @override
  String get toolsOpenedInAsSimple => 'Opened in Android Studio';

  @override
  String get toolsProbeTopActivity => 'Top Activity';

  @override
  String get toolsProbeDisplayDpi => 'Display & DPI';

  @override
  String get toolsProbeWlanIp => 'WLAN IP';

  @override
  String get toolsProbeBatteryInfo => 'Battery Info';

  @override
  String get toolsSampleTestPhone => 'Test Phone';

  @override
  String get toolsSampleOtpCode => 'OTP Code';

  @override
  String get toolsSampleChineseText => 'Chinese Sample Text';

  @override
  String toolsSnippetAccountLabel(String name) {
    return '$name · Account';
  }

  @override
  String toolsSnippetPasswordLabel(String name) {
    return '$name · Password';
  }

  @override
  String get mirrorToastScreenshotSavedCopied => 'Screenshot saved & copied';

  @override
  String get mirrorToastScreenshotSaved => 'Screenshot saved';

  @override
  String get mirrorToastRecordingStarted => 'Recording started...';

  @override
  String get mirrorToastScreenOff => 'Screen off (Alt+Shift+O to wake)';

  @override
  String get mirrorToastScreenOn => 'Phone screen turned on';

  @override
  String mirrorToastActionFailed(String error) {
    return 'Action failed: $error';
  }

  @override
  String get iosNavTitle => 'iOS / iPadOS';

  @override
  String get iosNavSubtitleDefault => 'AirPlay 2 + WDA Control';

  @override
  String get iosNavSubtitleMirroring => 'AirPlay Mirroring Live';

  @override
  String get iosNavSubtitleListening => 'AirPlay Listening...';

  @override
  String get iosNavSubtitleControlled => 'WDA Control Connected';

  @override
  String get iosWorkspaceTitle => 'iOS & iPadOS Mirroring & Control';

  @override
  String get iosWorkspaceSubtitle =>
      'Decoupled AirPlay 2 wireless display + pure-software WebDriverAgent (WDA) touch & keyboard control.';

  @override
  String get iosRefreshEnv => 'Refresh Env';

  @override
  String get iosAirPlayCardTitle => 'AirPlay 2 Wireless Mirroring';

  @override
  String get iosAirPlayCardDesc =>
      'Zero-cable, zero-signing 60fps mirroring & audio for iPhone and iPad via UxPlay.';

  @override
  String get iosAirPlayStart => 'Start AirPlay Receiver';

  @override
  String get iosAirPlayStop => 'Stop Receiver';

  @override
  String get iosAirPlayStatusStopped => 'Stopped';

  @override
  String get iosAirPlayStatusStarting => 'Starting...';

  @override
  String get iosAirPlayStatusListening => 'Listening for iPhone / iPad';

  @override
  String get iosAirPlayStatusMirroring => 'Mirroring Live';

  @override
  String get iosAirPlayStatusError => 'Error';

  @override
  String iosEnvUxPlayReady(String source) {
    return 'UxPlay Ready ($source)';
  }

  @override
  String get iosEnvUxPlayMissing => 'UxPlay Not Found';

  @override
  String get iosEnvUxPlayMissingHint =>
      'Install UxPlay (Windows: uxplay-windows / MSYS2; macOS: brew install uxplay; Linux: apt install uxplay) or select the uxplay executable manually.';

  @override
  String get iosEnvBrowseUxPlay => 'Select uxplay';

  @override
  String get iosEnvClearUxPlay => 'Reset';

  @override
  String get iosEnvBonjourNative => 'mDNS: macOS Native';

  @override
  String get iosEnvBonjourRunning => 'Bonjour: Running';

  @override
  String get iosEnvBonjourStopped => 'Bonjour: Stopped';

  @override
  String get iosEnvBonjourMissing =>
      'Bonjour: Missing (Windows requires Bonjour)';

  @override
  String iosEnvUsbBridgeReady(String tool) {
    return 'USB Forwarder: $tool';
  }

  @override
  String get iosEnvUsbBridgeMissing => 'USB Forwarder: None (Wi-Fi WDA ready)';

  @override
  String get iosReceiverNameLabel => 'AirPlay Receiver Name';

  @override
  String get iosResolutionLabel => 'Resolution';

  @override
  String get iosFpsLabel => 'Frame Rate';

  @override
  String get iosAudioToggle => 'Forward Device Audio';

  @override
  String get iosLowLatencyToggle => 'Low-Latency Sync';

  @override
  String get iosPinToggle => 'Require 4-Digit PIN';

  @override
  String get iosPinCodeHint => '4 digits (blank = random)';

  @override
  String iosActivePinBanner(String pin) {
    return 'Active AirPlay PIN: $pin';
  }

  @override
  String iosConnectedDeviceLabel(String name) {
    return 'Connected: $name';
  }

  @override
  String get iosAirPlayGuideTitle => 'How to Mirror (iPhone & iPad)';

  @override
  String iosAirPlayGuideSteps(String name) {
    return '1. Keep PC and iPhone/iPad on the same Wi-Fi.\n2. Click \"Start AirPlay Receiver\" above.\n3. Open Control Center on iPhone/iPad → tap Screen Mirroring → select \"$name\".';
  }

  @override
  String get iosAirPlayConsoleTitle => 'AirPlay Receiver Logs';

  @override
  String get iosWdaCardTitle => 'Pure-Software Touch & Keyboard Control (WDA)';

  @override
  String get iosWdaCardDesc =>
      'Pixel-accurate tap, swipe, scroll, keyboard typing & hardware keys for iOS and iPadOS — no hardware dongle needed.';

  @override
  String get iosWdaEndpointLabel => 'WDA Endpoint URL';

  @override
  String get iosWdaMjpegPortLabel => 'MJPEG Port';

  @override
  String get iosWdaAutoForwardUsb => 'Auto USB Port Forward (8100 / 9100)';

  @override
  String get iosWdaConnect => 'Connect WDA';

  @override
  String get iosWdaConnecting => 'Connecting...';

  @override
  String get iosWdaDisconnect => 'Disconnect';

  @override
  String get iosWdaStatusConnected => 'WDA Connected';

  @override
  String get iosWdaStatusDisconnected => 'Not Connected';

  @override
  String get iosWdaTransportMjpeg => 'Live MJPEG';

  @override
  String get iosWdaTransportPoll => 'Screenshot Sync';

  @override
  String get iosWdaUsbForwardedBadge => 'USB Tunnel';

  @override
  String get iosWdaCanvasEmptyTitle =>
      'Interactive iOS / iPadOS Control Canvas';

  @override
  String get iosWdaCanvasEmptyHint =>
      'Connect WebDriverAgent above to click, long-press, drag/swipe, scroll, and type directly on your iPhone or iPad screen.\nTip: Pair with AirPlay 2 on the left for 60fps audio/video + WDA precision control.';

  @override
  String get iosWdaCanvasInteractionHint =>
      'Click = Tap · Long-press = Hold · Drag = Swipe · Wheel = Scroll';

  @override
  String get iosWdaActionHome => 'Home';

  @override
  String get iosWdaActionLock => 'Lock';

  @override
  String get iosWdaActionUnlock => 'Unlock';

  @override
  String get iosWdaActionVolDown => 'Vol -';

  @override
  String get iosWdaActionVolUp => 'Vol +';

  @override
  String get iosWdaActionRefreshSize => 'Sync Rotation';

  @override
  String get iosWdaActionScreenshot => 'Screenshot';

  @override
  String iosWdaScreenshotSaved(String path) {
    return 'iOS screenshot saved: $path';
  }

  @override
  String get iosWdaTypeHint =>
      'Type text to send to iPhone / iPad (supports CJK & English)...';

  @override
  String get iosWdaSendTextBtn => 'Send';

  @override
  String get iosWdaSetupGuideTitle =>
      'How to Enable WDA Control (One-Time Setup)';

  @override
  String get iosWdaSetupGuideBody =>
      '1. Enable Developer Mode on iPhone/iPad (Settings → Privacy & Security → Developer Mode).\n2. Install & launch Appium WebDriverAgent (WDA) on the device.\n3. Connect over USB with iproxy / pymobiledevice3 / go-ios (auto-forwarded to 127.0.0.1:8100), or enter the device Wi-Fi WDA URL directly.';

  @override
  String get iosTabAirPlay => 'Apple AirPlay';

  @override
  String get iosDownloadUxPlay => '1-Click Download UxPlay';

  @override
  String get iosInstallUxPlayBrew => 'Install via Homebrew';

  @override
  String get iosImportUxPlayZip => 'Import Offline ZIP';

  @override
  String get iosRuntimeCardTitle => 'iOS / iPadOS AirPlay Runtime (UxPlay)';

  @override
  String get iosRuntimeCardDesc =>
      'Bundled in Windows releases or downloaded on demand into app data dir (Custom → Managed → Bundled → PATH).';

  @override
  String get iosAirPlayListeningTileTitle => 'AirPlay Listening';

  @override
  String iosAirPlayListeningTileSubtitle(String name) {
    return 'Screen Mirroring → $name';
  }

  @override
  String get iosSourceBundled => 'Built-in';

  @override
  String get iosSourceManaged => 'Downloaded';

  @override
  String get iosSourceCustom => 'Custom';

  @override
  String get iosOpenIosPanel => 'Open Control Panel';

  @override
  String get iosOnboardingBtn => 'Mirror iPhone / iPad';

  @override
  String get iosOnboardingCardTitle => 'iOS & iPadOS Mirroring + Control';

  @override
  String get iosOnboardingCardSubtitle =>
      'Zero-signing AirPlay 2 (60fps + audio) & pure-software WDA touch/keyboard control. Plug USB or enable AirPlay to appear in Devices.';

  @override
  String get guideBtnTooltip => 'Quick Start & Feature Guide';

  @override
  String get guideDialogTitle => 'fScrcpy Quick Start & Feature Guide';

  @override
  String get guideDialogSubtitle =>
      'Review core workflows and jump directly into Android, iOS / iPadOS, IDE Bridge, or Files guides anytime.';

  @override
  String get guideAndroidTitle => 'Android Mirroring & Wireless Debugging';

  @override
  String get guideAndroidDesc =>
      'Plug USB or pair via Android 11+ QR/Code. Double-click any device in the sidebar to cast with UHID keyboard & companion toolbar.';

  @override
  String get guideAndroidShortcutsBtn => 'Controls Guide';

  @override
  String get guideIosSettingsBtn => 'iOS Settings';

  @override
  String get guideFilesTitle =>
      'MT Dual-Pane Files, Logcat & Crash Time Machine';

  @override
  String get guideFilesDesc =>
      'Marquee select & drag-copy across device folders, 60fps Logcat with App Picker, 30s rolling buffer recording & auto crash bundles.';

  @override
  String get guideFilesBtn => 'Files Guide';
}
