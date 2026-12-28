// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Korean (`ko`).
class AppLocalizationsKo extends AppLocalizations {
  AppLocalizationsKo([String locale = 'ko']) : super(locale);

  @override
  String get coreOpenFolder => '폴더 열기';

  @override
  String coreTimeMachineSavedCrashFor(Object pkg, Object activityCount) {
    return '타임머신이 $pkg 크래시를 저장했습니다 ($activityCount개의 Activity 이벤트)';
  }

  @override
  String coreCrashTimeMachineActiveOn(Object watchedDevices) {
    return '크래시 타임머신이 $watchedDevices대의 기기를 모니터링 중입니다 (클릭하여 설정)';
  }

  @override
  String coreTimeMachineActiveDeviceS(
    Object watchedDevices,
    Object latestPackage,
  ) {
    return '타임머신 활성 ($watchedDevices대 기기) · 최근 크래시: $latestPackage (클릭하여 폴더 열기)';
  }

  @override
  String get coreTimeMachine => '타임머신';

  @override
  String coreTimeMachine2(Object capturedCount) {
    return '타임머신 ($capturedCount)';
  }

  @override
  String get coreFiltersOutUnrelatedBackgroundSystem =>
      '무관한 백그라운드 시스템 및 제조사 데몬 크래시를 자동으로 필터링하여 현재 사용 중인 포그라운드 앱의 크래시만 기록합니다.';

  @override
  String get coreActiveForegroundApplicationOnly => '현재 포그라운드 앱만 기록';

  @override
  String get coreEnableAutomaticCrashRecording => '자동 크래시 기록 활성화';

  @override
  String get coreContinuouslyRecordsActivityLifecycleTrails =>
      'ADB Server TCP 채널을 통해 Activity 수명 주기 기록을 지속적으로 수집합니다. 실행 중인 Android 앱에서 크래시 또는 ANR이 발생하면 전체 리포트(스택 트레이스, Activity 타임라인, Task/Fragment 덤프, Logcat 및 스크린샷)를 캡처 폴더에 자동 저장합니다.';

  @override
  String get coreCrashTimeMachine => '크래시 타임머신';

  @override
  String get coreAutoReconnectWithin20sAfter => '예기치 않은 연결 끊김 후 20초 내 자동 재연결';

  @override
  String get coreAutomaticallyRelaunchMirroringIfA =>
      'USB 케이블 접촉 불량이나 Wi-Fi 끊김 등으로 연결이 중단된 후 20초 이내에 동일 기기가 다시 온라인 상태가 되면 미러링을 자동 재시작합니다(수동으로 창을 닫은 경우 제외).';

  @override
  String get coreAutoReconnectMirroring => '미러링 자동 재연결';

  @override
  String get coreArrangeAllActiveMirrorWindows =>
      '활성화된 모든 미러링 창을 겹치지 않게 나란히 정렬';

  @override
  String get coreTile => '창 정렬';

  @override
  String get coreTileWindows => '창 나란히 정렬';

  @override
  String get coreSettingsChangedSinceThisMirror =>
      '미러링 시작 후 설정이 변경되었습니다 — 클릭하면 창 위치와 크기를 유지한 채 즉시 재시작하여 적용합니다';

  @override
  String get coreApplyRestart => '적용 후 재시작';

  @override
  String get coreGamepad3X => 'Gamepad (3.x+)';

  @override
  String get coreStartApp3X => '앱 실행 (3.x+)';

  @override
  String get coreVirtualDisplay3X => '가상 디스플레이 (3.x+)';

  @override
  String get coreCamera => '카메라';

  @override
  String get coreAudio => '오디오';

  @override
  String get coreOnline => '온라인';

  @override
  String get coreOffline => '오프라인';

  @override
  String get coreActivate => '활성화';

  @override
  String get coreActive => '활성';

  @override
  String get coreNoAdditionalScrcpyVersionsDownloaded =>
      '앱 데이터 디렉터리에 추가로 다운로드된 scrcpy 버전이 없습니다.';

  @override
  String coreCurrentlyUsingBuiltInRuntime(Object dir) {
    return '현재 내장 런타임($dir)을 사용 중입니다.';
  }

  @override
  String get coreUseSystemPath => '시스템 PATH 사용';

  @override
  String get coreUseBuiltIn => '내장 런타임 사용';

  @override
  String get coreInstalledIsolatedVersionsRollbackReady => '설치된 격리 버전 (롤백 가능)';

  @override
  String get coreReinstall => '재설치';

  @override
  String get coreDownloadHotUpdate => '다운로드 및 핫 업데이트';

  @override
  String get coreCancelDownload => '다운로드 취소';

  @override
  String get coreImportOfflineArchiveZipTar =>
      '오프라인 압축 파일 가져오기 (.zip / .tar.gz)';

  @override
  String get coreCheckUpdates => '업데이트 확인';

  @override
  String get coreLeaveBlankForOfficialGithub => '비워 두면 공식 GitHub Releases 사용';

  @override
  String get coreCustomManifestJsonOptional => '사용자 지정 Manifest JSON (선택)';

  @override
  String get coreEGHttpsGhProxy => '예: https://gh-proxy.com/';

  @override
  String get coreGithubMirrorPrefixOptional => 'GitHub 미러 접두사 (선택)';

  @override
  String get coreLookupOrderCustomPathApp =>
      '탐색 순서: 사용자 지정 경로 > 앱 데이터 디렉터리 > 내장 런타임 > 시스템 PATH. 다운로드된 버전은 안전한 롤백을 위해 앱 데이터 디렉터리에 격리 저장됩니다.';

  @override
  String get coreScrcpyRuntimeUpdateOfflineImport =>
      'scrcpy 런타임 업데이트 및 오프라인 가져오기';

  @override
  String get coreCustomizePrimaryAccentColorsAcross =>
      '버튼, 탭 및 강조 표시의 기본 강조 색상을 사용자 지정합니다.';

  @override
  String get coreAccentColorScheme => '강조 색상 테마';

  @override
  String get coreDark => '다크';

  @override
  String get coreLight => '라이트';

  @override
  String get coreSystem => '시스템 설정';

  @override
  String get coreSwitchBetweenLightDarkOr =>
      '라이트, 다크 또는 시스템 테마를 전환합니다. 사이드 툴바도 함께 자동 적용됩니다.';

  @override
  String get coreThemeMode => '테마 모드';

  @override
  String get coreExitApplicationDirectly => '앱 즉시 종료';

  @override
  String get coreMinimizeToSystemTrayHide => '시스템 트레이로 최소화 (작업 표시줄 숨김)';

  @override
  String get coreAskEveryTime => '매번 묻기';

  @override
  String get coreControlWhetherClickingTheClose =>
      '메인 제어 센터 닫기 버튼을 클릭할 때 묻기, 시스템 트레이로 최소화, 또는 즉시 종료할지 설정합니다.';

  @override
  String get coreWhenClosingControlCenter => '제어 센터 닫기 동작';

  @override
  String get coreFollowSystem => '시스템 설정 따름';

  @override
  String get coreSwitchInterfaceLanguageImmediatelyWithout =>
      '재시작 없이 인터페이스 언어를 즉시 전환합니다.';

  @override
  String get coreDisplayLanguage => '표시 언어';

  @override
  String get coreContainerFormat => '컨테이너 형식';

  @override
  String get coreDisableIfYourDeviceIs =>
      '기기가 Android 11 미만이거나 무음 녹화만 필요한 경우 비활성화하세요.';

  @override
  String get coreRecordDeviceAudioAndroid11 => '기기 오디오 함께 녹음 (Android 11+)';

  @override
  String get coreUsesHeadlessScrcpyRecordingWith =>
      '헤드리스 scrcpy 녹화를 사용하여 안전하게 파일 마무리를 수행합니다. 기기의 비트레이트, 해상도 및 FPS 설정을 그대로 사용합니다.';

  @override
  String get coreScreenRecordingOptions => '화면 녹화 옵션';

  @override
  String get coreWhenEnabledCapturingAScreenshot =>
      '활성화하면 스크린샷 촬영 시 PNG 파일을 저장함과 동시에 시스템 클립보드에 이미지를 바로 복사합니다 (Ctrl+V 붙여넣기 가능).';

  @override
  String get coreCopyScreenshotToClipboard => '스크린샷 클립보드 자동 복사';

  @override
  String get coreCaptureSaveDirectorySaved => '캡처 저장 경로가 저장되었습니다';

  @override
  String get coreDefaultDesktop => '기본값 (바탕 화면)';

  @override
  String get coreBrowseFolder => '폴더 찾아보기...';

  @override
  String coreActiveSavePath(Object path) {
    return '현재 저장 경로: $path';
  }

  @override
  String get coreCustomSaveFolderBlankDesktop =>
      '사용자 지정 저장 폴더 (비워 두면 Desktop/fScrcpy)';

  @override
  String get coreLeaveEmptyToSaveInto =>
      '비워 두면 Desktop/fScrcpy 폴더에 타임스탬프(YYYY-MM-DD_HH-mm-ss) 형식으로 저장됩니다.';

  @override
  String get coreCaptureSaveDirectory => '캡처 저장 경로';

  @override
  String get corePreviewGuide => '가이드 미리보기';

  @override
  String get coreAutomaticallyShownOnlyOnYour =>
      '첫 미러링 세션에서만 자동으로 표시됩니다. 여기에서 언제든지 다시 열 수 있습니다.';

  @override
  String get coreFirstTimeMirroringGuide => '초기 미러링 가이드';

  @override
  String get coreAppliesUniformlyToAllDevices =>
      '네이티브 scrcpy --mouse-bind를 통해 모든 기기에 일괄 적용됩니다. 변경 사항은 다음 미러링 시작 시 적용됩니다.';

  @override
  String get coreGlobalMouseNavigationMapping => '전역 마우스 탐색 매핑';

  @override
  String get coreAdbPaths => 'ADB 및 경로';

  @override
  String get coreRuntimeUpdates => '런타임 및 업데이트';

  @override
  String get coreAppearanceColor => '화면 및 색상';

  @override
  String get coreShortcutsControls => '단축키 및 제어';

  @override
  String get coreCaptureRecord => '캡처 및 녹화';

  @override
  String get coreGeneralWindow => '일반 및 창';

  @override
  String get coreRememberMyChoiceChangeableAnytime =>
      '내 선택 기억 (설정 센터에서 언제든지 변경 가능)';

  @override
  String get coreStopManagedScrcpySessionsAnd =>
      '관리 중인 scrcpy 세션을 종료하고 fScrcpy를 닫습니다 (ADB Server는 유지됨)';

  @override
  String get coreExitApplication => '앱 종료';

  @override
  String get coreHideFromTaskbarAndStay =>
      '작업 표시줄에서 숨기고 시스템 트레이에 유지합니다. 트레이 아이콘을 클릭하면 복원됩니다.';

  @override
  String get coreMinimizeToSystemTray => '시스템 트레이로 최소화';

  @override
  String get coreCloseFscrcpy => 'fScrcpy 닫기';

  @override
  String get coreMirrorLogsError => '미러링 로그 (오류)';

  @override
  String get coreActiveMirrors => '활성 미러링';

  @override
  String get coreMirrorLogs => '미러링 로그';

  @override
  String get coreOnline2 => '온라인';

  @override
  String coreAdbServerClickToConfigure(Object address, Object source) {
    return 'ADB Server: $address ($source) · 클릭하여 설정';
  }

  @override
  String get coreAutoFallback => '자동 전환';

  @override
  String get coreCustom => '사용자 지정';

  @override
  String get coreEnvAndroidAdbServerPort => '환경 변수 (ANDROID_ADB_SERVER_PORT)';

  @override
  String get coreDefault => '기본값';

  @override
  String coreAdbDisconnected(Object endpoint) {
    return 'ADB $endpoint 연결 끊김';
  }

  @override
  String coreReconnectingAdb(Object endpoint) {
    return 'ADB $endpoint 재연결 중...';
  }

  @override
  String coreConnectingAdb(Object endpoint) {
    return 'ADB $endpoint 연결 중...';
  }

  @override
  String coreAdbConnected(Object endpoint) {
    return 'ADB $endpoint 연결됨';
  }

  @override
  String get coreConnect => '연결';

  @override
  String get coreDeviceAddress => '기기 주소';

  @override
  String get coreConnectDirectlyViaAdbServer =>
      'ADB Server 프로토콜을 통해 직접 연결합니다 (포트 생략 시 기본값 5555).';

  @override
  String get corePairDevice => '기기 페어링';

  @override
  String get coreEG1921681 => '예: 192.168.1.25:41589';

  @override
  String get coreWirelessDebugPortOptionalAuto => '무선 디버깅 포트 (선택, 페어링 후 자동 연결)';

  @override
  String get coreEG482910 => '예: 482910';

  @override
  String get core6DigitPairingCode => '6자리 페어링 코드';

  @override
  String get coreEG19216812 => '예: 192.168.1.25:37123';

  @override
  String get corePairingIpPort => '페어링 IP 및 포트';

  @override
  String get coreRefreshQrCode => 'QR 코드 새로고침';

  @override
  String get coreWaitingForPhoneBroadcastAdb =>
      '기기 브로드캐스트 대기 중 (_adb-tls-pairing._tcp)...';

  @override
  String get coreOnPhoneDeveloperOptionsWireless =>
      '기기에서: 개발자 옵션 -> 무선 디버깅 -> QR 코드로 기기 페어링';

  @override
  String get coreDirectIp => 'IP 직접 연결';

  @override
  String get corePairingCode => '페어링 코드';

  @override
  String get coreQrPair11 => 'QR 페어링 (11+)';

  @override
  String get coreWirelessAdbConnectPairing => '무선 ADB 연결 및 페어링';

  @override
  String get coreWaitingForScrcpyOutput => 'scrcpy 출력 대기 중...';

  @override
  String get coreCollapseConsole => '콘솔 접기';

  @override
  String get coreClearFinishedSessions => '종료된 세션 지우기';

  @override
  String get coreMirrorLogsCopied => '미러링 로그가 복사되었습니다';

  @override
  String get coreCopySessionLogs => '세션 로그 복사';

  @override
  String get coreAutoScrollPaused => '자동 스크롤 일시정지됨';

  @override
  String get coreAutoScrollEnabled => '자동 스크롤 활성화됨';

  @override
  String get coreStopAll => '모두 중지';

  @override
  String get coreStop => '중지';

  @override
  String get coreNoMirroringSessionsYetLive =>
      '아직 미러링 세션이 없습니다. 미러링을 시작하면 실시간 scrcpy 로그가 여기에 표시됩니다.';

  @override
  String get coreQuickFixRetry => '빠른 수정 및 재시도';

  @override
  String get coreViewLogs => '로그 보기';

  @override
  String coreTotalActiveMirrors(Object count) {
    return '전체 활성 미러링: $count';
  }

  @override
  String get coreEGComAndroidSettings => '예: +com.android.settings';

  @override
  String get coreStartAppPackageOptional => '실행할 앱 패키지 (선택)';

  @override
  String get coreBlankForAutoOrE => '자동은 비워 두기, 예: 1080x2400/420';

  @override
  String get coreVirtualDisplaySpecOptional => '가상 디스플레이 사양 (선택)';

  @override
  String get coreCurrentScrcpyVersionIsBelow =>
      '현재 scrcpy 버전이 3.0 미만입니다. 설정 센터 -> 런타임 및 업데이트에서 업그레이드하세요.';

  @override
  String get coreLaunchAnAppInsideAn =>
      '메인 휴대폰 화면을 방해하지 않고 격리된 가상 디스플레이에서 앱을 실행합니다.';

  @override
  String get coreVirtualDisplayAppWindowScrcpy =>
      '가상 디스플레이 / 앱 창 (scrcpy 3.x+)';

  @override
  String get coreForceAdbForward => 'adb forward 강제';

  @override
  String get corePowerOffOnClose => '종료 시 화면 끄기';

  @override
  String get coreBorderless => '테두리 없음';

  @override
  String get coreAlwaysOnTop => '항상 위에 표시';

  @override
  String get coreShowTouchesT => '터치 표시 (-t)';

  @override
  String get coreStayAwakeW => '화면 켜짐 유지 (-w)';

