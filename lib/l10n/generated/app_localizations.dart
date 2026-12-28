import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_es.dart';
import 'app_localizations_ja.dart';
import 'app_localizations_ko.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('es'),
    Locale('ja'),
    Locale('ko'),
    Locale('zh'),
    Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
  ];

  /// No description provided for @coreOpenFolder.
  ///
  /// In en, this message translates to:
  /// **'Open Folder'**
  String get coreOpenFolder;

  /// No description provided for @coreTimeMachineSavedCrashFor.
  ///
  /// In en, this message translates to:
  /// **'Time Machine saved crash for {pkg} ({activityCount} Activity events)'**
  String coreTimeMachineSavedCrashFor(Object pkg, Object activityCount);

  /// No description provided for @coreCrashTimeMachineActiveOn.
  ///
  /// In en, this message translates to:
  /// **'Crash Time Machine active on {watchedDevices} device(s) (click to configure)'**
  String coreCrashTimeMachineActiveOn(Object watchedDevices);

  /// No description provided for @coreTimeMachineActiveDeviceS.
  ///
  /// In en, this message translates to:
  /// **'Time Machine active ({watchedDevices} device(s)) · Latest crash: {latestPackage} (click to open folder)'**
  String coreTimeMachineActiveDeviceS(
    Object watchedDevices,
    Object latestPackage,
  );

  /// No description provided for @coreTimeMachine.
  ///
  /// In en, this message translates to:
  /// **'Time Machine'**
  String get coreTimeMachine;

  /// No description provided for @coreTimeMachine2.
  ///
  /// In en, this message translates to:
  /// **'Time Machine ({capturedCount})'**
  String coreTimeMachine2(Object capturedCount);

  /// No description provided for @coreFiltersOutUnrelatedBackgroundSystem.
  ///
  /// In en, this message translates to:
  /// **'Filters out unrelated background system or OEM daemon crashes so only crashes of the app you are currently using are recorded.'**
  String get coreFiltersOutUnrelatedBackgroundSystem;

  /// No description provided for @coreActiveForegroundApplicationOnly.
  ///
  /// In en, this message translates to:
  /// **'Active foreground application only'**
  String get coreActiveForegroundApplicationOnly;

  /// No description provided for @coreEnableAutomaticCrashRecording.
  ///
  /// In en, this message translates to:
  /// **'Enable automatic crash recording'**
  String get coreEnableAutomaticCrashRecording;

  /// No description provided for @coreContinuouslyRecordsActivityLifecycleTrails.
  ///
  /// In en, this message translates to:
  /// **'Continuously records Activity lifecycle trails over ADB Server TCP. Whenever the active Android application crashes or hits ANR, automatically saves a full report (stack trace, Activity timeline, Task/Fragment dump, logcat & screenshot) into the same capture folder.'**
  String get coreContinuouslyRecordsActivityLifecycleTrails;

  /// No description provided for @coreCrashTimeMachine.
  ///
  /// In en, this message translates to:
  /// **'Crash Time Machine'**
  String get coreCrashTimeMachine;

  /// No description provided for @coreAutoReconnectWithin20sAfter.
  ///
  /// In en, this message translates to:
  /// **'Auto-reconnect within 20s after unexpected disconnect'**
  String get coreAutoReconnectWithin20sAfter;

  /// No description provided for @coreAutomaticallyRelaunchMirroringIfA.
  ///
  /// In en, this message translates to:
  /// **'Automatically relaunch mirroring if a USB cable loosens or Wi-Fi drops and the same device returns online within 20 seconds (manual window close will not trigger).'**
  String get coreAutomaticallyRelaunchMirroringIfA;

  /// No description provided for @coreAutoReconnectMirroring.
  ///
  /// In en, this message translates to:
  /// **'Auto-Reconnect Mirroring'**
  String get coreAutoReconnectMirroring;

  /// No description provided for @coreArrangeAllActiveMirrorWindows.
  ///
  /// In en, this message translates to:
  /// **'Arrange all active mirror windows side-by-side without overlap'**
  String get coreArrangeAllActiveMirrorWindows;

  /// No description provided for @coreTile.
  ///
  /// In en, this message translates to:
  /// **'Tile'**
  String get coreTile;

  /// No description provided for @coreTileWindows.
  ///
  /// In en, this message translates to:
  /// **'Tile Windows'**
  String get coreTileWindows;

  /// No description provided for @coreSettingsChangedSinceThisMirror.
  ///
  /// In en, this message translates to:
  /// **'Settings changed since this mirror started — click to apply immediately while preserving window geometry'**
  String get coreSettingsChangedSinceThisMirror;

  /// No description provided for @coreApplyRestart.
  ///
  /// In en, this message translates to:
  /// **'Apply & Restart'**
  String get coreApplyRestart;

  /// No description provided for @coreGamepad3X.
  ///
  /// In en, this message translates to:
  /// **'Gamepad (3.x+)'**
  String get coreGamepad3X;

  /// No description provided for @coreStartApp3X.
  ///
  /// In en, this message translates to:
  /// **'Start App (3.x+)'**
  String get coreStartApp3X;

  /// No description provided for @coreVirtualDisplay3X.
  ///
  /// In en, this message translates to:
  /// **'Virtual Display (3.x+)'**
  String get coreVirtualDisplay3X;

  /// No description provided for @coreCamera.
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get coreCamera;

  /// No description provided for @coreAudio.
  ///
  /// In en, this message translates to:
  /// **'Audio'**
  String get coreAudio;

  /// No description provided for @coreOnline.
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get coreOnline;

  /// No description provided for @coreOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get coreOffline;

  /// No description provided for @coreActivate.
  ///
  /// In en, this message translates to:
  /// **'Activate'**
  String get coreActivate;

  /// No description provided for @coreActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get coreActive;

  /// No description provided for @coreNoAdditionalScrcpyVersionsDownloaded.
  ///
  /// In en, this message translates to:
  /// **'No additional scrcpy versions downloaded to the app data directory yet.'**
  String get coreNoAdditionalScrcpyVersionsDownloaded;

  /// No description provided for @coreCurrentlyUsingBuiltInRuntime.
  ///
  /// In en, this message translates to:
  /// **'Currently using built-in runtime ({dir}).'**
  String coreCurrentlyUsingBuiltInRuntime(Object dir);

  /// No description provided for @coreUseSystemPath.
  ///
  /// In en, this message translates to:
  /// **'Use System PATH'**
  String get coreUseSystemPath;

  /// No description provided for @coreUseBuiltIn.
  ///
  /// In en, this message translates to:
  /// **'Use Built-in'**
  String get coreUseBuiltIn;

  /// No description provided for @coreInstalledIsolatedVersionsRollbackReady.
  ///
  /// In en, this message translates to:
  /// **'Installed Isolated Versions (Rollback Ready)'**
  String get coreInstalledIsolatedVersionsRollbackReady;

  /// No description provided for @coreReinstall.
  ///
  /// In en, this message translates to:
  /// **'Reinstall'**
  String get coreReinstall;

  /// No description provided for @coreDownloadHotUpdate.
  ///
  /// In en, this message translates to:
  /// **'Download & Hot-Update'**
  String get coreDownloadHotUpdate;

  /// No description provided for @coreCancelDownload.
  ///
  /// In en, this message translates to:
  /// **'Cancel Download'**
  String get coreCancelDownload;

  /// No description provided for @coreImportOfflineArchiveZipTar.
  ///
  /// In en, this message translates to:
  /// **'Import Offline Archive (.zip / .tar.gz)'**
  String get coreImportOfflineArchiveZipTar;

  /// No description provided for @coreCheckUpdates.
  ///
  /// In en, this message translates to:
  /// **'Check Updates'**
  String get coreCheckUpdates;

  /// No description provided for @coreLeaveBlankForOfficialGithub.
  ///
  /// In en, this message translates to:
  /// **'Leave blank for official GitHub Releases'**
  String get coreLeaveBlankForOfficialGithub;

  /// No description provided for @coreCustomManifestJsonOptional.
  ///
  /// In en, this message translates to:
  /// **'Custom Manifest JSON (optional)'**
  String get coreCustomManifestJsonOptional;

  /// No description provided for @coreEGHttpsGhProxy.
  ///
  /// In en, this message translates to:
  /// **'e.g. https://gh-proxy.com/'**
  String get coreEGHttpsGhProxy;

  /// No description provided for @coreGithubMirrorPrefixOptional.
  ///
  /// In en, this message translates to:
  /// **'GitHub Mirror Prefix (optional)'**
  String get coreGithubMirrorPrefixOptional;

  /// No description provided for @coreLookupOrderCustomPathApp.
  ///
  /// In en, this message translates to:
  /// **'Lookup order: Custom Path > App Data Dir > Built-in > System PATH. Downloaded versions are isolated in the app data directory for safe rollback.'**
  String get coreLookupOrderCustomPathApp;

  /// No description provided for @coreScrcpyRuntimeUpdateOfflineImport.
  ///
  /// In en, this message translates to:
  /// **'scrcpy Runtime Update & Offline Import'**
  String get coreScrcpyRuntimeUpdateOfflineImport;

  /// No description provided for @coreCustomizePrimaryAccentColorsAcross.
  ///
  /// In en, this message translates to:
  /// **'Customize primary accent colors across buttons, tabs, and highlights.'**
  String get coreCustomizePrimaryAccentColorsAcross;

  /// No description provided for @coreAccentColorScheme.
  ///
  /// In en, this message translates to:
  /// **'Accent Color Scheme'**
  String get coreAccentColorScheme;

  /// No description provided for @coreDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get coreDark;

  /// No description provided for @coreLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get coreLight;

  /// No description provided for @coreSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get coreSystem;

  /// No description provided for @coreSwitchBetweenLightDarkOr.
  ///
  /// In en, this message translates to:
  /// **'Switch between light, dark, or system theme. Companion toolbar adapts automatically.'**
  String get coreSwitchBetweenLightDarkOr;

  /// No description provided for @coreThemeMode.
  ///
  /// In en, this message translates to:
  /// **'Theme Mode'**
  String get coreThemeMode;

  /// No description provided for @coreExitApplicationDirectly.
  ///
  /// In en, this message translates to:
  /// **'Exit application directly'**
  String get coreExitApplicationDirectly;

  /// No description provided for @coreMinimizeToSystemTrayHide.
  ///
  /// In en, this message translates to:
  /// **'Minimize to system tray (hide taskbar)'**
  String get coreMinimizeToSystemTrayHide;

  /// No description provided for @coreAskEveryTime.
  ///
  /// In en, this message translates to:
  /// **'Ask every time'**
  String get coreAskEveryTime;

  /// No description provided for @coreControlWhetherClickingTheClose.
  ///
  /// In en, this message translates to:
  /// **'Control whether clicking the close button asks, minimizes to tray, or exits directly.'**
  String get coreControlWhetherClickingTheClose;

  /// No description provided for @coreWhenClosingControlCenter.
  ///
  /// In en, this message translates to:
  /// **'When Closing Control Center'**
  String get coreWhenClosingControlCenter;

  /// No description provided for @coreFollowSystem.
  ///
  /// In en, this message translates to:
  /// **'Follow System'**
  String get coreFollowSystem;

  /// No description provided for @coreSwitchInterfaceLanguageImmediatelyWithout.
  ///
  /// In en, this message translates to:
  /// **'Switch interface language immediately without restarting.'**
  String get coreSwitchInterfaceLanguageImmediatelyWithout;

  /// No description provided for @coreDisplayLanguage.
  ///
  /// In en, this message translates to:
  /// **'Display Language'**
  String get coreDisplayLanguage;

  /// No description provided for @coreContainerFormat.
  ///
  /// In en, this message translates to:
  /// **'Container Format'**
  String get coreContainerFormat;

  /// No description provided for @coreDisableIfYourDeviceIs.
  ///
  /// In en, this message translates to:
  /// **'Disable if your device is below Android 11 or you only need silent video.'**
  String get coreDisableIfYourDeviceIs;

  /// No description provided for @coreRecordDeviceAudioAndroid11.
  ///
  /// In en, this message translates to:
  /// **'Record Device Audio (Android 11+)'**
  String get coreRecordDeviceAudioAndroid11;

  /// No description provided for @coreUsesHeadlessScrcpyRecordingWith.
  ///
  /// In en, this message translates to:
  /// **'Uses headless scrcpy recording with graceful trailer finalization. Inherits the device bitrate, resolution, and FPS settings.'**
  String get coreUsesHeadlessScrcpyRecordingWith;

  /// No description provided for @coreScreenRecordingOptions.
  ///
  /// In en, this message translates to:
  /// **'Screen Recording Options'**
  String get coreScreenRecordingOptions;

  /// No description provided for @coreWhenEnabledCapturingAScreenshot.
  ///
  /// In en, this message translates to:
  /// **'When enabled, capturing a screenshot saves the PNG file and copies the image directly to the system clipboard (Ctrl+V ready).'**
  String get coreWhenEnabledCapturingAScreenshot;

  /// No description provided for @coreCopyScreenshotToClipboard.
  ///
  /// In en, this message translates to:
  /// **'Copy Screenshot to Clipboard'**
  String get coreCopyScreenshotToClipboard;

  /// No description provided for @coreCaptureSaveDirectorySaved.
  ///
  /// In en, this message translates to:
  /// **'Capture save directory saved'**
  String get coreCaptureSaveDirectorySaved;

  /// No description provided for @coreDefaultDesktop.
  ///
  /// In en, this message translates to:
  /// **'Default (Desktop)'**
  String get coreDefaultDesktop;

  /// No description provided for @coreBrowseFolder.
  ///
  /// In en, this message translates to:
  /// **'Browse Folder...'**
  String get coreBrowseFolder;

  /// No description provided for @coreActiveSavePath.
  ///
  /// In en, this message translates to:
  /// **'Active save path: {path}'**
  String coreActiveSavePath(Object path);

  /// No description provided for @coreCustomSaveFolderBlankDesktop.
  ///
  /// In en, this message translates to:
  /// **'Custom save folder (blank = Desktop/fScrcpy)'**
  String get coreCustomSaveFolderBlankDesktop;

  /// No description provided for @coreLeaveEmptyToSaveInto.
  ///
  /// In en, this message translates to:
  /// **'Leave empty to save into the Desktop/fScrcpy folder with formatted timestamps (YYYY-MM-DD_HH-mm-ss).'**
  String get coreLeaveEmptyToSaveInto;

  /// No description provided for @coreCaptureSaveDirectory.
  ///
  /// In en, this message translates to:
  /// **'Capture Save Directory'**
  String get coreCaptureSaveDirectory;

  /// No description provided for @corePreviewGuide.
  ///
  /// In en, this message translates to:
  /// **'Preview Guide'**
  String get corePreviewGuide;

  /// No description provided for @coreAutomaticallyShownOnlyOnYour.
  ///
  /// In en, this message translates to:
  /// **'Automatically shown only on your first mirror session. You can reopen it here anytime.'**
  String get coreAutomaticallyShownOnlyOnYour;

  /// No description provided for @coreFirstTimeMirroringGuide.
  ///
  /// In en, this message translates to:
  /// **'First-Time Mirroring Guide'**
  String get coreFirstTimeMirroringGuide;

  /// No description provided for @coreAppliesUniformlyToAllDevices.
  ///
  /// In en, this message translates to:
  /// **'Applies uniformly to all devices via native scrcpy --mouse-bind. Changes take effect on the next mirror launch.'**
  String get coreAppliesUniformlyToAllDevices;

  /// No description provided for @coreGlobalMouseNavigationMapping.
  ///
  /// In en, this message translates to:
  /// **'Global Mouse Navigation Mapping'**
  String get coreGlobalMouseNavigationMapping;

  /// No description provided for @coreAdbPaths.
  ///
  /// In en, this message translates to:
  /// **'ADB & Paths'**
  String get coreAdbPaths;

  /// No description provided for @coreRuntimeUpdates.
  ///
  /// In en, this message translates to:
  /// **'Runtime & Updates'**
  String get coreRuntimeUpdates;

  /// No description provided for @coreAppearanceColor.
  ///
  /// In en, this message translates to:
  /// **'Appearance & Color'**
  String get coreAppearanceColor;

  /// No description provided for @coreShortcutsControls.
  ///
  /// In en, this message translates to:
  /// **'Shortcuts & Controls'**
  String get coreShortcutsControls;

  /// No description provided for @coreCaptureRecord.
  ///
  /// In en, this message translates to:
  /// **'Capture & Record'**
  String get coreCaptureRecord;

  /// No description provided for @coreGeneralWindow.
  ///
  /// In en, this message translates to:
  /// **'General & Window'**
  String get coreGeneralWindow;

  /// No description provided for @coreRememberMyChoiceChangeableAnytime.
  ///
  /// In en, this message translates to:
  /// **'Remember my choice (changeable anytime in Settings Center)'**
  String get coreRememberMyChoiceChangeableAnytime;

  /// No description provided for @coreStopManagedScrcpySessionsAnd.
  ///
  /// In en, this message translates to:
  /// **'Stop managed scrcpy sessions and close fScrcpy (ADB server stays alive)'**
  String get coreStopManagedScrcpySessionsAnd;

  /// No description provided for @coreExitApplication.
  ///
  /// In en, this message translates to:
  /// **'Exit Application'**
  String get coreExitApplication;

  /// No description provided for @coreHideFromTaskbarAndStay.
  ///
  /// In en, this message translates to:
  /// **'Hide from taskbar and stay in system tray; click tray icon to restore'**
  String get coreHideFromTaskbarAndStay;

  /// No description provided for @coreMinimizeToSystemTray.
  ///
  /// In en, this message translates to:
  /// **'Minimize to System Tray'**
  String get coreMinimizeToSystemTray;

  /// No description provided for @coreCloseFscrcpy.
  ///
  /// In en, this message translates to:
  /// **'Close fScrcpy'**
  String get coreCloseFscrcpy;

  /// No description provided for @coreMirrorLogsError.
  ///
  /// In en, this message translates to:
  /// **'Mirror Logs (Error)'**
  String get coreMirrorLogsError;

  /// No description provided for @coreActiveMirrors.
  ///
  /// In en, this message translates to:
  /// **'Active Mirrors'**
  String get coreActiveMirrors;

  /// No description provided for @coreMirrorLogs.
  ///
  /// In en, this message translates to:
  /// **'Mirror Logs'**
  String get coreMirrorLogs;

  /// No description provided for @coreOnline2.
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get coreOnline2;

  /// No description provided for @coreAdbServerClickToConfigure.
  ///
  /// In en, this message translates to:
  /// **'ADB Server: {address} ({source}) · Click to configure'**
  String coreAdbServerClickToConfigure(Object address, Object source);

  /// No description provided for @coreAutoFallback.
  ///
  /// In en, this message translates to:
  /// **'Auto-Fallback'**
  String get coreAutoFallback;

  /// No description provided for @coreCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get coreCustom;

  /// No description provided for @coreEnvAndroidAdbServerPort.
  ///
  /// In en, this message translates to:
  /// **'Env (ANDROID_ADB_SERVER_PORT)'**
  String get coreEnvAndroidAdbServerPort;

  /// No description provided for @coreDefault.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get coreDefault;

  /// No description provided for @coreAdbDisconnected.
  ///
  /// In en, this message translates to:
  /// **'ADB {endpoint} Disconnected'**
  String coreAdbDisconnected(Object endpoint);

  /// No description provided for @coreReconnectingAdb.
  ///
  /// In en, this message translates to:
  /// **'Reconnecting ADB {endpoint}...'**
  String coreReconnectingAdb(Object endpoint);

  /// No description provided for @coreConnectingAdb.
  ///
  /// In en, this message translates to:
  /// **'Connecting ADB {endpoint}...'**
  String coreConnectingAdb(Object endpoint);

  /// No description provided for @coreAdbConnected.
  ///
  /// In en, this message translates to:
  /// **'ADB {endpoint} Connected'**
  String coreAdbConnected(Object endpoint);

  /// No description provided for @coreConnect.
  ///
  /// In en, this message translates to:
  /// **'Connect'**
  String get coreConnect;

  /// No description provided for @coreDeviceAddress.
  ///
  /// In en, this message translates to:
  /// **'Device Address'**
  String get coreDeviceAddress;

  /// No description provided for @coreConnectDirectlyViaAdbServer.
  ///
  /// In en, this message translates to:
  /// **'Connect directly via ADB Server protocol (defaults to port 5555 when omitted).'**
  String get coreConnectDirectlyViaAdbServer;

  /// No description provided for @corePairDevice.
  ///
  /// In en, this message translates to:
  /// **'Pair Device'**
  String get corePairDevice;

  /// No description provided for @coreEG1921681.
  ///
  /// In en, this message translates to:
  /// **'e.g. 192.168.1.25:41589'**
  String get coreEG1921681;

  /// No description provided for @coreWirelessDebugPortOptionalAuto.
  ///
  /// In en, this message translates to:
  /// **'Wireless Debug Port (optional auto-connect)'**
  String get coreWirelessDebugPortOptionalAuto;

  /// No description provided for @coreEG482910.
  ///
  /// In en, this message translates to:
  /// **'e.g. 482910'**
  String get coreEG482910;

  /// No description provided for @core6DigitPairingCode.
  ///
  /// In en, this message translates to:
  /// **'6-Digit Pairing Code'**
  String get core6DigitPairingCode;

  /// No description provided for @coreEG19216812.
  ///
  /// In en, this message translates to:
  /// **'e.g. 192.168.1.25:37123'**
  String get coreEG19216812;

  /// No description provided for @corePairingIpPort.
  ///
  /// In en, this message translates to:
  /// **'Pairing IP & Port'**
  String get corePairingIpPort;

  /// No description provided for @coreRefreshQrCode.
  ///
  /// In en, this message translates to:
  /// **'Refresh QR Code'**
  String get coreRefreshQrCode;

  /// No description provided for @coreWaitingForPhoneBroadcastAdb.
  ///
  /// In en, this message translates to:
  /// **'Waiting for phone broadcast (_adb-tls-pairing._tcp)...'**
  String get coreWaitingForPhoneBroadcastAdb;

  /// No description provided for @coreOnPhoneDeveloperOptionsWireless.
  ///
  /// In en, this message translates to:
  /// **'On phone: Developer Options -> Wireless Debugging -> Pair device with QR code'**
  String get coreOnPhoneDeveloperOptionsWireless;

  /// No description provided for @coreDirectIp.
  ///
  /// In en, this message translates to:
  /// **'Direct IP'**
  String get coreDirectIp;

  /// No description provided for @corePairingCode.
  ///
  /// In en, this message translates to:
  /// **'Pairing Code'**
  String get corePairingCode;

  /// No description provided for @coreQrPair11.
  ///
  /// In en, this message translates to:
  /// **'QR Pair (11+)'**
  String get coreQrPair11;

  /// No description provided for @coreWirelessAdbConnectPairing.
  ///
  /// In en, this message translates to:
  /// **'Wireless ADB Connect & Pairing'**
  String get coreWirelessAdbConnectPairing;

  /// No description provided for @coreWaitingForScrcpyOutput.
  ///
  /// In en, this message translates to:
  /// **'Waiting for scrcpy output...'**
  String get coreWaitingForScrcpyOutput;

  /// No description provided for @coreCollapseConsole.
  ///
  /// In en, this message translates to:
  /// **'Collapse console'**
  String get coreCollapseConsole;

  /// No description provided for @coreClearFinishedSessions.
  ///
  /// In en, this message translates to:
  /// **'Clear finished sessions'**
  String get coreClearFinishedSessions;

  /// No description provided for @coreMirrorLogsCopied.
  ///
  /// In en, this message translates to:
  /// **'Mirror logs copied'**
  String get coreMirrorLogsCopied;

  /// No description provided for @coreCopySessionLogs.
  ///
  /// In en, this message translates to:
  /// **'Copy session logs'**
  String get coreCopySessionLogs;

  /// No description provided for @coreAutoScrollPaused.
  ///
  /// In en, this message translates to:
  /// **'Auto-scroll paused'**
  String get coreAutoScrollPaused;

  /// No description provided for @coreAutoScrollEnabled.
  ///
  /// In en, this message translates to:
  /// **'Auto-scroll enabled'**
  String get coreAutoScrollEnabled;

  /// No description provided for @coreStopAll.
  ///
  /// In en, this message translates to:
  /// **'Stop All'**
  String get coreStopAll;

  /// No description provided for @coreStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get coreStop;

  /// No description provided for @coreNoMirroringSessionsYetLive.
  ///
  /// In en, this message translates to:
  /// **'No mirroring sessions yet. Live scrcpy logs will stream here once started.'**
  String get coreNoMirroringSessionsYetLive;

  /// No description provided for @coreQuickFixRetry.
  ///
  /// In en, this message translates to:
  /// **'Quick Fix & Retry'**
  String get coreQuickFixRetry;

  /// No description provided for @coreViewLogs.
  ///
  /// In en, this message translates to:
  /// **'View Logs'**
  String get coreViewLogs;

  /// No description provided for @coreTotalActiveMirrors.
  ///
  /// In en, this message translates to:
  /// **'Total active mirrors: {count}'**
  String coreTotalActiveMirrors(Object count);

  /// No description provided for @coreEGComAndroidSettings.
  ///
  /// In en, this message translates to:
  /// **'e.g. +com.android.settings'**
  String get coreEGComAndroidSettings;

  /// No description provided for @coreStartAppPackageOptional.
  ///
  /// In en, this message translates to:
  /// **'Start App Package (optional)'**
  String get coreStartAppPackageOptional;

  /// No description provided for @coreBlankForAutoOrE.
  ///
  /// In en, this message translates to:
  /// **'Blank for auto, or e.g. 1080x2400/420'**
  String get coreBlankForAutoOrE;

  /// No description provided for @coreVirtualDisplaySpecOptional.
  ///
  /// In en, this message translates to:
  /// **'Virtual Display Spec (optional)'**
  String get coreVirtualDisplaySpecOptional;

  /// No description provided for @coreCurrentScrcpyVersionIsBelow.
  ///
  /// In en, this message translates to:
  /// **'Current scrcpy version is below 3.0. Upgrade in Settings Center -> Runtime & Updates.'**
  String get coreCurrentScrcpyVersionIsBelow;

  /// No description provided for @coreLaunchAnAppInsideAn.
  ///
  /// In en, this message translates to:
  /// **'Launch an app inside an isolated virtual display without disturbing the main phone screen.'**
  String get coreLaunchAnAppInsideAn;

  /// No description provided for @coreVirtualDisplayAppWindowScrcpy.
  ///
  /// In en, this message translates to:
  /// **'Virtual Display / App Window (scrcpy 3.x+)'**
  String get coreVirtualDisplayAppWindowScrcpy;

  /// No description provided for @coreForceAdbForward.
  ///
  /// In en, this message translates to:
  /// **'Force adb forward'**
  String get coreForceAdbForward;

  /// No description provided for @corePowerOffOnClose.
  ///
  /// In en, this message translates to:
  /// **'Power Off on Close'**
  String get corePowerOffOnClose;

  /// No description provided for @coreBorderless.
  ///
  /// In en, this message translates to:
  /// **'Borderless'**
  String get coreBorderless;

  /// No description provided for @coreAlwaysOnTop.
  ///
  /// In en, this message translates to:
  /// **'Always on Top'**
  String get coreAlwaysOnTop;

  /// No description provided for @coreShowTouchesT.
  ///
  /// In en, this message translates to:
  /// **'Show Touches (-t)'**
  String get coreShowTouchesT;

  /// No description provided for @coreStayAwakeW.
  ///
  /// In en, this message translates to:
  /// **'Stay Awake (-w)'**
  String get coreStayAwakeW;

  /// No description provided for @coreTurnScreenOffS.
  ///
  /// In en, this message translates to:
  /// **'Turn Screen Off (-S)'**
  String get coreTurnScreenOffS;

  /// No description provided for @coreAudioForwarding.
  ///
  /// In en, this message translates to:
  /// **'Audio Forwarding'**
  String get coreAudioForwarding;

  /// No description provided for @coreResetRememberedWindowSizePosition.
  ///
  /// In en, this message translates to:
  /// **'Reset remembered window size & position'**
  String get coreResetRememberedWindowSizePosition;

  /// No description provided for @coreSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved {w}×{h}'**
  String coreSaved(Object w, Object h);

  /// No description provided for @coreRememberWindowBounds.
  ///
  /// In en, this message translates to:
  /// **'Remember Window Bounds'**
  String get coreRememberWindowBounds;

  /// No description provided for @coreTopEdgeAutoHide.
  ///
  /// In en, this message translates to:
  /// **'Top-Edge Auto-Hide'**
  String get coreTopEdgeAutoHide;

  /// No description provided for @coreRightSideToolbar.
  ///
  /// In en, this message translates to:
  /// **'Right Side Toolbar'**
  String get coreRightSideToolbar;

  /// No description provided for @coreUnlimitedNative.
  ///
  /// In en, this message translates to:
  /// **'Unlimited (Native)'**
  String get coreUnlimitedNative;

  /// No description provided for @coreLarge1000Px.
  ///
  /// In en, this message translates to:
  /// **'Large (1000 px)'**
  String get coreLarge1000Px;

  /// No description provided for @coreStandard800Px.
  ///
  /// In en, this message translates to:
  /// **'Standard (800 px)'**
  String get coreStandard800Px;

  /// No description provided for @coreCompact640Px.
  ///
  /// In en, this message translates to:
  /// **'Compact (640 px)'**
  String get coreCompact640Px;

  /// No description provided for @coreAutoFit72Height.
  ///
  /// In en, this message translates to:
  /// **'Auto-fit (~72% height)'**
  String get coreAutoFit72Height;

  /// No description provided for @coreHideQuickHintBar.
  ///
  /// In en, this message translates to:
  /// **'Hide quick hint bar'**
  String get coreHideQuickHintBar;

  /// No description provided for @coreGotIt.
  ///
  /// In en, this message translates to:
  /// **'Got It'**
  String get coreGotIt;

  /// No description provided for @coreKeyboardShortcutsInsideMirrorWindow.
  ///
  /// In en, this message translates to:
  /// **'Keyboard Shortcuts (Inside Mirror Window)'**
  String get coreKeyboardShortcutsInsideMirrorWindow;

  /// No description provided for @coreWindowCompanionBarTricks.
  ///
  /// In en, this message translates to:
  /// **'Window & Companion Bar Tricks'**
  String get coreWindowCompanionBarTricks;

  /// No description provided for @coreMouseNavigationZeroLatencyNative.
  ///
  /// In en, this message translates to:
  /// **'Mouse Navigation (Zero-Latency Native)'**
  String get coreMouseNavigationZeroLatencyNative;

  /// No description provided for @coreQuickTipForYourFirst.
  ///
  /// In en, this message translates to:
  /// **'Quick tip for your first mirror session — adjust anytime in Settings Center -> Shortcuts & Controls.'**
  String get coreQuickTipForYourFirst;

  /// No description provided for @coreMirroringControlsMouseShortcuts.
  ///
  /// In en, this message translates to:
  /// **'Mirroring Controls & Mouse Shortcuts'**
  String get coreMirroringControlsMouseShortcuts;

  /// No description provided for @coreControlsGuide.
  ///
  /// In en, this message translates to:
  /// **'Controls Guide'**
  String get coreControlsGuide;

  /// No description provided for @corePassthroughGamesShiftNav.
  ///
  /// In en, this message translates to:
  /// **'Passthrough (Games / Shift+Nav)'**
  String get corePassthroughGamesShiftNav;

  /// No description provided for @core3ButtonRBackM.
  ///
  /// In en, this message translates to:
  /// **'3-Button (R:Back · M:Recents)'**
  String get core3ButtonRBackM;

  /// No description provided for @coreStandardRBackMHome.
  ///
  /// In en, this message translates to:
  /// **'Standard (R:Back · M:Home)'**
  String get coreStandardRBackMHome;

  /// No description provided for @coreMouseShortcuts.
  ///
  /// In en, this message translates to:
  /// **'Mouse Shortcuts'**
  String get coreMouseShortcuts;

  /// No description provided for @coreInitialWindowSize.
  ///
  /// In en, this message translates to:
  /// **'Initial Window Size'**
  String get coreInitialWindowSize;

  /// No description provided for @coreVideoCodec.
  ///
  /// In en, this message translates to:
  /// **'Video Codec'**
  String get coreVideoCodec;

  /// No description provided for @coreMaxFps.
  ///
  /// In en, this message translates to:
  /// **'Max FPS'**
  String get coreMaxFps;

  /// No description provided for @coreVideoBitrate.
  ///
  /// In en, this message translates to:
  /// **'Video Bitrate'**
  String get coreVideoBitrate;

  /// No description provided for @coreNativeResolution.
  ///
  /// In en, this message translates to:
  /// **'Native Resolution'**
  String get coreNativeResolution;

  /// No description provided for @coreMaxSize.
  ///
  /// In en, this message translates to:
  /// **'Max Size'**
  String get coreMaxSize;

  /// No description provided for @coreBatterySaver12804mOff.
  ///
  /// In en, this message translates to:
  /// **'Battery Saver (1280 · 4M · Off)'**
  String get coreBatterySaver12804mOff;

  /// No description provided for @coreHighQualityNative16mH.
  ///
  /// In en, this message translates to:
  /// **'High Quality (Native · 16M · H.265)'**
  String get coreHighQualityNative16mH;

  /// No description provided for @coreDailyDev192012m.
  ///
  /// In en, this message translates to:
  /// **'Daily Dev (1920 · 12M)'**
  String get coreDailyDev192012m;

  /// No description provided for @corePresets.
  ///
  /// In en, this message translates to:
  /// **'Presets:'**
  String get corePresets;

  /// No description provided for @coreFailed.
  ///
  /// In en, this message translates to:
  /// **'{label} failed: {e}'**
  String coreFailed(Object label, Object e);

  /// No description provided for @coreRecordingFailed.
  ///
  /// In en, this message translates to:
  /// **'Recording failed: {err}'**
  String coreRecordingFailed(Object err);

  /// No description provided for @coreRecordingSaved.
  ///
  /// In en, this message translates to:
  /// **'Recording saved: {path}'**
  String coreRecordingSaved(Object path);

  /// No description provided for @coreRecordingStarted.
  ///
  /// In en, this message translates to:
  /// **'Recording started: {path}'**
  String coreRecordingStarted(Object path);

  /// No description provided for @coreOpenCaptureFolder.
  ///
  /// In en, this message translates to:
  /// **'Open capture folder'**
  String get coreOpenCaptureFolder;

  /// No description provided for @coreCopyToClipboard.
  ///
  /// In en, this message translates to:
  /// **'Copy to Clipboard'**
  String get coreCopyToClipboard;

  /// No description provided for @coreSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving...'**
  String get coreSaving;

  /// No description provided for @coreStop2.
  ///
  /// In en, this message translates to:
  /// **'Stop ({duration})'**
  String coreStop2(Object duration);

  /// No description provided for @coreRecord.
  ///
  /// In en, this message translates to:
  /// **'Record'**
  String get coreRecord;

  /// No description provided for @coreCopied.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get coreCopied;

  /// No description provided for @coreSaved2.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get coreSaved2;

  /// No description provided for @coreCapturing.
  ///
  /// In en, this message translates to:
  /// **'Capturing...'**
  String get coreCapturing;

  /// No description provided for @coreScreenshot.
  ///
  /// In en, this message translates to:
  /// **'Screenshot'**
  String get coreScreenshot;

  /// No description provided for @coreRotateScreen.
  ///
  /// In en, this message translates to:
  /// **'Rotate Screen'**
  String get coreRotateScreen;

  /// No description provided for @corePhoneScreenIsOffClick.
  ///
  /// In en, this message translates to:
  /// **'Phone screen is off · Click to wake phone display'**
  String get corePhoneScreenIsOffClick;

  /// No description provided for @coreTurnPhoneScreenOffWhile.
  ///
  /// In en, this message translates to:
  /// **'Turn phone screen off while keeping mirroring active'**
  String get coreTurnPhoneScreenOffWhile;

  /// No description provided for @coreScreenOff.
  ///
  /// In en, this message translates to:
  /// **'Screen Off'**
  String get coreScreenOff;

  /// No description provided for @corePowerWake.
  ///
  /// In en, this message translates to:
  /// **'Power / Wake'**
  String get corePowerWake;

  /// No description provided for @coreVolume.
  ///
  /// In en, this message translates to:
  /// **'Volume -'**
  String get coreVolume;

  /// No description provided for @coreVolume2.
  ///
  /// In en, this message translates to:
  /// **'Volume +'**
  String get coreVolume2;

  /// No description provided for @coreNotifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get coreNotifications;

  /// No description provided for @coreRecents.
  ///
  /// In en, this message translates to:
  /// **'Recents'**
  String get coreRecents;

  /// No description provided for @coreHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get coreHome;

  /// No description provided for @coreBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get coreBack;

  /// No description provided for @coreQuickRemote.
  ///
  /// In en, this message translates to:
  /// **'Quick Remote:'**
  String get coreQuickRemote;

  /// No description provided for @coreInstallScrcpyFirst.
  ///
  /// In en, this message translates to:
  /// **'Install scrcpy First'**
  String get coreInstallScrcpyFirst;

  /// No description provided for @coreStartMirroring.
  ///
  /// In en, this message translates to:
  /// **'Start Mirroring'**
  String get coreStartMirroring;

  /// No description provided for @coreStopPid.
  ///
  /// In en, this message translates to:
  /// **'Stop (PID {pid})'**
  String coreStopPid(Object pid);

  /// No description provided for @coreGlobalProfileWindowBoundsSaved.
  ///
  /// In en, this message translates to:
  /// **'Global profile (window bounds saved per device)'**
  String get coreGlobalProfileWindowBoundsSaved;

  /// No description provided for @coreMirroringConfigPresets.
  ///
  /// In en, this message translates to:
  /// **'Mirroring Config & Presets'**
  String get coreMirroringConfigPresets;

  /// No description provided for @coreOneClickHttpCaptureProxy.
  ///
  /// In en, this message translates to:
  /// **'One-click HTTP capture proxy toggle, hardware control bar, and custom ADB shell command snippets.'**
  String get coreOneClickHttpCaptureProxy;

  /// No description provided for @coreShortcutsSnippetsSprint4.
  ///
  /// In en, this message translates to:
  /// **'Shortcuts & Snippets (Sprint 4)'**
  String get coreShortcutsSnippetsSprint4;

  /// No description provided for @coreFixedSizeRingBufferWith.
  ///
  /// In en, this message translates to:
  /// **'Fixed-size ring buffer with throttled UI refresh, package-to-PID auto tracking, level and regex filtering.'**
  String get coreFixedSizeRingBufferWith;

  /// No description provided for @coreLiveLogcatViewerSprint3.
  ///
  /// In en, this message translates to:
  /// **'Live Logcat Viewer (Sprint 3)'**
  String get coreLiveLogcatViewerSprint3;

  /// No description provided for @coreBuiltOnAdbSyncBinary.
  ///
  /// In en, this message translates to:
  /// **'Built on ADB sync binary protocol with directory browsing, drag-and-drop transfers, live byte progress, and cancellation.'**
  String get coreBuiltOnAdbSyncBinary;

  /// No description provided for @coreVisualFileExplorerSprint3.
  ///
  /// In en, this message translates to:
  /// **'Visual File Explorer (Sprint 3)'**
  String get coreVisualFileExplorerSprint3;

  /// No description provided for @corePackageSearchDragAndDrop.
  ///
  /// In en, this message translates to:
  /// **'Package search, drag-and-drop APK / Split APKs installation, APK export, and foreground Activity inspector.'**
  String get corePackageSearchDragAndDrop;

  /// No description provided for @coreAppManagerSprint3.
  ///
  /// In en, this message translates to:
  /// **'App Manager (Sprint 3)'**
  String get coreAppManagerSprint3;

  /// No description provided for @coreInspectionWarning.
  ///
  /// In en, this message translates to:
  /// **'Inspection warning: {err}'**
  String coreInspectionWarning(Object err);

  /// No description provided for @coreTransport.
  ///
  /// In en, this message translates to:
  /// **'Transport'**
  String get coreTransport;

  /// No description provided for @coreNormalizedUid.
  ///
  /// In en, this message translates to:
  /// **'Normalized UID'**
  String get coreNormalizedUid;

  /// No description provided for @coreDisplay.
  ///
  /// In en, this message translates to:
  /// **'Display'**
  String get coreDisplay;

  /// No description provided for @coreAndroid.
  ///
  /// In en, this message translates to:
  /// **'Android'**
  String get coreAndroid;

  /// No description provided for @coreModel.
  ///
  /// In en, this message translates to:
  /// **'Model'**
  String get coreModel;

  /// No description provided for @coreManufacturer.
  ///
  /// In en, this message translates to:
  /// **'Manufacturer'**
  String get coreManufacturer;

  /// No description provided for @coreConnectionIdentity.
  ///
  /// In en, this message translates to:
  /// **'Connection & Identity'**
  String get coreConnectionIdentity;

  /// No description provided for @coreHardwareSystem.
  ///
  /// In en, this message translates to:
  /// **'Hardware & System'**
  String get coreHardwareSystem;

  /// No description provided for @coreInstallRuntime.
  ///
  /// In en, this message translates to:
  /// **'Install Runtime'**
  String get coreInstallRuntime;

  /// No description provided for @coreDownloadTheLatestOfficialScrcpy.
  ///
  /// In en, this message translates to:
  /// **'Download the latest official scrcpy or import a local zip archive in Settings Center.'**
  String get coreDownloadTheLatestOfficialScrcpy;

  /// No description provided for @coreScrcpyRuntimeNotInstalled.
  ///
  /// In en, this message translates to:
  /// **'scrcpy Runtime Not Installed'**
  String get coreScrcpyRuntimeNotInstalled;

  /// No description provided for @coreShellCommandsAreCurrentlyUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Shell commands are currently unavailable. Check your USB cable or Wi-Fi connection.'**
  String get coreShellCommandsAreCurrentlyUnavailable;

  /// No description provided for @corePleaseTapAllowUsbDebugging.
  ///
  /// In en, this message translates to:
  /// **'Please tap \"Allow USB debugging\" on your Android device to continue.'**
  String get corePleaseTapAllowUsbDebugging;

  /// No description provided for @coreDeviceStatus.
  ///
  /// In en, this message translates to:
  /// **'Device status: {stateLabel}'**
  String coreDeviceStatus(Object stateLabel);

  /// No description provided for @coreCopied2.
  ///
  /// In en, this message translates to:
  /// **'Copied {label}: {val}'**
  String coreCopied2(Object label, Object val);

  /// No description provided for @coreFailedToLaunchMirror.
  ///
  /// In en, this message translates to:
  /// **'Failed to launch mirror: {e}'**
  String coreFailedToLaunchMirror(Object e);

  /// No description provided for @coreDisconnectFailed.
  ///
  /// In en, this message translates to:
  /// **'Disconnect failed: {e}'**
  String coreDisconnectFailed(Object e);

  /// No description provided for @coreSwitchToWiFiFailed.
  ///
  /// In en, this message translates to:
  /// **'Switch to Wi-Fi failed: {e}'**
  String coreSwitchToWiFiFailed(Object e);

  /// No description provided for @coreDisconnected.
  ///
  /// In en, this message translates to:
  /// **'Disconnected {addr}'**
  String coreDisconnected(Object addr);

  /// No description provided for @coreConnectedTo.
  ///
  /// In en, this message translates to:
  /// **'Connected to {addr}'**
  String coreConnectedTo(Object addr);

  /// No description provided for @coreEnablingTcpip5555ForAnd.
  ///
  /// In en, this message translates to:
  /// **'Enabling tcpip 5555 for {name} and connecting to {ip}:5555...'**
  String coreEnablingTcpip5555ForAnd(Object name, Object ip);

  /// No description provided for @coreNoWlanIpDetectedConnect.
  ///
  /// In en, this message translates to:
  /// **'No WLAN IP detected. Connect the phone to the same Wi-Fi and refresh device details.'**
  String get coreNoWlanIpDetectedConnect;

  /// No description provided for @coreDeviceAlias.
  ///
  /// In en, this message translates to:
  /// **'Device Alias'**
  String get coreDeviceAlias;

  /// No description provided for @coreAliasBindsToNormalizedHardware.
  ///
  /// In en, this message translates to:
  /// **'Alias binds to normalized hardware UID ({uid}) and persists across USB / Wi-Fi. Leave empty to restore default model name.'**
  String coreAliasBindsToNormalizedHardware(Object uid);

  /// No description provided for @coreSetDeviceAlias.
  ///
  /// In en, this message translates to:
  /// **'Set Device Alias'**
  String get coreSetDeviceAlias;

  /// No description provided for @coreRefreshDeviceDetails.
  ///
  /// In en, this message translates to:
  /// **'Refresh device details'**
  String get coreRefreshDeviceDetails;

  /// No description provided for @coreRenameDeviceAlias.
  ///
  /// In en, this message translates to:
  /// **'Rename device alias'**
  String get coreRenameDeviceAlias;

  /// No description provided for @coreDirectUsbCableConnectionSerial.
  ///
  /// In en, this message translates to:
  /// **'Direct USB cable connection\nSerial: {serial}'**
  String coreDirectUsbCableConnectionSerial(Object serial);

  /// No description provided for @coreDirectTcpIpWirelessConnection.
  ///
  /// In en, this message translates to:
  /// **'Direct TCP/IP wireless connection\nAddress: {serial}'**
  String coreDirectTcpIpWirelessConnection(Object serial);

  /// No description provided for @coreAutoDiscoveredViaAndroidWireless.
  ///
  /// In en, this message translates to:
  /// **'Auto-discovered via Android Wireless Debugging (mDNS TLS)\nADB ID: {serial}'**
  String coreAutoDiscoveredViaAndroidWireless(Object serial);

  /// No description provided for @coreAutoDiscoveredMdnsTls.
  ///
  /// In en, this message translates to:
  /// **'Auto-discovered (mDNS TLS)'**
  String get coreAutoDiscoveredMdnsTls;

  /// No description provided for @coreAutoMdns.
  ///
  /// In en, this message translates to:
  /// **'Auto mDNS'**
  String get coreAutoMdns;

  /// No description provided for @coreWiFiIp.
  ///
  /// In en, this message translates to:
  /// **'Wi-Fi IP'**
  String get coreWiFiIp;

  /// No description provided for @coreAutoDiscovered.
  ///
  /// In en, this message translates to:
  /// **'Auto-discovered'**
  String get coreAutoDiscovered;

  /// No description provided for @coreExpandCollapseConnections.
  ///
  /// In en, this message translates to:
  /// **'Expand / collapse connections'**
  String get coreExpandCollapseConnections;

  /// No description provided for @coreCopyDeviceId.
  ///
  /// In en, this message translates to:
  /// **'Copy Device ID'**
  String get coreCopyDeviceId;

  /// No description provided for @coreRemovedOfflineDevice.
  ///
  /// In en, this message translates to:
  /// **'Removed offline device: {name}'**
  String coreRemovedOfflineDevice(Object name);

  /// No description provided for @coreRemoveOfflineDevice.
  ///
  /// In en, this message translates to:
  /// **'Remove Offline Device'**
  String get coreRemoveOfflineDevice;

  /// No description provided for @coreDisconnectThisWiFiChannel.
  ///
  /// In en, this message translates to:
  /// **'Disconnect this Wi-Fi channel'**
  String get coreDisconnectThisWiFiChannel;

  /// No description provided for @coreLinks.
  ///
  /// In en, this message translates to:
  /// **'{count} links'**
  String coreLinks(Object count);

  /// No description provided for @coreDisconnect.
  ///
  /// In en, this message translates to:
  /// **'Disconnect'**
  String get coreDisconnect;

  /// No description provided for @coreSwitchToWiFi.
  ///
  /// In en, this message translates to:
  /// **'Switch to Wi-Fi'**
  String get coreSwitchToWiFi;

  /// No description provided for @coreLive.
  ///
  /// In en, this message translates to:
  /// **'Live'**
  String get coreLive;

  /// No description provided for @coreInstallScrcpy.
  ///
  /// In en, this message translates to:
  /// **'Install scrcpy'**
  String get coreInstallScrcpy;

  /// No description provided for @coreStopMirroring.
  ///
  /// In en, this message translates to:
  /// **'Stop Mirroring'**
  String get coreStopMirroring;

  /// No description provided for @coreMirrorNow.
  ///
  /// In en, this message translates to:
  /// **'Mirror Now'**
  String get coreMirrorNow;

  /// No description provided for @coreReconnectAdbServer.
  ///
  /// In en, this message translates to:
  /// **'Reconnect ADB Server'**
  String get coreReconnectAdbServer;

  /// No description provided for @coreOpenRuntimeSettings.
  ///
  /// In en, this message translates to:
  /// **'Open Runtime Settings'**
  String get coreOpenRuntimeSettings;

  /// No description provided for @coreInstallTheBundledOnlineScrcpy.
  ///
  /// In en, this message translates to:
  /// **'Install the bundled/online scrcpy runtime (includes adb) in Settings Center, or configure a custom adb path.'**
  String get coreInstallTheBundledOnlineScrcpy;

  /// No description provided for @coreAdbEnvironmentNotFound.
  ///
  /// In en, this message translates to:
  /// **'ADB Environment Not Found'**
  String get coreAdbEnvironmentNotFound;

  /// No description provided for @corePlugInAUsbDevice.
  ///
  /// In en, this message translates to:
  /// **'Plug in a USB device with debugging enabled, or pair wirelessly via QR code / pairing code.'**
  String get corePlugInAUsbDevice;

  /// No description provided for @coreWaitingForAndroidDevices.
  ///
  /// In en, this message translates to:
  /// **'Waiting for Android Devices'**
  String get coreWaitingForAndroidDevices;

  /// No description provided for @coreWaitingForAdbServer.
  ///
  /// In en, this message translates to:
  /// **'Waiting for ADB Server...'**
  String get coreWaitingForAdbServer;

  /// No description provided for @coreNoDevicesDetectedConnectVia.
  ///
  /// In en, this message translates to:
  /// **'No devices detected\nConnect via USB debugging or use wireless pairing above'**
  String get coreNoDevicesDetectedConnectVia;

  /// No description provided for @coreRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get coreRetry;

  /// No description provided for @coreConnectingToAdbServer.
  ///
  /// In en, this message translates to:
  /// **'Connecting to ADB Server...'**
  String get coreConnectingToAdbServer;

  /// No description provided for @coreConnectedDirectlyToAdbServer.
  ///
  /// In en, this message translates to:
  /// **'Connected directly to ADB Server ({endpoint})'**
  String coreConnectedDirectlyToAdbServer(Object endpoint);

  /// No description provided for @coreShortcuts.
  ///
  /// In en, this message translates to:
  /// **'Shortcuts'**
  String get coreShortcuts;

  /// No description provided for @coreFiles.
  ///
  /// In en, this message translates to:
  /// **'Files'**
  String get coreFiles;

  /// No description provided for @coreApps.
  ///
  /// In en, this message translates to:
  /// **'Apps'**
  String get coreApps;

  /// No description provided for @coreOverviewMirror.
  ///
  /// In en, this message translates to:
  /// **'Overview & Mirror'**
  String get coreOverviewMirror;

  /// No description provided for @coreH264BestCompat.
  ///
  /// In en, this message translates to:
  /// **'H.264 (Best Compat)'**
  String get coreH264BestCompat;

  /// No description provided for @coreUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get coreUnknown;

  /// No description provided for @coreAuthorizing.
  ///
  /// In en, this message translates to:
  /// **'Authorizing'**
  String get coreAuthorizing;

  /// No description provided for @coreUnauthorized.
  ///
  /// In en, this message translates to:
  /// **'Unauthorized'**
  String get coreUnauthorized;

  /// No description provided for @coreOffline2.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get coreOffline2;

  /// No description provided for @coreOnline3.
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get coreOnline3;

  /// No description provided for @coreMissing.
  ///
  /// In en, this message translates to:
  /// **'Missing'**
  String get coreMissing;

  /// No description provided for @coreSystemPath.
  ///
  /// In en, this message translates to:
  /// **'System PATH'**
  String get coreSystemPath;

  /// No description provided for @coreBuiltIn.
  ///
  /// In en, this message translates to:
  /// **'Built-in'**
  String get coreBuiltIn;

  /// No description provided for @coreAppDataDir.
  ///
  /// In en, this message translates to:
  /// **'App Data Dir'**
  String get coreAppDataDir;

  /// No description provided for @coreCustomPath.
  ///
  /// In en, this message translates to:
  /// **'Custom Path'**
  String get coreCustomPath;

  /// No description provided for @coreNotReady.
  ///
  /// In en, this message translates to:
  /// **'Not ready'**
  String get coreNotReady;

  /// No description provided for @coreNotFound.
  ///
  /// In en, this message translates to:
  /// **'Not found'**
  String get coreNotFound;

  /// No description provided for @coreNotInstalled.
  ///
  /// In en, this message translates to:
  /// **'Not installed'**
  String get coreNotInstalled;

  /// No description provided for @coreDetecting.
  ///
  /// In en, this message translates to:
  /// **'Detecting...'**
  String get coreDetecting;

  /// No description provided for @coreBrowse.
  ///
  /// In en, this message translates to:
  /// **'Browse...'**
  String get coreBrowse;

  /// No description provided for @coreClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get coreClear;

  /// No description provided for @coreDismiss.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get coreDismiss;

  /// No description provided for @coreCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get coreCopy;

  /// No description provided for @coreSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get coreSave;

  /// No description provided for @coreCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get coreCancel;

  /// No description provided for @coreClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get coreClose;

  /// No description provided for @coreBackToDevices.
  ///
  /// In en, this message translates to:
  /// **'Back to Devices'**
  String get coreBackToDevices;

  /// No description provided for @coreSettingsCenter.
  ///
  /// In en, this message translates to:
  /// **'Settings Center'**
  String get coreSettingsCenter;

  /// No description provided for @coreDoubleClickToCast.
  ///
  /// In en, this message translates to:
  /// **'Double-click to cast'**
  String get coreDoubleClickToCast;

  /// No description provided for @coreDevices.
  ///
  /// In en, this message translates to:
  /// **'Devices'**
  String get coreDevices;

  /// No description provided for @coreWirelessQrPair.
  ///
  /// In en, this message translates to:
  /// **'Wireless / QR Pair'**
  String get coreWirelessQrPair;

  /// No description provided for @coreScreenshotCopiedSaved.
  ///
  /// In en, this message translates to:
  /// **'Screenshot copied to clipboard & saved: {path}'**
  String coreScreenshotCopiedSaved(Object path);

  /// No description provided for @coreScreenshotSaved.
  ///
  /// In en, this message translates to:
  /// **'Screenshot saved: {path}'**
  String coreScreenshotSaved(Object path);

  /// No description provided for @coreCloseDialogBodyActive.
  ///
  /// In en, this message translates to:
  /// **'There are {activeMirrors} active mirroring session(s). Choose whether to minimize to the system tray (keeping mirroring alive) or exit completely.'**
  String coreCloseDialogBodyActive(Object activeMirrors);

  /// No description provided for @coreCloseDialogBodyIdle.
  ///
  /// In en, this message translates to:
  /// **'Choose how fScrcpy should behave when closing the main control center:'**
  String get coreCloseDialogBodyIdle;

  /// No description provided for @coreBatteryLevel.
  ///
  /// In en, this message translates to:
  /// **'Battery {level}%'**
  String coreBatteryLevel(Object level);

  /// No description provided for @coreLatestReleaseUpdateAvailable.
  ///
  /// In en, this message translates to:
  /// **'Latest: scrcpy v{ver} (Update available)'**
  String coreLatestReleaseUpdateAvailable(Object ver);

  /// No description provided for @coreLatestReleaseUpToDate.
  ///
  /// In en, this message translates to:
  /// **'Latest: scrcpy v{ver} (Up to date)'**
  String coreLatestReleaseUpToDate(Object ver);

  /// No description provided for @shellDropApkFilesOrRegular.
  ///
  /// In en, this message translates to:
  /// **'Drop .apk files or regular files to send to {deviceName}.'**
  String shellDropApkFilesOrRegular(Object deviceName);

  /// No description provided for @shellNothingToTransfer.
  ///
  /// In en, this message translates to:
  /// **'Nothing to transfer'**
  String get shellNothingToTransfer;

  /// No description provided for @shellDiscoversApkFilesInsideDropped.
  ///
  /// In en, this message translates to:
  /// **'Discovers .apk files inside dropped folder(s) for {deviceName}.'**
  String shellDiscoversApkFilesInsideDropped(Object deviceName);

  /// No description provided for @shellDropToScanFolderS.
  ///
  /// In en, this message translates to:
  /// **'Drop to scan {directoryCount} folder(s) for APKs'**
  String shellDropToScanFolderS(Object directoryCount);

  /// No description provided for @shellPushToSdcardDownloadPure.
  ///
  /// In en, this message translates to:
  /// **'Push to {deviceName} · /sdcard/Download (pure ADB sync)'**
  String shellPushToSdcardDownloadPure(Object deviceName);

  /// No description provided for @shellDropToSendFiles.
  ///
  /// In en, this message translates to:
  /// **'Drop to send {regularFileCount} files'**
  String shellDropToSendFiles(Object regularFileCount);

  /// No description provided for @shellDropToSend.
  ///
  /// In en, this message translates to:
  /// **'Drop to send {firstRegularFileName}'**
  String shellDropToSend(Object firstRegularFileName);

  /// No description provided for @shellTargetDeviceRDOverwrite.
  ///
  /// In en, this message translates to:
  /// **'Target device: {deviceName} (-r -d overwrite & downgrade)'**
  String shellTargetDeviceRDOverwrite(Object deviceName);

  /// No description provided for @shellDropToInstallApkFiles.
  ///
  /// In en, this message translates to:
  /// **'Drop to install {apkCount} APK files'**
  String shellDropToInstallApkFiles(Object apkCount);

  /// No description provided for @shellDropToInstall.
  ///
  /// In en, this message translates to:
  /// **'Drop to install {firstApkName}'**
  String shellDropToInstall(Object firstApkName);

  /// No description provided for @shellTargetDeviceFilesSdcardDownload.
  ///
  /// In en, this message translates to:
  /// **'Target device: {deviceName} · files -> /sdcard/Download'**
  String shellTargetDeviceFilesSdcardDownload(Object deviceName);

  /// No description provided for @shellDropToInstallApkS.
  ///
  /// In en, this message translates to:
  /// **'Drop to install {apkCount} APK(s) & send {regularFileCount} file(s)'**
  String shellDropToInstallApkS(Object apkCount, Object regularFileCount);

  /// No description provided for @shellApkFilesInstallAutomaticallyOther.
  ///
  /// In en, this message translates to:
  /// **'.apk files install automatically · other files push to /sdcard/Download'**
  String get shellApkFilesInstallAutomaticallyOther;

  /// No description provided for @shellPleaseWaitUntilTheActive.
  ///
  /// In en, this message translates to:
  /// **'Please wait until the active install or transfer completes.'**
  String get shellPleaseWaitUntilTheActive;

  /// No description provided for @shellProcessingDroppedItems.
  ///
  /// In en, this message translates to:
  /// **'Processing dropped items...'**
  String get shellProcessingDroppedItems;

  /// No description provided for @shellAlignAsAdb.
  ///
  /// In en, this message translates to:
  /// **'Align AS ADB'**
  String get shellAlignAsAdb;

  /// No description provided for @shellAdbConflict.
  ///
  /// In en, this message translates to:
  /// **'ADB Conflict'**
  String get shellAdbConflict;

  /// No description provided for @shellAdbDiffersFromAndroidStudio.
  ///
  /// In en, this message translates to:
  /// **'ADB differs from Android Studio ({activeVer} vs {studioVer}).\nClick to open Settings and align with one click.'**
  String shellAdbDiffersFromAndroidStudio(Object activeVer, Object studioVer);

  /// No description provided for @shellAndroidStudioCompanionBridgeReady.
  ///
  /// In en, this message translates to:
  /// **'Android Studio Companion bridge ready (port {port}). Click to one-click install the AS plugin.'**
  String shellAndroidStudioCompanionBridgeReady(Object port);

  /// No description provided for @shellAndroidStudioCompanionConnectedClick.
  ///
  /// In en, this message translates to:
  /// **'Android Studio Companion connected ({ideName}). Click for details.'**
  String shellAndroidStudioCompanionConnectedClick(Object ideName);

  /// No description provided for @shellDismiss.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get shellDismiss;

  /// No description provided for @shellDetails.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get shellDetails;

  /// No description provided for @shellDownload.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get shellDownload;

  /// No description provided for @shellRestartUpdate.
  ///
  /// In en, this message translates to:
  /// **'Restart & Update'**
  String get shellRestartUpdate;

  /// No description provided for @shellOpenPackage.
  ///
  /// In en, this message translates to:
  /// **'Open Package'**
  String get shellOpenPackage;

  /// No description provided for @shellRestartingToApplyV.
  ///
  /// In en, this message translates to:
  /// **'Restarting to apply v{version}...'**
  String shellRestartingToApplyV(Object version);

  /// No description provided for @shellFscrcpyVIsReadyRestart.
  ///
  /// In en, this message translates to:
  /// **'fScrcpy v{version} is ready — restart to swap in-place.'**
  String shellFscrcpyVIsReadyRestart(Object version);

  /// No description provided for @shellStagingInstallFreeUpdateV.
  ///
  /// In en, this message translates to:
  /// **'Staging install-free update v{version}...'**
  String shellStagingInstallFreeUpdateV(Object version);

  /// No description provided for @shellVerifyingSha256ForV.
  ///
  /// In en, this message translates to:
  /// **'Verifying SHA-256 for v{version}...'**
  String shellVerifyingSha256ForV(Object version);

  /// No description provided for @shellDownloadingFscrcpyV.
  ///
  /// In en, this message translates to:
  /// **'Downloading fScrcpy v{version}... {pct}'**
  String shellDownloadingFscrcpyV(Object version, Object pct);

  /// No description provided for @shellInstall.
  ///
  /// In en, this message translates to:
  /// **'Install'**
  String get shellInstall;

  /// No description provided for @shellManage.
  ///
  /// In en, this message translates to:
  /// **'Manage'**
  String get shellManage;

  /// No description provided for @shell1ClickOfflineInstallFor.
  ///
  /// In en, this message translates to:
  /// **'1-click offline install for toolbar mirror, gutter DeepLink, PSI jump & Attach Debugger.'**
  String get shell1ClickOfflineInstallFor;

  /// No description provided for @shellClickToInspectSyncedProjects.
  ///
  /// In en, this message translates to:
  /// **'Click to inspect synced projects or manage plugin installations.'**
  String get shellClickToInspectSyncedProjects;

  /// No description provided for @shellAndroidStudioCompanionPlugin.
  ///
  /// In en, this message translates to:
  /// **'Android Studio Companion Plugin'**
  String get shellAndroidStudioCompanionPlugin;

  /// No description provided for @shellAndroidStudioConnected.
  ///
  /// In en, this message translates to:
  /// **'Android Studio Connected · {ideName}'**
  String shellAndroidStudioConnected(Object ideName);

  /// No description provided for @shellDismissForNow.
  ///
  /// In en, this message translates to:
  /// **'Dismiss for now'**
  String get shellDismissForNow;

  /// No description provided for @shell1ClickInstall.
  ///
  /// In en, this message translates to:
  /// **'1-Click Install'**
  String get shell1ClickInstall;

  /// No description provided for @shellUnlockAsToolbar1Click.
  ///
  /// In en, this message translates to:
  /// **'Unlock AS toolbar 1-click high-FPS mirror, editor gutter Activity/DeepLink launch, PSI jump-to-source, and 1-click Attach Debugger.'**
  String get shellUnlockAsToolbar1Click;

  /// No description provided for @shellAndroidStudioCompanionPlugin87.
  ///
  /// In en, this message translates to:
  /// **'Android Studio Companion Plugin (87 KB · Offline 1-Click Install)'**
  String get shellAndroidStudioCompanionPlugin87;

  /// No description provided for @shell1ClickInstallPsiJump.
  ///
  /// In en, this message translates to:
  /// **'1-click install · PSI jump & debug'**
  String get shell1ClickInstallPsiJump;

  /// No description provided for @shellConnected.
  ///
  /// In en, this message translates to:
  /// **'Connected · {ideName}'**
  String shellConnected(Object ideName);

  /// No description provided for @shellAsCompanionPlugin.
  ///
  /// In en, this message translates to:
  /// **'AS Companion Plugin'**
  String get shellAsCompanionPlugin;

  /// No description provided for @shellCrashTimeMachine.
  ///
  /// In en, this message translates to:
  /// **'Crash Time Machine ({length})'**
  String shellCrashTimeMachine(Object length);

  /// No description provided for @shellInspectPsiJump.
  ///
  /// In en, this message translates to:
  /// **'Inspect / PSI Jump'**
  String get shellInspectPsiJump;

  /// No description provided for @shellText.
  ///
  /// In en, this message translates to:
  /// **'; '**
  String get shellText;

  /// No description provided for @shellCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get shellCompleted;

  /// No description provided for @shellFailed.
  ///
  /// In en, this message translates to:
  /// **'{length} failed ({first})'**
  String shellFailed(Object length, Object first);

  /// No description provided for @shellSentFileSToSdcard.
  ///
  /// In en, this message translates to:
  /// **'sent {pushedFiles} file(s) to /sdcard/Download'**
  String shellSentFileSToSdcard(Object pushedFiles);

  /// No description provided for @shellInstalledApkS.
  ///
  /// In en, this message translates to:
  /// **'installed {installedApks} APK(s)'**
  String shellInstalledApkS(Object installedApks);

  /// No description provided for @shellInstallingApk.
  ///
  /// In en, this message translates to:
  /// **'Installing APK ({v0}/{length}): {name}...'**
  String shellInstallingApk(Object v0, Object length, Object name);

  /// No description provided for @shellInstallingSplitApks.
  ///
  /// In en, this message translates to:
  /// **'Installing {length} Split APKs...'**
  String shellInstallingSplitApks(Object length);

  /// No description provided for @shellInstalling.
  ///
  /// In en, this message translates to:
  /// **'Installing {first}...'**
  String shellInstalling(Object first);

  /// No description provided for @shellTransferringSdcardDownload.
  ///
  /// In en, this message translates to:
  /// **'Transferring ({v0}/{length}): {name} -> /sdcard/Download...'**
  String shellTransferringSdcardDownload(Object v0, Object length, Object name);

  /// No description provided for @shellPreparingDroppedFiles.
  ///
  /// In en, this message translates to:
  /// **'Preparing dropped files...'**
  String get shellPreparingDroppedFiles;

  /// No description provided for @shellNoInstallableApksOrUploadable.
  ///
  /// In en, this message translates to:
  /// **'No installable APKs or uploadable files found.'**
  String get shellNoInstallableApksOrUploadable;

  /// No description provided for @shellADragAndDropTransfer.
  ///
  /// In en, this message translates to:
  /// **'A drag-and-drop transfer is already in progress.'**
  String get shellADragAndDropTransfer;

  /// No description provided for @settingsProbeFailed.
  ///
  /// In en, this message translates to:
  /// **'Probe failed'**
  String get settingsProbeFailed;

  /// No description provided for @settingsReScan.
  ///
  /// In en, this message translates to:
  /// **'Re-scan'**
  String get settingsReScan;

  /// No description provided for @settingsRestoreAutoAdb.
  ///
  /// In en, this message translates to:
  /// **'Restore Auto ADB'**
  String get settingsRestoreAutoAdb;

  /// No description provided for @settingsAlignWithAndroidStudioAdb.
  ///
  /// In en, this message translates to:
  /// **'Align with Android Studio ADB'**
  String get settingsAlignWithAndroidStudioAdb;

  /// No description provided for @settingsAndroidStudioSdkAdb.
  ///
  /// In en, this message translates to:
  /// **'Android Studio SDK ADB'**
  String get settingsAndroidStudioSdkAdb;

  /// No description provided for @settingsFscrcpyActiveAdb.
  ///
  /// In en, this message translates to:
  /// **'fScrcpy Active ADB'**
  String get settingsFscrcpyActiveAdb;

  /// No description provided for @settingsPreventsAdbServerVersionMismatch.
  ///
  /// In en, this message translates to:
  /// **'Prevents \"adb server version mismatch; killing...\" from dropping Android Studio debugger, Logcat, and Profiler sessions.'**
  String get settingsPreventsAdbServerVersionMismatch;

  /// No description provided for @settingsAndroidStudioAdbAlignmentGuard.
  ///
  /// In en, this message translates to:
  /// **'Android Studio ADB Alignment Guard'**
  String get settingsAndroidStudioAdbAlignmentGuard;

  /// No description provided for @settingsNotAvailable.
  ///
  /// In en, this message translates to:
  /// **'Not available'**
  String get settingsNotAvailable;

  /// No description provided for @settingsNoLocalAndroidStudioSdk.
  ///
  /// In en, this message translates to:
  /// **'No local Android Studio SDK detected'**
  String get settingsNoLocalAndroidStudioSdk;

  /// No description provided for @settingsScanningAndroidStudioSdk.
  ///
  /// In en, this message translates to:
  /// **'Scanning Android Studio SDK...'**
  String get settingsScanningAndroidStudioSdk;

  /// No description provided for @settingsVersionsMatchDifferentBinaryPath.
  ///
  /// In en, this message translates to:
  /// **'Versions Match (Different Binary Path)'**
  String get settingsVersionsMatchDifferentBinaryPath;

  /// No description provided for @settingsPlatformToolsVersionDiffersRecommended.
  ///
  /// In en, this message translates to:
  /// **'Platform-Tools Version Differs (Recommended to Align)'**
  String get settingsPlatformToolsVersionDiffersRecommended;

  /// No description provided for @settingsProtocolConflictWillKillShared.
  ///
  /// In en, this message translates to:
  /// **'Protocol Conflict (Will Kill Shared ADB Server)'**
  String get settingsProtocolConflictWillKillShared;

  /// No description provided for @settingsAlignedWithAndroidStudioConflict.
  ///
  /// In en, this message translates to:
  /// **'Aligned with Android Studio (Conflict-Free)'**
  String get settingsAlignedWithAndroidStudioConflict;

  /// No description provided for @settingsOneClickInstallGuide.
  ///
  /// In en, this message translates to:
  /// **'One-Click Install Guide'**
  String get settingsOneClickInstallGuide;

  /// No description provided for @settingsManageConnectedIdePlugin.
  ///
  /// In en, this message translates to:
  /// **'Manage Connected IDE & Plugin'**
  String get settingsManageConnectedIdePlugin;

  /// No description provided for @settingsNotConnectedLocalBridgePort.
  ///
  /// In en, this message translates to:
  /// **'Not connected · Local bridge port {port}'**
  String settingsNotConnectedLocalBridgePort(Object port);

  /// No description provided for @settingsLightweight87KbIdeCompanion.
  ///
  /// In en, this message translates to:
  /// **'Lightweight 87 KB IDE companion for multi-project auto-sync, toolbar 1-click high-FPS mirror, Activity/DeepLink gutter launch, PSI jump-to-source, and 1-click Attach Debugger.'**
  String get settingsLightweight87KbIdeCompanion;

  /// No description provided for @settingsAndroidStudioCompanionPlugin.
  ///
  /// In en, this message translates to:
  /// **'Android Studio Companion Plugin'**
  String get settingsAndroidStudioCompanionPlugin;

  /// No description provided for @settingsSaveReProbe.
  ///
  /// In en, this message translates to:
  /// **'Save & Re-probe'**
  String get settingsSaveReProbe;

  /// No description provided for @settingsCustomScrcpyPath.
  ///
  /// In en, this message translates to:
  /// **'Custom scrcpy path'**
  String get settingsCustomScrcpyPath;

  /// No description provided for @settingsCustomAdbPath.
  ///
  /// In en, this message translates to:
  /// **'Custom adb path'**
  String get settingsCustomAdbPath;

  /// No description provided for @settingsLeaveBlankToResolveAutomatically.
  ///
  /// In en, this message translates to:
  /// **'Leave blank to resolve automatically: App Data Dir -> Built-in -> System PATH.'**
  String get settingsLeaveBlankToResolveAutomatically;

  /// No description provided for @settingsExecutablePathOverrides.
  ///
  /// In en, this message translates to:
  /// **'Executable Path Overrides'**
  String get settingsExecutablePathOverrides;

  /// No description provided for @settingsResetDefault5037.
  ///
  /// In en, this message translates to:
  /// **'Reset Default (5037)'**
  String get settingsResetDefault5037;

  /// No description provided for @settingsTestConnection.
  ///
  /// In en, this message translates to:
  /// **'Test Connection'**
  String get settingsTestConnection;

  /// No description provided for @settingsSaveReconnect.
  ///
  /// In en, this message translates to:
  /// **'Save & Reconnect'**
  String get settingsSaveReconnect;

  /// No description provided for @settingsReusesHealthyAdbServersLike.
  ///
  /// In en, this message translates to:
  /// **'Reuses healthy ADB servers (like Android Studio) automatically; only switches to 5038+ when a non-ADB process squats on the port.'**
  String get settingsReusesHealthyAdbServersLike;

  /// No description provided for @settingsAutoSwitchToAFree.
  ///
  /// In en, this message translates to:
  /// **'Auto-switch to a free port if local port is occupied'**
  String get settingsAutoSwitchToAFree;

  /// No description provided for @settingsAdbServerPort165535.
  ///
  /// In en, this message translates to:
  /// **'ADB Server Port (1-65535)'**
  String get settingsAdbServerPort165535;

  /// No description provided for @settingsAdbServerHostOptional.
  ///
  /// In en, this message translates to:
  /// **'ADB Server Host (optional)'**
  String get settingsAdbServerHostOptional;

  /// No description provided for @settingsActiveEndpoint.
  ///
  /// In en, this message translates to:
  /// **'Active endpoint: {address} ({source})'**
  String settingsActiveEndpoint(Object address, Object source);

  /// No description provided for @settingsLeaveBlankToInheritAndroid.
  ///
  /// In en, this message translates to:
  /// **'Leave blank to inherit ANDROID_ADB_SERVER_PORT (or default 127.0.0.1:5037). Automatically propagated to adb CLI, scrcpy mirroring, and screen recording.'**
  String get settingsLeaveBlankToInheritAndroid;

  /// No description provided for @settingsAdbServerHostPort.
  ///
  /// In en, this message translates to:
  /// **'ADB Server Host & Port'**
  String get settingsAdbServerHostPort;

  /// No description provided for @settingsSyncClipboard.
  ///
  /// In en, this message translates to:
  /// **'Sync Clipboard'**
  String get settingsSyncClipboard;

  /// No description provided for @settingsNotifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get settingsNotifications;

  /// No description provided for @settingsVolume.
  ///
  /// In en, this message translates to:
  /// **'Volume + / -'**
  String get settingsVolume;

  /// No description provided for @settingsToggleFullscreen.
  ///
  /// In en, this message translates to:
  /// **'Toggle Fullscreen'**
  String get settingsToggleFullscreen;

  /// No description provided for @settingsWakePhoneScreen.
  ///
  /// In en, this message translates to:
  /// **'Wake Phone Screen'**
  String get settingsWakePhoneScreen;

  /// No description provided for @settingsPhoneScreenOff.
  ///
  /// In en, this message translates to:
  /// **'Phone Screen Off'**
  String get settingsPhoneScreenOff;

  /// No description provided for @settingsRecents.
  ///
  /// In en, this message translates to:
  /// **'Recents'**
  String get settingsRecents;

  /// No description provided for @settingsRecentsAppSwitch.
  ///
  /// In en, this message translates to:
  /// **'Recents / App Switch'**
  String get settingsRecentsAppSwitch;

  /// No description provided for @settingsShiftSide4.
  ///
  /// In en, this message translates to:
  /// **'Shift + Side 4'**
  String get settingsShiftSide4;

  /// No description provided for @settingsHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get settingsHome;

  /// No description provided for @settingsShiftMiddleClick.
  ///
  /// In en, this message translates to:
  /// **'Shift + Middle Click'**
  String get settingsShiftMiddleClick;

  /// No description provided for @settingsBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get settingsBack;

  /// No description provided for @settingsShiftRightClick.
  ///
  /// In en, this message translates to:
  /// **'Shift + Right Click'**
  String get settingsShiftRightClick;

  /// No description provided for @settingsForwardDirectlyToAndroidApp.
  ///
  /// In en, this message translates to:
  /// **'Forward directly to Android app/game'**
  String get settingsForwardDirectlyToAndroidApp;

  /// No description provided for @settingsRightMiddleClick.
  ///
  /// In en, this message translates to:
  /// **'Right / Middle Click'**
  String get settingsRightMiddleClick;

  /// No description provided for @settingsExpandNotifications.
  ///
  /// In en, this message translates to:
  /// **'Expand Notifications'**
  String get settingsExpandNotifications;

  /// No description provided for @settingsShiftMiddleSide5.
  ///
  /// In en, this message translates to:
  /// **'Shift + Middle / Side 5'**
  String get settingsShiftMiddleSide5;

  /// No description provided for @settingsShiftRightSide4.
  ///
  /// In en, this message translates to:
  /// **'Shift + Right / Side 4'**
  String get settingsShiftRightSide4;

  /// No description provided for @settingsRecentsAppSwitch2.
  ///
  /// In en, this message translates to:
  /// **'Recents / App Switch'**
  String get settingsRecentsAppSwitch2;

  /// No description provided for @settingsMiddleClick.
  ///
  /// In en, this message translates to:
  /// **'Middle Click'**
  String get settingsMiddleClick;

  /// No description provided for @settingsBackOrWakeScreen.
  ///
  /// In en, this message translates to:
  /// **'Back (or wake screen)'**
  String get settingsBackOrWakeScreen;

  /// No description provided for @settingsRightClick.
  ///
  /// In en, this message translates to:
  /// **'Right Click'**
  String get settingsRightClick;

  /// No description provided for @settingsSavesIntoTimemachineDevicePackage.
  ///
  /// In en, this message translates to:
  /// **'Saves into timemachine_<Device>_<Package>_<Time>/ inside the capture folder above'**
  String get settingsSavesIntoTimemachineDevicePackage;

  /// No description provided for @settingsWindowsSupportsUniversalCfDib.
  ///
  /// In en, this message translates to:
  /// **'Windows supports universal CF_DIB + lossless PNG paste'**
  String get settingsWindowsSupportsUniversalCfDib;

  /// No description provided for @settingsSavePath.
  ///
  /// In en, this message translates to:
  /// **'Save Path'**
  String get settingsSavePath;

  /// No description provided for @settingsHandingOffToUpdaterRestarting.
  ///
  /// In en, this message translates to:
  /// **'Handing off to updater & restarting...'**
  String get settingsHandingOffToUpdaterRestarting;

  /// No description provided for @settingsExtractingIntoIsolatedStagingDirectory.
  ///
  /// In en, this message translates to:
  /// **'Extracting into isolated staging directory...'**
  String get settingsExtractingIntoIsolatedStagingDirectory;

  /// No description provided for @settingsVerifyingSha256Checksum.
  ///
  /// In en, this message translates to:
  /// **'Verifying SHA-256 checksum...'**
  String get settingsVerifyingSha256Checksum;

  /// No description provided for @settingsDownloadingMb.
  ///
  /// In en, this message translates to:
  /// **'Downloading... {rxMb} / {totalMb} MB ({pct}%)'**
  String settingsDownloadingMb(Object rxMb, Object totalMb, Object pct);

  /// No description provided for @settingsViewReleaseNotesOnGithub.
  ///
  /// In en, this message translates to:
  /// **'View Release Notes on GitHub'**
  String get settingsViewReleaseNotesOnGithub;

  /// No description provided for @settingsDownloadUpdate.
  ///
  /// In en, this message translates to:
  /// **'Download Update'**
  String get settingsDownloadUpdate;

  /// No description provided for @settingsRestartUpdate.
  ///
  /// In en, this message translates to:
  /// **'Restart & Update'**
  String get settingsRestartUpdate;

  /// No description provided for @settingsCheckForUpdates.
  ///
  /// In en, this message translates to:
  /// **'Check for Updates'**
  String get settingsCheckForUpdates;

  /// No description provided for @settingsReceiveEarlyAccessToBeta.
  ///
  /// In en, this message translates to:
  /// **'Receive early access to -beta and -rc tags published on GitHub Releases.'**
  String get settingsReceiveEarlyAccessToBeta;

  /// No description provided for @settingsIncludeBetaPreReleaseBuilds.
  ///
  /// In en, this message translates to:
  /// **'Include Beta / Pre-release builds'**
  String get settingsIncludeBetaPreReleaseBuilds;

  /// No description provided for @settingsCheckForUpdatesAutomaticallyOn.
  ///
  /// In en, this message translates to:
  /// **'Check for updates automatically on startup'**
  String get settingsCheckForUpdatesAutomaticallyOn;

  /// No description provided for @settingsAlreadyUpToDate.
  ///
  /// In en, this message translates to:
  /// **'Already up to date'**
  String get settingsAlreadyUpToDate;

  /// No description provided for @settingsCurrent.
  ///
  /// In en, this message translates to:
  /// **'Current: {display} · {modeBadge}'**
  String settingsCurrent(Object display, Object modeBadge);

  /// No description provided for @settingsDownloadsTheVerifiedPortableRelease.
  ///
  /// In en, this message translates to:
  /// **'Downloads the verified portable release archive with SHA-256 check, swaps files in-place on restart (preserving portable.flag & portable_data/), and rolls back automatically on error.'**
  String get settingsDownloadsTheVerifiedPortableRelease;

  /// No description provided for @settingsAppAutoUpdateInstallFree.
  ///
  /// In en, this message translates to:
  /// **'App Auto-Update (Install-Free)'**
  String get settingsAppAutoUpdateInstallFree;

  /// No description provided for @settingsReadOnlyDirFallback.
  ///
  /// In en, this message translates to:
  /// **'Read-Only Dir Fallback'**
  String get settingsReadOnlyDirFallback;

  /// No description provided for @settingsInstallFreeInPlaceSwap.
  ///
  /// In en, this message translates to:
  /// **'Install-Free In-Place Swap'**
  String get settingsInstallFreeInPlaceSwap;

  /// No description provided for @settingsCannotReachAdbServerAt.
  ///
  /// In en, this message translates to:
  /// **'Cannot reach ADB Server at {address}: {e}'**
  String settingsCannotReachAdbServerAt(Object address, Object e);

  /// No description provided for @settingsConnectedToAdbServerAt.
  ///
  /// In en, this message translates to:
  /// **'Connected to ADB Server at {address} (protocol v{version})'**
  String settingsConnectedToAdbServerAt(Object address, Object version);

  /// No description provided for @settingsInvalidPortNumber165535.
  ///
  /// In en, this message translates to:
  /// **'Invalid port number (1-65535).'**
  String get settingsInvalidPortNumber165535;

  /// No description provided for @settingsAdbServerEndpointSavedReconnecting.
  ///
  /// In en, this message translates to:
  /// **'ADB Server endpoint saved ({address}), reconnecting...'**
  String settingsAdbServerEndpointSavedReconnecting(Object address);

  /// No description provided for @settingsInvalidPortNumberPleaseEnter.
  ///
  /// In en, this message translates to:
  /// **'Invalid port number. Please enter an integer between 1 and 65535.'**
  String get settingsInvalidPortNumberPleaseEnter;

  /// No description provided for @settingsRestoredAutomaticAdbResolution.
  ///
  /// In en, this message translates to:
  /// **'Restored automatic ADB resolution.'**
  String get settingsRestoredAutomaticAdbResolution;

  /// No description provided for @settingsAlignedWithAndroidStudioAdb.
  ///
  /// In en, this message translates to:
  /// **'Aligned with Android Studio ADB: {studioAdbPath}'**
  String settingsAlignedWithAndroidStudioAdb(Object studioAdbPath);

  /// No description provided for @toolsPressEnterAutomaticallyAfterInput.
  ///
  /// In en, this message translates to:
  /// **'Press Enter automatically after input'**
  String get toolsPressEnterAutomaticallyAfterInput;

  /// No description provided for @toolsMaskValueInListClick.
  ///
  /// In en, this message translates to:
  /// **'Mask value in list (click eye icon to reveal)'**
  String get toolsMaskValueInListClick;

  /// No description provided for @toolsPasswordOptionalEnablesOneClick.
  ///
  /// In en, this message translates to:
  /// **'Password (optional, enables one-click Account -> Tab -> Password)'**
  String get toolsPasswordOptionalEnablesOneClick;

  /// No description provided for @toolsSupportsAsciiChineseEmojiAnd.
  ///
  /// In en, this message translates to:
  /// **'Supports ASCII, Chinese, Emoji, and multi-line text'**
  String get toolsSupportsAsciiChineseEmojiAnd;

  /// No description provided for @toolsTextContent.
  ///
  /// In en, this message translates to:
  /// **'Text Content'**
  String get toolsTextContent;

  /// No description provided for @toolsAccountPhoneEmail.
  ///
  /// In en, this message translates to:
  /// **'Account / Phone / Email'**
  String get toolsAccountPhoneEmail;

  /// No description provided for @toolsEGChineseAddressJson.
  ///
  /// In en, this message translates to:
  /// **'e.g. Chinese Address / JSON Payload'**
  String get toolsEGChineseAddressJson;

  /// No description provided for @toolsEGQaMainAccount.
  ///
  /// In en, this message translates to:
  /// **'e.g. QA Main Account'**
  String get toolsEGQaMainAccount;

  /// No description provided for @toolsTemplateName.
  ///
  /// In en, this message translates to:
  /// **'Template Name'**
  String get toolsTemplateName;

  /// No description provided for @toolsEditTemplate.
  ///
  /// In en, this message translates to:
  /// **'Edit Template'**
  String get toolsEditTemplate;

  /// No description provided for @toolsAddTestTextAccount.
  ///
  /// In en, this message translates to:
  /// **'Add Test Text / Account'**
  String get toolsAddTestTextAccount;

  /// No description provided for @toolsAdbShellCommand.
  ///
  /// In en, this message translates to:
  /// **'ADB Shell Command'**
  String get toolsAdbShellCommand;

  /// No description provided for @toolsEGClearAppCache.
  ///
  /// In en, this message translates to:
  /// **'e.g. Clear App Cache'**
  String get toolsEGClearAppCache;

  /// No description provided for @toolsSnippetName.
  ///
  /// In en, this message translates to:
  /// **'Snippet Name'**
  String get toolsSnippetName;

  /// No description provided for @toolsSaveShellSnippet.
  ///
  /// In en, this message translates to:
  /// **'Save Shell Snippet'**
  String get toolsSaveShellSnippet;

  /// No description provided for @toolsDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get toolsDelete;

  /// No description provided for @toolsEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get toolsEdit;

  /// No description provided for @toolsCopiedToClipboard.
  ///
  /// In en, this message translates to:
  /// **'Copied to clipboard'**
  String get toolsCopiedToClipboard;

  /// No description provided for @toolsCopyToPcClipboard.
  ///
  /// In en, this message translates to:
  /// **'Copy to PC Clipboard'**
  String get toolsCopyToPcClipboard;

  /// No description provided for @toolsReveal.
  ///
  /// In en, this message translates to:
  /// **'Reveal'**
  String get toolsReveal;

  /// No description provided for @toolsHide.
  ///
  /// In en, this message translates to:
  /// **'Hide'**
  String get toolsHide;

  /// No description provided for @toolsInput.
  ///
  /// In en, this message translates to:
  /// **'Input'**
  String get toolsInput;

  /// No description provided for @toolsPass.
  ///
  /// In en, this message translates to:
  /// **'Pass'**
  String get toolsPass;

  /// No description provided for @toolsUser.
  ///
  /// In en, this message translates to:
  /// **'User'**
  String get toolsUser;

  /// No description provided for @toolsFillBoth.
  ///
  /// In en, this message translates to:
  /// **'Fill Both'**
  String get toolsFillBoth;

  /// No description provided for @toolsChineseText.
  ///
  /// In en, this message translates to:
  /// **'Chinese Text'**
  String get toolsChineseText;

  /// No description provided for @toolsOtp884888.
  ///
  /// In en, this message translates to:
  /// **'OTP 884888'**
  String get toolsOtp884888;

  /// No description provided for @toolsQuickSamples.
  ///
  /// In en, this message translates to:
  /// **'Quick Samples:'**
  String get toolsQuickSamples;

  /// No description provided for @toolsNoTemplatesInThisCategory.
  ///
  /// In en, this message translates to:
  /// **'No templates in this category.'**
  String get toolsNoTemplatesInThisCategory;

  /// No description provided for @toolsAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get toolsAll;

  /// No description provided for @toolsTipStartMirroringForAutomatic.
  ///
  /// In en, this message translates to:
  /// **'Tip: Start mirroring for automatic Chinese/Emoji paste'**
  String get toolsTipStartMirroringForAutomatic;

  /// No description provided for @toolsSaveAsTemplate.
  ///
  /// In en, this message translates to:
  /// **'Save as Template'**
  String get toolsSaveAsTemplate;

  /// No description provided for @toolsClearPhoneField.
  ///
  /// In en, this message translates to:
  /// **'Clear Phone Field'**
  String get toolsClearPhoneField;

  /// No description provided for @toolsAutoEnter.
  ///
  /// In en, this message translates to:
  /// **'Auto Enter'**
  String get toolsAutoEnter;

  /// No description provided for @toolsSend.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get toolsSend;

  /// No description provided for @toolsTestAccountPhoneChineseText.
  ///
  /// In en, this message translates to:
  /// **'Test account, phone, Chinese text, JSON, or URL...'**
  String get toolsTestAccountPhoneChineseText;

  /// No description provided for @toolsInstantInputTypeSendTo.
  ///
  /// In en, this message translates to:
  /// **'Instant Input (type & send to focused phone field)'**
  String get toolsInstantInputTypeSendTo;

  /// No description provided for @toolsAddTemplate.
  ///
  /// In en, this message translates to:
  /// **'Add Template'**
  String get toolsAddTemplate;

  /// No description provided for @toolsTypeAsciiPasswordsDirectlyEven.
  ///
  /// In en, this message translates to:
  /// **'Type ASCII/passwords directly (even in paste-blocked fields) or auto-paste Chinese/Emoji via active mirroring clipboard.'**
  String get toolsTypeAsciiPasswordsDirectlyEven;

  /// No description provided for @toolsQuickTestTextAccountLibrary.
  ///
  /// In en, this message translates to:
  /// **'Quick Test Text & Account Library'**
  String get toolsQuickTestTextAccountLibrary;

  /// No description provided for @toolsOutputCopied.
  ///
  /// In en, this message translates to:
  /// **'Output copied'**
  String get toolsOutputCopied;

  /// No description provided for @toolsCopyOutput.
  ///
  /// In en, this message translates to:
  /// **'Copy Output'**
  String get toolsCopyOutput;

  /// No description provided for @toolsOutput.
  ///
  /// In en, this message translates to:
  /// **'Output'**
  String get toolsOutput;

  /// No description provided for @toolsRun.
  ///
  /// In en, this message translates to:
  /// **'Run'**
  String get toolsRun;

  /// No description provided for @toolsSaveSnippet.
  ///
  /// In en, this message translates to:
  /// **'Save Snippet'**
  String get toolsSaveSnippet;

  /// No description provided for @toolsExecuteShellCommandsDirectlyOver.
  ///
  /// In en, this message translates to:
  /// **'Execute shell commands directly over ADB 5037 and save reusable snippets.'**
  String get toolsExecuteShellCommandsDirectlyOver;

  /// No description provided for @toolsAdbShellCustomSnippets.
  ///
  /// In en, this message translates to:
  /// **'ADB Shell & Custom Snippets'**
  String get toolsAdbShellCustomSnippets;

  /// No description provided for @toolsLaunch.
  ///
  /// In en, this message translates to:
  /// **'Launch'**
  String get toolsLaunch;

  /// No description provided for @toolsDispatchCustomSchemeOrHttps.
  ///
  /// In en, this message translates to:
  /// **'Dispatch custom scheme or HTTPS App Links directly to the phone.'**
  String get toolsDispatchCustomSchemeOrHttps;

  /// No description provided for @toolsDeeplinkIntentLauncher.
  ///
  /// In en, this message translates to:
  /// **'DeepLink / Intent Launcher'**
  String get toolsDeeplinkIntentLauncher;

  /// No description provided for @toolsAutoClearManagedDeviceProxies.
  ///
  /// In en, this message translates to:
  /// **'Auto-clear managed device proxies when fScrcpy exits'**
  String get toolsAutoClearManagedDeviceProxies;

  /// No description provided for @toolsClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get toolsClear;

  /// No description provided for @toolsApply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get toolsApply;

  /// No description provided for @toolsPort.
  ///
  /// In en, this message translates to:
  /// **'Port'**
  String get toolsPort;

  /// No description provided for @toolsProxyHostIp.
  ///
  /// In en, this message translates to:
  /// **'Proxy Host IP'**
  String get toolsProxyHostIp;

  /// No description provided for @toolsPortPresets.
  ///
  /// In en, this message translates to:
  /// **'Port Presets:'**
  String get toolsPortPresets;

  /// No description provided for @toolsHostLanIp.
  ///
  /// In en, this message translates to:
  /// **'Host LAN IP:'**
  String get toolsHostLanIp;

  /// No description provided for @toolsDirect.
  ///
  /// In en, this message translates to:
  /// **'Direct'**
  String get toolsDirect;

  /// No description provided for @toolsActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get toolsActive;

  /// No description provided for @toolsSetsDeviceGlobalHttpProxy.
  ///
  /// In en, this message translates to:
  /// **'Sets device global HTTP proxy with host LAN IP detection and optional auto-clear on app exit.'**
  String get toolsSetsDeviceGlobalHttpProxy;

  /// No description provided for @toolsSafeHttpCaptureProxy.
  ///
  /// In en, this message translates to:
  /// **'Safe HTTP Capture Proxy'**
  String get toolsSafeHttpCaptureProxy;

  /// No description provided for @toolsAnimation.
  ///
  /// In en, this message translates to:
  /// **'Animation:'**
  String get toolsAnimation;

  /// No description provided for @toolsAuto.
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get toolsAuto;

  /// No description provided for @toolsDarkMode.
  ///
  /// In en, this message translates to:
  /// **'Dark Mode:'**
  String get toolsDarkMode;

  /// No description provided for @toolsKillForegroundStateRestoreTest.
  ///
  /// In en, this message translates to:
  /// **'Kill Foreground (State Restore Test)'**
  String get toolsKillForegroundStateRestoreTest;

  /// No description provided for @toolsForceRtlLayout.
  ///
  /// In en, this message translates to:
  /// **'Force RTL Layout'**
  String get toolsForceRtlLayout;

  /// No description provided for @toolsShowTouches.
  ///
  /// In en, this message translates to:
  /// **'Show Touches'**
  String get toolsShowTouches;

  /// No description provided for @toolsPointerLocation.
  ///
  /// In en, this message translates to:
  /// **'Pointer Location'**
  String get toolsPointerLocation;

  /// No description provided for @toolsGpuOverdraw.
  ///
  /// In en, this message translates to:
  /// **'GPU Overdraw'**
  String get toolsGpuOverdraw;

  /// No description provided for @toolsLayoutBounds.
  ///
  /// In en, this message translates to:
  /// **'Layout Bounds'**
  String get toolsLayoutBounds;

  /// No description provided for @toolsOneClickUiDebuggingLifecycle.
  ///
  /// In en, this message translates to:
  /// **'One-click UI debugging & lifecycle testing over ADB 5037.'**
  String get toolsOneClickUiDebuggingLifecycle;

  /// No description provided for @toolsDeveloperOptionsQuickMatrix.
  ///
  /// In en, this message translates to:
  /// **'Developer Options Quick Matrix'**
  String get toolsDeveloperOptionsQuickMatrix;

  /// No description provided for @toolsRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get toolsRefresh;

  /// No description provided for @toolsCopyActivity.
  ///
  /// In en, this message translates to:
  /// **'Copy Activity'**
  String get toolsCopyActivity;

  /// No description provided for @toolsAttach.
  ///
  /// In en, this message translates to:
  /// **'Attach'**
  String get toolsAttach;

  /// No description provided for @toolsAttachAndroidStudioDebuggerTo.
  ///
  /// In en, this message translates to:
  /// **'Attach Android Studio debugger to {foregroundPackage}'**
  String toolsAttachAndroidStudioDebuggerTo(Object foregroundPackage);

  /// No description provided for @toolsOpenInAs.
  ///
  /// In en, this message translates to:
  /// **'Open in AS'**
  String get toolsOpenInAs;

  /// No description provided for @toolsOpenForegroundActivityViaAndroid.
  ///
  /// In en, this message translates to:
  /// **'Open foreground Activity via Android Studio PSI index'**
  String get toolsOpenForegroundActivityViaAndroid;

  /// No description provided for @toolsUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get toolsUnknown;

  /// No description provided for @toolsForeground.
  ///
  /// In en, this message translates to:
  /// **'Foreground: '**
  String get toolsForeground;

  /// No description provided for @toolsDeviceIsNotReady.
  ///
  /// In en, this message translates to:
  /// **'Device is not ready ({label}).'**
  String toolsDeviceIsNotReady(Object label);

  /// No description provided for @toolsAttachDebuggerFailed.
  ///
  /// In en, this message translates to:
  /// **'Attach Debugger failed'**
  String get toolsAttachDebuggerFailed;

  /// No description provided for @toolsAttachedAndroidStudioDebuggerTo.
  ///
  /// In en, this message translates to:
  /// **'Attached Android Studio debugger to {pkg}'**
  String toolsAttachedAndroidStudioDebuggerTo(Object pkg);

  /// No description provided for @toolsFailedToOpenInIde.
  ///
  /// In en, this message translates to:
  /// **'Failed to open in IDE'**
  String get toolsFailedToOpenInIde;

  /// No description provided for @toolsUrl.
  ///
  /// In en, this message translates to:
  /// **'URL'**
  String get toolsUrl;

  /// No description provided for @toolsCodeToken.
  ///
  /// In en, this message translates to:
  /// **'Code / Token'**
  String get toolsCodeToken;

  /// No description provided for @toolsText.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get toolsText;

  /// No description provided for @toolsAccount.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get toolsAccount;

  /// No description provided for @toolsSentSelectAllDeleteTo.
  ///
  /// In en, this message translates to:
  /// **'Sent select-all & delete to focused input'**
  String get toolsSentSelectAllDeleteTo;

  /// No description provided for @toolsCopiedToPcClipboardStart.
  ///
  /// In en, this message translates to:
  /// **'Copied to PC clipboard. Start mirroring to auto-paste Unicode credentials.'**
  String get toolsCopiedToPcClipboardStart;

  /// No description provided for @toolsFilledCredentialsAccountTabPassword.
  ///
  /// In en, this message translates to:
  /// **'Filled credentials \"{name}\" (Account -> Tab -> Password)'**
  String toolsFilledCredentialsAccountTabPassword(Object name);

  /// No description provided for @toolsCopiedToPcClipboardUnicode.
  ///
  /// In en, this message translates to:
  /// **'Copied {tag} to PC clipboard (Unicode needs active mirroring to auto-paste; start mirroring or press Ctrl+V in mirror window)'**
  String toolsCopiedToPcClipboardUnicode(Object tag);

  /// No description provided for @toolsSyncedViaActiveMirroringPasted.
  ///
  /// In en, this message translates to:
  /// **'Synced via active mirroring & pasted {tag}'**
  String toolsSyncedViaActiveMirroringPasted(Object tag);

  /// No description provided for @toolsPastedViaAndroidClipboard.
  ///
  /// In en, this message translates to:
  /// **'Pasted {tag} via Android clipboard'**
  String toolsPastedViaAndroidClipboard(Object tag);

  /// No description provided for @toolsSentViaDirectAdbInput.
  ///
  /// In en, this message translates to:
  /// **'Sent {tag} via direct ADB input'**
  String toolsSentViaDirectAdbInput(Object tag);

  /// No description provided for @toolsSentToBackgroundKilledProcess.
  ///
  /// In en, this message translates to:
  /// **'Sent {pkg} to background & killed process. Reopen from Recents to test restore.'**
  String toolsSentToBackgroundKilledProcess(Object pkg);

  /// No description provided for @toolsNoForegroundPackageDetectedRefresh.
  ///
  /// In en, this message translates to:
  /// **'No foreground package detected. Refresh first.'**
  String get toolsNoForegroundPackageDetectedRefresh;

  /// No description provided for @toolsDeeplinkDispatched.
  ///
  /// In en, this message translates to:
  /// **'DeepLink dispatched'**
  String get toolsDeeplinkDispatched;

  /// No description provided for @toolsHttpProxyClearedDirectConnection.
  ///
  /// In en, this message translates to:
  /// **'HTTP proxy cleared (direct connection)'**
  String get toolsHttpProxyClearedDirectConnection;

  /// No description provided for @toolsHttpProxyApplied.
  ///
  /// In en, this message translates to:
  /// **'HTTP proxy applied: {endpoint}'**
  String toolsHttpProxyApplied(Object endpoint);

  /// No description provided for @toolsPleaseEnterAValidProxy.
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid proxy host and port (1-65535).'**
  String get toolsPleaseEnterAValidProxy;

  /// No description provided for @appsInternalDir.
  ///
  /// In en, this message translates to:
  /// **'Internal Dir'**
  String get appsInternalDir;

  /// No description provided for @appsExternalDir.
  ///
  /// In en, this message translates to:
  /// **'External Dir'**
  String get appsExternalDir;

  /// No description provided for @appsLoadingPackageMetadata.
  ///
  /// In en, this message translates to:
  /// **'Loading package metadata...'**
  String get appsLoadingPackageMetadata;

  /// No description provided for @appsAllGrantedPermissions.
  ///
  /// In en, this message translates to:
  /// **'All Granted Permissions ({length})'**
  String appsAllGrantedPermissions(Object length);

  /// No description provided for @appsSystemFixed.
  ///
  /// In en, this message translates to:
  /// **'System Fixed'**
  String get appsSystemFixed;

  /// No description provided for @appsRevokeAll.
  ///
  /// In en, this message translates to:
  /// **'Revoke All'**
  String get appsRevokeAll;

  /// No description provided for @appsGrantAll.
  ///
  /// In en, this message translates to:
  /// **'Grant All'**
  String get appsGrantAll;

  /// No description provided for @appsRuntimePermissions.
  ///
  /// In en, this message translates to:
  /// **'Runtime Permissions ({length}/{length1})'**
  String appsRuntimePermissions(Object length, Object length1);

  /// No description provided for @appsSupportsSingleApkSplitApks.
  ///
  /// In en, this message translates to:
  /// **'Supports single APK, Split APKs, and batch installation.'**
  String get appsSupportsSingleApkSplitApks;

  /// No description provided for @appsDropToInstallApkS.
  ///
  /// In en, this message translates to:
  /// **'Drop to install {apkCount} APK(s) + {directoryCount} folder(s)'**
  String appsDropToInstallApkS(Object apkCount, Object directoryCount);

  /// No description provided for @appsAutomaticallyDiscoversApkFilesInside.
  ///
  /// In en, this message translates to:
  /// **'Automatically discovers .apk files inside the dropped folder(s).'**
  String get appsAutomaticallyDiscoversApkFilesInside;

  /// No description provided for @appsAutoDetectsSplitApksVs.
  ///
  /// In en, this message translates to:
  /// **'Auto-detects Split APKs vs batch sequential install.'**
  String get appsAutoDetectsSplitApksVs;

  /// No description provided for @appsInstallsImmediatelyWithOverwriteDowngrade.
  ///
  /// In en, this message translates to:
  /// **'Installs immediately with overwrite & downgrade (-r -d).'**
  String get appsInstallsImmediatelyWithOverwriteDowngrade;

  /// No description provided for @appsNonApkFileSWill.
  ///
  /// In en, this message translates to:
  /// **'{otherCount} non-APK file(s) will be ignored automatically.'**
  String appsNonApkFileSWill(Object otherCount);

  /// No description provided for @appsSupportsSingleApkSplitApks2.
  ///
  /// In en, this message translates to:
  /// **'Supports single APK, Split APKs, batch APKs, or APK folders.'**
  String get appsSupportsSingleApkSplitApks2;

  /// No description provided for @appsDropToInstallApk.
  ///
  /// In en, this message translates to:
  /// **'Drop to install APK'**
  String get appsDropToInstallApk;

  /// No description provided for @appsDropApkFileSOr.
  ///
  /// In en, this message translates to:
  /// **'Drop .apk file(s) or a folder containing .apk files.'**
  String get appsDropApkFileSOr;

  /// No description provided for @appsUnsupportedFileType.
  ///
  /// In en, this message translates to:
  /// **'Unsupported file type'**
  String get appsUnsupportedFileType;

  /// No description provided for @appsWaitForTheActiveInstall.
  ///
  /// In en, this message translates to:
  /// **'Wait for the active install to finish before dropping new files.'**
  String get appsWaitForTheActiveInstall;

  /// No description provided for @appsInstallationInProgress.
  ///
  /// In en, this message translates to:
  /// **'Installation in progress'**
  String get appsInstallationInProgress;

  /// No description provided for @appsNoMatchingPackages.
  ///
  /// In en, this message translates to:
  /// **'No matching packages'**
  String get appsNoMatchingPackages;

  /// No description provided for @appsClearData.
  ///
  /// In en, this message translates to:
  /// **'Clear Data'**
  String get appsClearData;

  /// No description provided for @appsForceStop.
  ///
  /// In en, this message translates to:
  /// **'Force Stop'**
  String get appsForceStop;

  /// No description provided for @appsBrowse.
  ///
  /// In en, this message translates to:
  /// **'Browse...'**
  String get appsBrowse;

  /// No description provided for @appsDragDropApkFilesSplit.
  ///
  /// In en, this message translates to:
  /// **'Drag & drop .apk files, Split APKs, or an APK folder anywhere here to install'**
  String get appsDragDropApkFilesSplit;

  /// No description provided for @appsRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get appsRefresh;

  /// No description provided for @appsInstallApk.
  ///
  /// In en, this message translates to:
  /// **'Install APK'**
  String get appsInstallApk;

  /// No description provided for @appsPickOrDragAndDrop.
  ///
  /// In en, this message translates to:
  /// **'Pick or drag-and-drop .apk / Split APKs anywhere onto this tab'**
  String get appsPickOrDragAndDrop;

  /// No description provided for @appsGridView.
  ///
  /// In en, this message translates to:
  /// **'Grid view'**
  String get appsGridView;

  /// No description provided for @appsListView.
  ///
  /// In en, this message translates to:
  /// **'List view'**
  String get appsListView;

  /// No description provided for @appsSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get appsSystem;

  /// No description provided for @appsUser.
  ///
  /// In en, this message translates to:
  /// **'User'**
  String get appsUser;

  /// No description provided for @appsSearchAppNamePackageOr.
  ///
  /// In en, this message translates to:
  /// **'Search app name, package or APK path ({length}/{length1})...'**
  String appsSearchAppNamePackageOr(Object length, Object length1);

  /// No description provided for @appsDeviceIsNotReady.
  ///
  /// In en, this message translates to:
  /// **'Device is not ready ({label}).'**
  String appsDeviceIsNotReady(Object label);

  /// No description provided for @appsUninstall.
  ///
  /// In en, this message translates to:
  /// **'Uninstall'**
  String get appsUninstall;

  /// No description provided for @appsClearData2.
  ///
  /// In en, this message translates to:
  /// **'Clear Data'**
  String get appsClearData2;

  /// No description provided for @appsCopyPackage.
  ///
  /// In en, this message translates to:
  /// **'Copy Package'**
  String get appsCopyPackage;

  /// No description provided for @appsInternalDirDebugRoot.
  ///
  /// In en, this message translates to:
  /// **'Internal Dir (Debug/Root)'**
  String get appsInternalDirDebugRoot;

  /// No description provided for @appsExternalDataDir.
  ///
  /// In en, this message translates to:
  /// **'External Data Dir'**
  String get appsExternalDataDir;

  /// No description provided for @appsCopied.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get appsCopied;

  /// No description provided for @appsMoreActions.
  ///
  /// In en, this message translates to:
  /// **'More actions'**
  String get appsMoreActions;

  /// No description provided for @appsPackageInfo.
  ///
  /// In en, this message translates to:
  /// **'Package Info'**
  String get appsPackageInfo;

  /// No description provided for @appsExportApk.
  ///
  /// In en, this message translates to:
  /// **'Export APK'**
  String get appsExportApk;

  /// No description provided for @appsForceStop2.
  ///
  /// In en, this message translates to:
  /// **'Force Stop'**
  String get appsForceStop2;

  /// No description provided for @appsLaunchApp.
  ///
  /// In en, this message translates to:
  /// **'Launch App'**
  String get appsLaunchApp;

  /// No description provided for @appsUser2.
  ///
  /// In en, this message translates to:
  /// **'User'**
  String get appsUser2;

  /// No description provided for @appsSystem2.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get appsSystem2;

  /// No description provided for @appsTop.
  ///
  /// In en, this message translates to:
  /// **'TOP'**
  String get appsTop;

  /// No description provided for @appsUninstall2.
  ///
  /// In en, this message translates to:
  /// **'Uninstall'**
  String get appsUninstall2;

  /// No description provided for @appsInternalDataDirDebugRoot.
  ///
  /// In en, this message translates to:
  /// **'Internal Data Dir (Debug / Root)'**
  String get appsInternalDataDirDebugRoot;

  /// No description provided for @appsExternalDataDir2.
  ///
  /// In en, this message translates to:
  /// **'External Data Dir'**
  String get appsExternalDataDir2;

  /// No description provided for @appsOpenAppDirectory.
  ///
  /// In en, this message translates to:
  /// **'Open App Directory'**
  String get appsOpenAppDirectory;

  /// No description provided for @appsForceStopped.
  ///
  /// In en, this message translates to:
  /// **'Force-stopped {pkg}'**
  String appsForceStopped(Object pkg);

  /// No description provided for @appsLaunched.
  ///
  /// In en, this message translates to:
  /// **'Launched {pkg}'**
  String appsLaunched(Object pkg);

  /// No description provided for @appsUninstalled.
  ///
  /// In en, this message translates to:
  /// **'Uninstalled {pkg}'**
  String appsUninstalled(Object pkg);

  /// No description provided for @appsUninstall3.
  ///
  /// In en, this message translates to:
  /// **'Uninstall'**
  String get appsUninstall3;

  /// No description provided for @appsUninstallFrom.
  ///
  /// In en, this message translates to:
  /// **'Uninstall \"{pkg}\" from {displayName}?'**
  String appsUninstallFrom(Object pkg, Object displayName);

  /// No description provided for @appsUninstallApp.
  ///
  /// In en, this message translates to:
  /// **'Uninstall App'**
  String get appsUninstallApp;

  /// No description provided for @appsClearedDataFor.
  ///
  /// In en, this message translates to:
  /// **'Cleared data for {pkg}'**
  String appsClearedDataFor(Object pkg);

  /// No description provided for @appsClearData3.
  ///
  /// In en, this message translates to:
  /// **'Clear Data'**
  String get appsClearData3;

  /// No description provided for @appsClearAllLocalStorageAnd.
  ///
  /// In en, this message translates to:
  /// **'Clear all local storage and cache for \"{pkg}\"?'**
  String appsClearAllLocalStorageAnd(Object pkg);

  /// No description provided for @appsClearAppData.
  ///
  /// In en, this message translates to:
  /// **'Clear App Data'**
  String get appsClearAppData;

  /// No description provided for @appsExportFailed.
  ///
  /// In en, this message translates to:
  /// **'Export failed: {e}'**
  String appsExportFailed(Object e);

  /// No description provided for @appsExportedApkMb.
  ///
  /// In en, this message translates to:
  /// **'Exported {packageName}.apk ({mb} MB)'**
  String appsExportedApkMb(Object packageName, Object mb);

  /// No description provided for @appsExportingApk.
  ///
  /// In en, this message translates to:
  /// **'Exporting {packageName}.apk...'**
  String appsExportingApk(Object packageName);

  /// No description provided for @appsApkInstallErrors.
  ///
  /// In en, this message translates to:
  /// **'APK Install Errors'**
  String get appsApkInstallErrors;

  /// No description provided for @appsInstallFinishedSucceededFailed.
  ///
  /// In en, this message translates to:
  /// **'Install finished: {succeeded} succeeded, {length} failed.'**
  String appsInstallFinishedSucceededFailed(Object succeeded, Object length);

  /// No description provided for @appsBatchInstallFinishedApkS.
  ///
  /// In en, this message translates to:
  /// **'Batch install finished: {succeeded} APK(s) installed!{ignoredNote}'**
  String appsBatchInstallFinishedApkS(Object succeeded, Object ignoredNote);

  /// No description provided for @appsInstalledSplitApksSuccessfully.
  ///
  /// In en, this message translates to:
  /// **'Installed {length} Split APKs successfully!{ignoredNote}'**
  String appsInstalledSplitApksSuccessfully(Object length, Object ignoredNote);

  /// No description provided for @appsInstalledSuccessfully.
  ///
  /// In en, this message translates to:
  /// **'Installed {first} successfully!{ignoredNote}'**
  String appsInstalledSuccessfully(Object first, Object ignoredNote);

  /// No description provided for @appsIgnoredNonApk.
  ///
  /// In en, this message translates to:
  /// **' (ignored {ignoredCount} non-APK)'**
  String appsIgnoredNonApk(Object ignoredCount);

  /// No description provided for @appsStreaming.
  ///
  /// In en, this message translates to:
  /// **'Streaming {label}...'**
  String appsStreaming(Object label);

  /// No description provided for @appsStreaming2.
  ///
  /// In en, this message translates to:
  /// **'Streaming {label} · {pct}% ({sentBytes}/{totalBytes}{speed})'**
  String appsStreaming2(
    Object label,
    Object pct,
    Object sentBytes,
    Object totalBytes,
    Object speed,
  );

  /// No description provided for @appsVerifyingInstallingConfirmOnPhone.
  ///
  /// In en, this message translates to:
  /// **'Verifying & installing {label} (confirm on phone if prompted)...'**
  String appsVerifyingInstallingConfirmOnPhone(Object label);

  /// No description provided for @appsInstalling1.
  ///
  /// In en, this message translates to:
  /// **'Installing (1/{length}): {first}...'**
  String appsInstalling1(Object length, Object first);

  /// No description provided for @appsInstallingSplitApks.
  ///
  /// In en, this message translates to:
  /// **'Installing {length} Split APKs...'**
  String appsInstallingSplitApks(Object length);

  /// No description provided for @appsStartInstall.
  ///
  /// In en, this message translates to:
  /// **'Start Install'**
  String get appsStartInstall;

  /// No description provided for @appsIgnoredNonApkItemS.
  ///
  /// In en, this message translates to:
  /// **'Ignored {length} non-APK item(s).'**
  String appsIgnoredNonApkItemS(Object length);

  /// No description provided for @appsUsesAdbInstallRD.
  ///
  /// In en, this message translates to:
  /// **'Uses `adb install -r -d` to install each APK sequentially.'**
  String get appsUsesAdbInstallRD;

  /// No description provided for @appsUsesAdbInstallMultipleR.
  ///
  /// In en, this message translates to:
  /// **'Uses `adb install-multiple -r -d` to install all splits as one app.'**
  String get appsUsesAdbInstallMultipleR;

  /// No description provided for @appsInstallApkFiles.
  ///
  /// In en, this message translates to:
  /// **'Install {length} APK Files'**
  String appsInstallApkFiles(Object length);

  /// No description provided for @appsNoInstallableApkFilesFound.
  ///
  /// In en, this message translates to:
  /// **'No installable .apk files found. Drop .apk file(s) or a folder containing APKs.'**
  String get appsNoInstallableApkFilesFound;

  /// No description provided for @appsAnApkInstallationIsAlready.
  ///
  /// In en, this message translates to:
  /// **'An APK installation is already in progress. Please wait.'**
  String get appsAnApkInstallationIsAlready;

  /// No description provided for @filesPaneNew.
  ///
  /// In en, this message translates to:
  /// **'NEW'**
  String get filesPaneNew;

  /// No description provided for @filesPaneRename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get filesPaneRename;

  /// No description provided for @filesPaneCopyPath.
  ///
  /// In en, this message translates to:
  /// **'Copy Path'**
  String get filesPaneCopyPath;

  /// No description provided for @filesPaneDownloadToPc.
  ///
  /// In en, this message translates to:
  /// **'Download to PC'**
  String get filesPaneDownloadToPc;

  /// No description provided for @filesPaneSelect.
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get filesPaneSelect;

  /// No description provided for @filesPaneDeselect.
  ///
  /// In en, this message translates to:
  /// **'Deselect'**
  String get filesPaneDeselect;

  /// No description provided for @filesPaneQuickPreview.
  ///
  /// In en, this message translates to:
  /// **'Quick Preview'**
  String get filesPaneQuickPreview;

  /// No description provided for @filesPaneViewEdit.
  ///
  /// In en, this message translates to:
  /// **'View / Edit'**
  String get filesPaneViewEdit;

  /// No description provided for @filesPanePlayVideo.
  ///
  /// In en, this message translates to:
  /// **'Play Video'**
  String get filesPanePlayVideo;

  /// No description provided for @filesPanePathCopied.
  ///
  /// In en, this message translates to:
  /// **'Path copied'**
  String get filesPanePathCopied;

  /// No description provided for @filesPaneActions.
  ///
  /// In en, this message translates to:
  /// **'Actions'**
  String get filesPaneActions;

  /// No description provided for @filesPaneDragSelectedItemSTo.
  ///
  /// In en, this message translates to:
  /// **'Drag selected item(s) to opposite pane'**
  String get filesPaneDragSelectedItemSTo;

  /// No description provided for @filesPaneDropOnOppositePaneCopy.
  ///
  /// In en, this message translates to:
  /// **'Drop on opposite pane (Copy / Cut)'**
  String get filesPaneDropOnOppositePaneCopy;

  /// No description provided for @filesPaneItems.
  ///
  /// In en, this message translates to:
  /// **'{count} items'**
  String filesPaneItems(Object count);

  /// No description provided for @filesPaneDropPcFiles.
  ///
  /// In en, this message translates to:
  /// **'Drop PC files → {paneName}'**
  String filesPaneDropPcFiles(Object paneName);

  /// No description provided for @filesPaneDropToUploadFileS.
  ///
  /// In en, this message translates to:
  /// **'Drop to upload {totalFiles} file(s) → {paneName}'**
  String filesPaneDropToUploadFileS(Object totalFiles, Object paneName);

  /// No description provided for @filesPaneDropFilesNotFolders.
  ///
  /// In en, this message translates to:
  /// **'Drop files (not folders)'**
  String get filesPaneDropFilesNotFolders;

  /// No description provided for @filesPaneTransferInProgress.
  ///
  /// In en, this message translates to:
  /// **'Transfer in progress'**
  String get filesPaneTransferInProgress;

  /// No description provided for @filesPaneRightPane.
  ///
  /// In en, this message translates to:
  /// **'Right Pane'**
  String get filesPaneRightPane;

  /// No description provided for @filesPaneLeftPane.
  ///
  /// In en, this message translates to:
  /// **'Left Pane'**
  String get filesPaneLeftPane;

  /// No description provided for @filesPaneHoldShiftToMove.
  ///
  /// In en, this message translates to:
  /// **'  ·  Hold Shift to Move'**
  String get filesPaneHoldShiftToMove;

  /// No description provided for @filesPaneDropToCopyItemS.
  ///
  /// In en, this message translates to:
  /// **'Drop to COPY {count} item(s) to {paneName}'**
  String filesPaneDropToCopyItemS(Object count, Object paneName);

  /// No description provided for @filesPaneDropToCutMoveItem.
  ///
  /// In en, this message translates to:
  /// **'Drop to CUT & MOVE {count} item(s) to {paneName}'**
  String filesPaneDropToCutMoveItem(Object count, Object paneName);

  /// No description provided for @filesPaneDoubleClickOpenDragTo.
  ///
  /// In en, this message translates to:
  /// **'Double-click open · Drag to select'**
  String get filesPaneDoubleClickOpenDragTo;

  /// No description provided for @filesPaneFoldersFiles.
  ///
  /// In en, this message translates to:
  /// **'{dirs} folders · {files} files'**
  String filesPaneFoldersFiles(Object dirs, Object files);

  /// No description provided for @filesPaneClearSelectionEsc.
  ///
  /// In en, this message translates to:
  /// **'Clear selection (Esc)'**
  String get filesPaneClearSelectionEsc;

  /// No description provided for @filesPaneDeleteSelected.
  ///
  /// In en, this message translates to:
  /// **'Delete Selected'**
  String get filesPaneDeleteSelected;

  /// No description provided for @filesPaneDownloadToPc2.
  ///
  /// In en, this message translates to:
  /// **'Download to PC'**
  String get filesPaneDownloadToPc2;

  /// No description provided for @filesPaneMove.
  ///
  /// In en, this message translates to:
  /// **'Move'**
  String get filesPaneMove;

  /// No description provided for @filesPaneAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get filesPaneAll;

  /// No description provided for @filesPaneClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get filesPaneClear;

  /// No description provided for @filesPaneSelected.
  ///
  /// In en, this message translates to:
  /// **'{length} selected'**
  String filesPaneSelected(Object length);

  /// No description provided for @filesPaneEmptyFolder.
  ///
  /// In en, this message translates to:
  /// **'Empty folder'**
  String get filesPaneEmptyFolder;

  /// No description provided for @filesPaneNoMatchingItems.
  ///
  /// In en, this message translates to:
  /// **'No matching items'**
  String get filesPaneNoMatchingItems;

  /// No description provided for @filesPaneExternal.
  ///
  /// In en, this message translates to:
  /// **'External'**
  String get filesPaneExternal;

  /// No description provided for @filesPaneDescending.
  ///
  /// In en, this message translates to:
  /// **'Descending'**
  String get filesPaneDescending;

  /// No description provided for @filesPaneAscending.
  ///
  /// In en, this message translates to:
  /// **'Ascending'**
  String get filesPaneAscending;

  /// No description provided for @filesPaneModifiedTime.
  ///
  /// In en, this message translates to:
  /// **'Modified Time'**
  String get filesPaneModifiedTime;

  /// No description provided for @filesPaneSize.
  ///
  /// In en, this message translates to:
  /// **'Size'**
  String get filesPaneSize;

  /// No description provided for @filesPaneName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get filesPaneName;

  /// No description provided for @filesPaneSortBy.
  ///
  /// In en, this message translates to:
  /// **'Sort by'**
  String get filesPaneSortBy;

  /// No description provided for @filesPaneToggleHidden.
  ///
  /// In en, this message translates to:
  /// **'Toggle hidden'**
  String get filesPaneToggleHidden;

  /// No description provided for @filesPaneClearSelectionEsc2.
  ///
  /// In en, this message translates to:
  /// **'Clear selection (Esc)'**
  String get filesPaneClearSelectionEsc2;

  /// No description provided for @filesPaneFilter.
  ///
  /// In en, this message translates to:
  /// **'Filter ({length})...'**
  String filesPaneFilter(Object length);

  /// No description provided for @filesPaneRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get filesPaneRefresh;

  /// No description provided for @filesPaneUploadPcFilesHere.
  ///
  /// In en, this message translates to:
  /// **'Upload PC files here'**
  String get filesPaneUploadPcFilesHere;

  /// No description provided for @filesPaneNewFolder.
  ///
  /// In en, this message translates to:
  /// **'New Folder'**
  String get filesPaneNewFolder;

  /// No description provided for @filesPaneSyncLeftPaneToThis.
  ///
  /// In en, this message translates to:
  /// **'Sync left pane to this folder'**
  String get filesPaneSyncLeftPaneToThis;

  /// No description provided for @filesPaneSyncRightPaneToThis.
  ///
  /// In en, this message translates to:
  /// **'Sync right pane to this folder'**
  String get filesPaneSyncRightPaneToThis;

  /// No description provided for @filesPaneEditPath.
  ///
  /// In en, this message translates to:
  /// **'Edit Path'**
  String get filesPaneEditPath;

  /// No description provided for @filesPaneParentFolder.
  ///
  /// In en, this message translates to:
  /// **'Parent folder'**
  String get filesPaneParentFolder;

  /// No description provided for @filesPaneBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get filesPaneBack;

  /// No description provided for @filesPaneRight.
  ///
  /// In en, this message translates to:
  /// **'Right'**
  String get filesPaneRight;

  /// No description provided for @filesPaneLeft.
  ///
  /// In en, this message translates to:
  /// **'Left'**
  String get filesPaneLeft;

  /// No description provided for @filesPaneCopyToLeft.
  ///
  /// In en, this message translates to:
  /// **'Copy to Left'**
  String get filesPaneCopyToLeft;

  /// No description provided for @filesPaneCopyToRight.
  ///
  /// In en, this message translates to:
  /// **'Copy to Right'**
  String get filesPaneCopyToRight;

  /// No description provided for @filesPaneMoveToLeft.
  ///
  /// In en, this message translates to:
  /// **'Move to Left'**
  String get filesPaneMoveToLeft;

  /// No description provided for @filesPaneMoveToRight.
  ///
  /// In en, this message translates to:
  /// **'Move to Right'**
  String get filesPaneMoveToRight;

  /// No description provided for @filesPaneDeletedItemS.
  ///
  /// In en, this message translates to:
  /// **'Deleted {deleted} item(s)'**
  String filesPaneDeletedItemS(Object deleted);

  /// No description provided for @filesPaneDeletedError.
  ///
  /// In en, this message translates to:
  /// **'Deleted {deleted}/{length}. Error: {lastErr}'**
  String filesPaneDeletedError(Object deleted, Object length, Object lastErr);

  /// No description provided for @filesPaneDeleteAll.
  ///
  /// In en, this message translates to:
  /// **'Delete All'**
  String get filesPaneDeleteAll;

  /// No description provided for @filesPanePermanentlyDeleteSelectedItemS.
  ///
  /// In en, this message translates to:
  /// **'Permanently delete {length} selected item(s)?'**
  String filesPanePermanentlyDeleteSelectedItemS(Object length);

  /// No description provided for @filesPaneBatchDelete.
  ///
  /// In en, this message translates to:
  /// **'Batch Delete'**
  String get filesPaneBatchDelete;

  /// No description provided for @filesPaneDeleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted {name}'**
  String filesPaneDeleted(Object name);

  /// No description provided for @filesPaneDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get filesPaneDelete;

  /// No description provided for @filesPanePermanentlyDelete.
  ///
  /// In en, this message translates to:
  /// **'Permanently delete \"{fullPath}\"?'**
  String filesPanePermanentlyDelete(Object fullPath);

  /// No description provided for @filesPaneDeleteItem.
  ///
  /// In en, this message translates to:
  /// **'Delete Item'**
  String get filesPaneDeleteItem;

  /// No description provided for @filesPaneNewName.
  ///
  /// In en, this message translates to:
  /// **'New Name'**
  String get filesPaneNewName;

  /// No description provided for @filesPaneFolderName.
  ///
  /// In en, this message translates to:
  /// **'Folder Name'**
  String get filesPaneFolderName;

  /// No description provided for @filesPaneMoreOpenFolderToBrowse.
  ///
  /// In en, this message translates to:
  /// **'+{maxItems} more (open folder to browse)'**
  String filesPaneMoreOpenFolderToBrowse(Object maxItems);

  /// No description provided for @filesPaneNoSubfolders.
  ///
  /// In en, this message translates to:
  /// **'No subfolders'**
  String get filesPaneNoSubfolders;

  /// No description provided for @filesPaneCannotList.
  ///
  /// In en, this message translates to:
  /// **'Cannot list {parentDir}: {e}'**
  String filesPaneCannotList(Object parentDir, Object e);

  /// No description provided for @filesPaneAndroidBlocksInternalStorageFor.
  ///
  /// In en, this message translates to:
  /// **'Android blocks internal storage ({clean}) for release apps on non-rooted devices.'**
  String filesPaneAndroidBlocksInternalStorageFor(Object clean);

  /// No description provided for @filesPaneLargeFolderYouCanGo.
  ///
  /// In en, this message translates to:
  /// **'Large folder. You can go back or switch anytime.'**
  String get filesPaneLargeFolderYouCanGo;

  /// No description provided for @filesPaneOpening.
  ///
  /// In en, this message translates to:
  /// **'Opening \"{name}\"'**
  String filesPaneOpening(Object name);

  /// No description provided for @filesPaneReadingFolderContents.
  ///
  /// In en, this message translates to:
  /// **'Reading folder contents...'**
  String get filesPaneReadingFolderContents;

  /// No description provided for @filesPaneReadItems.
  ///
  /// In en, this message translates to:
  /// **'Read {loadedCount} items...'**
  String filesPaneReadItems(Object loadedCount);

  /// No description provided for @filesGuidePrevNextPhoto.
  ///
  /// In en, this message translates to:
  /// **'Prev / next photo'**
  String get filesGuidePrevNextPhoto;

  /// No description provided for @filesGuideSaveEditToPhone.
  ///
  /// In en, this message translates to:
  /// **'Save edit to phone'**
  String get filesGuideSaveEditToPhone;

  /// No description provided for @filesGuideVideosStreamIntoALocal.
  ///
  /// In en, this message translates to:
  /// **'Videos stream into a local cache via high-speed ADB sync and auto-launch your system hardware video player.'**
  String get filesGuideVideosStreamIntoALocal;

  /// No description provided for @filesGuidePhotosRenderLazyThumbnailsDouble.
  ///
  /// In en, this message translates to:
  /// **'Photos render lazy thumbnails; double-click to zoom & flip with ← / → keys (HEIC/AVIF/SVG can open in your system viewer).'**
  String get filesGuidePhotosRenderLazyThumbnailsDouble;

  /// No description provided for @filesGuideDoubleClickJsonXmlYaml.
  ///
  /// In en, this message translates to:
  /// **'Double-click JSON, XML, YAML, Kotlin, Dart, logs, or config files for syntax-colored preview with line numbers, JSON pretty-format, and live editing saved directly back to the phone.'**
  String get filesGuideDoubleClickJsonXmlYaml;

  /// No description provided for @filesGuideVideoCache.
  ///
  /// In en, this message translates to:
  /// **'Video Cache'**
  String get filesGuideVideoCache;

  /// No description provided for @filesGuideGallery.
  ///
  /// In en, this message translates to:
  /// **'Gallery ← →'**
  String get filesGuideGallery;

  /// No description provided for @filesGuideSyntaxHighlightedCodeEditorRich.
  ///
  /// In en, this message translates to:
  /// **'Syntax-highlighted code editor & rich media preview'**
  String get filesGuideSyntaxHighlightedCodeEditorRich;

  /// No description provided for @filesGuidePreviewEdit.
  ///
  /// In en, this message translates to:
  /// **'Preview & Edit'**
  String get filesGuidePreviewEdit;

  /// No description provided for @filesGuideMove.
  ///
  /// In en, this message translates to:
  /// **'Move'**
  String get filesGuideMove;

  /// No description provided for @filesGuidePaste.
  ///
  /// In en, this message translates to:
  /// **'Paste'**
  String get filesGuidePaste;

  /// No description provided for @filesGuideCut.
  ///
  /// In en, this message translates to:
  /// **'Cut'**
  String get filesGuideCut;

  /// No description provided for @filesGuideNewlyUploadedCopiedMovedOr.
  ///
  /// In en, this message translates to:
  /// **'Newly uploaded, copied, moved, or created files glow in emerald with a NEW badge and auto-scroll into view.'**
  String get filesGuideNewlyUploadedCopiedMovedOr;

  /// No description provided for @filesGuideDragFilesFromWindowsMacos.
  ///
  /// In en, this message translates to:
  /// **'Drag files from Windows/macOS/Linux Explorer directly over the Left or Right pane to upload straight into that exact folder.'**
  String get filesGuideDragFilesFromWindowsMacos;

  /// No description provided for @filesGuideSelectItemsFirstClickOr.
  ///
  /// In en, this message translates to:
  /// **'Select items first (click or marquee box), then drag highlighted items to the opposite pane: upper zone to Copy, bottom strip (or hold Shift) to Cut & Move on-device.'**
  String get filesGuideSelectItemsFirstClickOr;

  /// No description provided for @filesGuideBottomStripCutMove.
  ///
  /// In en, this message translates to:
  /// **'Bottom Strip: CUT & MOVE'**
  String get filesGuideBottomStripCutMove;

  /// No description provided for @filesGuideUpperZoneCopyHoldShift.
  ///
  /// In en, this message translates to:
  /// **'Upper Zone: COPY\n(Hold Shift = Move)'**
  String get filesGuideUpperZoneCopyHoldShift;

  /// No description provided for @filesGuideNewAutoScroll.
  ///
  /// In en, this message translates to:
  /// **'NEW · Auto-scroll'**
  String get filesGuideNewAutoScroll;

  /// No description provided for @filesGuideDropPcFilesToLeft.
  ///
  /// In en, this message translates to:
  /// **'Drop PC files\nto Left or Right'**
  String get filesGuideDropPcFilesToLeft;

  /// No description provided for @filesGuideDragBetweenPanesToCopy.
  ///
  /// In en, this message translates to:
  /// **'Drag between panes to Copy/Cut, or drop PC files directly'**
  String get filesGuideDragBetweenPanesToCopy;

  /// No description provided for @filesGuideDragDrop.
  ///
  /// In en, this message translates to:
  /// **'Drag & Drop'**
  String get filesGuideDragDrop;

  /// No description provided for @filesGuideClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get filesGuideClear;

  /// No description provided for @filesGuideDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete (confirm)'**
  String get filesGuideDeleteConfirm;

  /// No description provided for @filesGuideRange.
  ///
  /// In en, this message translates to:
  /// **'Range'**
  String get filesGuideRange;

  /// No description provided for @filesGuideToggle.
  ///
  /// In en, this message translates to:
  /// **'Toggle'**
  String get filesGuideToggle;

  /// No description provided for @filesGuideSelectedItemsShowAClean.
  ///
  /// In en, this message translates to:
  /// **'Selected items show a clean highlight and grab handle; the fixed bottom footer switches in-place to batch actions so double-clicking any row never shifts or overlaps.'**
  String get filesGuideSelectedItemsShowAClean;

  /// No description provided for @filesGuidePressAndDragAnywhereOver.
  ///
  /// In en, this message translates to:
  /// **'Press and drag anywhere over unselected rows or empty space to draw a marquee box (never triggers accidental drag; auto-scrolls at edges).'**
  String get filesGuidePressAndDragAnywhereOver;

  /// No description provided for @filesGuideMarqueeBox.
  ///
  /// In en, this message translates to:
  /// **'Marquee Box'**
  String get filesGuideMarqueeBox;

  /// No description provided for @filesGuideDesktopNativeMultiSelectMarquee.
  ///
  /// In en, this message translates to:
  /// **'Desktop-native multi-select & marquee box selection'**
  String get filesGuideDesktopNativeMultiSelectMarquee;

  /// No description provided for @filesGuideSelect.
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get filesGuideSelect;

  /// No description provided for @filesGuideBackUp.
  ///
  /// In en, this message translates to:
  /// **'Back / Up'**
  String get filesGuideBackUp;

  /// No description provided for @filesGuideOpenPreview.
  ///
  /// In en, this message translates to:
  /// **'Open / preview'**
  String get filesGuideOpenPreview;

  /// No description provided for @filesGuideDoubleClick.
  ///
  /// In en, this message translates to:
  /// **'Double-click'**
  String get filesGuideDoubleClick;

  /// No description provided for @filesGuideDragTheLeftRailEdge.
  ///
  /// In en, this message translates to:
  /// **'Drag the left rail edge to expand/collapse icons, or drag the center handle to resize Left/Right panes.'**
  String get filesGuideDragTheLeftRailEdge;

  /// No description provided for @filesGuideClickAnyBreadcrumbSegmentTo.
  ///
  /// In en, this message translates to:
  /// **'Click any breadcrumb segment to jump up, or click the \">\" separator next to it to drop down sibling/subfolders.'**
  String get filesGuideClickAnyBreadcrumbSegmentTo;

  /// No description provided for @filesGuideUseEachPaneSSync.
  ///
  /// In en, this message translates to:
  /// **'Use each pane\'s Sync button to mirror its folder to the other pane, or click Swap Panes on the top bar.'**
  String get filesGuideUseEachPaneSSync;

  /// No description provided for @filesGuideClickEitherPaneToMake.
  ///
  /// In en, this message translates to:
  /// **'Click either pane to make it Active (highlighted border). Bookmarks in the left Places Rail navigate the active pane.'**
  String get filesGuideClickEitherPaneToMake;

  /// No description provided for @filesGuideDrag.
  ///
  /// In en, this message translates to:
  /// **'Drag'**
  String get filesGuideDrag;

  /// No description provided for @filesGuideLeftActive.
  ///
  /// In en, this message translates to:
  /// **'Left · Active'**
  String get filesGuideLeftActive;

  /// No description provided for @filesGuideTwoIndependentAndroidFoldersSide.
  ///
  /// In en, this message translates to:
  /// **'Two independent Android folders side by side'**
  String get filesGuideTwoIndependentAndroidFoldersSide;

  /// No description provided for @filesGuideDualPane.
  ///
  /// In en, this message translates to:
  /// **'Dual Pane'**
  String get filesGuideDualPane;

  /// No description provided for @filesGuideNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get filesGuideNext;

  /// No description provided for @filesGuideGotIt.
  ///
  /// In en, this message translates to:
  /// **'Got It'**
  String get filesGuideGotIt;

  /// No description provided for @filesGuidePrevious.
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get filesGuidePrevious;

  /// No description provided for @filesGuideSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get filesGuideSkip;

  /// No description provided for @filesGuide4QuickTipsToMaster.
  ///
  /// In en, this message translates to:
  /// **'4 quick tips to master dual-pane transfers & editing'**
  String get filesGuide4QuickTipsToMaster;

  /// No description provided for @filesGuideFileManagerQuickGuide.
  ///
  /// In en, this message translates to:
  /// **'File Manager Quick Guide'**
  String get filesGuideFileManagerQuickGuide;

  /// No description provided for @filesGuideWelcomeToMtDualPane.
  ///
  /// In en, this message translates to:
  /// **'Welcome to MT Dual-Pane Files'**
  String get filesGuideWelcomeToMtDualPane;

  /// No description provided for @filesFoldersFiles.
  ///
  /// In en, this message translates to:
  /// **'{activeFolders} folders · {activeFiles} files'**
  String filesFoldersFiles(Object activeFolders, Object activeFiles);

  /// No description provided for @filesActiveRight.
  ///
  /// In en, this message translates to:
  /// **'Active · Right'**
  String get filesActiveRight;

  /// No description provided for @filesActiveLeft.
  ///
  /// In en, this message translates to:
  /// **'Active · Left'**
  String get filesActiveLeft;

  /// No description provided for @filesDeveloper.
  ///
  /// In en, this message translates to:
  /// **'DEVELOPER'**
  String get filesDeveloper;

  /// No description provided for @filesStorage.
  ///
  /// In en, this message translates to:
  /// **'STORAGE'**
  String get filesStorage;

  /// No description provided for @filesCollapseToIconRailOr.
  ///
  /// In en, this message translates to:
  /// **'Collapse to icon rail (or drag edge)'**
  String get filesCollapseToIconRailOr;

  /// No description provided for @filesExpandSidebarOrDragEdge.
  ///
  /// In en, this message translates to:
  /// **'Expand sidebar (or drag edge)'**
  String get filesExpandSidebarOrDragEdge;

  /// No description provided for @filesPlaces.
  ///
  /// In en, this message translates to:
  /// **'PLACES'**
  String get filesPlaces;

  /// No description provided for @filesQuickGuideShortcuts.
  ///
  /// In en, this message translates to:
  /// **'Quick Guide & Shortcuts'**
  String get filesQuickGuideShortcuts;

  /// No description provided for @filesSwapPanes.
  ///
  /// In en, this message translates to:
  /// **'Swap Panes'**
  String get filesSwapPanes;

  /// No description provided for @filesClearClipboard.
  ///
  /// In en, this message translates to:
  /// **'Clear clipboard'**
  String get filesClearClipboard;

  /// No description provided for @filesMtDualPaneExplorerCopy.
  ///
  /// In en, this message translates to:
  /// **'MT Dual-Pane Explorer · Copy & Move directly on device'**
  String get filesMtDualPaneExplorerCopy;

  /// No description provided for @filesStorage2.
  ///
  /// In en, this message translates to:
  /// **'Storage'**
  String get filesStorage2;

  /// No description provided for @filesDeviceIsNotReady.
  ///
  /// In en, this message translates to:
  /// **'Device is not ready ({label}).'**
  String filesDeviceIsNotReady(Object label);

  /// No description provided for @filesCopyingItemS.
  ///
  /// In en, this message translates to:
  /// **'Copying {length} item(s) → {dstDir}'**
  String filesCopyingItemS(Object length, Object dstDir);

  /// No description provided for @filesMovingItemS.
  ///
  /// In en, this message translates to:
  /// **'Moving {length} item(s) → {dstDir}'**
  String filesMovingItemS(Object length, Object dstDir);

  /// No description provided for @filesSourceAndDestinationFoldersAre.
  ///
  /// In en, this message translates to:
  /// **'Source and destination folders are the same ({dstDir}).'**
  String filesSourceAndDestinationFoldersAre(Object dstDir);

  /// No description provided for @filesDownloadFailed.
  ///
  /// In en, this message translates to:
  /// **'Download failed: {e}'**
  String filesDownloadFailed(Object e);

  /// No description provided for @filesDownloadCancelled.
  ///
  /// In en, this message translates to:
  /// **'Download cancelled'**
  String get filesDownloadCancelled;

  /// No description provided for @filesDownloadedFileSTo.
  ///
  /// In en, this message translates to:
  /// **'Downloaded {done} file(s) to {targetDir}'**
  String filesDownloadedFileSTo(Object done, Object targetDir);

  /// No description provided for @filesDownloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading {name}'**
  String filesDownloading(Object name);

  /// No description provided for @filesDownloading2.
  ///
  /// In en, this message translates to:
  /// **'Downloading ({v0}/{length}) {name}'**
  String filesDownloading2(Object v0, Object length, Object name);

  /// No description provided for @filesPleaseSelectAtLeastOne.
  ///
  /// In en, this message translates to:
  /// **'Please select at least one file (folder download not supported yet).'**
  String get filesPleaseSelectAtLeastOne;

  /// No description provided for @filesDownloaded.
  ///
  /// In en, this message translates to:
  /// **'Downloaded {name} ({bytes})'**
  String filesDownloaded(Object name, Object bytes);

  /// No description provided for @filesUploadFailed.
  ///
  /// In en, this message translates to:
  /// **'Upload failed: {e}'**
  String filesUploadFailed(Object e);

  /// No description provided for @filesUploadCancelled.
  ///
  /// In en, this message translates to:
  /// **'Upload cancelled'**
  String get filesUploadCancelled;

  /// No description provided for @filesUploadedFileSTo.
  ///
  /// In en, this message translates to:
  /// **'Uploaded {length} file(s) to {targetDir}{skippedNote}'**
  String filesUploadedFileSTo(
    Object length,
    Object targetDir,
    Object skippedNote,
  );

  /// No description provided for @filesSkippedFolderS.
  ///
  /// In en, this message translates to:
  /// **' (skipped {skippedDirs} folder(s))'**
  String filesSkippedFolderS(Object skippedDirs);

  /// No description provided for @filesUploading.
  ///
  /// In en, this message translates to:
  /// **'Uploading {name} → {targetDir}'**
  String filesUploading(Object name, Object targetDir);

  /// No description provided for @filesUploading2.
  ///
  /// In en, this message translates to:
  /// **'Uploading ({v0}/{length}) {name} → {targetDir}'**
  String filesUploading2(
    Object v0,
    Object length,
    Object name,
    Object targetDir,
  );

  /// No description provided for @filesCopiedItemSFocusDestination.
  ///
  /// In en, this message translates to:
  /// **'Copied {length} item(s). Focus destination pane and press {mod}+V.'**
  String filesCopiedItemSFocusDestination(Object length, Object mod);

  /// No description provided for @filesCutItemSFocusDestination.
  ///
  /// In en, this message translates to:
  /// **'Cut {length} item(s). Focus destination pane and press {mod}+V.'**
  String filesCutItemSFocusDestination(Object length, Object mod);

  /// No description provided for @filesFolderUploadIsNotSupported.
  ///
  /// In en, this message translates to:
  /// **'Folder upload is not supported directly yet. Please drop files.'**
  String get filesFolderUploadIsNotSupported;

  /// No description provided for @filesAFileOperationIsAlready.
  ///
  /// In en, this message translates to:
  /// **'A file operation is already in progress. Please wait.'**
  String get filesAFileOperationIsAlready;

  /// No description provided for @filesPreviewSaveAs.
  ///
  /// In en, this message translates to:
  /// **'Save As...'**
  String get filesPreviewSaveAs;

  /// No description provided for @filesPreviewShowCache.
  ///
  /// In en, this message translates to:
  /// **'Show Cache'**
  String get filesPreviewShowCache;

  /// No description provided for @filesPreviewPlayAgain.
  ///
  /// In en, this message translates to:
  /// **'Play Again'**
  String get filesPreviewPlayAgain;

  /// No description provided for @filesPreviewCachedLocallySoReopeningThis.
  ///
  /// In en, this message translates to:
  /// **'Cached locally so reopening this video is instant.'**
  String get filesPreviewCachedLocallySoReopeningThis;

  /// No description provided for @filesPreviewOpenedInYourSystemVideo.
  ///
  /// In en, this message translates to:
  /// **'Opened in your system video player'**
  String get filesPreviewOpenedInYourSystemVideo;

  /// No description provided for @filesPreviewCachingVideoForPlayback.
  ///
  /// In en, this message translates to:
  /// **'Caching video for playback...'**
  String get filesPreviewCachingVideoForPlayback;

  /// No description provided for @filesPreviewOpenWithSystemViewer.
  ///
  /// In en, this message translates to:
  /// **'Open with System Viewer'**
  String get filesPreviewOpenWithSystemViewer;

  /// No description provided for @filesPreviewBuiltInRendererDoesNot.
  ///
  /// In en, this message translates to:
  /// **'Built-in renderer does not decode {ext} directly. Open it cleanly with your system image viewer.'**
  String filesPreviewBuiltInRendererDoesNot(Object ext);

  /// No description provided for @filesPreviewImageCachedLocally.
  ///
  /// In en, this message translates to:
  /// **'{ext} image cached locally'**
  String filesPreviewImageCachedLocally(Object ext);

  /// No description provided for @filesPreviewDownload.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get filesPreviewDownload;

  /// No description provided for @filesPreviewOpenInSystemApp.
  ///
  /// In en, this message translates to:
  /// **'Open in System App'**
  String get filesPreviewOpenInSystemApp;

  /// No description provided for @filesPreviewNext.
  ///
  /// In en, this message translates to:
  /// **'Next (→)'**
  String get filesPreviewNext;

  /// No description provided for @filesPreviewPrevious.
  ///
  /// In en, this message translates to:
  /// **'Previous (←)'**
  String get filesPreviewPrevious;

  /// No description provided for @filesPreviewLoadingImage.
  ///
  /// In en, this message translates to:
  /// **'Loading image ({rxBytes} / {totalBytes})...'**
  String filesPreviewLoadingImage(Object rxBytes, Object totalBytes);

  /// No description provided for @filesPreviewSaveCtrlS.
  ///
  /// In en, this message translates to:
  /// **'Save (Ctrl+S)'**
  String get filesPreviewSaveCtrlS;

  /// No description provided for @filesPreviewContentCopied.
  ///
  /// In en, this message translates to:
  /// **'Content copied'**
  String get filesPreviewContentCopied;

  /// No description provided for @filesPreviewRevert.
  ///
  /// In en, this message translates to:
  /// **'Revert'**
  String get filesPreviewRevert;

  /// No description provided for @filesPreviewFormatJson.
  ///
  /// In en, this message translates to:
  /// **'Format JSON'**
  String get filesPreviewFormatJson;

  /// No description provided for @filesPreviewLargeFile260KbSyntax.
  ///
  /// In en, this message translates to:
  /// **'Large file (>260 KB): syntax coloring paused to keep scrolling & editing at 60fps.'**
  String get filesPreviewLargeFile260KbSyntax;

  /// No description provided for @filesPreviewBinaryBytesDetectedEditingIs.
  ///
  /// In en, this message translates to:
  /// **'Binary bytes detected — editing is disabled to prevent file corruption.'**
  String get filesPreviewBinaryBytesDetectedEditingIs;

  /// No description provided for @filesPreviewView.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get filesPreviewView;

  /// No description provided for @filesPreviewEnableWordWrap.
  ///
  /// In en, this message translates to:
  /// **'Enable word wrap'**
  String get filesPreviewEnableWordWrap;

  /// No description provided for @filesPreviewDisableWordWrap.
  ///
  /// In en, this message translates to:
  /// **'Disable word wrap'**
  String get filesPreviewDisableWordWrap;

  /// No description provided for @filesPreviewSyntaxHighlighting.
  ///
  /// In en, this message translates to:
  /// **'Syntax highlighting'**
  String get filesPreviewSyntaxHighlighting;

  /// No description provided for @filesPreviewLines.
  ///
  /// In en, this message translates to:
  /// **'lines'**
  String get filesPreviewLines;

  /// No description provided for @filesPreviewModified.
  ///
  /// In en, this message translates to:
  /// **'Modified'**
  String get filesPreviewModified;

  /// No description provided for @filesPreviewDiscard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get filesPreviewDiscard;

  /// No description provided for @filesPreviewDiscardYourEditsTo.
  ///
  /// In en, this message translates to:
  /// **'Discard your edits to \"{name}\"?'**
  String filesPreviewDiscardYourEditsTo(Object name);

  /// No description provided for @filesPreviewUnsavedChanges.
  ///
  /// In en, this message translates to:
  /// **'Unsaved Changes'**
  String get filesPreviewUnsavedChanges;

  /// No description provided for @filesPreviewInvalidJson.
  ///
  /// In en, this message translates to:
  /// **'Invalid JSON: {e}'**
  String filesPreviewInvalidJson(Object e);

  /// No description provided for @filesPreviewSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Save failed: {e}'**
  String filesPreviewSaveFailed(Object e);

  /// No description provided for @filesPreviewSavedToDevice.
  ///
  /// In en, this message translates to:
  /// **'Saved {name} to device'**
  String filesPreviewSavedToDevice(Object name);

  /// No description provided for @logcatJumpToBottom.
  ///
  /// In en, this message translates to:
  /// **'Jump to bottom'**
  String get logcatJumpToBottom;

  /// No description provided for @logcatLatest.
  ///
  /// In en, this message translates to:
  /// **'Latest (+{unseenWhileScrolledUp})'**
  String logcatLatest(Object unseenWhileScrolledUp);

  /// No description provided for @logcatFullLogLineCopied.
  ///
  /// In en, this message translates to:
  /// **'Full log line copied'**
  String get logcatFullLogLineCopied;

  /// No description provided for @logcatWaitingForLogcatOutput.
  ///
  /// In en, this message translates to:
  /// **'Waiting for Logcat output...'**
  String get logcatWaitingForLogcatOutput;

  /// No description provided for @logcatInvalidRegularExpression.
  ///
  /// In en, this message translates to:
  /// **'Invalid regular expression'**
  String get logcatInvalidRegularExpression;

  /// No description provided for @logcatExportLog.
  ///
  /// In en, this message translates to:
  /// **'Export .log'**
  String get logcatExportLog;

  /// No description provided for @logcatClearDeviceLogcatLogcatC.
  ///
  /// In en, this message translates to:
  /// **'Clear device logcat (logcat -c)'**
  String get logcatClearDeviceLogcatLogcatC;

  /// No description provided for @logcatClearView.
  ///
  /// In en, this message translates to:
  /// **'Clear view'**
  String get logcatClearView;

  /// No description provided for @logcatAutoScroll.
  ///
  /// In en, this message translates to:
  /// **'Auto-scroll'**
  String get logcatAutoScroll;

  /// No description provided for @logcatWrap.
  ///
  /// In en, this message translates to:
  /// **'Wrap'**
  String get logcatWrap;

  /// No description provided for @logcatPause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get logcatPause;

  /// No description provided for @logcatResume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get logcatResume;

  /// No description provided for @logcatReconnect.
  ///
  /// In en, this message translates to:
  /// **'Reconnect'**
  String get logcatReconnect;

  /// No description provided for @logcatLimit.
  ///
  /// In en, this message translates to:
  /// **'Limit {maxCapacity}'**
  String logcatLimit(Object maxCapacity);

  /// No description provided for @logcatLines.
  ///
  /// In en, this message translates to:
  /// **'{cap} lines ({cap1})'**
  String logcatLines(Object cap, Object cap1);

  /// No description provided for @logcatAdjustLogcatBufferLineLimit.
  ///
  /// In en, this message translates to:
  /// **'Adjust Logcat buffer line limit'**
  String get logcatAdjustLogcatBufferLineLimit;

  /// No description provided for @logcatUseRegex.
  ///
  /// In en, this message translates to:
  /// **'Use Regex'**
  String get logcatUseRegex;

  /// No description provided for @logcatInvalidRegularExpression2.
  ///
  /// In en, this message translates to:
  /// **'Invalid regular expression'**
  String get logcatInvalidRegularExpression2;

  /// No description provided for @logcatFilterByTagOrMessage.
  ///
  /// In en, this message translates to:
  /// **'Filter by tag or message...'**
  String get logcatFilterByTagOrMessage;

  /// No description provided for @logcatRegexFilter.
  ///
  /// In en, this message translates to:
  /// **'Regex filter...'**
  String get logcatRegexFilter;

  /// No description provided for @logcatDeviceIsNotReady.
  ///
  /// In en, this message translates to:
  /// **'Device is not ready ({label}).'**
  String logcatDeviceIsNotReady(Object label);

  /// No description provided for @logcatNoLogEntriesToExport.
  ///
  /// In en, this message translates to:
  /// **'No log entries to export'**
  String get logcatNoLogEntriesToExport;

  /// No description provided for @logcatClearedDeviceLogcatBuffer.
  ///
  /// In en, this message translates to:
  /// **'Cleared device logcat buffer'**
  String get logcatClearedDeviceLogcatBuffer;

  /// No description provided for @logcatLockForegroundApp.
  ///
  /// In en, this message translates to:
  /// **'Lock foreground app'**
  String get logcatLockForegroundApp;

  /// No description provided for @logcatClearAppFilter.
  ///
  /// In en, this message translates to:
  /// **'Clear app filter'**
  String get logcatClearAppFilter;

  /// No description provided for @logcatAllAppsPickByName.
  ///
  /// In en, this message translates to:
  /// **'All apps (pick by name)...'**
  String get logcatAllAppsPickByName;

  /// No description provided for @logcatClickToSelectAnApp.
  ///
  /// In en, this message translates to:
  /// **'Click to select an app by name or package'**
  String get logcatClickToSelectAnApp;

  /// No description provided for @logcatOffline.
  ///
  /// In en, this message translates to:
  /// **' · offline'**
  String get logcatOffline;

  /// No description provided for @logcatTrackingPackage.
  ///
  /// In en, this message translates to:
  /// **'Tracking package: {pkg}'**
  String logcatTrackingPackage(Object pkg);

  /// No description provided for @logcatTracking.
  ///
  /// In en, this message translates to:
  /// **'Tracking: {shownName} ({pkg})'**
  String logcatTracking(Object shownName, Object pkg);

  /// No description provided for @logcatNoForegroundAppDetected.
  ///
  /// In en, this message translates to:
  /// **'No foreground app detected'**
  String get logcatNoForegroundAppDetected;

  /// No description provided for @logcatCopyAll.
  ///
  /// In en, this message translates to:
  /// **'Copy All'**
  String get logcatCopyAll;

  /// No description provided for @logcatCopiedLines.
  ///
  /// In en, this message translates to:
  /// **'Copied {length} lines'**
  String logcatCopiedLines(Object length);

  /// No description provided for @logcatLogContextLinesFreeMulti.
  ///
  /// In en, this message translates to:
  /// **'Log Context ({length} lines · Free Multi-Line Select)'**
  String logcatLogContextLinesFreeMulti(Object length);

  /// No description provided for @logcatInspectContext40Lines.
  ///
  /// In en, this message translates to:
  /// **'Inspect context (±40 lines)'**
  String get logcatInspectContext40Lines;

  /// No description provided for @logcatFilterByTag.
  ///
  /// In en, this message translates to:
  /// **'Filter by tag \"{tag}\"'**
  String logcatFilterByTag(Object tag);

  /// No description provided for @logcatCopyFullLine.
  ///
  /// In en, this message translates to:
  /// **'Copy full line'**
  String get logcatCopyFullLine;

  /// No description provided for @logcatCopySelectionCtrlC.
  ///
  /// In en, this message translates to:
  /// **'Copy selection (Ctrl+C)'**
  String get logcatCopySelectionCtrlC;

  /// No description provided for @logcatSelectionCopied.
  ///
  /// In en, this message translates to:
  /// **'Selection copied'**
  String get logcatSelectionCopied;

  /// No description provided for @logcatCopiedSelectedLines.
  ///
  /// In en, this message translates to:
  /// **'Copied {lineCount} selected lines'**
  String logcatCopiedSelectedLines(Object lineCount);

  /// No description provided for @logcatPickerSys.
  ///
  /// In en, this message translates to:
  /// **'SYS'**
  String get logcatPickerSys;

  /// No description provided for @logcatPickerFg.
  ///
  /// In en, this message translates to:
  /// **'FG'**
  String get logcatPickerFg;

  /// No description provided for @logcatPickerIndexingAppNames.
  ///
  /// In en, this message translates to:
  /// **'Indexing app names ({hydrateDone}/{hydrateTotal})...'**
  String logcatPickerIndexingAppNames(Object hydrateDone, Object hydrateTotal);

  /// No description provided for @logcatPickerTrackCustomPackageProcess.
  ///
  /// In en, this message translates to:
  /// **'Track custom package/process: \"{query}\"'**
  String logcatPickerTrackCustomPackageProcess(Object query);

  /// No description provided for @logcatPickerTrackDirectly.
  ///
  /// In en, this message translates to:
  /// **'Track \"{query}\" directly'**
  String logcatPickerTrackDirectly(Object query);

  /// No description provided for @logcatPickerSearchAllApps.
  ///
  /// In en, this message translates to:
  /// **'Search All Apps'**
  String get logcatPickerSearchAllApps;

  /// No description provided for @logcatPickerNoMatchingApps.
  ///
  /// In en, this message translates to:
  /// **'No matching apps'**
  String get logcatPickerNoMatchingApps;

  /// No description provided for @logcatPickerNoMatchInCurrentTab.
  ///
  /// In en, this message translates to:
  /// **'No match in current tab. Try \"All ({allCount})\"?'**
  String logcatPickerNoMatchInCurrentTab(Object allCount);

  /// No description provided for @logcatPickerLoadingInstalledApps.
  ///
  /// In en, this message translates to:
  /// **'Loading installed apps...'**
  String get logcatPickerLoadingInstalledApps;

  /// No description provided for @logcatPickerForeground.
  ///
  /// In en, this message translates to:
  /// **'Foreground:'**
  String get logcatPickerForeground;

  /// No description provided for @logcatPickerAllApps.
  ///
  /// In en, this message translates to:
  /// **'All apps'**
  String get logcatPickerAllApps;

  /// No description provided for @logcatPickerAll.
  ///
  /// In en, this message translates to:
  /// **'All ({allCount})'**
  String logcatPickerAll(Object allCount);

  /// No description provided for @logcatPickerRunning.
  ///
  /// In en, this message translates to:
  /// **'Running ({runningCount})'**
  String logcatPickerRunning(Object runningCount);

  /// No description provided for @logcatPickerUser.
  ///
  /// In en, this message translates to:
  /// **'User ({userCount})'**
  String logcatPickerUser(Object userCount);

  /// No description provided for @logcatPickerSearchAppNameOrPackage.
  ///
  /// In en, this message translates to:
  /// **'Search app name or package (Enter to pick)...'**
  String get logcatPickerSearchAppNameOrPackage;

  /// No description provided for @logcatPickerRefreshAppList.
  ///
  /// In en, this message translates to:
  /// **'Refresh app list'**
  String get logcatPickerRefreshAppList;

  /// No description provided for @logcatPickerSearchByAppDisplayName.
  ///
  /// In en, this message translates to:
  /// **'Search by app display name or package name · running apps pinned first'**
  String get logcatPickerSearchByAppDisplayName;

  /// No description provided for @logcatPickerFilterLogcatByApp.
  ///
  /// In en, this message translates to:
  /// **'Filter Logcat by App'**
  String get logcatPickerFilterLogcatByApp;

  /// No description provided for @mirrorGuideChangesToMouseMappingApply.
  ///
  /// In en, this message translates to:
  /// **'Changes to mouse mapping apply to the next mirror session.'**
  String get mirrorGuideChangesToMouseMappingApply;

  /// No description provided for @mirrorGuideChineseCjkTypingTipUhid.
  ///
  /// In en, this message translates to:
  /// **'Chinese/CJK Typing Tip: UHID Physical Keyboard mode is enabled by default. On Windows, focusing the mirror window automatically switches the host IME to English so external IMEs will not hijack keys — type directly with your phone IME (press Alt+K to configure layout). Need the on-screen soft keyboard for adjustResize / imePadding layout testing? Toggle \"Keep Soft Keyboard\" live in the Mirroring panel without restarting.'**
  String get mirrorGuideChineseCjkTypingTipUhid;

  /// No description provided for @mirrorGuideClickTheMoonButtonOr.
  ///
  /// In en, this message translates to:
  /// **'Click the Moon button or press Alt+O to turn off only the phone backlight while keeping mirroring live.'**
  String get mirrorGuideClickTheMoonButtonOr;

  /// No description provided for @mirrorGuideScreenOffMirroring.
  ///
  /// In en, this message translates to:
  /// **'Screen-Off Mirroring'**
  String get mirrorGuideScreenOffMirroring;

  /// No description provided for @mirrorGuidePushWindowToScreenTop.
  ///
  /// In en, this message translates to:
  /// **'Push window to screen top to tuck away like classic QQ; touch top edge to slide out.'**
  String get mirrorGuidePushWindowToScreenTop;

  /// No description provided for @mirrorGuideTopEdgeAutoHide.
  ///
  /// In en, this message translates to:
  /// **'Top-Edge Auto-Hide'**
  String get mirrorGuideTopEdgeAutoHide;

  /// No description provided for @mirrorGuideGamePassthrough.
  ///
  /// In en, this message translates to:
  /// **'Game Passthrough'**
  String get mirrorGuideGamePassthrough;

  /// No description provided for @mirrorGuide3ButtonMRecents.
  ///
  /// In en, this message translates to:
  /// **'3-Button (M=Recents)'**
  String get mirrorGuide3ButtonMRecents;

  /// No description provided for @mirrorGuideStandard.
  ///
  /// In en, this message translates to:
  /// **'Standard'**
  String get mirrorGuideStandard;

  /// No description provided for @mirrorGuideNativeScrcpyMouseKeyboardShortcuts.
  ///
  /// In en, this message translates to:
  /// **'Native scrcpy mouse & keyboard shortcuts with zero latency'**
  String get mirrorGuideNativeScrcpyMouseKeyboardShortcuts;

  /// No description provided for @mirrorGuidePhysicalKeyboardSettings.
  ///
  /// In en, this message translates to:
  /// **'Physical Keyboard Settings'**
  String get mirrorGuidePhysicalKeyboardSettings;

  /// No description provided for @mirrorGuideRecentsAppSwitch.
  ///
  /// In en, this message translates to:
  /// **'Recents / App Switch'**
  String get mirrorGuideRecentsAppSwitch;

  /// No description provided for @mirrorPanel30sBuffer.
  ///
  /// In en, this message translates to:
  /// **'30s Buffer'**
  String get mirrorPanel30sBuffer;

  /// No description provided for @mirrorPanelKeepALowOverhead30s.
  ///
  /// In en, this message translates to:
  /// **'Keep a low-overhead 30s rolling video buffer so you can retroactively save sporadic bugs'**
  String get mirrorPanelKeepALowOverhead30s;

  /// No description provided for @mirrorPanelStop30sTimeMachineRolling.
  ///
  /// In en, this message translates to:
  /// **'Stop 30s Time Machine rolling buffer'**
  String get mirrorPanelStop30sTimeMachineRolling;

  /// No description provided for @mirrorPanelSave30sS.
  ///
  /// In en, this message translates to:
  /// **'Save 30s ({secs}s)'**
  String mirrorPanelSave30sS(Object secs);

  /// No description provided for @mirrorPanelSaving30s.
  ///
  /// In en, this message translates to:
  /// **'Saving 30s...'**
  String get mirrorPanelSaving30s;

  /// No description provided for @mirrorPanelSaveTheLast30sRolling.
  ///
  /// In en, this message translates to:
  /// **'Save the last ~30s rolling clip + synchronized logcat'**
  String get mirrorPanelSaveTheLast30sRolling;

  /// No description provided for @mirrorPanelOpenedPhysicalKeyboardSettingsOn.
  ///
  /// In en, this message translates to:
  /// **'Opened Physical Keyboard settings on {displayName}.'**
  String mirrorPanelOpenedPhysicalKeyboardSettingsOn(Object displayName);

  /// No description provided for @mirrorPanelPhoneKeyboardSettings.
  ///
  /// In en, this message translates to:
  /// **'Phone Keyboard Settings'**
  String get mirrorPanelPhoneKeyboardSettings;

  /// No description provided for @mirrorPanelPhoneKeyboardSettings2.
  ///
  /// In en, this message translates to:
  /// **'Phone Keyboard Settings'**
  String get mirrorPanelPhoneKeyboardSettings2;

  /// No description provided for @mirrorPanelOpenAndroidPhysicalKeyboardSettings.
  ///
  /// In en, this message translates to:
  /// **'Open Android Physical Keyboard settings to configure phone IME for UHID typing (or press Alt+K in mirror window).'**
  String get mirrorPanelOpenAndroidPhysicalKeyboardSettings;

  /// No description provided for @mirrorPanelForceSoftKeyboard.
  ///
  /// In en, this message translates to:
  /// **'Force Soft Keyboard'**
  String get mirrorPanelForceSoftKeyboard;

  /// No description provided for @mirrorPanelForceAndroidToShowThe.
  ///
  /// In en, this message translates to:
  /// **'Force Android to show the full on-screen virtual keyboard (preserving real keyboard height for adjustResize / imePadding layout testing) instead of collapsing to a floating Pinyin bar. Auto-restores phone setting on disconnect.'**
  String get mirrorPanelForceAndroidToShowThe;

  /// No description provided for @mirrorPanelPreferTextInput.
  ///
  /// In en, this message translates to:
  /// **'Prefer Text Input'**
  String get mirrorPanelPreferTextInput;

  /// No description provided for @mirrorPanelAoaHardwareUsb.
  ///
  /// In en, this message translates to:
  /// **'AOA Hardware (USB)'**
  String get mirrorPanelAoaHardwareUsb;

  /// No description provided for @mirrorPanelSdkInjectCompat.
  ///
  /// In en, this message translates to:
  /// **'SDK Inject (Compat)'**
  String get mirrorPanelSdkInjectCompat;

  /// No description provided for @mirrorPanelUhidPhysicalRecommended.
  ///
  /// In en, this message translates to:
  /// **'UHID Physical (Recommended)'**
  String get mirrorPanelUhidPhysicalRecommended;

  /// No description provided for @mirrorPanelKeyboardInput.
  ///
  /// In en, this message translates to:
  /// **'Keyboard Input'**
  String get mirrorPanelKeyboardInput;

  /// No description provided for @mirrorPanelSavedSClipLogcat.
  ///
  /// In en, this message translates to:
  /// **'Saved ~{estimatedDurationSeconds}s clip + logcat: {outputDir}'**
  String mirrorPanelSavedSClipLogcat(
    Object estimatedDurationSeconds,
    Object outputDir,
  );

  /// No description provided for @mirrorPanelSaveLast30s.
  ///
  /// In en, this message translates to:
  /// **'Save Last 30s'**
  String get mirrorPanelSaveLast30s;

  /// No description provided for @mirrorPanel30sTimeMachineRollingBuffer.
  ///
  /// In en, this message translates to:
  /// **'30s Time Machine rolling buffer started (15s rolling segments)'**
  String get mirrorPanel30sTimeMachineRollingBuffer;

  /// No description provided for @mirrorPanelStopped30sRollingBufferAnd.
  ///
  /// In en, this message translates to:
  /// **'Stopped 30s rolling buffer and cleaned temp clips'**
  String get mirrorPanelStopped30sRollingBufferAnd;

  /// No description provided for @mirrorPanel30sTimeMachineBuffer.
  ///
  /// In en, this message translates to:
  /// **'30s Time Machine Buffer'**
  String get mirrorPanel30sTimeMachineBuffer;

  /// No description provided for @mirrorPanelSoftKeyboardToggle.
  ///
  /// In en, this message translates to:
  /// **'Soft Keyboard Toggle'**
  String get mirrorPanelSoftKeyboardToggle;

  /// No description provided for @mirrorPanelOnScreenSoftKeyboardHidden.
  ///
  /// In en, this message translates to:
  /// **'On-screen soft keyboard hidden while UHID/AOA keyboard is active (applied live).'**
  String get mirrorPanelOnScreenSoftKeyboardHidden;

  /// No description provided for @mirrorPanelOnScreenSoftKeyboardForced.
  ///
  /// In en, this message translates to:
  /// **'On-screen soft keyboard forced ON (full keyboard height preserved for layout testing, applied live).'**
  String get mirrorPanelOnScreenSoftKeyboardForced;

  /// No description provided for @bridgeDialogUninstallPlugin.
  ///
  /// In en, this message translates to:
  /// **'Uninstall plugin'**
  String get bridgeDialogUninstallPlugin;

  /// No description provided for @bridgeDialogOpenPluginsFolder.
  ///
  /// In en, this message translates to:
  /// **'Open plugins folder'**
  String get bridgeDialogOpenPluginsFolder;

  /// No description provided for @bridgeDialogRunning.
  ///
  /// In en, this message translates to:
  /// **'Running'**
  String get bridgeDialogRunning;

  /// No description provided for @bridgeDialogInstalledV.
  ///
  /// In en, this message translates to:
  /// **'Installed v{installedVersion}'**
  String bridgeDialogInstalledV(Object installedVersion);

  /// No description provided for @bridgeDialogDisabledInIde.
  ///
  /// In en, this message translates to:
  /// **'Disabled in IDE'**
  String get bridgeDialogDisabledInIde;

  /// No description provided for @bridgeDialogAfterRestartingAndroidStudioThis.
  ///
  /// In en, this message translates to:
  /// **'After restarting Android Studio, this dialog and the bottom AS badge will automatically turn active within 3 seconds.'**
  String get bridgeDialogAfterRestartingAndroidStudioThis;

  /// No description provided for @bridgeDialogConnectedSwitchBetweenMultipleAndroid.
  ///
  /// In en, this message translates to:
  /// **'Connected! Switch between multiple Android Studio windows anytime.'**
  String get bridgeDialogConnectedSwitchBetweenMultipleAndroid;

  /// No description provided for @bridgeDialogRestartAndroidStudioToAuto.
  ///
  /// In en, this message translates to:
  /// **'Restart Android Studio to Auto-Connect'**
  String get bridgeDialogRestartAndroidStudioToAuto;

  /// No description provided for @bridgeDialogSelectAll.
  ///
  /// In en, this message translates to:
  /// **'Select All'**
  String get bridgeDialogSelectAll;

  /// No description provided for @bridgeDialogDeselectAll.
  ///
  /// In en, this message translates to:
  /// **'Deselect All'**
  String get bridgeDialogDeselectAll;

  /// No description provided for @bridgeDialogOneClickInstallToAndroid.
  ///
  /// In en, this message translates to:
  /// **'One-Click Install to Android Studio ({length})'**
  String bridgeDialogOneClickInstallToAndroid(Object length);

  /// No description provided for @bridgeDialogReinstallRepair.
  ///
  /// In en, this message translates to:
  /// **'Reinstall / Repair ({length})'**
  String bridgeDialogReinstallRepair(Object length);

  /// No description provided for @bridgeDialogExtractsFscrcpyAndroidStudioCompanion.
  ///
  /// In en, this message translates to:
  /// **'Extracts fscrcpy-android-studio-companion directly into the selected plugins folder.'**
  String get bridgeDialogExtractsFscrcpyAndroidStudioCompanion;

  /// No description provided for @bridgeDialogOneClickInstall.
  ///
  /// In en, this message translates to:
  /// **'One-Click Install'**
  String get bridgeDialogOneClickInstall;

  /// No description provided for @bridgeDialogNoStandardAndroidStudioConfig.
  ///
  /// In en, this message translates to:
  /// **'No standard Android Studio config directory was found automatically. Click \"Export Plugin ZIP\" below, then open Android Studio -> Settings -> Plugins -> gear icon -> Install Plugin from Disk...'**
  String get bridgeDialogNoStandardAndroidStudioConfig;

  /// No description provided for @bridgeDialogSelectTargetIdeVersionS.
  ///
  /// In en, this message translates to:
  /// **'Select target IDE version(s) to install the bundled 87 KB plugin offline.'**
  String get bridgeDialogSelectTargetIdeVersionS;

  /// No description provided for @bridgeDialogDetectedLocalAndroidStudio.
  ///
  /// In en, this message translates to:
  /// **'Detected Local Android Studio'**
  String get bridgeDialogDetectedLocalAndroidStudio;

  /// No description provided for @bridgeDialogAttachDebugger.
  ///
  /// In en, this message translates to:
  /// **'Attach Debugger'**
  String get bridgeDialogAttachDebugger;

  /// No description provided for @bridgeDialogPsiJumpToSource.
  ///
  /// In en, this message translates to:
  /// **'PSI Jump to Source'**
  String get bridgeDialogPsiJumpToSource;

  /// No description provided for @bridgeDialogGutterActivityDeeplink.
  ///
  /// In en, this message translates to:
  /// **'Gutter Activity/DeepLink'**
  String get bridgeDialogGutterActivityDeeplink;

  /// No description provided for @bridgeDialog1ClickMirror.
  ///
  /// In en, this message translates to:
  /// **'1-Click Mirror'**
  String get bridgeDialog1ClickMirror;

  /// No description provided for @bridgeDialogAlignedWithAndroidStudioAdb.
  ///
  /// In en, this message translates to:
  /// **'Aligned with Android Studio ADB: {studioAdb}'**
  String bridgeDialogAlignedWithAndroidStudioAdb(Object studioAdb);

  /// No description provided for @bridgeDialogOpenProjects.
  ///
  /// In en, this message translates to:
  /// **'Open Projects ({length})'**
  String bridgeDialogOpenProjects(Object length);

  /// No description provided for @bridgeDialogExportPluginZip.
  ///
  /// In en, this message translates to:
  /// **'Export Plugin ZIP'**
  String get bridgeDialogExportPluginZip;

  /// No description provided for @bridgeDialogPluginInstallationMultiIdeManagement.
  ///
  /// In en, this message translates to:
  /// **'Plugin installation & multi-IDE management'**
  String get bridgeDialogPluginInstallationMultiIdeManagement;

  /// No description provided for @bridgeDialogRescanAndroidStudio.
  ///
  /// In en, this message translates to:
  /// **'Rescan Android Studio'**
  String get bridgeDialogRescanAndroidStudio;

  /// No description provided for @bridgeDialogConnectedToWs1270.
  ///
  /// In en, this message translates to:
  /// **'Connected to {ideName} {ideVersion} · ws://127.0.0.1:{port}'**
  String bridgeDialogConnectedToWs1270(
    Object ideName,
    Object ideVersion,
    Object port,
  );

  /// No description provided for @bridgeDialogAndroidStudioCompanion.
  ///
  /// In en, this message translates to:
  /// **'Android Studio Companion'**
  String get bridgeDialogAndroidStudioCompanion;

  /// No description provided for @bridgeDialogExportFailed.
  ///
  /// In en, this message translates to:
  /// **'Export failed: {e}'**
  String bridgeDialogExportFailed(Object e);

  /// No description provided for @bridgeDialogExportedPluginZipToIn.
  ///
  /// In en, this message translates to:
  /// **'Exported plugin ZIP to {path}. In Android Studio: Settings -> Plugins -> gear icon -> Install Plugin from Disk...'**
  String bridgeDialogExportedPluginZipToIn(Object path);

  /// No description provided for @bridgeDialogCannotUninstallWhileIsRunning.
  ///
  /// In en, this message translates to:
  /// **'Cannot uninstall while {displayName} is running and locking the JAR. Close it first and retry.'**
  String bridgeDialogCannotUninstallWhileIsRunning(Object displayName);

  /// No description provided for @bridgeDialogRemovedPluginFromRestartAndroid.
  ///
  /// In en, this message translates to:
  /// **'Removed plugin from {displayName}. Restart Android Studio to take effect.'**
  String bridgeDialogRemovedPluginFromRestartAndroid(Object displayName);

  /// No description provided for @bridgeDialogOneClickInstallFailed.
  ///
  /// In en, this message translates to:
  /// **'One-click install failed: {e}'**
  String bridgeDialogOneClickInstallFailed(Object e);

  /// No description provided for @bridgeDialogCouldNotOverwritePluginWhile.
  ///
  /// In en, this message translates to:
  /// **'Could not overwrite plugin while Android Studio is locking the old JAR. Close Android Studio and retry, or click \"Export Plugin ZIP\".'**
  String get bridgeDialogCouldNotOverwritePluginWhile;

  /// No description provided for @diagUnauthorizedTitle.
  ///
  /// In en, this message translates to:
  /// **'Device USB debugging not authorized'**
  String get diagUnauthorizedTitle;

  /// No description provided for @diagUnauthorizedSuggestion.
  ///
  /// In en, this message translates to:
  /// **'Tap \"Allow USB debugging\" on your phone screen, then retry mirroring.'**
  String get diagUnauthorizedSuggestion;

  /// No description provided for @diagDeviceNotFoundTitle.
  ///
  /// In en, this message translates to:
  /// **'Target ADB device not found'**
  String get diagDeviceNotFoundTitle;

  /// No description provided for @diagDeviceNotFoundSuggestion.
  ///
  /// In en, this message translates to:
  /// **'The device may have disconnected. Check the USB cable or wireless connection.'**
  String get diagDeviceNotFoundSuggestion;

  /// No description provided for @diagCodecUnsupportedTitle.
  ///
  /// In en, this message translates to:
  /// **'Device video encoder does not support these settings'**
  String get diagCodecUnsupportedTitle;

  /// No description provided for @diagCodecUnsupportedSuggestion.
  ///
  /// In en, this message translates to:
  /// **'Some devices do not support H.265/AV1 or high resolutions. Try switching to H.264 with a lower max size.'**
  String get diagCodecUnsupportedSuggestion;

  /// No description provided for @diagAudioFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Audio forwarding initialization failed'**
  String get diagAudioFailedTitle;

  /// No description provided for @diagAudioFailedSuggestion.
  ///
  /// In en, this message translates to:
  /// **'Android 10 or older and some ROMs do not support native audio forwarding. Disable audio and retry.'**
  String get diagAudioFailedSuggestion;

  /// No description provided for @diagReverseFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'ADB reverse tunnel failed'**
  String get diagReverseFailedTitle;

  /// No description provided for @diagReverseFailedSuggestion.
  ///
  /// In en, this message translates to:
  /// **'A local port conflict occurred or the device does not support adb reverse. Enable --force-adb-forward and retry.'**
  String get diagReverseFailedSuggestion;

  /// No description provided for @diagKeyboardInitFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Physical keyboard emulation failed to initialize'**
  String get diagKeyboardInitFailedTitle;

  /// No description provided for @diagKeyboardInitFailedSuggestion.
  ///
  /// In en, this message translates to:
  /// **'The device kernel does not support UHID or wireless mode does not support AOA keyboard. Switch to SDK keyboard injection and retry.'**
  String get diagKeyboardInitFailedSuggestion;

  /// No description provided for @accentCobalt.
  ///
  /// In en, this message translates to:
  /// **'Cobalt Blue'**
  String get accentCobalt;

  /// No description provided for @accentEmerald.
  ///
  /// In en, this message translates to:
  /// **'Emerald'**
  String get accentEmerald;

  /// No description provided for @accentIndigo.
  ///
  /// In en, this message translates to:
  /// **'Indigo'**
  String get accentIndigo;

  /// No description provided for @accentCyan.
  ///
  /// In en, this message translates to:
  /// **'Cyan'**
  String get accentCyan;

  /// No description provided for @accentAmber.
  ///
  /// In en, this message translates to:
  /// **'Amber'**
  String get accentAmber;

  /// No description provided for @accentRose.
  ///
  /// In en, this message translates to:
  /// **'Rose'**
  String get accentRose;

  /// No description provided for @accentSlate.
  ///
  /// In en, this message translates to:
  /// **'Slate'**
  String get accentSlate;

  /// No description provided for @wirelessFoundPairingService.
  ///
  /// In en, this message translates to:
  /// **'Found pairing service {address}, pairing...'**
  String wirelessFoundPairingService(String address);

  /// No description provided for @wirelessPairedWaitingConnect.
  ///
  /// In en, this message translates to:
  /// **'Paired! Waiting for wireless debug connect port...'**
  String get wirelessPairedWaitingConnect;

  /// No description provided for @wirelessPairingFailed.
  ///
  /// In en, this message translates to:
  /// **'Pairing failed: {detail}'**
  String wirelessPairingFailed(String detail);

  /// No description provided for @wirelessConnectedTarget.
  ///
  /// In en, this message translates to:
  /// **'Connected: {target}'**
  String wirelessConnectedTarget(String target);

  /// No description provided for @wirelessEnterIpPort.
  ///
  /// In en, this message translates to:
  /// **'Please enter device IP:Port (e.g. 192.168.1.25:5555)'**
  String get wirelessEnterIpPort;

  /// No description provided for @wirelessConnectionRequestSent.
  ///
  /// In en, this message translates to:
  /// **'Connection request sent'**
  String get wirelessConnectionRequestSent;

  /// No description provided for @wirelessEnterPairIpAndCode.
  ///
  /// In en, this message translates to:
  /// **'Please enter pairing IP:Port and 6-digit code'**
  String get wirelessEnterPairIpAndCode;

  /// No description provided for @wirelessPairFailedVerify.
  ///
  /// In en, this message translates to:
  /// **'Pairing failed. Verify code and port are still valid.'**
  String get wirelessPairFailedVerify;

  /// No description provided for @wirelessPairedAndConnected.
  ///
  /// In en, this message translates to:
  /// **'Paired & connected: {detail}'**
  String wirelessPairedAndConnected(String detail);

  /// No description provided for @wirelessPairedManualConnectHint.
  ///
  /// In en, this message translates to:
  /// **'Paired! If device does not appear automatically, connect via Direct IP tab.'**
  String get wirelessPairedManualConnectHint;

  /// No description provided for @mirrorToastDropBusy.
  ///
  /// In en, this message translates to:
  /// **'Transfer or APK install already running...'**
  String get mirrorToastDropBusy;

  /// No description provided for @mirrorToastDropEmpty.
  ///
  /// In en, this message translates to:
  /// **'No installable APK or uploadable file found'**
  String get mirrorToastDropEmpty;

  /// No description provided for @mirrorToastSendingInit.
  ///
  /// In en, this message translates to:
  /// **'Sending {label} (0%)...'**
  String mirrorToastSendingInit(String label);

  /// No description provided for @mirrorToastSendingProgress.
  ///
  /// In en, this message translates to:
  /// **'Sending {label} · {pct}%{speedEta}'**
  String mirrorToastSendingProgress(String label, int pct, String speedEta);

  /// No description provided for @mirrorToastVerifyingInstall.
  ///
  /// In en, this message translates to:
  /// **'Verifying & installing {label} (confirm on phone if prompted)...'**
  String mirrorToastVerifyingInstall(String label);

  /// No description provided for @mirrorToastStreamingInit.
  ///
  /// In en, this message translates to:
  /// **'Streaming {label} (0%)...'**
  String mirrorToastStreamingInit(String label);

  /// No description provided for @mirrorToastStreamingProgress.
  ///
  /// In en, this message translates to:
  /// **'Streaming {label} · {pct}%{speedEta}'**
  String mirrorToastStreamingProgress(String label, int pct, String speedEta);

  /// No description provided for @mirrorToastSplitApks.
  ///
  /// In en, this message translates to:
  /// **'{count} Split APKs'**
  String mirrorToastSplitApks(int count);

  /// No description provided for @mirrorToastInstalledApks.
  ///
  /// In en, this message translates to:
  /// **'Installed {count} APK(s)'**
  String mirrorToastInstalledApks(int count);

  /// No description provided for @mirrorToastSentFiles.
  ///
  /// In en, this message translates to:
  /// **'Sent {count} file(s) -> /sdcard/Download'**
  String mirrorToastSentFiles(int count);

  /// No description provided for @mirrorToastFailedItems.
  ///
  /// In en, this message translates to:
  /// **'{count} failed ({firstError})'**
  String mirrorToastFailedItems(int count, String firstError);

  /// No description provided for @mirrorToastDone.
  ///
  /// In en, this message translates to:
  /// **'✓ Done'**
  String get mirrorToastDone;

  /// No description provided for @mirrorToastEta.
  ///
  /// In en, this message translates to:
  /// **'ETA {eta}'**
  String mirrorToastEta(String eta);

  /// No description provided for @mirrorToastInstallingApk.
  ///
  /// In en, this message translates to:
  /// **'Installing {name}...'**
  String mirrorToastInstallingApk(String name);

  /// No description provided for @mirrorToastApkInstalled.
  ///
  /// In en, this message translates to:
  /// **'✓ APK installed successfully'**
  String get mirrorToastApkInstalled;

  /// No description provided for @mirrorToastSendingFile.
  ///
  /// In en, this message translates to:
  /// **'Sending {name}...'**
  String mirrorToastSendingFile(String name);

  /// No description provided for @mirrorToastFilePushed.
  ///
  /// In en, this message translates to:
  /// **'✓ File pushed to device'**
  String get mirrorToastFilePushed;

  /// No description provided for @mirrorToastTransferFailed.
  ///
  /// In en, this message translates to:
  /// **'✕ Transfer/install failed: {detail}'**
  String mirrorToastTransferFailed(String detail);

  /// No description provided for @recordToastSaved.
  ///
  /// In en, this message translates to:
  /// **'Recording saved: {fileName}'**
  String recordToastSaved(String fileName);

  /// No description provided for @recordToastFailed.
  ///
  /// In en, this message translates to:
  /// **'Recording failed: {error}'**
  String recordToastFailed(String error);

  /// No description provided for @recordErrTooShort.
  ///
  /// In en, this message translates to:
  /// **'Recording too short; no video frames captured yet.'**
  String get recordErrTooShort;

  /// No description provided for @recordErrAbnormalExit.
  ///
  /// In en, this message translates to:
  /// **'scrcpy recording exited abnormally (exitCode={exitCode})'**
  String recordErrAbnormalExit(int exitCode);

  /// No description provided for @timeMachineToastSaved.
  ///
  /// In en, this message translates to:
  /// **'Crash snapshot saved: {packageName}'**
  String timeMachineToastSaved(String packageName);

  /// No description provided for @shellJumpedInAs.
  ///
  /// In en, this message translates to:
  /// **'Jumped in Android Studio ({project})'**
  String shellJumpedInAs(String project);

  /// No description provided for @shellJumpedInAsSimple.
  ///
  /// In en, this message translates to:
  /// **'Jumped in Android Studio'**
  String get shellJumpedInAsSimple;

  /// No description provided for @shellNewVersionAvailable.
  ///
  /// In en, this message translates to:
  /// **'fScrcpy v{version} is available (install-free update).'**
  String shellNewVersionAvailable(String version);

  /// No description provided for @shellNewVersionBetaAvailable.
  ///
  /// In en, this message translates to:
  /// **'fScrcpy v{version} (Beta) is available (install-free update).'**
  String shellNewVersionBetaAvailable(String version);

  /// No description provided for @shellDropInstallOrSendTo.
  ///
  /// In en, this message translates to:
  /// **'Drop to install APK or send files to {deviceName}'**
  String shellDropInstallOrSendTo(String deviceName);

  /// No description provided for @appsBatchInstallRecommended.
  ///
  /// In en, this message translates to:
  /// **'Batch (Recommended)'**
  String get appsBatchInstallRecommended;

  /// No description provided for @appsBatchInstallIndependent.
  ///
  /// In en, this message translates to:
  /// **'Batch (Independent)'**
  String get appsBatchInstallIndependent;

  /// No description provided for @appsSplitApksRecommended.
  ///
  /// In en, this message translates to:
  /// **'Split APKs (Recommended)'**
  String get appsSplitApksRecommended;

  /// No description provided for @appsSplitApksSingleApp.
  ///
  /// In en, this message translates to:
  /// **'Split APKs (Single App)'**
  String get appsSplitApksSingleApp;

  /// No description provided for @appsSkippedProtectedPermissions.
  ///
  /// In en, this message translates to:
  /// **'Skipped system-protected permissions: {permissions}'**
  String appsSkippedProtectedPermissions(String permissions);

  /// No description provided for @bridgeInstalledSuccess.
  ///
  /// In en, this message translates to:
  /// **'Installed v{version} into {names}. Restart Android Studio to activate automatic handshake!'**
  String bridgeInstalledSuccess(String version, String names);

  /// No description provided for @bridgeInstalledSuccessReEnabled.
  ///
  /// In en, this message translates to:
  /// **'Installed v{version} into {names} and re-enabled it from disabled_plugins.txt. Restart Android Studio to activate automatic handshake!'**
  String bridgeInstalledSuccessReEnabled(String version, String names);

  /// No description provided for @bridgeInstalledPartialLocked.
  ///
  /// In en, this message translates to:
  /// **'Installed to {okCount}/{totalCount} IDE(s). Close running Android Studio to update locked JARs or export ZIP.'**
  String bridgeInstalledPartialLocked(int okCount, int totalCount);

  /// No description provided for @bridgeInstalledPartialError.
  ///
  /// In en, this message translates to:
  /// **'Installed to {okCount}/{totalCount} IDE(s). {error}'**
  String bridgeInstalledPartialError(int okCount, int totalCount, String error);

  /// No description provided for @bridgeLocalReady.
  ///
  /// In en, this message translates to:
  /// **'Local Bridge ready (127.0.0.1:{port})'**
  String bridgeLocalReady(String port);

  /// No description provided for @bridgeLocalReadyWithBundled.
  ///
  /// In en, this message translates to:
  /// **'Local Bridge ready (127.0.0.1:{port}) · Bundled Plugin v{version}'**
  String bridgeLocalReadyWithBundled(String port, String version);

  /// No description provided for @bridgeAlignAsAdb.
  ///
  /// In en, this message translates to:
  /// **'Align with AS ADB ({name})'**
  String bridgeAlignAsAdb(String name);

  /// No description provided for @bridgeUpdateAvailableOld.
  ///
  /// In en, this message translates to:
  /// **'Update available ({version})'**
  String bridgeUpdateAvailableOld(String version);

  /// No description provided for @bridgeOldVersionFallback.
  ///
  /// In en, this message translates to:
  /// **'old'**
  String get bridgeOldVersionFallback;

  /// No description provided for @filesPaneSelectAllShortcut.
  ///
  /// In en, this message translates to:
  /// **'Select all ({shortcut})'**
  String filesPaneSelectAllShortcut(String shortcut);

  /// No description provided for @filesPaneDropCutMoveTo.
  ///
  /// In en, this message translates to:
  /// **'Drop here to CUT & MOVE {count} item(s) to {paneName}'**
  String filesPaneDropCutMoveTo(int count, String paneName);

  /// No description provided for @filesBookmarkStorage.
  ///
  /// In en, this message translates to:
  /// **'Storage'**
  String get filesBookmarkStorage;

  /// No description provided for @filesBookmarkDownload.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get filesBookmarkDownload;

  /// No description provided for @filesBookmarkDcim.
  ///
  /// In en, this message translates to:
  /// **'DCIM'**
  String get filesBookmarkDcim;

  /// No description provided for @filesBookmarkPictures.
  ///
  /// In en, this message translates to:
  /// **'Pictures'**
  String get filesBookmarkPictures;

  /// No description provided for @filesBookmarkDocuments.
  ///
  /// In en, this message translates to:
  /// **'Documents'**
  String get filesBookmarkDocuments;

  /// No description provided for @filesBookmarkAppData.
  ///
  /// In en, this message translates to:
  /// **'App Data'**
  String get filesBookmarkAppData;

  /// No description provided for @filesBookmarkLocalTmp.
  ///
  /// In en, this message translates to:
  /// **'Local tmp'**
  String get filesBookmarkLocalTmp;

  /// No description provided for @filesCannotMoveIntoSelf.
  ///
  /// In en, this message translates to:
  /// **'Cannot move \"{name}\" into itself.'**
  String filesCannotMoveIntoSelf(String name);

  /// No description provided for @filesCannotCopyIntoSelf.
  ///
  /// In en, this message translates to:
  /// **'Cannot copy \"{name}\" into itself.'**
  String filesCannotCopyIntoSelf(String name);

  /// No description provided for @filesMovedPartial.
  ///
  /// In en, this message translates to:
  /// **'Moved {okCount}/{totalCount}. Error: {error}'**
  String filesMovedPartial(int okCount, int totalCount, String error);

  /// No description provided for @filesCopiedPartial.
  ///
  /// In en, this message translates to:
  /// **'Copied {okCount}/{totalCount}. Error: {error}'**
  String filesCopiedPartial(int okCount, int totalCount, String error);

  /// No description provided for @filesMovedItemsTo.
  ///
  /// In en, this message translates to:
  /// **'Moved {count} item(s) to {dstDir}'**
  String filesMovedItemsTo(int count, String dstDir);

  /// No description provided for @filesCopiedItemsTo.
  ///
  /// In en, this message translates to:
  /// **'Copied {count} item(s) to {dstDir}'**
  String filesCopiedItemsTo(int count, String dstDir);

  /// No description provided for @filesPasteMoveToLeft.
  ///
  /// In en, this message translates to:
  /// **'Move {count} → L'**
  String filesPasteMoveToLeft(int count);

  /// No description provided for @filesPasteMoveToRight.
  ///
  /// In en, this message translates to:
  /// **'Move {count} → R'**
  String filesPasteMoveToRight(int count);

  /// No description provided for @filesPasteCopyToLeft.
  ///
  /// In en, this message translates to:
  /// **'Paste {count} → L'**
  String filesPasteCopyToLeft(int count);

  /// No description provided for @filesPasteCopyToRight.
  ///
  /// In en, this message translates to:
  /// **'Paste {count} → R'**
  String filesPasteCopyToRight(int count);

  /// No description provided for @filesActiveLeftSummary.
  ///
  /// In en, this message translates to:
  /// **'Active (Left): {folders} folders · {files} files'**
  String filesActiveLeftSummary(int folders, int files);

  /// No description provided for @filesActiveRightSummary.
  ///
  /// In en, this message translates to:
  /// **'Active (Right): {folders} folders · {files} files'**
  String filesActiveRightSummary(int folders, int files);

  /// No description provided for @filesGuideShortcutsFullMac.
  ///
  /// In en, this message translates to:
  /// **'Supports {mod}+Click toggle, Shift+Click range, {mod}+A select all, Delete (or Cmd+Backspace) with confirmation, and Esc to clear.'**
  String filesGuideShortcutsFullMac(String mod);

  /// No description provided for @filesGuideShortcutsFull.
  ///
  /// In en, this message translates to:
  /// **'Supports {mod}+Click toggle, Shift+Click range, {mod}+A select all, Delete (with confirmation), and Esc to clear.'**
  String filesGuideShortcutsFull(String mod);

  /// No description provided for @logcatExportedLines.
  ///
  /// In en, this message translates to:
  /// **'Exported {count} log lines'**
  String logcatExportedLines(String count);

  /// No description provided for @logcatOpenContextTooltip.
  ///
  /// In en, this message translates to:
  /// **'Open context (±40 lines)'**
  String get logcatOpenContextTooltip;

  /// No description provided for @logcatFilterByTagTooltip.
  ///
  /// In en, this message translates to:
  /// **'Filter by tag \"{tag}\"'**
  String logcatFilterByTagTooltip(String tag);

  /// No description provided for @logcatCopyFullLineTooltip.
  ///
  /// In en, this message translates to:
  /// **'Copy full line'**
  String get logcatCopyFullLineTooltip;

  /// No description provided for @settingsNewVersionAvailable.
  ///
  /// In en, this message translates to:
  /// **'New version available: v{version}'**
  String settingsNewVersionAvailable(String version);

  /// No description provided for @settingsNewVersionPrerelease.
  ///
  /// In en, this message translates to:
  /// **'New version available: v{version} (Pre-release)'**
  String settingsNewVersionPrerelease(String version);

  /// No description provided for @settingsMouseStandard.
  ///
  /// In en, this message translates to:
  /// **'Standard'**
  String get settingsMouseStandard;

  /// No description provided for @settingsMouseThreeButton.
  ///
  /// In en, this message translates to:
  /// **'3-Button (M=Recents)'**
  String get settingsMouseThreeButton;

  /// No description provided for @settingsMouseGamePassthrough.
  ///
  /// In en, this message translates to:
  /// **'Game Passthrough'**
  String get settingsMouseGamePassthrough;

  /// No description provided for @settingsShortcutsKeyboardDesc.
  ///
  /// In en, this message translates to:
  /// **'Built-in scrcpy shortcuts active whenever the mirroring window is focused.'**
  String get settingsShortcutsKeyboardDesc;

  /// No description provided for @toolsOpenedInAs.
  ///
  /// In en, this message translates to:
  /// **'Opened in Android Studio ({project})'**
  String toolsOpenedInAs(String project);

  /// No description provided for @toolsOpenedInAsSimple.
  ///
  /// In en, this message translates to:
  /// **'Opened in Android Studio'**
  String get toolsOpenedInAsSimple;

  /// No description provided for @toolsProbeTopActivity.
  ///
  /// In en, this message translates to:
  /// **'Top Activity'**
  String get toolsProbeTopActivity;

  /// No description provided for @toolsProbeDisplayDpi.
  ///
  /// In en, this message translates to:
  /// **'Display & DPI'**
  String get toolsProbeDisplayDpi;

  /// No description provided for @toolsProbeWlanIp.
  ///
  /// In en, this message translates to:
  /// **'WLAN IP'**
  String get toolsProbeWlanIp;

  /// No description provided for @toolsProbeBatteryInfo.
  ///
  /// In en, this message translates to:
  /// **'Battery Info'**
  String get toolsProbeBatteryInfo;

  /// No description provided for @toolsSampleTestPhone.
  ///
  /// In en, this message translates to:
  /// **'Test Phone'**
  String get toolsSampleTestPhone;

  /// No description provided for @toolsSampleOtpCode.
  ///
  /// In en, this message translates to:
  /// **'OTP Code'**
  String get toolsSampleOtpCode;

  /// No description provided for @toolsSampleChineseText.
  ///
  /// In en, this message translates to:
  /// **'Chinese Sample Text'**
  String get toolsSampleChineseText;

  /// No description provided for @toolsSnippetAccountLabel.
  ///
  /// In en, this message translates to:
  /// **'{name} · Account'**
  String toolsSnippetAccountLabel(String name);

  /// No description provided for @toolsSnippetPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'{name} · Password'**
  String toolsSnippetPasswordLabel(String name);

  /// No description provided for @mirrorToastScreenshotSavedCopied.
  ///
  /// In en, this message translates to:
  /// **'Screenshot saved & copied'**
  String get mirrorToastScreenshotSavedCopied;

  /// No description provided for @mirrorToastScreenshotSaved.
  ///
  /// In en, this message translates to:
  /// **'Screenshot saved'**
  String get mirrorToastScreenshotSaved;

  /// No description provided for @mirrorToastRecordingStarted.
  ///
  /// In en, this message translates to:
  /// **'Recording started...'**
  String get mirrorToastRecordingStarted;

  /// No description provided for @mirrorToastScreenOff.
  ///
  /// In en, this message translates to:
  /// **'Screen off (Alt+Shift+O to wake)'**
  String get mirrorToastScreenOff;

  /// No description provided for @mirrorToastScreenOn.
  ///
  /// In en, this message translates to:
  /// **'Phone screen turned on'**
  String get mirrorToastScreenOn;

  /// No description provided for @mirrorToastActionFailed.
  ///
  /// In en, this message translates to:
  /// **'Action failed: {error}'**
  String mirrorToastActionFailed(String error);

  /// No description provided for @iosNavTitle.
  ///
  /// In en, this message translates to:
  /// **'iOS / iPadOS'**
  String get iosNavTitle;

  /// No description provided for @iosNavSubtitleDefault.
  ///
  /// In en, this message translates to:
  /// **'AirPlay 2 + WDA Control'**
  String get iosNavSubtitleDefault;

  /// No description provided for @iosNavSubtitleMirroring.
  ///
  /// In en, this message translates to:
  /// **'AirPlay Mirroring Live'**
  String get iosNavSubtitleMirroring;

  /// No description provided for @iosNavSubtitleListening.
  ///
  /// In en, this message translates to:
  /// **'AirPlay Listening...'**
  String get iosNavSubtitleListening;

  /// No description provided for @iosNavSubtitleControlled.
  ///
  /// In en, this message translates to:
  /// **'WDA Control Connected'**
  String get iosNavSubtitleControlled;

  /// No description provided for @iosWorkspaceTitle.
  ///
  /// In en, this message translates to:
  /// **'iOS & iPadOS Mirroring & Control'**
  String get iosWorkspaceTitle;

  /// No description provided for @iosWorkspaceSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Decoupled AirPlay 2 wireless display + pure-software WebDriverAgent (WDA) touch & keyboard control.'**
  String get iosWorkspaceSubtitle;

  /// No description provided for @iosRefreshEnv.
  ///
  /// In en, this message translates to:
  /// **'Refresh Env'**
  String get iosRefreshEnv;

  /// No description provided for @iosAirPlayCardTitle.
  ///
  /// In en, this message translates to:
  /// **'AirPlay 2 Wireless Mirroring'**
  String get iosAirPlayCardTitle;

  /// No description provided for @iosAirPlayCardDesc.
  ///
  /// In en, this message translates to:
  /// **'Zero-cable, zero-signing 60fps mirroring & audio for iPhone and iPad via UxPlay.'**
  String get iosAirPlayCardDesc;

  /// No description provided for @iosAirPlayStart.
  ///
  /// In en, this message translates to:
  /// **'Start AirPlay Receiver'**
  String get iosAirPlayStart;

  /// No description provided for @iosAirPlayStop.
  ///
  /// In en, this message translates to:
  /// **'Stop Receiver'**
  String get iosAirPlayStop;

  /// No description provided for @iosAirPlayStatusStopped.
  ///
  /// In en, this message translates to:
  /// **'Stopped'**
  String get iosAirPlayStatusStopped;

  /// No description provided for @iosAirPlayStatusStarting.
  ///
  /// In en, this message translates to:
  /// **'Starting...'**
  String get iosAirPlayStatusStarting;

  /// No description provided for @iosAirPlayStatusListening.
  ///
  /// In en, this message translates to:
  /// **'Listening for iPhone / iPad'**
  String get iosAirPlayStatusListening;

  /// No description provided for @iosAirPlayStatusMirroring.
  ///
  /// In en, this message translates to:
  /// **'Mirroring Live'**
  String get iosAirPlayStatusMirroring;

  /// No description provided for @iosAirPlayStatusError.
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get iosAirPlayStatusError;

  /// No description provided for @iosEnvUxPlayReady.
  ///
  /// In en, this message translates to:
  /// **'UxPlay Ready ({source})'**
  String iosEnvUxPlayReady(String source);

  /// No description provided for @iosEnvUxPlayMissing.
  ///
  /// In en, this message translates to:
  /// **'UxPlay Not Found'**
  String get iosEnvUxPlayMissing;

  /// No description provided for @iosEnvUxPlayMissingHint.
  ///
  /// In en, this message translates to:
  /// **'Install UxPlay (Windows: uxplay-windows / MSYS2; macOS: brew install uxplay; Linux: apt install uxplay) or select the uxplay executable manually.'**
  String get iosEnvUxPlayMissingHint;

  /// No description provided for @iosEnvBrowseUxPlay.
  ///
  /// In en, this message translates to:
  /// **'Select uxplay'**
  String get iosEnvBrowseUxPlay;

  /// No description provided for @iosEnvClearUxPlay.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get iosEnvClearUxPlay;

  /// No description provided for @iosEnvBonjourNative.
  ///
  /// In en, this message translates to:
  /// **'mDNS: macOS Native'**
  String get iosEnvBonjourNative;

  /// No description provided for @iosEnvBonjourRunning.
  ///
  /// In en, this message translates to:
  /// **'Bonjour: Running'**
  String get iosEnvBonjourRunning;

  /// No description provided for @iosEnvBonjourStopped.
  ///
  /// In en, this message translates to:
  /// **'Bonjour: Stopped'**
  String get iosEnvBonjourStopped;

  /// No description provided for @iosEnvBonjourMissing.
  ///
  /// In en, this message translates to:
  /// **'Bonjour: Missing (Windows requires Bonjour)'**
  String get iosEnvBonjourMissing;

  /// No description provided for @iosEnvUsbBridgeReady.
  ///
  /// In en, this message translates to:
  /// **'USB Forwarder: {tool}'**
  String iosEnvUsbBridgeReady(String tool);

  /// No description provided for @iosEnvUsbBridgeMissing.
  ///
  /// In en, this message translates to:
  /// **'USB Forwarder: None (Wi-Fi WDA ready)'**
  String get iosEnvUsbBridgeMissing;

  /// No description provided for @iosReceiverNameLabel.
  ///
  /// In en, this message translates to:
  /// **'AirPlay Receiver Name'**
  String get iosReceiverNameLabel;

  /// No description provided for @iosResolutionLabel.
  ///
  /// In en, this message translates to:
  /// **'Resolution'**
  String get iosResolutionLabel;

  /// No description provided for @iosFpsLabel.
  ///
  /// In en, this message translates to:
  /// **'Frame Rate'**
  String get iosFpsLabel;

  /// No description provided for @iosAudioToggle.
  ///
  /// In en, this message translates to:
  /// **'Forward Device Audio'**
  String get iosAudioToggle;

  /// No description provided for @iosLowLatencyToggle.
  ///
  /// In en, this message translates to:
  /// **'Low-Latency Sync'**
  String get iosLowLatencyToggle;

  /// No description provided for @iosPinToggle.
  ///
  /// In en, this message translates to:
  /// **'Require 4-Digit PIN'**
  String get iosPinToggle;

  /// No description provided for @iosPinCodeHint.
  ///
  /// In en, this message translates to:
  /// **'4 digits (blank = random)'**
  String get iosPinCodeHint;

  /// No description provided for @iosActivePinBanner.
  ///
  /// In en, this message translates to:
  /// **'Active AirPlay PIN: {pin}'**
  String iosActivePinBanner(String pin);

  /// No description provided for @iosConnectedDeviceLabel.
  ///
  /// In en, this message translates to:
  /// **'Connected: {name}'**
  String iosConnectedDeviceLabel(String name);

  /// No description provided for @iosAirPlayGuideTitle.
  ///
  /// In en, this message translates to:
  /// **'How to Mirror (iPhone & iPad)'**
  String get iosAirPlayGuideTitle;

  /// No description provided for @iosAirPlayGuideSteps.
  ///
  /// In en, this message translates to:
  /// **'1. Keep PC and iPhone/iPad on the same Wi-Fi.\n2. Click \"Start AirPlay Receiver\" above.\n3. Open Control Center on iPhone/iPad → tap Screen Mirroring → select \"{name}\".'**
  String iosAirPlayGuideSteps(String name);

  /// No description provided for @iosAirPlayConsoleTitle.
  ///
  /// In en, this message translates to:
  /// **'AirPlay Receiver Logs'**
  String get iosAirPlayConsoleTitle;

  /// No description provided for @iosWdaCardTitle.
  ///
  /// In en, this message translates to:
  /// **'Pure-Software Touch & Keyboard Control (WDA)'**
  String get iosWdaCardTitle;

  /// No description provided for @iosWdaCardDesc.
  ///
  /// In en, this message translates to:
  /// **'Pixel-accurate tap, swipe, scroll, keyboard typing & hardware keys for iOS and iPadOS — no hardware dongle needed.'**
  String get iosWdaCardDesc;

  /// No description provided for @iosWdaEndpointLabel.
  ///
  /// In en, this message translates to:
  /// **'WDA Endpoint URL'**
  String get iosWdaEndpointLabel;

  /// No description provided for @iosWdaMjpegPortLabel.
  ///
  /// In en, this message translates to:
  /// **'MJPEG Port'**
  String get iosWdaMjpegPortLabel;

  /// No description provided for @iosWdaAutoForwardUsb.
  ///
  /// In en, this message translates to:
  /// **'Auto USB Port Forward (8100 / 9100)'**
  String get iosWdaAutoForwardUsb;

  /// No description provided for @iosWdaConnect.
  ///
  /// In en, this message translates to:
  /// **'Connect WDA'**
  String get iosWdaConnect;

  /// No description provided for @iosWdaConnecting.
  ///
  /// In en, this message translates to:
  /// **'Connecting...'**
  String get iosWdaConnecting;

  /// No description provided for @iosWdaDisconnect.
  ///
  /// In en, this message translates to:
  /// **'Disconnect'**
  String get iosWdaDisconnect;

  /// No description provided for @iosWdaStatusConnected.
  ///
  /// In en, this message translates to:
  /// **'WDA Connected'**
  String get iosWdaStatusConnected;

  /// No description provided for @iosWdaStatusDisconnected.
  ///
  /// In en, this message translates to:
  /// **'Not Connected'**
  String get iosWdaStatusDisconnected;

  /// No description provided for @iosWdaTransportMjpeg.
  ///
  /// In en, this message translates to:
  /// **'Live MJPEG'**
  String get iosWdaTransportMjpeg;

  /// No description provided for @iosWdaTransportPoll.
  ///
  /// In en, this message translates to:
  /// **'Screenshot Sync'**
  String get iosWdaTransportPoll;

  /// No description provided for @iosWdaUsbForwardedBadge.
  ///
  /// In en, this message translates to:
  /// **'USB Tunnel'**
  String get iosWdaUsbForwardedBadge;

  /// No description provided for @iosWdaCanvasEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Interactive iOS / iPadOS Control Canvas'**
  String get iosWdaCanvasEmptyTitle;

  /// No description provided for @iosWdaCanvasEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Connect WebDriverAgent above to click, long-press, drag/swipe, scroll, and type directly on your iPhone or iPad screen.\nTip: Pair with AirPlay 2 on the left for 60fps audio/video + WDA precision control.'**
  String get iosWdaCanvasEmptyHint;

  /// No description provided for @iosWdaCanvasInteractionHint.
  ///
  /// In en, this message translates to:
  /// **'Click = Tap · Long-press = Hold · Drag = Swipe · Wheel = Scroll'**
  String get iosWdaCanvasInteractionHint;

  /// No description provided for @iosWdaActionHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get iosWdaActionHome;

  /// No description provided for @iosWdaActionLock.
  ///
  /// In en, this message translates to:
  /// **'Lock'**
  String get iosWdaActionLock;

  /// No description provided for @iosWdaActionUnlock.
  ///
  /// In en, this message translates to:
  /// **'Unlock'**
  String get iosWdaActionUnlock;

  /// No description provided for @iosWdaActionVolDown.
  ///
  /// In en, this message translates to:
  /// **'Vol -'**
  String get iosWdaActionVolDown;

  /// No description provided for @iosWdaActionVolUp.
  ///
  /// In en, this message translates to:
  /// **'Vol +'**
  String get iosWdaActionVolUp;

  /// No description provided for @iosWdaActionRefreshSize.
  ///
  /// In en, this message translates to:
  /// **'Sync Rotation'**
  String get iosWdaActionRefreshSize;

  /// No description provided for @iosWdaActionScreenshot.
  ///
  /// In en, this message translates to:
  /// **'Screenshot'**
  String get iosWdaActionScreenshot;

  /// No description provided for @iosWdaScreenshotSaved.
  ///
  /// In en, this message translates to:
  /// **'iOS screenshot saved: {path}'**
  String iosWdaScreenshotSaved(String path);

  /// No description provided for @iosWdaTypeHint.
  ///
  /// In en, this message translates to:
  /// **'Type text to send to iPhone / iPad (supports CJK & English)...'**
  String get iosWdaTypeHint;

  /// No description provided for @iosWdaSendTextBtn.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get iosWdaSendTextBtn;

  /// No description provided for @iosWdaSetupGuideTitle.
  ///
  /// In en, this message translates to:
  /// **'How to Enable WDA Control (One-Time Setup)'**
  String get iosWdaSetupGuideTitle;

  /// No description provided for @iosWdaSetupGuideBody.
  ///
  /// In en, this message translates to:
  /// **'1. Enable Developer Mode on iPhone/iPad (Settings → Privacy & Security → Developer Mode).\n2. Install & launch Appium WebDriverAgent (WDA) on the device.\n3. Connect over USB with iproxy / pymobiledevice3 / go-ios (auto-forwarded to 127.0.0.1:8100), or enter the device Wi-Fi WDA URL directly.'**
  String get iosWdaSetupGuideBody;

  /// No description provided for @iosTabAirPlay.
  ///
  /// In en, this message translates to:
  /// **'Apple AirPlay'**
  String get iosTabAirPlay;

  /// No description provided for @iosDownloadUxPlay.
  ///
  /// In en, this message translates to:
  /// **'1-Click Download UxPlay'**
  String get iosDownloadUxPlay;

  /// No description provided for @iosInstallUxPlayBrew.
  ///
  /// In en, this message translates to:
  /// **'Install via Homebrew'**
  String get iosInstallUxPlayBrew;

  /// No description provided for @iosImportUxPlayZip.
  ///
  /// In en, this message translates to:
  /// **'Import Offline ZIP'**
  String get iosImportUxPlayZip;

  /// No description provided for @iosRuntimeCardTitle.
  ///
  /// In en, this message translates to:
  /// **'iOS / iPadOS AirPlay Runtime (UxPlay)'**
  String get iosRuntimeCardTitle;

  /// No description provided for @iosRuntimeCardDesc.
  ///
  /// In en, this message translates to:
  /// **'Bundled in Windows releases or downloaded on demand into app data dir (Custom → Managed → Bundled → PATH).'**
  String get iosRuntimeCardDesc;

  /// No description provided for @iosAirPlayListeningTileTitle.
  ///
  /// In en, this message translates to:
  /// **'AirPlay Listening'**
  String get iosAirPlayListeningTileTitle;

  /// No description provided for @iosAirPlayListeningTileSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Screen Mirroring → {name}'**
  String iosAirPlayListeningTileSubtitle(String name);

  /// No description provided for @iosSourceBundled.
  ///
  /// In en, this message translates to:
  /// **'Built-in'**
  String get iosSourceBundled;

  /// No description provided for @iosSourceManaged.
  ///
  /// In en, this message translates to:
  /// **'Downloaded'**
  String get iosSourceManaged;

  /// No description provided for @iosSourceCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get iosSourceCustom;

  /// No description provided for @iosOpenIosPanel.
  ///
  /// In en, this message translates to:
  /// **'Open Control Panel'**
  String get iosOpenIosPanel;

  /// No description provided for @iosOnboardingBtn.
  ///
  /// In en, this message translates to:
  /// **'Mirror iPhone / iPad'**
  String get iosOnboardingBtn;

  /// No description provided for @iosOnboardingCardTitle.
  ///
  /// In en, this message translates to:
  /// **'iOS & iPadOS Mirroring + Control'**
  String get iosOnboardingCardTitle;

  /// No description provided for @iosOnboardingCardSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Zero-signing AirPlay 2 (60fps + audio) & pure-software WDA touch/keyboard control. Plug USB or enable AirPlay to appear in Devices.'**
  String get iosOnboardingCardSubtitle;

  /// No description provided for @guideBtnTooltip.
  ///
  /// In en, this message translates to:
  /// **'Quick Start & Feature Guide'**
  String get guideBtnTooltip;

  /// No description provided for @guideDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'fScrcpy Quick Start & Feature Guide'**
  String get guideDialogTitle;

  /// No description provided for @guideDialogSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Review core workflows and jump directly into Android, iOS / iPadOS, IDE Bridge, or Files guides anytime.'**
  String get guideDialogSubtitle;

  /// No description provided for @guideAndroidTitle.
  ///
  /// In en, this message translates to:
  /// **'Android Mirroring & Wireless Debugging'**
  String get guideAndroidTitle;

  /// No description provided for @guideAndroidDesc.
  ///
  /// In en, this message translates to:
  /// **'Plug USB or pair via Android 11+ QR/Code. Double-click any device in the sidebar to cast with UHID keyboard & companion toolbar.'**
  String get guideAndroidDesc;

  /// No description provided for @guideAndroidShortcutsBtn.
  ///
  /// In en, this message translates to:
  /// **'Controls Guide'**
  String get guideAndroidShortcutsBtn;

  /// No description provided for @guideIosSettingsBtn.
  ///
  /// In en, this message translates to:
  /// **'iOS Settings'**
  String get guideIosSettingsBtn;

  /// No description provided for @guideFilesTitle.
  ///
  /// In en, this message translates to:
  /// **'MT Dual-Pane Files, Logcat & Crash Time Machine'**
  String get guideFilesTitle;

  /// No description provided for @guideFilesDesc.
  ///
  /// In en, this message translates to:
  /// **'Marquee select & drag-copy across device folders, 60fps Logcat with App Picker, 30s rolling buffer recording & auto crash bundles.'**
  String get guideFilesDesc;

  /// No description provided for @guideFilesBtn.
  ///
  /// In en, this message translates to:
  /// **'Files Guide'**
  String get guideFilesBtn;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'es', 'ja', 'ko', 'zh'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when language+script codes are specified.
  switch (locale.languageCode) {
    case 'zh':
      {
        switch (locale.scriptCode) {
          case 'Hant':
            return AppLocalizationsZhHant();
        }
        break;
      }
  }

  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
    case 'ja':
      return AppLocalizationsJa();
    case 'ko':
      return AppLocalizationsKo();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