  @override
  String get coreTurnScreenOffS => '화면 끄고 미러링 (-S)';

  @override
  String get coreAudioForwarding => '오디오 전달';

  @override
  String get coreResetRememberedWindowSizePosition => '기억된 창 크기 및 위치 초기화';

  @override
  String coreSaved(Object w, Object h) {
    return '저장됨 $w×$h';
  }

  @override
  String get coreRememberWindowBounds => '창 크기 및 위치 기억';

  @override
  String get coreTopEdgeAutoHide => '상단 가장자리 자동 숨김';

  @override
  String get coreRightSideToolbar => '오른쪽 사이드 툴바';

  @override
  String get coreUnlimitedNative => '제한 없음 (원본)';

  @override
  String get coreLarge1000Px => '크게 (1000 px)';

  @override
  String get coreStandard800Px => '표준 (800 px)';

  @override
  String get coreCompact640Px => '컴팩트 (640 px)';

  @override
  String get coreAutoFit72Height => '자동 맞춤 (화면 높이 ~72%)';

  @override
  String get coreHideQuickHintBar => '빠른 힌트 표시줄 숨기기';

  @override
  String get coreGotIt => '확인';

  @override
  String get coreKeyboardShortcutsInsideMirrorWindow => '키보드 단축키 (미러링 창 내부)';

  @override
  String get coreWindowCompanionBarTricks => '창 및 사이드 툴바 팁';

  @override
  String get coreMouseNavigationZeroLatencyNative => '마우스 탐색 (네이티브 무지연)';

  @override
  String get coreQuickTipForYourFirst =>
      '첫 미러링 세션 빠른 팁 — 설정 센터 -> 단축키 및 제어에서 언제든지 변경할 수 있습니다.';

  @override
  String get coreMirroringControlsMouseShortcuts => '미러링 제어 및 마우스 단축키';

  @override
  String get coreControlsGuide => '제어 가이드';

  @override
  String get corePassthroughGamesShiftNav => '패스스루 (게임 / Shift+탐색)';

  @override
  String get core3ButtonRBackM => '3버튼 (우클릭:뒤로 · 휠클릭:최근 앱)';

  @override
  String get coreStandardRBackMHome => '표준 (우클릭:뒤로 · 휠클릭:홈)';

  @override
  String get coreMouseShortcuts => '마우스 단축키';

  @override
  String get coreInitialWindowSize => '초기 창 크기';

  @override
  String get coreVideoCodec => '비디오 코덱';

  @override
  String get coreMaxFps => '최대 FPS';

  @override
  String get coreVideoBitrate => '비디오 비트레이트';

  @override
  String get coreNativeResolution => '원본 해상도';

  @override
  String get coreMaxSize => '최대 크기';

  @override
  String get coreBatterySaver12804mOff => '절전 모드 (1280 · 4M · 화면 끄기)';

  @override
  String get coreHighQualityNative16mH => '고화질 (원본 · 16M · H.265)';

  @override
  String get coreDailyDev192012m => '일상 개발 (1920 · 12M)';

  @override
  String get corePresets => '프리셋:';

  @override
  String coreFailed(Object label, Object e) {
    return '$label 실패: $e';
  }

  @override
  String coreRecordingFailed(Object err) {
    return '녹화 실패: $err';
  }

  @override
  String coreRecordingSaved(Object path) {
    return '녹화 저장됨: $path';
  }

  @override
  String coreRecordingStarted(Object path) {
    return '녹화 시작됨: $path';
  }

  @override
  String get coreOpenCaptureFolder => '캡처 폴더 열기';

  @override
  String get coreCopyToClipboard => '클립보드에 복사';

  @override
  String get coreSaving => '저장 중...';

  @override
  String coreStop2(Object duration) {
    return '중지 ($duration)';
  }

  @override
  String get coreRecord => '녹화';

  @override
  String get coreCopied => '복사됨';

  @override
  String get coreSaved2 => '저장됨';

  @override
  String get coreCapturing => '캡처 중...';

  @override
  String get coreScreenshot => '스크린샷';

  @override
  String get coreRotateScreen => '화면 회전';

  @override
  String get corePhoneScreenIsOffClick => '기기 화면이 꺼져 있습니다 · 클릭하여 화면 켜기';

  @override
  String get coreTurnPhoneScreenOffWhile => '미러링을 유지하면서 기기 화면만 끄기';

  @override
  String get coreScreenOff => '화면 끄기';

  @override
  String get corePowerWake => '전원 / 화면 켜기';

  @override
  String get coreVolume => '볼륨 -';

  @override
  String get coreVolume2 => '볼륨 +';

  @override
  String get coreNotifications => '알림창';

  @override
  String get coreRecents => '최근 앱';

  @override
  String get coreHome => '홈';

  @override
  String get coreBack => '뒤로';

  @override
  String get coreQuickRemote => '빠른 리모컨:';

  @override
  String get coreInstallScrcpyFirst => '먼저 scrcpy 설치';

  @override
  String get coreStartMirroring => '미러링 시작';

  @override
  String coreStopPid(Object pid) {
    return '중지 (PID $pid)';
  }

  @override
  String get coreGlobalProfileWindowBoundsSaved => '전역 프로필 (창 위치는 기기별로 저장)';

  @override
  String get coreMirroringConfigPresets => '미러링 설정 및 프리셋';

  @override
  String get coreOneClickHttpCaptureProxy =>
      '원클릭 HTTP 캡처 프록시 전환, 하드웨어 제어 바 및 사용자 지정 ADB Shell 명령 스니펫을 지원합니다.';

  @override
  String get coreShortcutsSnippetsSprint4 => '빠른 명령 및 스니펫 (Sprint 4)';

  @override
  String get coreFixedSizeRingBufferWith =>
      '고정 크기 링 버퍼와 스로틀링 UI 갱신, 패키지-PID 자동 추적, 레벨 및 정규식 필터링을 지원합니다.';

  @override
  String get coreLiveLogcatViewerSprint3 => '실시간 Logcat 뷰어 (Sprint 3)';

  @override
  String get coreBuiltOnAdbSyncBinary =>
      'ADB sync 바이너리 프로토콜 기반으로 디렉터리 탐색, 드래그 앤 드롭 전송, 실시간 바이트 진행률 및 취소를 지원합니다.';

  @override
  String get coreVisualFileExplorerSprint3 => '시각적 파일 탐색기 (Sprint 3)';

  @override
  String get corePackageSearchDragAndDrop =>
      '패키지 검색, 드래그 앤 드롭 APK / Split APKs 설치, APK 내보내기 및 포그라운드 Activity 검사를 지원합니다.';

  @override
  String get coreAppManagerSprint3 => '앱 관리자 (Sprint 3)';

  @override
  String coreInspectionWarning(Object err) {
    return '정보 조회 경고: $err';
  }

  @override
  String get coreTransport => '전송 방식';

  @override
  String get coreNormalizedUid => '정규화된 UID';

  @override
  String get coreDisplay => '디스플레이';

  @override
  String get coreAndroid => 'Android';

  @override
  String get coreModel => '모델';

  @override
  String get coreManufacturer => '제조사';

  @override
  String get coreConnectionIdentity => '연결 및 식별 정보';

  @override
  String get coreHardwareSystem => '하드웨어 및 시스템';

  @override
  String get coreInstallRuntime => '런타임 설치';

  @override
  String get coreDownloadTheLatestOfficialScrcpy =>
      '설정 센터에서 최신 공식 scrcpy를 다운로드하거나 로컬 zip 압축 파일을 가져올 수 있습니다.';

  @override
  String get coreScrcpyRuntimeNotInstalled => 'scrcpy 런타임이 설치되지 않음';

  @override
  String get coreShellCommandsAreCurrentlyUnavailable =>
      '현재 Shell 명령을 사용할 수 없습니다. USB 케이블 또는 Wi-Fi 연결 상태를 확인하세요.';

  @override
  String get corePleaseTapAllowUsbDebugging =>
      '계속하려면 Android 기기 화면에서 \"USB 디버깅 허용\"을 탭하세요.';

  @override
  String coreDeviceStatus(Object stateLabel) {
    return '기기 상태: $stateLabel';
  }

  @override
  String coreCopied2(Object label, Object val) {
    return '$label 복사됨: $val';
  }

  @override
  String coreFailedToLaunchMirror(Object e) {
    return '미러링 실행 실패: $e';
  }

  @override
  String coreDisconnectFailed(Object e) {
    return '연결 해제 실패: $e';
  }

  @override
  String coreSwitchToWiFiFailed(Object e) {
    return 'Wi-Fi 전환 실패: $e';
  }

  @override
  String coreDisconnected(Object addr) {
    return '$addr 연결 해제됨';
  }

  @override
  String coreConnectedTo(Object addr) {
    return '$addr에 연결됨';
  }

  @override
  String coreEnablingTcpip5555ForAnd(Object name, Object ip) {
    return '$name의 tcpip 5555를 활성화하고 $ip:5555에 연결 중...';
  }

  @override
  String get coreNoWlanIpDetectedConnect =>
      'WLAN IP가 감지되지 않았습니다. 기기를 동일한 Wi-Fi에 연결한 후 기기 정보를 새로고침하세요.';

  @override
  String get coreDeviceAlias => '기기 별칭';

  @override
  String coreAliasBindsToNormalizedHardware(Object uid) {
    return '별칭은 정규화된 하드웨어 UID($uid)에 연결되어 USB / Wi-Fi 전환 시에도 유지됩니다. 비워 두면 기본 모델명으로 복원됩니다.';
  }

  @override
  String get coreSetDeviceAlias => '기기 별칭 설정';

  @override
  String get coreRefreshDeviceDetails => '기기 정보 새로고침';

  @override
  String get coreRenameDeviceAlias => '기기 별칭 변경';

  @override
  String coreDirectUsbCableConnectionSerial(Object serial) {
    return 'USB 케이블 직접 연결\n시리얼: $serial';
  }

  @override
  String coreDirectTcpIpWirelessConnection(Object serial) {
    return '직접 TCP/IP 무선 연결\n주소: $serial';
  }

  @override
  String coreAutoDiscoveredViaAndroidWireless(Object serial) {
    return 'Android 무선 디버깅(mDNS TLS)을 통해 자동 검색됨\nADB ID: $serial';
  }

  @override
  String get coreAutoDiscoveredMdnsTls => '자동 검색됨 (mDNS TLS)';

  @override
  String get coreAutoMdns => '자동 mDNS';

  @override
  String get coreWiFiIp => 'Wi-Fi IP';

  @override
  String get coreAutoDiscovered => '자동 검색됨';

  @override
  String get coreExpandCollapseConnections => '연결 목록 펼치기 / 접기';

  @override
  String get coreCopyDeviceId => '기기 ID 복사';

  @override
  String coreRemovedOfflineDevice(Object name) {
    return '오프라인 기기 제거됨: $name';
  }

  @override
  String get coreRemoveOfflineDevice => '오프라인 기기 제거';

  @override
  String get coreDisconnectThisWiFiChannel => '이 Wi-Fi 채널 연결 해제';

  @override
  String coreLinks(Object count) {
    return '$count개 연결';
  }

  @override
  String get coreDisconnect => '연결 해제';

  @override
  String get coreSwitchToWiFi => 'Wi-Fi로 전환';

  @override
  String get coreLive => '미러링 중';

  @override
  String get coreInstallScrcpy => 'scrcpy 설치';

  @override
  String get coreStopMirroring => '미러링 중지';

  @override
  String get coreMirrorNow => '지금 미러링';

  @override
  String get coreReconnectAdbServer => 'ADB Server 재연결';

  @override
  String get coreOpenRuntimeSettings => '런타임 설정 열기';

  @override
  String get coreInstallTheBundledOnlineScrcpy =>
      '설정 센터에서 내장/온라인 scrcpy 런타임(adb 포함)을 설치하거나 사용자 지정 adb 경로를 설정하세요.';

  @override
  String get coreAdbEnvironmentNotFound => 'ADB 환경을 찾을 수 없음';

  @override
  String get corePlugInAUsbDevice =>
      'USB 디버깅이 활성화된 기기를 연결하거나 QR 코드 / 페어링 코드로 무선 페어링하세요.';

  @override
  String get coreWaitingForAndroidDevices => 'Android 기기 대기 중';

  @override
  String get coreWaitingForAdbServer => 'ADB Server 대기 중...';

  @override
  String get coreNoDevicesDetectedConnectVia =>
      '감지된 기기가 없습니다\nUSB 디버깅으로 연결하거나 위에서 무선 페어링을 사용하세요';

  @override
  String get coreRetry => '재시도';

  @override
  String get coreConnectingToAdbServer => 'ADB Server에 연결 중...';

  @override
  String coreConnectedDirectlyToAdbServer(Object endpoint) {
    return 'ADB Server에 직접 연결됨 ($endpoint)';
  }

  @override
  String get coreShortcuts => '빠른 명령';

  @override
  String get coreFiles => '파일';

  @override
  String get coreApps => '앱';

  @override
  String get coreOverviewMirror => '개요 및 미러링';

  @override
  String get coreH264BestCompat => 'H.264 (최고 호환성)';

  @override
  String get coreUnknown => '알 수 없음';

  @override
  String get coreAuthorizing => '인증 중';

  @override
  String get coreUnauthorized => '미인증';

  @override
  String get coreOffline2 => '오프라인';

  @override
  String get coreOnline3 => '온라인';

  @override
  String get coreMissing => '없음';

  @override
  String get coreSystemPath => '시스템 PATH';

  @override
  String get coreBuiltIn => '내장';

  @override
  String get coreAppDataDir => '앱 데이터 디렉터리';

  @override
  String get coreCustomPath => '사용자 지정 경로';

  @override
  String get coreNotReady => '준비되지 않음';

  @override
  String get coreNotFound => '찾을 수 없음';

  @override
  String get coreNotInstalled => '미설치';

  @override
  String get coreDetecting => '감지 중...';

  @override
  String get coreBrowse => '찾아보기...';

  @override
  String get coreClear => '지우기';

  @override
  String get coreDismiss => '닫기';

  @override
  String get coreCopy => '복사';

  @override
  String get coreSave => '저장';

  @override
  String get coreCancel => '취소';

  @override
  String get coreClose => '닫기';

  @override
  String get coreBackToDevices => '기기로 돌아가기';

  @override
  String get coreSettingsCenter => '설정 센터';

  @override
  String get coreDoubleClickToCast => '더블 클릭하여 미러링';

  @override
  String get coreDevices => '기기';

  @override
  String get coreWirelessQrPair => '무선 / QR 페어링';

  @override
  String coreScreenshotCopiedSaved(Object path) {
    return '스크린샷이 클립보드에 복사되고 저장되었습니다: $path';
  }

  @override
  String coreScreenshotSaved(Object path) {
    return '스크린샷 저장됨: $path';
  }

  @override
  String coreCloseDialogBodyActive(Object activeMirrors) {
    return '현재 실행 중인 미러링 세션이 $activeMirrors개 있습니다. 시스템 트레이로 최소화하여 미러링을 유지할지, 앱을 완전히 종료할지 선택하세요.';
  }

  @override
  String get coreCloseDialogBodyIdle => '메인 제어 센터를 닫을 때 fScrcpy의 동작을 선택하세요:';

  @override
  String coreBatteryLevel(Object level) {
    return '배터리 $level%';
  }

  @override
  String coreLatestReleaseUpdateAvailable(Object ver) {
    return '최신: scrcpy v$ver (업데이트 가능)';
  }

  @override
  String coreLatestReleaseUpToDate(Object ver) {
    return '최신: scrcpy v$ver (최신 버전)';
  }

  @override
  String shellDropApkFilesOrRegular(Object deviceName) {
    return '$deviceName에 전송할 .apk 또는 일반 파일을 드롭하세요.';
  }

  @override
  String get shellNothingToTransfer => '전송할 파일 없음';

  @override
  String shellDiscoversApkFilesInsideDropped(Object deviceName) {
    return '드롭한 폴더에서 .apk 파일을 찾아 $deviceName에 설치합니다.';
  }

  @override
  String shellDropToScanFolderS(Object directoryCount) {
    return '놓아서 $directoryCount개 폴더의 APK 스캔';
  }

  @override
  String shellPushToSdcardDownloadPure(Object deviceName) {
    return '$deviceName · /sdcard/Download로 전송 (순수 ADB sync)';
  }

  @override
  String shellDropToSendFiles(Object regularFileCount) {
    return '놓아서 $regularFileCount개 파일 전송';
  }

  @override
  String shellDropToSend(Object firstRegularFileName) {
    return '놓아서 $firstRegularFileName 전송';
  }

  @override
  String shellTargetDeviceRDOverwrite(Object deviceName) {
    return '대상 기기: $deviceName (-r -d 덮어쓰기 및 다운그레이드)';
  }

  @override
  String shellDropToInstallApkFiles(Object apkCount) {
    return '놓아서 APK 파일 $apkCount개 설치';
  }

  @override
  String shellDropToInstall(Object firstApkName) {
    return '놓아서 $firstApkName 설치';
  }

  @override
  String shellTargetDeviceFilesSdcardDownload(Object deviceName) {
    return '대상 기기: $deviceName · 파일 -> /sdcard/Download';
  }

  @override
  String shellDropToInstallApkS(Object apkCount, Object regularFileCount) {
    return '놓아서 APK $apkCount개 설치 및 파일 $regularFileCount개 전송';
  }

  @override
  String get shellApkFilesInstallAutomaticallyOther =>
      '.apk 파일은 자동 설치 · 기타 파일은 /sdcard/Download로 전송';

  @override
  String get shellPleaseWaitUntilTheActive =>
      '진행 중인 설치 또는 파일 전송이 완료될 때까지 기다려 주세요.';

  @override
  String get shellProcessingDroppedItems => '드롭된 항목 처리 중...';

  @override
  String get shellAlignAsAdb => 'AS ADB 맞추기';

  @override
  String get shellAdbConflict => 'ADB 충돌';

  @override
  String shellAdbDiffersFromAndroidStudio(Object activeVer, Object studioVer) {
    return 'ADB 버전이 Android Studio와 다릅니다 ($activeVer vs $studioVer).\n클릭하여 설정에서 원클릭으로 일치시키세요.';
  }

  @override
  String shellAndroidStudioCompanionBridgeReady(Object port) {
    return 'Android Studio 컴패니언 브리지 준비됨 (포트 $port). 클릭하여 AS 플러그인을 원클릭 설치하세요.';
  }

  @override
  String shellAndroidStudioCompanionConnectedClick(Object ideName) {
    return 'Android Studio 컴패니언 연결됨 ($ideName). 클릭하여 상세 정보를 확인하세요.';
  }

  @override
  String get shellDismiss => '닫기';

  @override
  String get shellDetails => '상세 정보';

  @override
  String get shellDownload => '다운로드';

  @override
  String get shellRestartUpdate => '재시작 및 업데이트';

  @override
  String get shellOpenPackage => '패키지 열기';

  @override
  String shellRestartingToApplyV(Object version) {
    return 'v$version 적용을 위해 재시작 중...';
  }

  @override
  String shellFscrcpyVIsReadyRestart(Object version) {
    return 'fScrcpy v$version 준비 완료 — 재시작하여 즉시 교체하세요.';
  }

  @override
  String shellStagingInstallFreeUpdateV(Object version) {
    return '무설치 업데이트 v$version 스테이징 중...';
  }

  @override
  String shellVerifyingSha256ForV(Object version) {
    return 'v$version의 SHA-256 무결성 검증 중...';
  }

  @override
  String shellDownloadingFscrcpyV(Object version, Object pct) {
    return 'fScrcpy v$version 다운로드 중... $pct';
  }

  @override
  String get shellInstall => '설치';

  @override
  String get shellManage => '관리';

  @override
  String get shell1ClickOfflineInstallFor =>
      '툴바 미러링, 거터 DeepLink 실행, PSI 소스 이동 및 디버거 연결을 위한 원클릭 오프라인 설치.';

  @override
  String get shellClickToInspectSyncedProjects =>
      '클릭하여 동기화된 프로젝트를 확인하거나 플러그인 설치를 관리하세요.';

  @override
  String get shellAndroidStudioCompanionPlugin => 'Android Studio 컴패니언 플러그인';

  @override
  String shellAndroidStudioConnected(Object ideName) {
    return 'Android Studio 연결됨 · $ideName';
  }

  @override
  String get shellDismissForNow => '나중에 보기';

  @override
  String get shell1ClickInstall => '원클릭 설치';

  @override
  String get shellUnlockAsToolbar1Click =>
      'AS 툴바 원클릭 고프레임 미러링, 에디터 거터 Activity/DeepLink 실행, PSI 소스 이동 및 원클릭 디버거 연결을 활성화합니다.';

  @override
  String get shellAndroidStudioCompanionPlugin87 =>
      'Android Studio 컴패니언 플러그인 (87 KB · 오프라인 원클릭 설치)';

  @override
  String get shell1ClickInstallPsiJump => '원클릭 설치 · PSI 소스 이동 및 디버깅';

  @override
  String shellConnected(Object ideName) {
    return '연결됨 · $ideName';
  }

  @override
  String get shellAsCompanionPlugin => 'AS 컴패니언 플러그인';

  @override
  String shellCrashTimeMachine(Object length) {
    return '크래시 타임머신 ($length)';
  }

  @override
  String get shellInspectPsiJump => '검사 / PSI 이동';

  @override
  String get shellText => '; ';

  @override
  String get shellCompleted => '완료됨';

  @override
  String shellFailed(Object length, Object first) {
    return '$length개 실패 ($first)';
  }

  @override
  String shellSentFileSToSdcard(Object pushedFiles) {
    return '$pushedFiles개 파일을 /sdcard/Download로 전송했습니다';
  }

  @override
  String shellInstalledApkS(Object installedApks) {
    return 'APK $installedApks개 설치됨';
  }

  @override
  String shellInstallingApk(Object v0, Object length, Object name) {
    return 'APK 설치 중 ($v0/$length): $name...';
  }

  @override
  String shellInstallingSplitApks(Object length) {
    return 'Split APKs $length개 설치 중...';
  }

  @override
  String shellInstalling(Object first) {
    return '$first 설치 중...';
  }

  @override
  String shellTransferringSdcardDownload(
    Object v0,
    Object length,
    Object name,
  ) {
    return '전송 중 ($v0/$length): $name -> /sdcard/Download...';
  }

  @override
  String get shellPreparingDroppedFiles => '드롭된 파일 준비 중...';

  @override
  String get shellNoInstallableApksOrUploadable =>
      '설치 가능한 APK 또는 전송 가능한 파일을 찾을 수 없습니다.';

  @override
  String get shellADragAndDropTransfer => '드래그 앤 드롭 전송이 이미 진행 중입니다.';

  @override
  String get settingsProbeFailed => '탐지 실패';

  @override
  String get settingsReScan => '다시 스캔';

  @override
  String get settingsRestoreAutoAdb => '자동 ADB 복원';

  @override
  String get settingsAlignWithAndroidStudioAdb => 'Android Studio ADB에 맞추기';

  @override
  String get settingsAndroidStudioSdkAdb => 'Android Studio SDK ADB';

  @override
  String get settingsFscrcpyActiveAdb => '현재 fScrcpy ADB';

  @override
  String get settingsPreventsAdbServerVersionMismatch =>
      '\"adb server version mismatch; killing...\" 오류로 인해 Android Studio 디버거, Logcat 및 Profiler 세션이 끊기는 현상을 방지합니다.';

  @override
  String get settingsAndroidStudioAdbAlignmentGuard =>
      'Android Studio ADB 버전 일치 가드';

  @override
  String get settingsNotAvailable => '사용 불가';

  @override
  String get settingsNoLocalAndroidStudioSdk =>
      '로컬 Android Studio SDK가 감지되지 않음';

  @override
  String get settingsScanningAndroidStudioSdk => 'Android Studio SDK 스캔 중...';

  @override
  String get settingsVersionsMatchDifferentBinaryPath => '버전 일치 (실행 파일 경로 상이)';

  @override
  String get settingsPlatformToolsVersionDiffersRecommended =>
      'Platform-Tools 버전 상이 (일치 권장)';

  @override
  String get settingsProtocolConflictWillKillShared =>
      '프로토콜 충돌 (공유 ADB Server가 종료됨)';

  @override
  String get settingsAlignedWithAndroidStudioConflict =>
      'Android Studio와 일치됨 (충돌 없음)';

  @override
  String get settingsOneClickInstallGuide => '원클릭 설치 가이드';

  @override
  String get settingsManageConnectedIdePlugin => '연결된 IDE 및 플러그인 관리';

  @override
  String settingsNotConnectedLocalBridgePort(Object port) {
    return '미연결 · 로컬 브리지 포트 $port';
  }

  @override
  String get settingsLightweight87KbIdeCompanion =>
      '다중 프로젝트 자동 동기화, 툴바 원클릭 고프레임 미러링, Activity/DeepLink 거터 실행, PSI 소스 이동 및 원클릭 디버거 연결을 지원하는 경량 87 KB IDE 컴패니언 플러그인입니다.';

  @override
  String get settingsAndroidStudioCompanionPlugin => 'Android Studio 컴패니언 플러그인';

  @override
  String get settingsSaveReProbe => '저장 및 다시 탐지';

  @override
  String get settingsCustomScrcpyPath => '사용자 지정 scrcpy 경로';

  @override
  String get settingsCustomAdbPath => '사용자 지정 adb 경로';

  @override
  String get settingsLeaveBlankToResolveAutomatically =>
      '비워 두면 자동으로 탐색합니다: 앱 데이터 디렉터리 -> 내장 -> 시스템 PATH.';

  @override
  String get settingsExecutablePathOverrides => '실행 파일 경로 재정의';

  @override
  String get settingsResetDefault5037 => '기본값 복원 (5037)';

  @override
  String get settingsTestConnection => '연결 테스트';

  @override
  String get settingsSaveReconnect => '저장 및 재연결';

  @override
  String get settingsReusesHealthyAdbServersLike =>
      'Android Studio 등 정상 동작 중인 ADB Server는 자동으로 재사용하며, 비-ADB 프로세스가 포트를 점유한 경우에만 5038+ 포트로 전환합니다.';

  @override
  String get settingsAutoSwitchToAFree => '로컬 포트가 사용 중일 때 여유 포트로 자동 전환';

  @override
  String get settingsAdbServerPort165535 => 'ADB Server 포트 (1-65535)';

  @override
  String get settingsAdbServerHostOptional => 'ADB Server 호스트 (선택)';

  @override
  String settingsActiveEndpoint(Object address, Object source) {
    return '현재 엔드포인트: $address ($source)';
  }

  @override
  String get settingsLeaveBlankToInheritAndroid =>
      '비워 두면 ANDROID_ADB_SERVER_PORT 환경 변수(또는 기본값 127.0.0.1:5037)를 상속합니다. adb CLI, scrcpy 미러링 및 화면 녹화에 자동 반영됩니다.';

  @override
  String get settingsAdbServerHostPort => 'ADB Server 호스트 및 포트';

  @override
  String get settingsSyncClipboard => '클립보드 동기화';

  @override
  String get settingsNotifications => '알림창 펼치기';

  @override
  String get settingsVolume => '볼륨 + / -';

  @override
  String get settingsToggleFullscreen => '전체 화면 전환';

  @override
  String get settingsWakePhoneScreen => '기기 화면 켜기';

  @override
  String get settingsPhoneScreenOff => '기기 화면 끄기';

  @override
  String get settingsRecents => '최근 앱';

  @override
  String get settingsRecentsAppSwitch => '최근 앱 / 앱 전환';

  @override
  String get settingsShiftSide4 => 'Shift + 측면 버튼 4';

  @override
  String get settingsHome => '홈';

  @override
  String get settingsShiftMiddleClick => 'Shift + 휠 클릭';

  @override
  String get settingsBack => '뒤로';

  @override
  String get settingsShiftRightClick => 'Shift + 우클릭';

  @override
  String get settingsForwardDirectlyToAndroidApp => 'Android 앱/게임으로 직접 전달';

  @override
  String get settingsRightMiddleClick => '우클릭 / 휠 클릭';

  @override
  String get settingsExpandNotifications => '알림창 펼치기';

  @override
  String get settingsShiftMiddleSide5 => 'Shift + 휠 클릭 / 측면 버튼 5';

  @override
  String get settingsShiftRightSide4 => 'Shift + 우클릭 / 측면 버튼 4';

  @override
  String get settingsRecentsAppSwitch2 => '최근 앱 / 앱 전환';

  @override
  String get settingsMiddleClick => '휠 클릭';

  @override
  String get settingsBackOrWakeScreen => '뒤로 (또는 화면 켜기)';

  @override
  String get settingsRightClick => '우클릭';

  @override
  String get settingsSavesIntoTimemachineDevicePackage =>
      '위 캡처 폴더 내 timemachine_<Device>_<Package>_<Time>/ 경로에 저장됩니다';

  @override
  String get settingsWindowsSupportsUniversalCfDib =>
      'Windows에서 범용 CF_DIB + 무손실 PNG 붙여넣기를 지원합니다';

  @override
  String get settingsSavePath => '저장 경로';

  @override
  String get settingsHandingOffToUpdaterRestarting => '업데이터로 전환하고 재시작하는 중...';

  @override
  String get settingsExtractingIntoIsolatedStagingDirectory =>
      '격리된 스테이징 디렉터리에 압축 해제 중...';

  @override
  String get settingsVerifyingSha256Checksum => 'SHA-256 체크섬 검증 중...';

  @override
  String settingsDownloadingMb(Object rxMb, Object totalMb, Object pct) {
    return '다운로드 중... $rxMb / $totalMb MB ($pct%)';
  }

  @override
  String get settingsViewReleaseNotesOnGithub => 'GitHub에서 릴리스 노트 보기';

  @override
  String get settingsDownloadUpdate => '업데이트 다운로드';

  @override
  String get settingsRestartUpdate => '재시작 및 업데이트';

  @override
  String get settingsCheckForUpdates => '업데이트 확인';

  @override
  String get settingsReceiveEarlyAccessToBeta =>
      'GitHub Releases에 게시된 -beta 및 -rc 프리릴리스 빌드를 미리 받아봅니다.';

  @override
  String get settingsIncludeBetaPreReleaseBuilds => 'Beta / 프리릴리스 빌드 포함';

  @override
  String get settingsCheckForUpdatesAutomaticallyOn => '시작 시 자동으로 업데이트 확인';

  @override
  String get settingsAlreadyUpToDate => '최신 버전입니다';

  @override
  String settingsCurrent(Object display, Object modeBadge) {
    return '현재 버전: $display · $modeBadge';
  }

  @override
  String get settingsDownloadsTheVerifiedPortableRelease =>
      'SHA-256 검증을 거쳐 포터블 릴리스 압축 파일을 다운로드하고, 재시작 시 제자리에서 파일을 교체(portable.flag 및 portable_data/ 보존)하며 오류 시 자동 롤백합니다.';

  @override
  String get settingsAppAutoUpdateInstallFree => '앱 자동 업데이트 (무설치)';

  @override
  String get settingsReadOnlyDirFallback => '읽기 전용 디렉터리 폴백';

  @override
  String get settingsInstallFreeInPlaceSwap => '무설치 즉시 교체';

  @override
  String settingsCannotReachAdbServerAt(Object address, Object e) {
    return '$address의 ADB Server에 연결할 수 없음: $e';
  }

  @override
  String settingsConnectedToAdbServerAt(Object address, Object version) {
    return '$address의 ADB Server에 연결됨 (프로토콜 v$version)';
  }

  @override
  String get settingsInvalidPortNumber165535 => '올바르지 않은 포트 번호입니다 (1-65535).';

  @override
  String settingsAdbServerEndpointSavedReconnecting(Object address) {
    return 'ADB Server 엔드포인트 저장됨 ($address), 재연결 중...';
  }

  @override
  String get settingsInvalidPortNumberPleaseEnter =>
      '올바르지 않은 포트 번호입니다. 1에서 65535 사이의 정수를 입력하세요.';

  @override
  String get settingsRestoredAutomaticAdbResolution => '자동 ADB 경로 탐색을 복원했습니다.';

  @override
  String settingsAlignedWithAndroidStudioAdb(Object studioAdbPath) {
    return 'Android Studio ADB에 맞춤: $studioAdbPath';
  }

  @override
  String get toolsPressEnterAutomaticallyAfterInput => '입력 후 자동으로 Enter 키 전송';

  @override
  String get toolsMaskValueInListClick => '목록에서 값 가리기 (눈 아이콘 클릭 시 표시)';

  @override
  String get toolsPasswordOptionalEnablesOneClick =>
      '비밀번호 (선택, 입력 시 계정 -> Tab -> 비밀번호 원클릭 입력 지원)';

  @override
  String get toolsSupportsAsciiChineseEmojiAnd =>
      'ASCII, 다국어, 이모지 및 여러 줄 텍스트 지원';

  @override
  String get toolsTextContent => '텍스트 내용';

  @override
  String get toolsAccountPhoneEmail => '계정 / 전화번호 / 이메일';

  @override
  String get toolsEGChineseAddressJson => '예: 테스트 주소 / JSON 페이로드';

  @override
  String get toolsEGQaMainAccount => '예: QA 메인 계정';

  @override
  String get toolsTemplateName => '템플릿 이름';

  @override
  String get toolsEditTemplate => '템플릿 편집';

  @override
  String get toolsAddTestTextAccount => '테스트 텍스트 / 계정 추가';

  @override
  String get toolsAdbShellCommand => 'ADB Shell 명령';

  @override
  String get toolsEGClearAppCache => '예: 앱 캐시 지우기';

  @override
  String get toolsSnippetName => '스니펫 이름';

  @override
  String get toolsSaveShellSnippet => 'Shell 스니펫 저장';

  @override
  String get toolsDelete => '삭제';

  @override
  String get toolsEdit => '편집';

  @override
  String get toolsCopiedToClipboard => '클립보드에 복사되었습니다';

  @override
  String get toolsCopyToPcClipboard => 'PC 클립보드에 복사';

  @override
  String get toolsReveal => '표시';

  @override
  String get toolsHide => '숨기기';

  @override
  String get toolsInput => '입력';

  @override
  String get toolsPass => '비밀번호';

  @override
  String get toolsUser => '계정';

  @override
  String get toolsFillBoth => '모두 입력';

  @override
  String get toolsChineseText => '다국어 테스트 텍스트';

  @override
  String get toolsOtp884888 => 'OTP 884888';

  @override
  String get toolsQuickSamples => '빠른 샘플:';

  @override
  String get toolsNoTemplatesInThisCategory => '이 카테고리에 템플릿이 없습니다.';

  @override
  String get toolsAll => '전체';

  @override
  String get toolsTipStartMirroringForAutomatic =>
      '팁: 유니코드/이모지 자동 붙여넣기를 사용하려면 미러링을 시작하세요';

  @override
  String get toolsSaveAsTemplate => '템플릿으로 저장';

  @override
  String get toolsClearPhoneField => '기기 입력란 지우기';

  @override
  String get toolsAutoEnter => '자동 Enter';

  @override
  String get toolsSend => '전송';

  @override
  String get toolsTestAccountPhoneChineseText =>
      '테스트 계정, 전화번호, 텍스트, JSON 또는 URL 입력...';

  @override
  String get toolsInstantInputTypeSendTo => '즉시 입력 (포커스된 기기 입력란으로 바로 전송)';

  @override
  String get toolsAddTemplate => '템플릿 추가';

  @override
  String get toolsTypeAsciiPasswordsDirectlyEven =>
      '붙여넣기가 차단된 입력란에도 ASCII/비밀번호를 직접 입력하거나, 활성 미러링 클립보드를 통해 유니코드/이모지를 자동 붙여넣기합니다.';

  @override
  String get toolsQuickTestTextAccountLibrary => '빠른 테스트 텍스트 및 계정 라이브러리';

  @override
  String get toolsOutputCopied => '출력이 복사되었습니다';

  @override
  String get toolsCopyOutput => '출력 복사';

  @override
  String get toolsOutput => '출력';

  @override
  String get toolsRun => '실행';

  @override
  String get toolsSaveSnippet => '스니펫 저장';

  @override
  String get toolsExecuteShellCommandsDirectlyOver =>
      'ADB 5037 채널로 Shell 명령을 직접 실행하고 재사용 가능한 스니펫으로 저장합니다.';

  @override
  String get toolsAdbShellCustomSnippets => 'ADB Shell 및 사용자 지정 스니펫';

  @override
  String get toolsLaunch => '실행';

  @override
  String get toolsDispatchCustomSchemeOrHttps =>
      '사용자 지정 스킴 또는 HTTPS App Links를 기기로 직접 전송합니다.';

  @override
  String get toolsDeeplinkIntentLauncher => 'DeepLink / Intent 런처';

  @override
  String get toolsAutoClearManagedDeviceProxies =>
      'fScrcpy 종료 시 관리 중인 기기 프록시 자동 해제';

  @override
  String get toolsClear => '해제';

  @override
  String get toolsApply => '적용';

  @override
  String get toolsPort => '포트';

  @override
  String get toolsProxyHostIp => '프록시 호스트 IP';

  @override
  String get toolsPortPresets => '포트 프리셋:';

  @override
  String get toolsHostLanIp => '호스트 LAN IP:';

  @override
  String get toolsDirect => '직접 연결';

  @override
  String get toolsActive => '활성';

  @override
  String get toolsSetsDeviceGlobalHttpProxy =>
      '호스트 LAN IP 자동 감지 및 앱 종료 시 자동 해제 옵션과 함께 기기 전역 HTTP 프록시를 설정합니다.';

  @override
  String get toolsSafeHttpCaptureProxy => '안전한 HTTP 캡처 프록시';

  @override
  String get toolsAnimation => '애니메이션:';

  @override
  String get toolsAuto => '자동';

  @override
  String get toolsDarkMode => '다크 모드:';

  @override
  String get toolsKillForegroundStateRestoreTest => '포그라운드 프로세스 종료 (상태 복원 테스트)';

  @override
  String get toolsForceRtlLayout => 'RTL 레이아웃 강제';

  @override
  String get toolsShowTouches => '터치 표시';

  @override
  String get toolsPointerLocation => '포인터 위치';

  @override
  String get toolsGpuOverdraw => 'GPU 오버드로';

  @override
  String get toolsLayoutBounds => '레이아웃 범위';

  @override
  String get toolsOneClickUiDebuggingLifecycle =>
      'ADB 5037 기반 원클릭 UI 디버깅 및 수명 주기 테스트.';

  @override
  String get toolsDeveloperOptionsQuickMatrix => '개발자 옵션 빠른 전환';

  @override
  String get toolsRefresh => '새로고침';

  @override
  String get toolsCopyActivity => 'Activity 복사';

  @override
  String get toolsAttach => '연결';

  @override
  String toolsAttachAndroidStudioDebuggerTo(Object foregroundPackage) {
    return '$foregroundPackage에 Android Studio 디버거 연결';
  }

  @override
  String get toolsOpenInAs => 'AS에서 열기';

  @override
  String get toolsOpenForegroundActivityViaAndroid =>
      'Android Studio PSI 인덱스를 통해 포그라운드 Activity 소스 열기';

  @override
  String get toolsUnknown => '알 수 없음';

  @override
  String get toolsForeground => '포그라운드: ';

  @override
  String toolsDeviceIsNotReady(Object label) {
    return '기기가 준비되지 않았습니다 ($label).';
  }

  @override
  String get toolsAttachDebuggerFailed => '디버거 연결 실패';

  @override
  String toolsAttachedAndroidStudioDebuggerTo(Object pkg) {
    return '$pkg에 Android Studio 디버거를 연결했습니다';
  }

  @override
  String get toolsFailedToOpenInIde => 'IDE에서 열기 실패';

  @override
  String get toolsUrl => 'URL';

  @override
  String get toolsCodeToken => '인증 코드 / Token';

  @override
  String get toolsText => '텍스트';

  @override
  String get toolsAccount => '계정';

  @override
  String get toolsSentSelectAllDeleteTo => '포커스된 입력란에 전체 선택 및 삭제 명령을 전송했습니다';

  @override
  String get toolsCopiedToPcClipboardStart =>
      'PC 클립보드에 복사되었습니다. 유니코드 계정을 자동 붙여넣기하려면 미러링을 시작하세요.';

  @override
  String toolsFilledCredentialsAccountTabPassword(Object name) {
    return '\"$name\" 계정 정보를 입력했습니다 (계정 -> Tab -> 비밀번호)';
  }

  @override
  String toolsCopiedToPcClipboardUnicode(Object tag) {
    return '$tag 항목을 PC 클립보드에 복사했습니다 (유니코드 자동 붙여넣기는 활성 미러링이 필요합니다. 미러링을 시작하거나 미러링 창에서 Ctrl+V를 누르세요)';
  }

  @override
  String toolsSyncedViaActiveMirroringPasted(Object tag) {
    return '활성 미러링 클립보드로 동기화하여 $tag 붙여넣기 완료';
  }

  @override
  String toolsPastedViaAndroidClipboard(Object tag) {
    return 'Android 클립보드로 $tag 붙여넣기 완료';
  }

  @override
  String toolsSentViaDirectAdbInput(Object tag) {
    return '직접 ADB 입력으로 $tag 전송 완료';
  }

  @override
  String toolsSentToBackgroundKilledProcess(Object pkg) {
    return '$pkg 앱을 백그라운드로 보내고 프로세스를 종료했습니다. 최근 앱에서 다시 열어 상태 복원을 테스트하세요.';
  }

  @override
  String get toolsNoForegroundPackageDetectedRefresh =>
      '포그라운드 패키지가 감지되지 않았습니다. 먼저 새로고침하세요.';

  @override
  String get toolsDeeplinkDispatched => 'DeepLink가 전송되었습니다';

  @override
  String get toolsHttpProxyClearedDirectConnection =>
      'HTTP 프록시가 해제되었습니다 (직접 연결)';

  @override
  String toolsHttpProxyApplied(Object endpoint) {
    return 'HTTP 프록시 적용됨: $endpoint';
  }

  @override
  String get toolsPleaseEnterAValidProxy => '올바른 프록시 호스트와 포트(1-65535)를 입력하세요.';

  @override
  String get appsInternalDir => '내부 디렉터리';

  @override
  String get appsExternalDir => '외부 디렉터리';

  @override
  String get appsLoadingPackageMetadata => '패키지 메타데이터 불러오는 중...';

  @override
  String appsAllGrantedPermissions(Object length) {
    return '허용된 모든 권한 ($length)';
  }

  @override
  String get appsSystemFixed => '시스템 고정';

  @override
  String get appsRevokeAll => '모두 회수';

  @override
  String get appsGrantAll => '모두 허용';

  @override
  String appsRuntimePermissions(Object length, Object length1) {
    return '런타임 권한 ($length/$length1)';
  }

  @override
  String get appsSupportsSingleApkSplitApks =>
      '단일 APK, Split APKs 및 일괄 설치를 지원합니다.';

  @override
  String appsDropToInstallApkS(Object apkCount, Object directoryCount) {
    return '놓아서 APK $apkCount개 설치 + 폴더 $directoryCount개 스캔';
  }

  @override
  String get appsAutomaticallyDiscoversApkFilesInside =>
      '드롭한 폴더 내의 .apk 파일을 자동으로 탐색합니다.';

  @override
  String get appsAutoDetectsSplitApksVs =>
      'Split APKs 통합 설치와 순차 일괄 설치를 자동으로 판별합니다.';

  @override
  String get appsInstallsImmediatelyWithOverwriteDowngrade =>
      '덮어쓰기 및 다운그레이드(-r -d) 옵션으로 즉시 설치합니다.';

  @override
  String appsNonApkFileSWill(Object otherCount) {
    return 'APK가 아닌 $otherCount개 파일은 자동으로 무시됩니다.';
  }

  @override
  String get appsSupportsSingleApkSplitApks2 =>
      '단일 APK, Split APKs, 다중 APK 일괄 설치 및 APK 폴더를 지원합니다.';

  @override
  String get appsDropToInstallApk => '놓아서 APK 설치';

  @override
  String get appsDropApkFileSOr => '.apk 파일 또는 .apk가 포함된 폴더를 드롭하세요.';

  @override
  String get appsUnsupportedFileType => '지원되지 않는 파일 형식';

  @override
  String get appsWaitForTheActiveInstall => '진행 중인 설치가 완료된 후 새 파일을 드롭하세요.';

  @override
  String get appsInstallationInProgress => '설치 진행 중';

  @override
  String get appsNoMatchingPackages => '일치하는 패키지 없음';

  @override
  String get appsClearData => '데이터 삭제';

  @override
  String get appsForceStop => '강제 종료';

  @override
  String get appsBrowse => '찾아보기...';

  @override
  String get appsDragDropApkFilesSplit =>
      '.apk 파일, Split APKs 또는 APK 폴더를 이 화면 어디에나 드래그 앤 드롭하여 설치하세요';

  @override
  String get appsRefresh => '새로고침';

  @override
  String get appsInstallApk => 'APK 설치';

  @override
  String get appsPickOrDragAndDrop =>
      '클릭하여 선택하거나 .apk / Split APKs를 이 탭에 드래그 앤 드롭하세요';

  @override
  String get appsGridView => '그리드 보기';

  @override
  String get appsListView => '목록 보기';

  @override
  String get appsSystem => '시스템';

  @override
  String get appsUser => '사용자';

  @override
  String appsSearchAppNamePackageOr(Object length, Object length1) {
    return '앱 이름, 패키지 또는 APK 경로 검색 ($length/$length1)...';
  }

  @override
  String appsDeviceIsNotReady(Object label) {
    return '기기가 준비되지 않았습니다 ($label).';
  }

  @override
  String get appsUninstall => '제거';

  @override
  String get appsClearData2 => '데이터 삭제';

  @override
  String get appsCopyPackage => '패키지명 복사';

  @override
  String get appsInternalDirDebugRoot => '내부 디렉터리 (Debug/Root)';

  @override
  String get appsExternalDataDir => '외부 데이터 디렉터리';

  @override
  String get appsCopied => '복사됨';

  @override
  String get appsMoreActions => '더 보기';

  @override
  String get appsPackageInfo => '패키지 정보';

  @override
  String get appsExportApk => 'APK 내보내기';

  @override
  String get appsForceStop2 => '강제 종료';

  @override
  String get appsLaunchApp => '앱 실행';

  @override
  String get appsUser2 => '사용자';

  @override
  String get appsSystem2 => '시스템';

  @override
  String get appsTop => '포그라운드';

  @override
  String get appsUninstall2 => '제거';

  @override
  String get appsInternalDataDirDebugRoot => '내부 데이터 디렉터리 (Debug / Root)';

  @override
  String get appsExternalDataDir2 => '외부 데이터 디렉터리';

  @override
  String get appsOpenAppDirectory => '앱 디렉터리 열기';

  @override
  String appsForceStopped(Object pkg) {
    return '$pkg 강제 종료됨';
  }

  @override
  String appsLaunched(Object pkg) {
    return '$pkg 실행됨';
  }

  @override
  String appsUninstalled(Object pkg) {
    return '$pkg 제거됨';
  }

  @override
  String get appsUninstall3 => '제거';

  @override
  String appsUninstallFrom(Object pkg, Object displayName) {
    return '$displayName에서 \"$pkg\" 앱을 제거하시겠습니까?';
  }

  @override
  String get appsUninstallApp => '앱 제거';

  @override
  String appsClearedDataFor(Object pkg) {
    return '$pkg의 데이터를 삭제했습니다';
  }

  @override
  String get appsClearData3 => '데이터 삭제';

  @override
  String appsClearAllLocalStorageAnd(Object pkg) {
    return '\"$pkg\"의 모든 로컬 저장소와 캐시를 삭제하시겠습니까?';
  }

  @override
  String get appsClearAppData => '앱 데이터 삭제';

  @override
  String appsExportFailed(Object e) {
    return '내보내기 실패: $e';
  }

  @override
  String appsExportedApkMb(Object packageName, Object mb) {
    return '$packageName.apk 내보내기 완료 ($mb MB)';
  }

  @override
  String appsExportingApk(Object packageName) {
    return '$packageName.apk 내보내는 중...';
  }

  @override
  String get appsApkInstallErrors => 'APK 설치 오류';

  @override
  String appsInstallFinishedSucceededFailed(Object succeeded, Object length) {
    return '설치 완료: 성공 $succeeded개, 실패 $length개.';
  }

  @override
  String appsBatchInstallFinishedApkS(Object succeeded, Object ignoredNote) {
    return '일괄 설치 완료: APK $succeeded개 설치됨!$ignoredNote';
  }

  @override
  String appsInstalledSplitApksSuccessfully(Object length, Object ignoredNote) {
    return 'Split APKs $length개 설치 완료!$ignoredNote';
  }

  @override
  String appsInstalledSuccessfully(Object first, Object ignoredNote) {
    return '$first 설치 완료!$ignoredNote';
  }

  @override
  String appsIgnoredNonApk(Object ignoredCount) {
    return ' (비-APK $ignoredCount개 무시됨)';
  }

  @override
  String appsStreaming(Object label) {
    return '$label 전송 중...';
  }

  @override
  String appsStreaming2(
    Object label,
    Object pct,
    Object sentBytes,
    Object totalBytes,
    Object speed,
  ) {
    return '$label 전송 중 · $pct% ($sentBytes/$totalBytes$speed)';
  }

  @override
  String appsVerifyingInstallingConfirmOnPhone(Object label) {
    return '$label 검증 및 설치 중 (기기에 팝업이 표시되면 허용을 누르세요)...';
  }

  @override
  String appsInstalling1(Object length, Object first) {
    return '설치 중 (1/$length): $first...';
  }

  @override
  String appsInstallingSplitApks(Object length) {
    return 'Split APKs $length개 설치 중...';
  }

  @override
  String get appsStartInstall => '설치 시작';

  @override
  String appsIgnoredNonApkItemS(Object length) {
    return 'APK가 아닌 항목 $length개를 무시했습니다.';
  }

  @override
  String get appsUsesAdbInstallRD =>
      '`adb install -r -d`를 사용하여 각 APK를 순차적으로 설치합니다.';

  @override
  String get appsUsesAdbInstallMultipleR =>
      '`adb install-multiple -r -d`를 사용하여 모든 분할 패키지를 하나의 앱으로 설치합니다.';

  @override
  String appsInstallApkFiles(Object length) {
    return 'APK 파일 $length개 설치';
  }

  @override
  String get appsNoInstallableApkFilesFound =>
      '설치 가능한 .apk 파일을 찾을 수 없습니다. .apk 파일 또는 APK가 포함된 폴더를 드롭하세요.';

  @override
  String get appsAnApkInstallationIsAlready =>
      'APK 설치가 이미 진행 중입니다. 잠시 기다려 주세요.';

  @override
  String get filesPaneNew => 'NEW';

  @override
  String get filesPaneRename => '이름 바꾸기';

  @override
  String get filesPaneCopyPath => '경로 복사';

  @override
  String get filesPaneDownloadToPc => 'PC로 다운로드';

  @override
  String get filesPaneSelect => '선택';

  @override
  String get filesPaneDeselect => '선택 해제';

  @override
  String get filesPaneQuickPreview => '빠른 미리보기';

  @override
  String get filesPaneViewEdit => '보기 / 편집';

  @override
  String get filesPanePlayVideo => '동영상 재생';

  @override
  String get filesPanePathCopied => '경로가 복사되었습니다';

  @override
  String get filesPaneActions => '작업';

  @override
  String get filesPaneDragSelectedItemSTo => '선택한 항목을 반대쪽 패널로 드래그';

  @override
  String get filesPaneDropOnOppositePaneCopy => '반대쪽 패널에 드롭 (복사 / 잘라내기)';

  @override
  String filesPaneItems(Object count) {
    return '$count개 항목';
  }

  @override
  String filesPaneDropPcFiles(Object paneName) {
    return 'PC 파일 드롭 → $paneName';
  }

  @override
  String filesPaneDropToUploadFileS(Object totalFiles, Object paneName) {
    return '놓아서 파일 $totalFiles개 업로드 → $paneName';
  }

  @override
  String get filesPaneDropFilesNotFolders => '파일을 드롭하세요 (폴더 불가)';

  @override
  String get filesPaneTransferInProgress => '전송 진행 중';

  @override
  String get filesPaneRightPane => '오른쪽 패널';

  @override
  String get filesPaneLeftPane => '왼쪽 패널';

  @override
  String get filesPaneHoldShiftToMove => '  ·  Shift를 누른 채로 이동';

  @override
  String filesPaneDropToCopyItemS(Object count, Object paneName) {
    return '놓아서 $count개 항목을 $paneName(으)로 복사';
  }

  @override
  String filesPaneDropToCutMoveItem(Object count, Object paneName) {
    return '놓아서 $count개 항목을 $paneName(으)로 이동';
  }

  @override
  String get filesPaneDoubleClickOpenDragTo => '더블 클릭으로 열기 · 드래그하여 선택';

  @override
  String filesPaneFoldersFiles(Object dirs, Object files) {
    return '폴더 $dirs개 · 파일 $files개';
  }

  @override
  String get filesPaneClearSelectionEsc => '선택 해제 (Esc)';

  @override
  String get filesPaneDeleteSelected => '선택 항목 삭제';

  @override
  String get filesPaneDownloadToPc2 => 'PC로 다운로드';

  @override
  String get filesPaneMove => '이동';

  @override
  String get filesPaneAll => '전체';

  @override
  String get filesPaneClear => '해제';

  @override
  String filesPaneSelected(Object length) {
    return '$length개 선택됨';
  }

  @override
  String get filesPaneEmptyFolder => '빈 폴더';

  @override
  String get filesPaneNoMatchingItems => '일치하는 항목 없음';

  @override
  String get filesPaneExternal => '외부';

  @override
  String get filesPaneDescending => '내림차순';

  @override
  String get filesPaneAscending => '오름차순';

  @override
  String get filesPaneModifiedTime => '수정 시간';

  @override
  String get filesPaneSize => '크기';

  @override
  String get filesPaneName => '이름';

  @override
  String get filesPaneSortBy => '정렬 기준';

  @override
  String get filesPaneToggleHidden => '숨김 파일 표시 전환';

  @override
  String get filesPaneClearSelectionEsc2 => '선택 해제 (Esc)';

  @override
  String filesPaneFilter(Object length) {
    return '필터 ($length)...';
  }

  @override
  String get filesPaneRefresh => '새로고침';

  @override
  String get filesPaneUploadPcFilesHere => '여기에 PC 파일 업로드';

  @override
  String get filesPaneNewFolder => '새 폴더';

  @override
  String get filesPaneSyncLeftPaneToThis => '왼쪽 패널을 이 폴더로 동기화';

  @override
  String get filesPaneSyncRightPaneToThis => '오른쪽 패널을 이 폴더로 동기화';

  @override
  String get filesPaneEditPath => '경로 편집';

  @override
  String get filesPaneParentFolder => '상위 폴더';

  @override
  String get filesPaneBack => '뒤로';

  @override
  String get filesPaneRight => '오른쪽';

  @override
  String get filesPaneLeft => '왼쪽';

  @override
  String get filesPaneCopyToLeft => '왼쪽으로 복사';

  @override
  String get filesPaneCopyToRight => '오른쪽으로 복사';

  @override
  String get filesPaneMoveToLeft => '왼쪽으로 이동';

  @override
  String get filesPaneMoveToRight => '오른쪽으로 이동';

  @override
  String filesPaneDeletedItemS(Object deleted) {
    return '$deleted개 항목을 삭제했습니다';
  }

  @override
  String filesPaneDeletedError(Object deleted, Object length, Object lastErr) {
    return '$deleted/$length개 삭제됨. 오류: $lastErr';
  }

  @override
  String get filesPaneDeleteAll => '모두 삭제';

  @override
  String filesPanePermanentlyDeleteSelectedItemS(Object length) {
    return '선택한 $length개 항목을 영구 삭제하시겠습니까?';
  }

  @override
  String get filesPaneBatchDelete => '일괄 삭제';

  @override
  String filesPaneDeleted(Object name) {
    return '$name 삭제됨';
  }

  @override
  String get filesPaneDelete => '삭제';

  @override
  String filesPanePermanentlyDelete(Object fullPath) {
    return '\"$fullPath\" 항목을 영구 삭제하시겠습니까?';
  }

  @override
  String get filesPaneDeleteItem => '항목 삭제';

  @override
  String get filesPaneNewName => '새 이름';

  @override
  String get filesPaneFolderName => '폴더 이름';

  @override
  String filesPaneMoreOpenFolderToBrowse(Object maxItems) {
    return '+$maxItems개 더 있음 (폴더를 열어 탐색)';
  }

  @override
  String get filesPaneNoSubfolders => '하위 폴더 없음';

  @override
  String filesPaneCannotList(Object parentDir, Object e) {
    return '$parentDir 목록을 읽을 수 없음: $e';
  }

  @override
  String filesPaneAndroidBlocksInternalStorageFor(Object clean) {
    return '루팅되지 않은 기기에서는 Android가 릴리스 앱의 내부 저장소($clean) 접근을 차단합니다.';
  }

  @override
  String get filesPaneLargeFolderYouCanGo =>
      '항목이 많은 폴더입니다. 언제든지 뒤로 가거나 전환할 수 있습니다.';

  @override
  String filesPaneOpening(Object name) {
    return '\"$name\" 여는 중';
  }

  @override
  String get filesPaneReadingFolderContents => '폴더 내용 읽는 중...';

  @override
  String filesPaneReadItems(Object loadedCount) {
    return '$loadedCount개 항목 읽음...';
  }

  @override
  String get filesGuidePrevNextPhoto => '이전 / 다음 사진';

  @override
  String get filesGuideSaveEditToPhone => '편집 내용을 기기에 저장';

  @override
  String get filesGuideVideosStreamIntoALocal =>
      '동영상은 고속 ADB sync로 로컬 캐시에 저장된 후 시스템 기본 하드웨어 동영상 플레이어로 자동 실행됩니다.';

  @override
  String get filesGuidePhotosRenderLazyThumbnailsDouble =>
      '사진은 썸네일이 지연 로딩되며, 더블 클릭하여 확대/축소 및 ← / → 키로 넘겨볼 수 있습니다 (HEIC/AVIF/SVG는 시스템 뷰어로 열기 가능).';

  @override
  String get filesGuideDoubleClickJsonXmlYaml =>
      'JSON, XML, YAML, Kotlin, Dart, 로그 및 설정 파일을 더블 클릭하면 줄 번호가 포함된 구문 강조 미리보기, JSON 포맷 정렬 및 기기로 직접 저장되는 실시간 편집을 사용할 수 있습니다.';

  @override
  String get filesGuideVideoCache => '동영상 캐시';

  @override
  String get filesGuideGallery => '갤러리 ← →';

  @override
  String get filesGuideSyntaxHighlightedCodeEditorRich =>
      '구문 강조 코드 편집기 및 미디어 미리보기';

  @override
  String get filesGuidePreviewEdit => '미리보기 및 편집';

  @override
  String get filesGuideMove => '이동';

  @override
  String get filesGuidePaste => '붙여넣기';

  @override
  String get filesGuideCut => '잘라내기';

  @override
  String get filesGuideNewlyUploadedCopiedMovedOr =>
      '새로 업로드, 복사, 이동 또는 생성된 파일은 에메랄드색과 NEW 배지로 강조 표시되며 자동으로 스크롤됩니다.';

  @override
  String get filesGuideDragFilesFromWindowsMacos =>
      'Windows/macOS/Linux 파일 탐색기에서 왼쪽 또는 오른쪽 패널로 파일을 드래그하면 해당 폴더로 바로 업로드됩니다.';

  @override
  String get filesGuideSelectItemsFirstClickOr =>
      '항목을 먼저 선택한 뒤(클릭 또는 영역 드래그) 반대쪽 패널로 드래그하세요: 상단 영역에 놓으면 복사, 하단 영역(또는 Shift 누른 상태)에 놓으면 기기 내에서 바로 이동됩니다.';

  @override
  String get filesGuideBottomStripCutMove => '하단 영역: 잘라내기 및 이동';

  @override
  String get filesGuideUpperZoneCopyHoldShift => '상단 영역: 복사\n(Shift 누름 = 이동)';

  @override
  String get filesGuideNewAutoScroll => 'NEW · 자동 스크롤';

  @override
  String get filesGuideDropPcFilesToLeft => 'PC 파일을 왼쪽 또는\n오른쪽 패널에 드롭';

  @override
  String get filesGuideDragBetweenPanesToCopy =>
      '패널 간 드래그로 복사/이동하거나 PC 파일을 직접 드롭';

  @override
  String get filesGuideDragDrop => '드래그 앤 드롭';

  @override
  String get filesGuideClear => '해제';

  @override
  String get filesGuideDeleteConfirm => '삭제 (확인)';

  @override
  String get filesGuideRange => '범위 선택';

  @override
  String get filesGuideToggle => '개별 선택';

  @override
  String get filesGuideSelectedItemsShowAClean =>
      '선택한 항목은 깔끔하게 강조 표시되며, 고정된 하단 바가 제자리에서 일괄 작업 바로 전환되어 어느 행을 더블 클릭해도 화면이 흔들리거나 겹치지 않습니다.';

  @override
  String get filesGuidePressAndDragAnywhereOver =>
      '선택되지 않은 행이나 빈 공간에서 마우스를 누른 채 드래그하여 영역 선택 상자를 그릴 수 있습니다 (오작동 드래그 없음, 가장자리 자동 스크롤 지원).';

  @override
  String get filesGuideMarqueeBox => '영역 선택 상자';

  @override
  String get filesGuideDesktopNativeMultiSelectMarquee =>
      '데스크톱 네이티브 다중 선택 및 영역 선택';

  @override
  String get filesGuideSelect => '선택';

  @override
  String get filesGuideBackUp => '뒤로 / 상위';

  @override
  String get filesGuideOpenPreview => '열기 / 미리보기';

  @override
  String get filesGuideDoubleClick => '더블 클릭';

  @override
  String get filesGuideDragTheLeftRailEdge =>
      '왼쪽 사이드바 가장자리를 드래그해 아이콘 모드로 접거나 펼치고, 중앙 핸들을 드래그해 좌우 패널 크기를 조절하세요.';

  @override
  String get filesGuideClickAnyBreadcrumbSegmentTo =>
      '경로 표시줄의 각 구간을 클릭해 상위 폴더로 이동하거나, 옆의 \">\" 구분선을 클릭해 형제/하위 폴더 드롭다운을 여세요.';

  @override
  String get filesGuideUseEachPaneSSync =>
      '각 패널의 동기화 버튼으로 반대쪽 패널을 같은 폴더로 맞추거나, 상단 바의 패널 교체 버튼을 사용하세요.';

  @override
  String get filesGuideClickEitherPaneToMake =>
      '왼쪽 또는 오른쪽 패널을 클릭해 활성 패널(강조 테두리)로 전환하세요. 왼쪽 즐겨찾기 바의 북마크는 활성 패널에서 열립니다.';

  @override
  String get filesGuideDrag => '드래그';

  @override
  String get filesGuideLeftActive => '왼쪽 · 활성';

  @override
  String get filesGuideTwoIndependentAndroidFoldersSide =>
      '두 개의 독립적인 Android 폴더를 나란히 탐색';

  @override
  String get filesGuideDualPane => '듀얼 패널';

  @override
  String get filesGuideNext => '다음';

  @override
  String get filesGuideGotIt => '시작하기';

  @override
  String get filesGuidePrevious => '이전';

  @override
  String get filesGuideSkip => '건너뛰기';

  @override
  String get filesGuide4QuickTipsToMaster => '듀얼 패널 전송 및 편집을 익히는 4가지 빠른 팁';

  @override
  String get filesGuideFileManagerQuickGuide => '파일 관리자 빠른 가이드';

  @override
  String get filesGuideWelcomeToMtDualPane => 'MT 듀얼 패널 파일 관리자에 오신 것을 환영합니다';

  @override
  String filesFoldersFiles(Object activeFolders, Object activeFiles) {
    return '폴더 $activeFolders개 · 파일 $activeFiles개';
  }

  @override
  String get filesActiveRight => '활성 · 오른쪽';

  @override
  String get filesActiveLeft => '활성 · 왼쪽';

  @override
  String get filesDeveloper => '개발자';

  @override
  String get filesStorage => '저장소';

  @override
  String get filesCollapseToIconRailOr => '아이콘 레일로 접기 (또는 가장자리 드래그)';

  @override
  String get filesExpandSidebarOrDragEdge => '사이드바 펼치기 (또는 가장자리 드래그)';

  @override
  String get filesPlaces => '위치';

  @override
  String get filesQuickGuideShortcuts => '빠른 가이드 및 단축키';

  @override
  String get filesSwapPanes => '좌우 패널 교체';

  @override
  String get filesClearClipboard => '클립보드 비우기';

  @override
  String get filesMtDualPaneExplorerCopy => 'MT 듀얼 패널 탐색기 · 기기 내에서 직접 복사 및 이동';

  @override
  String get filesStorage2 => '저장소';

  @override
  String filesDeviceIsNotReady(Object label) {
    return '기기가 준비되지 않았습니다 ($label).';
  }

  @override
  String filesCopyingItemS(Object length, Object dstDir) {
    return '$length개 항목 복사 중 → $dstDir';
  }

  @override
  String filesMovingItemS(Object length, Object dstDir) {
    return '$length개 항목 이동 중 → $dstDir';
  }

  @override
  String filesSourceAndDestinationFoldersAre(Object dstDir) {
    return '원본 폴더와 대상 폴더가 같습니다 ($dstDir).';
  }

  @override
  String filesDownloadFailed(Object e) {
    return '다운로드 실패: $e';
  }

  @override
  String get filesDownloadCancelled => '다운로드 취소됨';

  @override
  String filesDownloadedFileSTo(Object done, Object targetDir) {
    return '$done개 파일을 $targetDir에 다운로드했습니다';
  }

  @override
  String filesDownloading(Object name) {
    return '$name 다운로드 중';
  }

  @override
  String filesDownloading2(Object v0, Object length, Object name) {
    return '다운로드 중 ($v0/$length) $name';
  }

  @override
  String get filesPleaseSelectAtLeastOne =>
      '파일을 하나 이상 선택하세요 (폴더 다운로드는 아직 지원되지 않습니다).';

  @override
  String filesDownloaded(Object name, Object bytes) {
    return '$name 다운로드 완료 ($bytes)';
  }

  @override
  String filesUploadFailed(Object e) {
    return '업로드 실패: $e';
  }

  @override
  String get filesUploadCancelled => '업로드 취소됨';

  @override
  String filesUploadedFileSTo(
    Object length,
    Object targetDir,
    Object skippedNote,
  ) {
    return '$length개 파일을 $targetDir에 업로드했습니다$skippedNote';
  }

  @override
  String filesSkippedFolderS(Object skippedDirs) {
    return ' (폴더 $skippedDirs개 건너뜀)';
  }

  @override
  String filesUploading(Object name, Object targetDir) {
    return '$name 업로드 중 → $targetDir';
  }

  @override
  String filesUploading2(
    Object v0,
    Object length,
    Object name,
    Object targetDir,
  ) {
    return '업로드 중 ($v0/$length) $name → $targetDir';
  }

  @override
  String filesCopiedItemSFocusDestination(Object length, Object mod) {
    return '$length개 항목을 복사했습니다. 대상 패널을 선택하고 $mod+V를 누르세요.';
  }

  @override
  String filesCutItemSFocusDestination(Object length, Object mod) {
    return '$length개 항목을 잘라냈습니다. 대상 패널을 선택하고 $mod+V를 누르세요.';
  }

  @override
  String get filesFolderUploadIsNotSupported =>
      '폴더 직접 업로드는 아직 지원되지 않습니다. 파일을 드롭해 주세요.';

  @override
  String get filesAFileOperationIsAlready => '파일 작업이 이미 진행 중입니다. 잠시 기다려 주세요.';

  @override
  String get filesPreviewSaveAs => '다른 이름으로 저장...';

  @override
  String get filesPreviewShowCache => '캐시 위치 열기';

  @override
  String get filesPreviewPlayAgain => '다시 재생';

  @override
  String get filesPreviewCachedLocallySoReopeningThis =>
      '로컬에 캐시되어 있어 이 동영상을 다시 열 때 즉시 재생됩니다.';

  @override
  String get filesPreviewOpenedInYourSystemVideo => '시스템 동영상 플레이어에서 열렸습니다';

  @override
  String get filesPreviewCachingVideoForPlayback => '재생을 위해 동영상 캐시 중...';

  @override
  String get filesPreviewOpenWithSystemViewer => '시스템 뷰어로 열기';

  @override
  String filesPreviewBuiltInRendererDoesNot(Object ext) {
    return '내장 렌더러는 $ext 형식을 직접 디코딩하지 않습니다. 시스템 이미지 뷰어로 선명하게 열어보세요.';
  }

  @override
  String filesPreviewImageCachedLocally(Object ext) {
    return '$ext 이미지가 로컬에 캐시됨';
  }

  @override
  String get filesPreviewDownload => '다운로드';

  @override
  String get filesPreviewOpenInSystemApp => '시스템 앱으로 열기';

  @override
  String get filesPreviewNext => '다음 (→)';

  @override
  String get filesPreviewPrevious => '이전 (←)';

  @override
  String filesPreviewLoadingImage(Object rxBytes, Object totalBytes) {
    return '이미지 불러오는 중 ($rxBytes / $totalBytes)...';
  }

  @override
  String get filesPreviewSaveCtrlS => '저장 (Ctrl+S)';

  @override
  String get filesPreviewContentCopied => '내용이 복사되었습니다';

  @override
  String get filesPreviewRevert => '되돌리기';

  @override
  String get filesPreviewFormatJson => 'JSON 정렬';

  @override
  String get filesPreviewLargeFile260KbSyntax =>
      '대용량 파일(>260 KB): 60fps 스크롤과 편집 성능을 유지하기 위해 구문 강조를 일시 중지했습니다.';

  @override
  String get filesPreviewBinaryBytesDetectedEditingIs =>
      '바이너리 바이트가 감지되었습니다 — 파일 손상을 방지하기 위해 편집이 비활성화됩니다.';

  @override
  String get filesPreviewView => '보기';

  @override
  String get filesPreviewEnableWordWrap => '자동 줄 바꿈 켜기';

  @override
  String get filesPreviewDisableWordWrap => '자동 줄 바꿈 끄기';

  @override
  String get filesPreviewSyntaxHighlighting => '구문 강조';

  @override
  String get filesPreviewLines => '줄';

  @override
  String get filesPreviewModified => '수정됨';

  @override
  String get filesPreviewDiscard => '변경 취소';

  @override
  String filesPreviewDiscardYourEditsTo(Object name) {
    return '\"$name\"의 편집 내용을 취소하시겠습니까?';
  }

  @override
  String get filesPreviewUnsavedChanges => '저장되지 않은 변경 사항';

  @override
  String filesPreviewInvalidJson(Object e) {
    return '올바르지 않은 JSON: $e';
  }

  @override
  String filesPreviewSaveFailed(Object e) {
    return '저장 실패: $e';
  }

  @override
  String filesPreviewSavedToDevice(Object name) {
    return '$name을(를) 기기에 저장했습니다';
  }

  @override
  String get logcatJumpToBottom => '맨 아래로 이동';

  @override
  String logcatLatest(Object unseenWhileScrolledUp) {
    return '최신 (+$unseenWhileScrolledUp)';
  }

  @override
  String get logcatFullLogLineCopied => '전체 로그 줄이 복사되었습니다';

  @override
  String get logcatWaitingForLogcatOutput => 'Logcat 출력 대기 중...';

  @override
  String get logcatInvalidRegularExpression => '올바르지 않은 정규 표현식';

  @override
  String get logcatExportLog => '.log 내보내기';

  @override
  String get logcatClearDeviceLogcatLogcatC => '기기 Logcat 지우기 (logcat -c)';

  @override
  String get logcatClearView => '화면 지우기';

  @override
  String get logcatAutoScroll => '자동 스크롤';

  @override
  String get logcatWrap => '줄 바꿈';

  @override
  String get logcatPause => '일시정지';

  @override
  String get logcatResume => '재개';

  @override
  String get logcatReconnect => '재연결';

  @override
  String logcatLimit(Object maxCapacity) {
    return '제한 $maxCapacity';
  }

  @override
  String logcatLines(Object cap, Object cap1) {
    return '$cap줄 ($cap1)';
  }

  @override
  String get logcatAdjustLogcatBufferLineLimit => 'Logcat 버퍼 줄 수 제한 조정';

  @override
  String get logcatUseRegex => '정규식 사용';

  @override
  String get logcatInvalidRegularExpression2 => '올바르지 않은 정규 표현식';

  @override
  String get logcatFilterByTagOrMessage => 'Tag 또는 메시지로 필터...';

  @override
  String get logcatRegexFilter => '정규식 필터...';

  @override
  String logcatDeviceIsNotReady(Object label) {
    return '기기가 준비되지 않았습니다 ($label).';
  }

  @override
  String get logcatNoLogEntriesToExport => '내보낼 로그 항목이 없습니다';

  @override
  String get logcatClearedDeviceLogcatBuffer => '기기 Logcat 버퍼를 비웠습니다';

  @override
  String get logcatLockForegroundApp => '포그라운드 앱 고정';

  @override
  String get logcatClearAppFilter => '앱 필터 지우기';

  @override
  String get logcatAllAppsPickByName => '모든 앱 (이름으로 선택)...';

  @override
  String get logcatClickToSelectAnApp => '클릭하여 앱 이름 또는 패키지명으로 선택';

  @override
  String get logcatOffline => ' · 오프라인';

  @override
  String logcatTrackingPackage(Object pkg) {
    return '패키지 추적 중: $pkg';
  }

  @override
  String logcatTracking(Object shownName, Object pkg) {
    return '추적 중: $shownName ($pkg)';
  }

  @override
  String get logcatNoForegroundAppDetected => '포그라운드 앱이 감지되지 않았습니다';

  @override
  String get logcatCopyAll => '모두 복사';

  @override
  String logcatCopiedLines(Object length) {
    return '$length줄 복사됨';
  }

  @override
  String logcatLogContextLinesFreeMulti(Object length) {
    return '로그 컨텍스트 ($length줄 · 자유 다중 줄 선택)';
  }

  @override
  String get logcatInspectContext40Lines => '컨텍스트 보기 (±40줄)';

  @override
  String logcatFilterByTag(Object tag) {
    return '\"$tag\" Tag로 필터링';
  }

  @override
  String get logcatCopyFullLine => '전체 줄 복사';

  @override
  String get logcatCopySelectionCtrlC => '선택 영역 복사 (Ctrl+C)';

  @override
  String get logcatSelectionCopied => '선택 영역이 복사되었습니다';

  @override
  String logcatCopiedSelectedLines(Object lineCount) {
    return '선택한 $lineCount줄 복사됨';
  }

  @override
  String get logcatPickerSys => 'SYS';

  @override
  String get logcatPickerFg => 'FG';

  @override
  String logcatPickerIndexingAppNames(Object hydrateDone, Object hydrateTotal) {
    return '앱 이름 인덱싱 중 ($hydrateDone/$hydrateTotal)...';
  }

  @override
  String logcatPickerTrackCustomPackageProcess(Object query) {
    return '사용자 지정 패키지/프로세스 추적: \"$query\"';
  }

  @override
  String logcatPickerTrackDirectly(Object query) {
    return '\"$query\" 직접 추적';
  }

  @override
  String get logcatPickerSearchAllApps => '모든 앱에서 검색';

  @override
  String get logcatPickerNoMatchingApps => '일치하는 앱 없음';

  @override
  String logcatPickerNoMatchInCurrentTab(Object allCount) {
    return '현재 탭에 일치하는 항목이 없습니다. \"전체 ($allCount)\"에서 찾아볼까요?';
  }

  @override
  String get logcatPickerLoadingInstalledApps => '설치된 앱 불러오는 중...';

  @override
  String get logcatPickerForeground => '포그라운드:';

  @override
  String get logcatPickerAllApps => '모든 앱';

  @override
  String logcatPickerAll(Object allCount) {
    return '전체 ($allCount)';
  }

  @override
  String logcatPickerRunning(Object runningCount) {
    return '실행 중 ($runningCount)';
  }

  @override
  String logcatPickerUser(Object userCount) {
    return '사용자 ($userCount)';
  }

  @override
  String get logcatPickerSearchAppNameOrPackage =>
      '앱 이름 또는 패키지 검색 (Enter로 선택)...';

  @override
  String get logcatPickerRefreshAppList => '앱 목록 새로고침';

  @override
  String get logcatPickerSearchByAppDisplayName =>
      '앱 표시 이름 또는 패키지명으로 검색 · 실행 중인 앱이 상단에 고정됩니다';

  @override
  String get logcatPickerFilterLogcatByApp => '앱별 Logcat 필터링';

  @override
  String get mirrorGuideChangesToMouseMappingApply =>
      '마우스 매핑 변경 사항은 다음 미러링 세션부터 적용됩니다.';

  @override
  String get mirrorGuideChineseCjkTypingTipUhid =>
      '한/중/일(CJK) 입력 팁: 기본적으로 UHID 물리 키보드 모드가 활성화되어 있습니다. Windows에서는 미러링 창에 포커스가 맞춰지면 외부 입력기가 키를 가로채지 않도록 호스트 IME를 자동으로 영문 전환합니다 — 기기의 IME로 직접 입력하세요(Alt+K로 키보드 레이아웃 설정). adjustResize / imePadding 레이아웃 테스트를 위해 화면 가상 키보드가 필요하면 재시작 없이 미러링 패널에서 \"가상 키보드 강제 표시\"를 실시간으로 전환하세요.';

  @override
  String get mirrorGuideClickTheMoonButtonOr =>
      '달 아이콘 버튼을 클릭하거나 Alt+O를 누르면 미러링을 유지한 채 기기의 화면 백라이트만 끌 수 있습니다.';

  @override
  String get mirrorGuideScreenOffMirroring => '화면 끈 상태로 미러링';

  @override
  String get mirrorGuidePushWindowToScreenTop =>
      '창을 화면 맨 위로 밀어 올리면 자동으로 숨겨지며, 상단 가장자리에 마우스를 대면 부드럽게 다시 나타납니다.';

  @override
  String get mirrorGuideTopEdgeAutoHide => '상단 가장자리 자동 숨김';

  @override
  String get mirrorGuideGamePassthrough => '게임 패스스루';

  @override
  String get mirrorGuide3ButtonMRecents => '3버튼 (휠=최근 앱)';

  @override
  String get mirrorGuideStandard => '표준';

  @override
  String get mirrorGuideNativeScrcpyMouseKeyboardShortcuts =>
      '네이티브 scrcpy 무지연 마우스 및 키보드 단축키';

  @override
  String get mirrorGuidePhysicalKeyboardSettings => '물리 키보드 설정';

  @override
  String get mirrorGuideRecentsAppSwitch => '최근 앱 / 앱 전환';

  @override
  String get mirrorPanel30sBuffer => '30초 버퍼';

  @override
  String get mirrorPanelKeepALowOverhead30s =>
      '저부하 30초 순환 비디오 버퍼를 유지하여 간헐적 버그 발생 시 즉시 되돌려 저장할 수 있습니다';

  @override
  String get mirrorPanelStop30sTimeMachineRolling => '30초 타임머신 순환 버퍼 중지';

  @override
  String mirrorPanelSave30sS(Object secs) {
    return '최근 30초 저장 (${secs}s)';
  }

  @override
  String get mirrorPanelSaving30s => '30초 저장 중...';

  @override
  String get mirrorPanelSaveTheLast30sRolling =>
      '최근 약 30초 순환 클립과 동기화된 Logcat 저장';

  @override
  String mirrorPanelOpenedPhysicalKeyboardSettingsOn(Object displayName) {
    return '$displayName에서 물리 키보드 설정을 열었습니다.';
  }

  @override
  String get mirrorPanelPhoneKeyboardSettings => '기기 키보드 설정';

  @override
  String get mirrorPanelPhoneKeyboardSettings2 => '기기 키보드 설정';

  @override
  String get mirrorPanelOpenAndroidPhysicalKeyboardSettings =>
      'UHID 입력용 기기 IME를 구성하기 위해 Android 물리 키보드 설정을 엽니다 (또는 미러링 창에서 Alt+K).';

  @override
  String get mirrorPanelForceSoftKeyboard => '가상 키보드 강제 표시';

  @override
  String get mirrorPanelForceAndroidToShowThe =>
      '축소된 플로팅 바 대신 전체 화면 가상 키보드를 강제 표시하여 adjustResize / imePadding 레이아웃 테스트에 필요한 실제 키보드 높이를 유지합니다. 연결 해제 시 기기 설정을 자동 복원합니다.';

  @override
  String get mirrorPanelPreferTextInput => '텍스트 입력 우선';

  @override
  String get mirrorPanelAoaHardwareUsb => 'AOA 하드웨어 (USB)';

  @override
  String get mirrorPanelSdkInjectCompat => 'SDK 주입 (호환)';

  @override
  String get mirrorPanelUhidPhysicalRecommended => 'UHID 물리 키보드 (권장)';

  @override
  String get mirrorPanelKeyboardInput => '키보드 입력';

  @override
  String mirrorPanelSavedSClipLogcat(
    Object estimatedDurationSeconds,
    Object outputDir,
  ) {
    return '약 $estimatedDurationSeconds초 클립 및 Logcat 저장됨: $outputDir';
  }

  @override
  String get mirrorPanelSaveLast30s => '최근 30초 저장';

  @override
  String get mirrorPanel30sTimeMachineRollingBuffer =>
      '30초 타임머신 순환 버퍼가 시작되었습니다 (15초 순환 세그먼트)';

  @override
  String get mirrorPanelStopped30sRollingBufferAnd =>
      '30초 순환 버퍼를 중지하고 임시 클립을 정리했습니다';

  @override
  String get mirrorPanel30sTimeMachineBuffer => '30초 타임머신 버퍼';

  @override
  String get mirrorPanelSoftKeyboardToggle => '가상 키보드 전환';

  @override
  String get mirrorPanelOnScreenSoftKeyboardHidden =>
      'UHID/AOA 키보드 사용 중 화면 가상 키보드를 숨겼습니다 (실시간 적용).';

  @override
  String get mirrorPanelOnScreenSoftKeyboardForced =>
      '화면 가상 키보드 강제 표시가 켜졌습니다 (레이아웃 테스트용 전체 높이 유지, 실시간 적용).';

  @override
  String get bridgeDialogUninstallPlugin => '플러그인 제거';

  @override
  String get bridgeDialogOpenPluginsFolder => '플러그인 폴더 열기';

  @override
  String get bridgeDialogRunning => '실행 중';

  @override
  String bridgeDialogInstalledV(Object installedVersion) {
    return '설치됨 v$installedVersion';
  }

  @override
  String get bridgeDialogDisabledInIde => 'IDE에서 비활성화됨';

  @override
  String get bridgeDialogAfterRestartingAndroidStudioThis =>
      'Android Studio를 재시작하면 이 대화상자와 하단 AS 배지가 3초 이내에 자동으로 활성화됩니다.';

  @override
  String get bridgeDialogConnectedSwitchBetweenMultipleAndroid =>
      '연결되었습니다! 여러 Android Studio 창을 자유롭게 전환할 수 있습니다.';

  @override
  String get bridgeDialogRestartAndroidStudioToAuto =>
      'Android Studio 재시작 시 자동 연결';

  @override
  String get bridgeDialogSelectAll => '모두 선택';

  @override
  String get bridgeDialogDeselectAll => '모두 선택 해제';

  @override
  String bridgeDialogOneClickInstallToAndroid(Object length) {
    return 'Android Studio에 원클릭 설치 ($length)';
  }

  @override
  String bridgeDialogReinstallRepair(Object length) {
    return '재설치 / 복구 ($length)';
  }

  @override
  String get bridgeDialogExtractsFscrcpyAndroidStudioCompanion =>
      'fscrcpy-android-studio-companion을 선택한 plugins 폴더에 직접 압축 해제합니다.';

  @override
  String get bridgeDialogOneClickInstall => '원클릭 설치';

  @override
  String get bridgeDialogNoStandardAndroidStudioConfig =>
      '표준 Android Studio 설정 디렉터리를 자동으로 찾지 못했습니다. 아래 \"플러그인 ZIP 내보내기\"를 클릭한 뒤 Android Studio -> Settings -> Plugins -> 톱니바퀴 아이콘 -> Install Plugin from Disk...에서 설치하세요.';

  @override
  String get bridgeDialogSelectTargetIdeVersionS =>
      '내장된 87 KB 플러그인을 오프라인 설치할 대상 IDE 버전을 선택하세요.';

  @override
  String get bridgeDialogDetectedLocalAndroidStudio => '감지된 로컬 Android Studio';

  @override
  String get bridgeDialogAttachDebugger => '디버거 연결';

  @override
  String get bridgeDialogPsiJumpToSource => 'PSI 소스 이동';

  @override
  String get bridgeDialogGutterActivityDeeplink => '거터 Activity/DeepLink';

  @override
  String get bridgeDialog1ClickMirror => '원클릭 미러링';

  @override
  String bridgeDialogAlignedWithAndroidStudioAdb(Object studioAdb) {
    return 'Android Studio ADB에 맞춤: $studioAdb';
  }

  @override
  String bridgeDialogOpenProjects(Object length) {
    return '열린 프로젝트 ($length)';
  }

  @override
  String get bridgeDialogExportPluginZip => '플러그인 ZIP 내보내기';

  @override
  String get bridgeDialogPluginInstallationMultiIdeManagement =>
      '플러그인 설치 및 다중 IDE 관리';

  @override
  String get bridgeDialogRescanAndroidStudio => 'Android Studio 다시 스캔';

  @override
  String bridgeDialogConnectedToWs1270(
    Object ideName,
    Object ideVersion,
    Object port,
  ) {
    return '$ideName $ideVersion 연결됨 · ws://127.0.0.1:$port';
  }

  @override
  String get bridgeDialogAndroidStudioCompanion => 'Android Studio 컴패니언';

  @override
  String bridgeDialogExportFailed(Object e) {
    return '내보내기 실패: $e';
  }

  @override
  String bridgeDialogExportedPluginZipToIn(Object path) {
    return '플러그인 ZIP을 $path에 내보냈습니다. Android Studio에서 Settings -> Plugins -> 톱니바퀴 아이콘 -> Install Plugin from Disk...를 선택하세요.';
  }

  @override
  String bridgeDialogCannotUninstallWhileIsRunning(Object displayName) {
    return '$displayName이(가) 실행 중이며 JAR 파일이 잠겨 있어 제거할 수 없습니다. 먼저 종료한 후 다시 시도하세요.';
  }

  @override
  String bridgeDialogRemovedPluginFromRestartAndroid(Object displayName) {
    return '$displayName에서 플러그인을 제거했습니다. 적용하려면 Android Studio를 재시작하세요.';
  }

  @override
  String bridgeDialogOneClickInstallFailed(Object e) {
    return '원클릭 설치 실패: $e';
  }

  @override
  String get bridgeDialogCouldNotOverwritePluginWhile =>
      'Android Studio가 이전 JAR 파일을 잠그고 있어 플러그인을 덮어쓸 수 없습니다. Android Studio를 닫고 다시 시도하거나 \"플러그인 ZIP 내보내기\"를 사용하세요.';

  @override
  String get diagUnauthorizedTitle => '기기 USB 디버깅이 인증되지 않음';

  @override
  String get diagUnauthorizedSuggestion =>
      '기기 화면에서 \"USB 디버깅 허용\"을 탭한 후 미러링을 다시 시도하세요.';

  @override
  String get diagDeviceNotFoundTitle => '대상 ADB 기기를 찾을 수 없음';

  @override
  String get diagDeviceNotFoundSuggestion =>
      '기기 연결이 끊어졌을 수 있습니다. USB 케이블 또는 무선 연결 상태를 확인하세요.';

  @override
  String get diagCodecUnsupportedTitle => '기기 비디오 인코더가 현재 설정을 지원하지 않음';

  @override
  String get diagCodecUnsupportedSuggestion =>
      '일부 기기는 H.265/AV1 또는 고해상도를 지원하지 않습니다. H.264로 전환하고 최대 크기를 낮춰 다시 시도해 보세요.';

  @override
  String get diagAudioFailedTitle => '오디오 전달 초기화 실패';

  @override
  String get diagAudioFailedSuggestion =>
      'Android 10 이하 또는 일부 ROM은 네이티브 오디오 전달을 지원하지 않습니다. 오디오를 끄고 다시 시도하세요.';

  @override
  String get diagReverseFailedTitle => 'ADB 리버스 터널 생성 실패';

  @override
  String get diagReverseFailedSuggestion =>
      '로컬 포트 충돌이 발생했거나 기기가 adb reverse를 지원하지 않습니다. --force-adb-forward를 활성화하고 다시 시도하세요.';

  @override
  String get diagKeyboardInitFailedTitle => '물리 키보드 에뮬레이션 초기화 실패';

  @override
  String get diagKeyboardInitFailedSuggestion =>
      '기기 커널이 UHID를 지원하지 않거나 무선 모드에서 AOA 키보드가 지원되지 않습니다. SDK 키보드 주입으로 전환해 다시 시도하세요.';

  @override
  String get accentCobalt => '코발트 블루';

  @override
  String get accentEmerald => '에메랄드';

  @override
  String get accentIndigo => '인디고';

  @override
  String get accentCyan => '시안';

  @override
  String get accentAmber => '앰버';

  @override
  String get accentRose => '로즈';

  @override
  String get accentSlate => '슬레이트';

  @override
  String wirelessFoundPairingService(String address) {
    return '페어링 서비스 $address 발견, 페어링 중...';
  }

  @override
  String get wirelessPairedWaitingConnect => '페어링 완료! 무선 디버깅 연결 포트 대기 중...';

  @override
  String wirelessPairingFailed(String detail) {
    return '페어링 실패: $detail';
  }

  @override
  String wirelessConnectedTarget(String target) {
    return '연결됨: $target';
  }

  @override
  String get wirelessEnterIpPort => '기기 IP:Port를 입력하세요 (예: 192.168.1.25:5555)';

  @override
  String get wirelessConnectionRequestSent => '연결 요청 전송됨';

  @override
  String get wirelessEnterPairIpAndCode => '페어링 IP:Port와 6자리 코드를 입력하세요';

  @override
  String get wirelessPairFailedVerify => '페어링에 실패했습니다. 코드와 포트가 아직 유효한지 확인하세요.';

  @override
  String wirelessPairedAndConnected(String detail) {
    return '페어링 및 연결 완료: $detail';
  }

  @override
  String get wirelessPairedManualConnectHint =>
      '페어링 완료! 기기가 자동으로 나타나지 않으면 IP 직접 연결 탭에서 연결하세요.';

  @override
  String get mirrorToastDropBusy => '파일 전송 또는 APK 설치가 이미 진행 중입니다...';

  @override
  String get mirrorToastDropEmpty => '설치 가능한 APK 또는 업로드할 파일을 찾을 수 없습니다';

  @override
  String mirrorToastSendingInit(String label) {
    return '$label 전송 중 (0%)...';
  }

  @override
  String mirrorToastSendingProgress(String label, int pct, String speedEta) {
    return '$label 전송 중 · $pct%$speedEta';
  }

  @override
  String mirrorToastVerifyingInstall(String label) {
    return '$label 검증 및 설치 중 (기기에 팝업이 표시되면 허용을 누르세요)...';
  }

  @override
  String mirrorToastStreamingInit(String label) {
    return '$label 스트리밍 중 (0%)...';
  }

  @override
  String mirrorToastStreamingProgress(String label, int pct, String speedEta) {
    return '$label 스트리밍 중 · $pct%$speedEta';
  }

  @override
  String mirrorToastSplitApks(int count) {
    return 'Split APKs $count개';
  }

  @override
  String mirrorToastInstalledApks(int count) {
    return 'APK $count개 설치됨';
  }

  @override
  String mirrorToastSentFiles(int count) {
    return '파일 $count개 전송됨 -> /sdcard/Download';
  }

  @override
  String mirrorToastFailedItems(int count, String firstError) {
    return '$count개 실패 ($firstError)';
  }

  @override
  String get mirrorToastDone => '✓ 완료';

  @override
  String mirrorToastEta(String eta) {
    return '남은 시간 $eta';
  }

  @override
  String mirrorToastInstallingApk(String name) {
    return '$name 설치 중...';
  }

  @override
  String get mirrorToastApkInstalled => '✓ APK 설치 완료';

  @override
  String mirrorToastSendingFile(String name) {
    return '$name 전송 중...';
  }

  @override
  String get mirrorToastFilePushed => '✓ 기기로 파일 전송 완료';

  @override
  String mirrorToastTransferFailed(String detail) {
    return '✕ 전송/설치 실패: $detail';
  }

  @override
  String recordToastSaved(String fileName) {
    return '녹화 저장됨: $fileName';
  }

  @override
  String recordToastFailed(String error) {
    return '녹화 실패: $error';
  }

  @override
  String get recordErrTooShort => '녹화 시간이 너무 짧아 비디오 프레임이 아직 캡처되지 않았습니다.';

  @override
  String recordErrAbnormalExit(int exitCode) {
    return 'scrcpy 녹화가 비정상 종료되었습니다 (exitCode=$exitCode)';
  }

  @override
  String timeMachineToastSaved(String packageName) {
    return '크래시 스냅샷 저장됨: $packageName';
  }

  @override
  String shellJumpedInAs(String project) {
    return 'Android Studio에서 소스 이동됨 ($project)';
  }

  @override
  String get shellJumpedInAsSimple => 'Android Studio에서 소스 이동됨';

  @override
  String shellNewVersionAvailable(String version) {
    return 'fScrcpy v$version 사용 가능 (무설치 업데이트).';
  }

  @override
  String shellNewVersionBetaAvailable(String version) {
    return 'fScrcpy v$version (Beta) 사용 가능 (무설치 업데이트).';
  }

  @override
  String shellDropInstallOrSendTo(String deviceName) {
    return '놓아서 APK 설치 또는 $deviceName에 파일 전송';
  }

  @override
  String get appsBatchInstallRecommended => '일괄 설치 (권장)';

  @override
  String get appsBatchInstallIndependent => '일괄 설치 (개별)';

  @override
  String get appsSplitApksRecommended => 'Split APKs (권장)';

  @override
  String get appsSplitApksSingleApp => 'Split APKs (단일 앱)';

  @override
  String appsSkippedProtectedPermissions(String permissions) {
    return '시스템 보호 권한 건너뜀: $permissions';
  }

  @override
  String bridgeInstalledSuccess(String version, String names) {
    return '$names에 v$version 설치 완료. 자동 연결을 활성화하려면 Android Studio를 재시작하세요!';
  }

  @override
  String bridgeInstalledSuccessReEnabled(String version, String names) {
    return '$names에 v$version 설치 완료 (disabled_plugins.txt에서 자동 재활성화됨). 자동 연결을 활성화하려면 Android Studio를 재시작하세요!';
  }

  @override
  String bridgeInstalledPartialLocked(int okCount, int totalCount) {
    return '$okCount/$totalCount개 IDE에 설치되었습니다. 잠긴 JAR을 업데이트하려면 실행 중인 Android Studio를 닫고 다시 시도하거나 ZIP을 내보내세요.';
  }

  @override
  String bridgeInstalledPartialError(
    int okCount,
    int totalCount,
    String error,
  ) {
    return '$okCount/$totalCount개 IDE에 설치되었습니다. $error';
  }

  @override
  String bridgeLocalReady(String port) {
    return '로컬 브리지 준비됨 (127.0.0.1:$port)';
  }

  @override
  String bridgeLocalReadyWithBundled(String port, String version) {
    return '로컬 브리지 준비됨 (127.0.0.1:$port) · 내장 플러그인 v$version';
  }

  @override
  String bridgeAlignAsAdb(String name) {
    return 'AS ADB에 맞추기 ($name)';
  }

  @override
  String bridgeUpdateAvailableOld(String version) {
    return '업데이트 가능 ($version)';
  }

  @override
  String get bridgeOldVersionFallback => '구버전';

  @override
  String filesPaneSelectAllShortcut(String shortcut) {
    return '모두 선택 ($shortcut)';
  }

  @override
  String filesPaneDropCutMoveTo(int count, String paneName) {
    return '여기에 놓아 $count개 항목을 $paneName(으)로 이동';
  }

  @override
  String get filesBookmarkStorage => '저장소';

  @override
  String get filesBookmarkDownload => '다운로드';

  @override
  String get filesBookmarkDcim => 'DCIM';

  @override
  String get filesBookmarkPictures => '사진';

  @override
  String get filesBookmarkDocuments => '문서';

  @override
  String get filesBookmarkAppData => '앱 데이터';

  @override
  String get filesBookmarkLocalTmp => '임시 폴더';

  @override
  String filesCannotMoveIntoSelf(String name) {
    return '\"$name\" 폴더를 자기 자신 안으로 이동할 수 없습니다.';
  }

  @override
  String filesCannotCopyIntoSelf(String name) {
    return '\"$name\" 폴더를 자기 자신 안으로 복사할 수 없습니다.';
  }

  @override
  String filesMovedPartial(int okCount, int totalCount, String error) {
    return '$okCount/$totalCount개 이동됨. 오류: $error';
  }

  @override
  String filesCopiedPartial(int okCount, int totalCount, String error) {
    return '$okCount/$totalCount개 복사됨. 오류: $error';
  }

  @override
  String filesMovedItemsTo(int count, String dstDir) {
    return '$count개 항목을 $dstDir(으)로 이동했습니다';
  }

  @override
  String filesCopiedItemsTo(int count, String dstDir) {
    return '$count개 항목을 $dstDir(으)로 복사했습니다';
  }

  @override
  String filesPasteMoveToLeft(int count) {
    return '이동 $count → 좌';
  }

  @override
  String filesPasteMoveToRight(int count) {
    return '이동 $count → 우';
  }

  @override
  String filesPasteCopyToLeft(int count) {
    return '붙여넣기 $count → 좌';
  }

  @override
  String filesPasteCopyToRight(int count) {
    return '붙여넣기 $count → 우';
  }

  @override
  String filesActiveLeftSummary(int folders, int files) {
    return '활성 (왼쪽): 폴더 $folders개 · 파일 $files개';
  }

  @override
  String filesActiveRightSummary(int folders, int files) {
    return '활성 (오른쪽): 폴더 $folders개 · 파일 $files개';
  }

  @override
  String filesGuideShortcutsFullMac(String mod) {
    return '$mod+클릭 개별 선택, Shift+클릭 범위 선택, $mod+A 모두 선택, Delete(또는 Cmd+Backspace) 확인 후 삭제 및 Esc 선택 해제를 지원합니다.';
  }

  @override
  String filesGuideShortcutsFull(String mod) {
    return '$mod+클릭 개별 선택, Shift+클릭 범위 선택, $mod+A 모두 선택, Delete(확인 포함) 및 Esc 선택 해제를 지원합니다.';
  }

  @override
  String logcatExportedLines(String count) {
    return '로그 $count줄을 내보냈습니다';
  }

  @override
  String get logcatOpenContextTooltip => '컨텍스트 열기 (±40줄)';

  @override
  String logcatFilterByTagTooltip(String tag) {
    return '\"$tag\" Tag로 필터링';
  }

  @override
  String get logcatCopyFullLineTooltip => '전체 줄 복사';

  @override
  String settingsNewVersionAvailable(String version) {
    return '새 버전 사용 가능: v$version';
  }

  @override
  String settingsNewVersionPrerelease(String version) {
    return '새 버전 사용 가능: v$version (프리릴리스)';
  }

  @override
  String get settingsMouseStandard => '표준';

  @override
  String get settingsMouseThreeButton => '3버튼 (휠=최근 앱)';

  @override
  String get settingsMouseGamePassthrough => '게임 패스스루';

  @override
  String get settingsShortcutsKeyboardDesc =>
      '미러링 창에 포커스가 있을 때 즉시 작동하는 내장 scrcpy 단축키입니다.';

  @override
  String toolsOpenedInAs(String project) {
    return 'Android Studio에서 열림 ($project)';
  }

  @override
  String get toolsOpenedInAsSimple => 'Android Studio에서 열림';

  @override
  String get toolsProbeTopActivity => '포그라운드 Activity';

  @override
  String get toolsProbeDisplayDpi => '디스플레이 및 DPI';

  @override
  String get toolsProbeWlanIp => 'WLAN IP';

  @override
  String get toolsProbeBatteryInfo => '배터리 정보';

  @override
  String get toolsSampleTestPhone => '테스트 전화번호';

  @override
  String get toolsSampleOtpCode => '인증 코드';

  @override
  String get toolsSampleChineseText => '다국어 샘플 텍스트';

  @override
  String toolsSnippetAccountLabel(String name) {
    return '$name · 계정';
  }

  @override
  String toolsSnippetPasswordLabel(String name) {
    return '$name · 비밀번호';
  }

  @override
  String get mirrorToastScreenshotSavedCopied => '스크린샷 저장 및 복사됨';

  @override
  String get mirrorToastScreenshotSaved => '스크린샷 저장됨';

  @override
  String get mirrorToastRecordingStarted => '녹화 시작됨...';

  @override
  String get mirrorToastScreenOff => '화면 꺼짐 (Alt+Shift+O로 켜기)';

  @override
  String get mirrorToastScreenOn => '기기 화면 켜짐';

  @override
  String mirrorToastActionFailed(String error) {
    return '작업 실패: $error';
  }

  @override
  String get iosNavTitle => 'iOS / iPadOS';

  @override
  String get iosNavSubtitleDefault => 'AirPlay 2 + WDA 제어';

  @override
  String get iosNavSubtitleMirroring => 'AirPlay 미러링 중';

  @override
  String get iosNavSubtitleListening => 'AirPlay 대기 중...';

  @override
  String get iosNavSubtitleControlled => 'WDA 제어 연결됨';

  @override
  String get iosWorkspaceTitle => 'iOS / iPadOS 미러링 및 제어';

  @override
  String get iosWorkspaceSubtitle =>
      'Android와 완전 분리: AirPlay 2 무선 미러링 + 순수 소프트웨어 WebDriverAgent (WDA) 터치/키보드 제어.';

  @override
  String get iosRefreshEnv => '환경 새로고침';

  @override
  String get iosAirPlayCardTitle => 'AirPlay 2 무선 미러링';

  @override
  String get iosAirPlayCardDesc =>
      '케이블·서명 없이 UxPlay를 통해 iPhone 및 iPad의 60fps 화면과 오디오를 미러링합니다.';

  @override
  String get iosAirPlayStart => 'AirPlay 수신기 시작';

  @override
  String get iosAirPlayStop => '수신기 중지';

  @override
  String get iosAirPlayStatusStopped => '중지됨';

  @override
  String get iosAirPlayStatusStarting => '시작 중...';

  @override
  String get iosAirPlayStatusListening => 'iPhone / iPad 연결 대기 중';

  @override
  String get iosAirPlayStatusMirroring => '미러링 중';

  @override
  String get iosAirPlayStatusError => '오류';

  @override
  String iosEnvUxPlayReady(String source) {
    return 'UxPlay 준비됨 ($source)';
  }

  @override
  String get iosEnvUxPlayMissing => 'UxPlay를 찾을 수 없음';

  @override
  String get iosEnvUxPlayMissingHint =>
      'UxPlay를 설치하거나(Windows: uxplay-windows / MSYS2, macOS: brew install uxplay, Linux: apt install uxplay) 아래에서 실행 파일을 직접 선택하세요.';

  @override
  String get iosEnvBrowseUxPlay => 'uxplay 선택';

  @override
  String get iosEnvClearUxPlay => '초기화';

  @override
  String get iosEnvBonjourNative => 'mDNS: macOS 기본 지원';

  @override
  String get iosEnvBonjourRunning => 'Bonjour: 실행 중';

  @override
  String get iosEnvBonjourStopped => 'Bonjour: 중지됨';

  @override
  String get iosEnvBonjourMissing => 'Bonjour: 미설치 (Windows AirPlay 검색에 필요)';

  @override
  String iosEnvUsbBridgeReady(String tool) {
    return 'USB 포워더: $tool';
  }

  @override
  String get iosEnvUsbBridgeMissing => 'USB 포워더: 없음 (Wi-Fi WDA 사용 가능)';

  @override
  String get iosReceiverNameLabel => 'AirPlay 수신기 이름';

  @override
  String get iosResolutionLabel => '해상도';

  @override
  String get iosFpsLabel => '프레임 속도';

  @override
  String get iosAudioToggle => '기기 오디오 전달';

  @override
  String get iosLowLatencyToggle => '저지연 모드';

  @override
  String get iosPinToggle => '4자리 PIN 코드 사용';

  @override
  String get iosPinCodeHint => '숫자 4자리 (비우면 자동 생성)';

  @override
  String iosActivePinBanner(String pin) {
    return '현재 AirPlay PIN: $pin';
  }

  @override
  String iosConnectedDeviceLabel(String name) {
    return '연결됨: $name';
  }

  @override
  String get iosAirPlayGuideTitle => '미러링 방법 (iPhone 및 iPad)';

  @override
  String iosAirPlayGuideSteps(String name) {
    return '1. PC와 iPhone / iPad를 동일한 Wi-Fi에 연결합니다.\n2. 위의 \'AirPlay 수신기 시작\'을 클릭합니다.\n3. iPhone / iPad 제어 센터 → \'화면 미러링\' → \'$name\'을 선택하세요.';
  }

  @override
  String get iosAirPlayConsoleTitle => 'AirPlay 수신기 로그';

  @override
  String get iosWdaCardTitle => '순수 소프트웨어 터치 및 키보드 제어 (WDA)';

  @override
  String get iosWdaCardDesc =>
      '별도 동글 없이 iOS / iPadOS의 정밀 탭, 스와이프, 스크롤, 키보드 입력 및 하드웨어 버튼을 제어합니다.';

  @override
  String get iosWdaEndpointLabel => 'WDA 엔드포인트 URL';

  @override
  String get iosWdaMjpegPortLabel => 'MJPEG 포트';

  @override
  String get iosWdaAutoForwardUsb => 'USB 포트 자동 전달 (8100 / 9100)';

  @override
  String get iosWdaConnect => 'WDA 연결';

  @override
  String get iosWdaConnecting => '연결 중...';

  @override
  String get iosWdaDisconnect => '연결 해제';

  @override
  String get iosWdaStatusConnected => 'WDA 연결됨';

  @override
  String get iosWdaStatusDisconnected => '연결 안 됨';

  @override
  String get iosWdaTransportMjpeg => '실시간 MJPEG';

  @override
  String get iosWdaTransportPoll => '스크린샷 동기화';

  @override
  String get iosWdaUsbForwardedBadge => 'USB 터널';

  @override
  String get iosWdaCanvasEmptyTitle => 'iOS / iPadOS 대화형 제어 캔버스';

  @override
  String get iosWdaCanvasEmptyHint =>
      '위에서 \'WDA 연결\'을 누르면 iPhone / iPad 화면을 직접 클릭, 길게 누르기, 드래그/스와이프, 스크롤, 키보드 입력으로 제어할 수 있습니다.\n팁: 왼쪽 AirPlay 2와 함께 사용하면 60fps 영상·오디오와 정밀 제어를 동시에 누릴 수 있습니다.';

  @override
  String get iosWdaCanvasInteractionHint =>
      '클릭 = 탭 · 길게 누르기 = 홀드 · 드래그 = 스와이프 · 휠 = 스크롤';

  @override
  String get iosWdaActionHome => '홈';

  @override
  String get iosWdaActionLock => '잠금';

  @override
  String get iosWdaActionUnlock => '잠금 해제';

  @override
  String get iosWdaActionVolDown => '음량 -';

  @override
  String get iosWdaActionVolUp => '음량 +';

  @override
  String get iosWdaActionRefreshSize => '회전 동기화';

  @override
  String get iosWdaActionScreenshot => '스크린샷';

  @override
  String iosWdaScreenshotSaved(String path) {
    return 'iOS 스크린샷 저장됨: $path';
  }

  @override
  String get iosWdaTypeHint => 'iPhone / iPad로 보낼 텍스트 입력 (한글/영문 지원)...';

  @override
  String get iosWdaSendTextBtn => '전송';

  @override
  String get iosWdaSetupGuideTitle => 'WDA 제어 설정 방법 (최초 1회)';

  @override
  String get iosWdaSetupGuideBody =>
      '1. iPhone / iPad에서 개발자 모드를 켭니다 (설정 → 개인정보 보호 및 보안 → 개발자 모드).\n2. 기기에 Appium WebDriverAgent (WDA)를 설치하고 실행합니다.\n3. USB 연결(iproxy / pymobiledevice3 / go-ios 설치 시 127.0.0.1:8100 자동 전달) 또는 기기의 Wi-Fi WDA URL을 직접 입력하세요.';

  @override
  String get iosTabAirPlay => 'Apple AirPlay';

  @override
  String get iosDownloadUxPlay => 'UxPlay 원클릭 다운로드';

  @override
  String get iosInstallUxPlayBrew => 'Homebrew로 설치';

  @override
  String get iosImportUxPlayZip => '오프라인 ZIP 가져오기';

  @override
  String get iosRuntimeCardTitle => 'iOS / iPadOS AirPlay 런타임 (UxPlay)';

  @override
  String get iosRuntimeCardDesc =>
      'Windows 배포판에 내장되거나 원클릭으로 다운로드됩니다 (우선순위: 사용자 지정 → 관리 → 내장 → PATH).';

  @override
  String get iosAirPlayListeningTileTitle => 'AirPlay 대기 중';

  @override
  String iosAirPlayListeningTileSubtitle(String name) {
    return '화면 미러링 → $name';
  }

  @override
  String get iosSourceBundled => '내장됨';

  @override
  String get iosSourceManaged => '다운로드됨';

  @override
  String get iosSourceCustom => '사용자 지정';

  @override
  String get iosOpenIosPanel => '제어 패널 열기';

  @override
  String get iosOnboardingBtn => 'iPhone / iPad 미러링';

  @override
  String get iosOnboardingCardTitle => 'iOS / iPadOS 미러링 및 제어 지원';

  @override
  String get iosOnboardingCardSubtitle =>
      '서명 없는 AirPlay 2 (60fps+오디오) 및 순수 소프트웨어 WDA 터치/키보드 제어. USB 연결 또는 AirPlay 시작 시 기기 목록에 자동 표시됩니다.';

  @override
  String get guideBtnTooltip => '빠른 시작 및 기능 안내';

  @override
  String get guideDialogTitle => 'fScrcpy 빠른 시작 및 기능 안내';

  @override
  String get guideDialogSubtitle =>
      '언제든지 핵심 기능을 확인하고 Android, iOS / iPadOS, IDE 플러그인 및 파일 관리 안내로 바로 이동할 수 있습니다.';

  @override
  String get guideAndroidTitle => 'Android 미러링 및 무선 디버깅';

  @override
  String get guideAndroidDesc =>
      'USB 연결 또는 Android 11+ QR/코드 페어링 후 사이드바 기기를 더블 클릭하면 UHID 키보드와 함께 미러링됩니다.';

  @override
  String get guideAndroidShortcutsBtn => '단축키 안내';

  @override
  String get guideIosSettingsBtn => 'iOS 설정';

  @override
  String get guideFilesTitle => '듀얼 패널 파일 관리, Logcat 및 크래시 타임머신';

  @override
  String get guideFilesDesc =>
      '듀얼 패널 드래그 전송, 앱 이름 검색 Logcat, 30초 순환 녹화 및 자동 크래시 스냅샷을 제공합니다.';

  @override
  String get guideFilesBtn => '파일 관리 안내';
}
