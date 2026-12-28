// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Japanese (`ja`).
class AppLocalizationsJa extends AppLocalizations {
  AppLocalizationsJa([String locale = 'ja']) : super(locale);

  @override
  String get coreOpenFolder => 'フォルダを開く';

  @override
  String coreTimeMachineSavedCrashFor(Object pkg, Object activityCount) {
    return 'タイムマシンが $pkg のクラッシュ情報を保存しました（Activity イベント $activityCount 件）';
  }

  @override
  String coreCrashTimeMachineActiveOn(Object watchedDevices) {
    return 'クラッシュ タイムマシン稼働中：$watchedDevices 台のデバイスを監視中（クリックして設定）';
  }

  @override
  String coreTimeMachineActiveDeviceS(
    Object watchedDevices,
    Object latestPackage,
  ) {
    return 'タイムマシン稼働中（$watchedDevices 台）· 最新クラッシュ: $latestPackage（クリックしてフォルダを開く）';
  }

  @override
  String get coreTimeMachine => 'タイムマシン';

  @override
  String coreTimeMachine2(Object capturedCount) {
    return 'タイムマシン ($capturedCount)';
  }

  @override
  String get coreFiltersOutUnrelatedBackgroundSystem =>
      '無関係なバックグラウンドシステムやメーカー常駐プロセスのクラッシュを除外し、操作中のフォアグラウンドアプリのクラッシュのみ記録します。';

  @override
  String get coreActiveForegroundApplicationOnly => 'アクティブなフォアグラウンドアプリのみ記録（推奨）';

  @override
  String get coreEnableAutomaticCrashRecording => 'クラッシュの自動記録を有効化';

  @override
  String get coreContinuouslyRecordsActivityLifecycleTrails =>
      'ADB Server TCP 経由で低負荷に Activity ライフサイクル履歴を常時記録します。アプリがクラッシュまたは ANR を起こすと、完全なレポート（スタックトレース、Activity タイムライン、Task/Fragment ダンプ、Logcat、スクリーンショット）を保存先フォルダに自動保存します。';

  @override
  String get coreCrashTimeMachine => 'クラッシュ タイムマシン';

  @override
  String get coreAutoReconnectWithin20sAfter => '予期しない切断から 20 秒以内に自動再接続';

  @override
  String get coreAutomaticallyRelaunchMirroringIfA =>
      'USB ケーブルの緩みや Wi-Fi 切断などでミラーリングが中断された際、同じデバイスが 20 秒以内に再オンラインになると自動的にミラーリングを再開します（手動でウィンドウを閉じた場合は動作しません）。';

  @override
  String get coreAutoReconnectMirroring => 'ミラーリングの自動再接続';

  @override
  String get coreArrangeAllActiveMirrorWindows =>
      'アクティブな全ミラーリングウィンドウを重ならないように並べて整列';

  @override
  String get coreTile => '並べて表示';

  @override
  String get coreTileWindows => 'ウィンドウを整列';

  @override
  String get coreSettingsChangedSinceThisMirror =>
      'ミラーリング開始後に設定が変更されました。クリックするとウィンドウ位置とサイズを維持したまま即時再起動して適用します';

  @override
  String get coreApplyRestart => '適用して再起動';

  @override
  String get coreGamepad3X => 'ゲームパッド (3.x+)';

  @override
  String get coreStartApp3X => 'アプリ起動 (3.x+)';

  @override
  String get coreVirtualDisplay3X => '仮想ディスプレイ (3.x+)';

  @override
  String get coreCamera => 'カメラ';

  @override
  String get coreAudio => '音声転送';

  @override
  String get coreOnline => 'オンライン';

  @override
  String get coreOffline => 'オフライン';

  @override
  String get coreActivate => '有効化';

  @override
  String get coreActive => '使用中';

  @override
  String get coreNoAdditionalScrcpyVersionsDownloaded =>
      'アプリデータディレクトリにダウンロード済みの追加 scrcpy バージョンはありません。';

  @override
  String coreCurrentlyUsingBuiltInRuntime(Object dir) {
    return '現在、内蔵ランタイム ($dir) を使用しています。';
  }

  @override
  String get coreUseSystemPath => 'システム PATH を使用';

  @override
  String get coreUseBuiltIn => '内蔵ランタイムを使用';

  @override
  String get coreInstalledIsolatedVersionsRollbackReady =>
      'インストール済み独立バージョン（ロールバック対応）';

  @override
  String get coreReinstall => '再インストール';

  @override
  String get coreDownloadHotUpdate => 'ダウンロードしてホットアップデート';

  @override
  String get coreCancelDownload => 'ダウンロードをキャンセル';

  @override
  String get coreImportOfflineArchiveZipTar =>
      'オフラインアーカイブをインポート (.zip / .tar.gz)';

  @override
  String get coreCheckUpdates => 'アップデートを確認';

  @override
  String get coreLeaveBlankForOfficialGithub => '空欄の場合は公式 GitHub Releases を参照';

  @override
  String get coreCustomManifestJsonOptional => 'カスタム Manifest JSON（任意）';

  @override
  String get coreEGHttpsGhProxy => '例: https://gh-proxy.com/';

  @override
  String get coreGithubMirrorPrefixOptional => 'GitHub ミラープレフィックス（任意）';

  @override
  String get coreLookupOrderCustomPathApp =>
      '検索優先順位：カスタムパス > アプリデータディレクトリ > 内蔵ランタイム > システム PATH。ダウンロードしたバージョンはアプリデータディレクトリに独立保存され、安全にロールバックできます。';

  @override
  String get coreScrcpyRuntimeUpdateOfflineImport =>
      'scrcpy ランタイム更新・オフラインインポート';

  @override
  String get coreCustomizePrimaryAccentColorsAcross =>
      'ボタン、タブ、ハイライト全体で使用するアクセントカラーをカスタマイズします。';

  @override
  String get coreAccentColorScheme => 'アクセントカラー';

  @override
  String get coreDark => 'ダーク';

  @override
  String get coreLight => 'ライト';

  @override
  String get coreSystem => 'システムに従う';

  @override
  String get coreSwitchBetweenLightDarkOr =>
      'ライト、ダーク、またはシステムテーマを切り替えます。コンパニオンツールバーも自動で連動します。';

  @override
  String get coreThemeMode => 'テーマモード';

  @override
  String get coreExitApplicationDirectly => 'アプリを直接終了する';

  @override
  String get coreMinimizeToSystemTrayHide => 'システムトレイに最小化（タスクバーから非表示）';

  @override
  String get coreAskEveryTime => '毎回確認する';

  @override
  String get coreControlWhetherClickingTheClose =>
      '閉じるボタンをクリックした際の動作（毎回確認、トレイに最小化、直接終了）を設定します。';

  @override
  String get coreWhenClosingControlCenter => 'コントロールセンターを閉じるとき';

  @override
  String get coreFollowSystem => 'システムに従う';

  @override
  String get coreSwitchInterfaceLanguageImmediatelyWithout =>
      '再起動せずにインターフェースの表示言語を即時切り替えます。';

  @override
  String get coreDisplayLanguage => '表示言語';

  @override
  String get coreContainerFormat => 'コンテナ形式';

  @override
  String get coreDisableIfYourDeviceIs =>
      'Android 10 以下のデバイス、または無音録画のみ必要な場合はオフにしてください。';

  @override
  String get coreRecordDeviceAudioAndroid11 => 'デバイス音声を同時録画（Android 11+）';

  @override
  String get coreUsesHeadlessScrcpyRecordingWith =>
      'ヘッドレスの scrcpy 録画を使用し、安全にファイルを確定保存します。デバイスのビットレート、解像度、FPS 設定を引き継ぎます。';

  @override
  String get coreScreenRecordingOptions => '画面録画オプション';

  @override
  String get coreWhenEnabledCapturingAScreenshot =>
      '有効にすると、スクリーンショット撮影時に PNG ファイルを保存すると同時にシステムクリップボードへコピーします（Ctrl+V で即貼り付け可能）。';

  @override
  String get coreCopyScreenshotToClipboard => 'スクリーンショットをクリップボードにコピー';

  @override
  String get coreCaptureSaveDirectorySaved => '保存先ディレクトリを保存しました';

  @override
  String get coreDefaultDesktop => 'デフォルト（デスクトップ）';

  @override
  String get coreBrowseFolder => 'フォルダを参照...';

  @override
  String coreActiveSavePath(Object path) {
    return '現在の保存先: $path';
  }

  @override
  String get coreCustomSaveFolderBlankDesktop =>
      'カスタム保存フォルダ（空欄 = Desktop/fScrcpy）';

  @override
  String get coreLeaveEmptyToSaveInto =>
      '空欄の場合は Desktop/fScrcpy フォルダにタイムスタンプ付き（YYYY-MM-DD_HH-mm-ss）で保存されます。';

  @override
  String get coreCaptureSaveDirectory => 'キャプチャ保存先ディレクトリ';

  @override
  String get corePreviewGuide => 'ガイドを表示';

  @override
  String get coreAutomaticallyShownOnlyOnYour =>
      '初回のミラーリングセッション時のみ自動で表示されます。ここからいつでも再表示できます。';

  @override
  String get coreFirstTimeMirroringGuide => '初回ミラーリングガイド';

  @override
  String get coreAppliesUniformlyToAllDevices =>
      'scrcpy ネイティブの --mouse-bind 経由で全デバイスに一括適用されます。変更は次のミラーリング起動時から有効になります。';

  @override
  String get coreGlobalMouseNavigationMapping => 'グローバルマウス操作マッピング';

  @override
  String get coreAdbPaths => 'ADB とパス';

  @override
  String get coreRuntimeUpdates => 'ランタイムと更新';

  @override
  String get coreAppearanceColor => '外観とカラー';

  @override
  String get coreShortcutsControls => 'ショートカットと操作';

  @override
  String get coreCaptureRecord => 'キャプチャと録画';

  @override
  String get coreGeneralWindow => '一般とウィンドウ';

  @override
  String get coreRememberMyChoiceChangeableAnytime =>
      '選択を記憶する（設定センターでいつでも変更可能）';

  @override
  String get coreStopManagedScrcpySessionsAnd =>
      '管理中の全 scrcpy セッションを停止し fScrcpy を終了します（ADB Server は維持）';

  @override
  String get coreExitApplication => 'アプリを終了';

  @override
  String get coreHideFromTaskbarAndStay =>
      'タスクバーから非表示にしてシステムトレイに常駐します。トレイアイコンをクリックすると復帰します';

  @override
  String get coreMinimizeToSystemTray => 'システムトレイに最小化';

  @override
  String get coreCloseFscrcpy => 'fScrcpy を閉じる';

  @override
  String get coreMirrorLogsError => 'ミラーリングログ（エラー）';

  @override
  String get coreActiveMirrors => '稼働中のミラー';

  @override
  String get coreMirrorLogs => 'ミラーリングログ';

  @override
  String get coreOnline2 => 'オンライン';

  @override
  String coreAdbServerClickToConfigure(Object address, Object source) {
    return 'ADB Server: $address ($source) · クリックして設定';
  }

  @override
  String get coreAutoFallback => '自動フォールバック';

  @override
  String get coreCustom => 'カスタム';

  @override
  String get coreEnvAndroidAdbServerPort => '環境変数 (ANDROID_ADB_SERVER_PORT)';

  @override
  String get coreDefault => 'デフォルト';

  @override
  String coreAdbDisconnected(Object endpoint) {
    return 'ADB $endpoint 切断';
  }

  @override
  String coreReconnectingAdb(Object endpoint) {
    return 'ADB $endpoint に再接続中...';
  }

  @override
  String coreConnectingAdb(Object endpoint) {
    return 'ADB $endpoint に接続中...';
  }

  @override
  String coreAdbConnected(Object endpoint) {
    return 'ADB $endpoint 接続済み';
  }

  @override
  String get coreConnect => '接続';

  @override
  String get coreDeviceAddress => 'デバイスアドレス';

  @override
  String get coreConnectDirectlyViaAdbServer =>
      'ADB Server プロトコルで直接接続します（ポート省略時は 5555）。';

  @override
  String get corePairDevice => 'ペアリング';

  @override
  String get coreEG1921681 => '例: 192.168.1.25:41589';

  @override
  String get coreWirelessDebugPortOptionalAuto => 'ワイヤレスデバッグポート（任意・ペアリング後自動接続）';

  @override
  String get coreEG482910 => '例: 482910';

  @override
  String get core6DigitPairingCode => '6 桁のペアリングコード';

  @override
  String get coreEG19216812 => '例: 192.168.1.25:37123';

  @override
  String get corePairingIpPort => 'ペアリング IP とポート';

  @override
  String get coreRefreshQrCode => 'QRコードを更新';

  @override
  String get coreWaitingForPhoneBroadcastAdb =>
      '端末からのブロードキャストを待機中 (_adb-tls-pairing._tcp)...';

  @override
  String get coreOnPhoneDeveloperOptionsWireless =>
      '端末側：開発者向けオプション -> ワイヤレスデバッグ -> QRコードでデバイスをペア設定';

  @override
  String get coreDirectIp => 'IP 直接接続';

  @override
  String get corePairingCode => 'ペアリングコード';

  @override
  String get coreQrPair11 => 'QRペアリング (11+)';

  @override
  String get coreWirelessAdbConnectPairing => 'ワイヤレス ADB 接続・ペアリング';

  @override
  String get coreWaitingForScrcpyOutput => 'scrcpy の出力を待機中...';

  @override
  String get coreCollapseConsole => 'コンソールを折りたたむ';

  @override
  String get coreClearFinishedSessions => '終了済みセッションをクリア';

  @override
  String get coreMirrorLogsCopied => 'ミラーリングログをコピーしました';

  @override
  String get coreCopySessionLogs => 'セッションログをコピー';

  @override
  String get coreAutoScrollPaused => '自動スクロール一時停止中';

  @override
  String get coreAutoScrollEnabled => '自動スクロール有効';

  @override
  String get coreStopAll => 'すべて停止';

  @override
  String get coreStop => '停止';

  @override
  String get coreNoMirroringSessionsYetLive =>
      'ミラーリングセッションはまだありません。開始するとここにリアルタイムの scrcpy ログが表示されます。';

  @override
  String get coreQuickFixRetry => '自動修復して再試行';

  @override
  String get coreViewLogs => 'ログを表示';

  @override
  String coreTotalActiveMirrors(Object count) {
    return '稼働中のミラーリング合計: $count';
  }

  @override
  String get coreEGComAndroidSettings => '例: +com.android.settings';

  @override
  String get coreStartAppPackageOptional => '起動アプリパッケージ名（任意）';

  @override
  String get coreBlankForAutoOrE => '空欄で自動、または 1080x2400/420 など';

  @override
  String get coreVirtualDisplaySpecOptional => '仮想ディスプレイ仕様（任意）';

  @override
  String get coreCurrentScrcpyVersionIsBelow =>
      '現在の scrcpy バージョンは 3.0 未満です。「設定センター -> ランタイムと更新」からアップグレードできます。';

  @override
  String get coreLaunchAnAppInsideAn => 'メイン画面を妨げずに、独立した仮想ディスプレイ内でアプリを起動します。';

  @override
  String get coreVirtualDisplayAppWindowScrcpy =>
      '仮想ディスプレイ / 独立アプリウィンドウ (scrcpy 3.x+)';

  @override
  String get coreForceAdbForward => 'adb forward を強制';

  @override
  String get corePowerOffOnClose => '終了時に画面オフ';

  @override
  String get coreBorderless => '枠なしウィンドウ';

  @override
  String get coreAlwaysOnTop => '常に最前面に表示';

  @override
  String get coreShowTouchesT => 'タップを表示 (-t)';

  @override
  String get coreStayAwakeW => 'スリープ無効 (-w)';

  @override
  String get coreTurnScreenOffS => '端末画面オフ (-S)';

  @override
  String get coreAudioForwarding => '音声転送';

  @override
  String get coreResetRememberedWindowSizePosition => '記憶されたウィンドウサイズと位置をリセット';

  @override
  String coreSaved(Object w, Object h) {
    return '記憶済み $w×$h';
  }

  @override
  String get coreRememberWindowBounds => 'ウィンドウ位置・サイズを記憶';

  @override
  String get coreTopEdgeAutoHide => '上端で自動非表示';

  @override
  String get coreRightSideToolbar => '右側ツールバー';

  @override
  String get coreUnlimitedNative => '無制限（ネイティブ）';

  @override
  String get coreLarge1000Px => '大 (1000 px)';

  @override
  String get coreStandard800Px => '標準 (800 px)';

  @override
  String get coreCompact640Px => 'コンパクト (640 px)';

  @override
  String get coreAutoFit72Height => '自動調整（画面高の約 72%）';

  @override
  String get coreHideQuickHintBar => 'クイックヒントバーを非表示';

  @override
  String get coreGotIt => '了解';

  @override
  String get coreKeyboardShortcutsInsideMirrorWindow =>
      'キーボードショートカット（ミラーリングウィンドウ内）';

  @override
  String get coreWindowCompanionBarTricks => 'ウィンドウとコンパニオンバーの操作';

  @override
  String get coreMouseNavigationZeroLatencyNative => 'マウスナビゲーション（ネイティブ低遅延）';

  @override
  String get coreQuickTipForYourFirst =>
      '初回ミラーリングのヒント：「設定センター -> ショートカットと操作」でいつでも調整できます。';

  @override
  String get coreMirroringControlsMouseShortcuts => 'ミラーリング操作・マウスショートカット';

  @override
  String get coreControlsGuide => '操作ガイド';

  @override
  String get corePassthroughGamesShiftNav => 'パススルー（ゲーム / Shift+操作）';

  @override
  String get core3ButtonRBackM => '3ボタン（右:戻る · 中:履歴）';

  @override
  String get coreStandardRBackMHome => '標準（右:戻る · 中:ホーム）';

  @override
  String get coreMouseShortcuts => 'マウスショートカット';

  @override
  String get coreInitialWindowSize => '初期ウィンドウサイズ';

  @override
  String get coreVideoCodec => 'ビデオコーデック';

  @override
  String get coreMaxFps => '最大 FPS';

  @override
  String get coreVideoBitrate => 'ビデオビットレート';

  @override
  String get coreNativeResolution => 'ネイティブ解像度';

  @override
  String get coreMaxSize => '最大解像度';

  @override
  String get coreBatterySaver12804mOff => '省電力 (1280 · 4M · 画面オフ)';

  @override
  String get coreHighQualityNative16mH => '高画質 (原画 · 16M · H.265)';

  @override
  String get coreDailyDev192012m => '日常開発 (1920 · 12M)';

  @override
  String get corePresets => 'プリセット:';

  @override
  String coreFailed(Object label, Object e) {
    return '$label に失敗しました: $e';
  }

  @override
  String coreRecordingFailed(Object err) {
    return '録画に失敗しました: $err';
  }

  @override
  String coreRecordingSaved(Object path) {
    return '録画を保存しました: $path';
  }

  @override
  String coreRecordingStarted(Object path) {
    return '録画を開始しました: $path';
  }

  @override
  String get coreOpenCaptureFolder => '保存先フォルダを開く';

  @override
  String get coreCopyToClipboard => 'クリップボードにコピー';

  @override
  String get coreSaving => '保存中...';

  @override
  String coreStop2(Object duration) {
    return '停止 ($duration)';
  }

  @override
  String get coreRecord => '録画';

  @override
  String get coreCopied => 'コピー済み';

  @override
  String get coreSaved2 => '保存済み';

  @override
  String get coreCapturing => '撮影中...';

  @override
  String get coreScreenshot => 'スクリーンショット';

  @override
  String get coreRotateScreen => '画面回転';

  @override
  String get corePhoneScreenIsOffClick => '端末画面オフ中 · クリックして点灯';

  @override
  String get coreTurnPhoneScreenOffWhile => 'ミラーリングを維持したまま端末の画面をオフにする';

  @override
  String get coreScreenOff => '画面オフ';

  @override
  String get corePowerWake => '電源 / スリープ解除';

  @override
  String get coreVolume => '音量 -';

  @override
  String get coreVolume2 => '音量 +';

  @override
  String get coreNotifications => '通知パネル';

  @override
  String get coreRecents => 'アプリ履歴';

  @override
  String get coreHome => 'ホーム';

  @override
  String get coreBack => '戻る';

  @override
  String get coreQuickRemote => 'クイックリモコン:';

  @override
  String get coreInstallScrcpyFirst => '先に scrcpy をインストール';

  @override
  String get coreStartMirroring => 'ミラーリング開始';

  @override
  String coreStopPid(Object pid) {
    return '停止 (PID $pid)';
  }

  @override
  String get coreGlobalProfileWindowBoundsSaved => 'グローバル設定（ウィンドウ位置はデバイスごとに記憶）';

  @override
  String get coreMirroringConfigPresets => 'ミラーリング設定とプリセット';

  @override
  String get coreOneClickHttpCaptureProxy =>
      'ワンクリック HTTP キャプチャプロキシ切替、ハードウェア操作バー、カスタム ADB Shell スニペット。';

  @override
  String get coreShortcutsSnippetsSprint4 => 'ショートカットとスニペット (Sprint 4)';

  @override
  String get coreFixedSizeRingBufferWith =>
      '固定長リングバッファと描画スロットリング、パッケージ別 PID 自動追跡、レベル・正規表現フィルタ。';

  @override
  String get coreLiveLogcatViewerSprint3 => 'リアルタイム Logcat ビューア (Sprint 3)';

  @override
  String get coreBuiltOnAdbSyncBinary =>
      'ADB sync バイナリプロトコルによるディレクトリ閲覧、ドラッグ＆ドロップ転送、リアルタイム進捗とキャンセル対応。';

  @override
  String get coreVisualFileExplorerSprint3 => 'ビジュアルファイルエクスプローラ (Sprint 3)';

  @override
  String get corePackageSearchDragAndDrop =>
      'パッケージ検索、APK / Split APKs ドラッグ＆ドロップインストール、APK エクスポート、フォアグラウンド Activity 調査。';

  @override
  String get coreAppManagerSprint3 => 'アプリ管理 (Sprint 3)';

  @override
  String coreInspectionWarning(Object err) {
    return '情報取得の警告: $err';
  }

  @override
  String get coreTransport => '接続方式';

  @override
  String get coreNormalizedUid => '正規化 UID';

  @override
  String get coreDisplay => 'ディスプレイ';

  @override
  String get coreAndroid => 'Android';

  @override
  String get coreModel => 'モデル';

  @override
  String get coreManufacturer => 'メーカー';

  @override
  String get coreConnectionIdentity => '接続と識別情報';

  @override
  String get coreHardwareSystem => 'ハードウェアとシステム';

  @override
  String get coreInstallRuntime => 'ランタイムをインストール';

  @override
  String get coreDownloadTheLatestOfficialScrcpy =>
      '設定センターで最新の公式 scrcpy をダウンロードするか、ローカルの zip アーカイブをインポートしてください。';

  @override
  String get coreScrcpyRuntimeNotInstalled => 'scrcpy ランタイム未インストール';

  @override
  String get coreShellCommandsAreCurrentlyUnavailable =>
      '現在 Shell コマンドを実行できません。USB ケーブルまたは Wi-Fi 接続を確認してください。';

  @override
  String get corePleaseTapAllowUsbDebugging =>
      '続行するには Android 端末の画面で「USB デバッグを許可」をタップしてください。';

  @override
  String coreDeviceStatus(Object stateLabel) {
    return 'デバイス状態: $stateLabel';
  }

  @override
  String coreCopied2(Object label, Object val) {
    return '$label をコピーしました: $val';
  }

  @override
  String coreFailedToLaunchMirror(Object e) {
    return 'ミラーリングの起動に失敗しました: $e';
  }

  @override
  String coreDisconnectFailed(Object e) {
    return '切断に失敗しました: $e';
  }

  @override
  String coreSwitchToWiFiFailed(Object e) {
    return 'Wi-Fi への切り替えに失敗しました: $e';
  }

  @override
  String coreDisconnected(Object addr) {
    return '$addr を切断しました';
  }

  @override
  String coreConnectedTo(Object addr) {
    return '$addr に接続しました';
  }

  @override
  String coreEnablingTcpip5555ForAnd(Object name, Object ip) {
    return '$name の tcpip 5555 を有効化し、$ip:5555 に接続しています...';
  }

  @override
  String get coreNoWlanIpDetectedConnect =>
      'WLAN IP が検出されませんでした。端末を同じ Wi-Fi に接続してデバイス情報を更新してください。';

  @override
  String get coreDeviceAlias => 'デバイス別名';

  @override
  String coreAliasBindsToNormalizedHardware(Object uid) {
    return '別名は正規化ハードウェア UID ($uid) に紐付けられ、USB / Wi-Fi 間で維持されます。空欄にするとデフォルトのモデル名に戻ります。';
  }

  @override
  String get coreSetDeviceAlias => 'デバイス別名を設定';

  @override
  String get coreRefreshDeviceDetails => 'デバイス情報を更新';

  @override
  String get coreRenameDeviceAlias => 'デバイス別名を変更';

  @override
  String coreDirectUsbCableConnectionSerial(Object serial) {
    return 'USB ケーブル直接接続\nシリアル: $serial';
  }

  @override
  String coreDirectTcpIpWirelessConnection(Object serial) {
    return 'TCP/IP ワイヤレス直接接続\nアドレス: $serial';
  }

  @override
  String coreAutoDiscoveredViaAndroidWireless(Object serial) {
    return 'Android ワイヤレスデバッグ (mDNS TLS) により自動検出\nADB ID: $serial';
  }

  @override
  String get coreAutoDiscoveredMdnsTls => '自動検出 (mDNS TLS)';

  @override
  String get coreAutoMdns => '自動 mDNS';

  @override
  String get coreWiFiIp => 'Wi-Fi IP';

  @override
  String get coreAutoDiscovered => '自動検出';

  @override
  String get coreExpandCollapseConnections => '接続チャネルを展開 / 折りたたみ';

  @override
  String get coreCopyDeviceId => 'デバイス ID をコピー';

  @override
  String coreRemovedOfflineDevice(Object name) {
    return 'オフラインデバイスを削除しました: $name';
  }

  @override
  String get coreRemoveOfflineDevice => 'オフラインデバイスを削除';

  @override
  String get coreDisconnectThisWiFiChannel => 'この Wi-Fi チャネルを切断';

  @override
  String coreLinks(Object count) {
    return '$count 経路';
  }

  @override
  String get coreDisconnect => '切断';

  @override
  String get coreSwitchToWiFi => 'Wi-Fi に切替';

  @override
  String get coreLive => '配信中';

  @override
  String get coreInstallScrcpy => 'scrcpy を導入';

  @override
  String get coreStopMirroring => 'ミラーリング停止';

  @override
  String get coreMirrorNow => 'ミラーリング開始';

  @override
  String get coreReconnectAdbServer => 'ADB Server に再接続';

  @override
  String get coreOpenRuntimeSettings => 'ランタイム設定を開く';

  @override
  String get coreInstallTheBundledOnlineScrcpy =>
      '設定センターからバンドル／オンラインの scrcpy ランタイム（adb 同梱）をインストールするか、カスタム adb パスを設定してください。';

  @override
  String get coreAdbEnvironmentNotFound => 'ADB 環境が見つかりません';

  @override
  String get corePlugInAUsbDevice =>
      'USB デバッグを有効にした端末を接続するか、QRコード／ペアリングコードでワイヤレス接続してください。';

  @override
  String get coreWaitingForAndroidDevices => 'Android デバイスの接続を待機中';

  @override
  String get coreWaitingForAdbServer => 'ADB Server を待機中...';

  @override
  String get coreNoDevicesDetectedConnectVia =>
      'デバイスが検出されません\nUSB デバッグで接続するか、上のワイヤレスペアリングを使用してください';

  @override
  String get coreRetry => '再試行';

  @override
  String get coreConnectingToAdbServer => 'ADB Server に接続中...';

  @override
  String coreConnectedDirectlyToAdbServer(Object endpoint) {
    return 'ADB Server ($endpoint) に直接接続済み';
  }

  @override
  String get coreShortcuts => 'ショートカット';

  @override
  String get coreFiles => 'ファイル';

  @override
  String get coreApps => 'アプリ';

  @override
  String get coreOverviewMirror => '概要とミラーリング';

  @override
  String get coreH264BestCompat => 'H.264（最高互換性）';

  @override
  String get coreUnknown => '不明';

  @override
  String get coreAuthorizing => '認証中';

  @override
  String get coreUnauthorized => '未認証';

  @override
  String get coreOffline2 => 'オフライン';

  @override
  String get coreOnline3 => 'オンライン';

  @override
  String get coreMissing => '未設定';

  @override
  String get coreSystemPath => 'システム PATH';

  @override
  String get coreBuiltIn => '内蔵';

  @override
  String get coreAppDataDir => 'アプリデータディレクトリ';

  @override
  String get coreCustomPath => 'カスタムパス';

  @override
  String get coreNotReady => '準備未完了';

  @override
  String get coreNotFound => '見つかりません';

  @override
  String get coreNotInstalled => '未インストール';

  @override
  String get coreDetecting => '検出中...';

  @override
  String get coreBrowse => '参照...';

  @override
  String get coreClear => 'クリア';

  @override
  String get coreDismiss => '閉じる';

  @override
  String get coreCopy => 'コピー';

  @override
  String get coreSave => '保存';

  @override
  String get coreCancel => 'キャンセル';

  @override
  String get coreClose => '閉じる';

  @override
  String get coreBackToDevices => 'デバイス一覧へ戻る';

  @override
  String get coreSettingsCenter => '設定センター';

  @override
  String get coreDoubleClickToCast => 'ダブルクリックでミラーリング';

  @override
  String get coreDevices => 'デバイス';

  @override
  String get coreWirelessQrPair => 'ワイヤレス / QRペアリング';

  @override
  String coreScreenshotCopiedSaved(Object path) {
    return 'スクリーンショットをクリップボードにコピーして保存しました: $path';
  }

  @override
  String coreScreenshotSaved(Object path) {
    return 'スクリーンショットを保存しました: $path';
  }

  @override
  String coreCloseDialogBodyActive(Object activeMirrors) {
    return '$activeMirrors 件のミラーリングセッションが稼働中です。システムトレイに最小化（ミラーリング継続）するか、完全に終了するか選択してください。';
  }

  @override
  String get coreCloseDialogBodyIdle => 'メインコントロールセンターを閉じる際の動作を選択してください：';

  @override
  String coreBatteryLevel(Object level) {
    return 'バッテリー $level%';
  }

  @override
  String coreLatestReleaseUpdateAvailable(Object ver) {
    return '最新版: scrcpy v$ver（更新あり）';
  }

  @override
  String coreLatestReleaseUpToDate(Object ver) {
    return '最新版: scrcpy v$ver（最新）';
  }

  @override
  String shellDropApkFilesOrRegular(Object deviceName) {
    return '.apk ファイルまたは通常ファイルをドロップして $deviceName へ送信します。';
  }

  @override
  String get shellNothingToTransfer => '転送可能なファイルがありません';

  @override
  String shellDiscoversApkFilesInsideDropped(Object deviceName) {
    return 'ドロップされたフォルダ内の .apk ファイルを検出し、$deviceName にインストールします。';
  }

  @override
  String shellDropToScanFolderS(Object directoryCount) {
    return 'ドロップして $directoryCount 個のフォルダから APK をスキャン';
  }

  @override
  String shellPushToSdcardDownloadPure(Object deviceName) {
    return '$deviceName · /sdcard/Download へ転送（純粋 ADB sync）';
  }

  @override
  String shellDropToSendFiles(Object regularFileCount) {
    return 'ドロップして $regularFileCount 個のファイルを送信';
  }

  @override
  String shellDropToSend(Object firstRegularFileName) {
    return 'ドロップして $firstRegularFileName を送信';
  }

  @override
  String shellTargetDeviceRDOverwrite(Object deviceName) {
    return '対象デバイス: $deviceName（-r -d 上書き・ダウングレード対応）';
  }

  @override
  String shellDropToInstallApkFiles(Object apkCount) {
    return 'ドロップして $apkCount 個の APK をインストール';
  }

  @override
  String shellDropToInstall(Object firstApkName) {
    return 'ドロップして $firstApkName をインストール';
  }

  @override
  String shellTargetDeviceFilesSdcardDownload(Object deviceName) {
    return '対象デバイス: $deviceName · ファイル -> /sdcard/Download';
  }

  @override
  String shellDropToInstallApkS(Object apkCount, Object regularFileCount) {
    return 'ドロップして $apkCount 個の APK をインストール & $regularFileCount 個のファイルを送信';
  }

  @override
  String get shellApkFilesInstallAutomaticallyOther =>
      '.apk は自動インストール · その他のファイルは /sdcard/Download へ送信';

  @override
  String get shellPleaseWaitUntilTheActive =>
      '進行中のインストールまたはファイル転送が完了するまでお待ちください。';

  @override
  String get shellProcessingDroppedItems => 'ドロップされた項目を処理中...';

  @override
  String get shellAlignAsAdb => 'AS ADB に揃える';

  @override
  String get shellAdbConflict => 'ADB 競合';

  @override
  String shellAdbDiffersFromAndroidStudio(Object activeVer, Object studioVer) {
    return '現在の ADB ($activeVer) が Android Studio ($studioVer) と異なります。\nクリックして設定を開き、ワンクリックで統一できます。';
  }

  @override
  String shellAndroidStudioCompanionBridgeReady(Object port) {
    return 'Android Studio 連携ブリッジ待機中（ポート $port）。クリックしてプラグインをワンクリック導入できます。';
  }

  @override
  String shellAndroidStudioCompanionConnectedClick(Object ideName) {
    return 'Android Studio 連携プラグイン接続済み ($ideName)。クリックして詳細を表示。';
  }

  @override
  String get shellDismiss => '非表示';

  @override
  String get shellDetails => '詳細';

  @override
  String get shellDownload => 'ダウンロード';

  @override
  String get shellRestartUpdate => '再起動して更新';

  @override
  String get shellOpenPackage => 'パッケージを開く';

  @override
  String shellRestartingToApplyV(Object version) {
    return 'v$version を適用するため再起動中...';
  }

  @override
  String shellFscrcpyVIsReadyRestart(Object version) {
    return 'fScrcpy v$version の準備ができました。再起動してインプレース更新できます。';
  }

  @override
  String shellStagingInstallFreeUpdateV(Object version) {
    return 'インストール不要アップデート v$version を展開中...';
  }

  @override
  String shellVerifyingSha256ForV(Object version) {
    return 'v$version の SHA-256 を検証中...';
  }

  @override
  String shellDownloadingFscrcpyV(Object version, Object pct) {
    return 'fScrcpy v$version をダウンロード中... $pct';
  }

  @override
  String get shellInstall => 'インストール';

  @override
  String get shellManage => '管理';

  @override
  String get shell1ClickOfflineInstallFor =>
      'ツールバーからミラーリング、ガターからの DeepLink 起動、PSI ジャンプ、デバッガアタッチをワンクリック導入。';

  @override
  String get shellClickToInspectSyncedProjects =>
      'クリックして同期済みプロジェクトの確認やプラグイン管理を行います。';

  @override
  String get shellAndroidStudioCompanionPlugin => 'Android Studio 連携プラグイン';

  @override
  String shellAndroidStudioConnected(Object ideName) {
    return 'Android Studio 接続済み · $ideName';
  }

  @override
  String get shellDismissForNow => '今は閉じる';

  @override
  String get shell1ClickInstall => 'ワンクリック導入';

  @override
  String get shellUnlockAsToolbar1Click =>
      'AS ツールバーからの高 FPS ミラーリング、エディタガターからの Activity/DeepLink 起動、PSI ソースジャンプ、ワンクリックデバッガアタッチを利用できます。';

  @override
  String get shellAndroidStudioCompanionPlugin87 =>
      'Android Studio 連携プラグイン（87 KB · オフライン 1 クリック導入）';

  @override
  String get shell1ClickInstallPsiJump => 'ワンクリック導入 · PSI ジャンプ & デバッグ';

  @override
  String shellConnected(Object ideName) {
    return '接続済み · $ideName';
  }

  @override
  String get shellAsCompanionPlugin => 'AS 連携プラグイン';

  @override
  String shellCrashTimeMachine(Object length) {
    return 'クラッシュ タイムマシン ($length)';
  }

  @override
  String get shellInspectPsiJump => '詳細 / PSI ジャンプ';

  @override
  String get shellText => '、';

  @override
  String get shellCompleted => '完了';

  @override
  String shellFailed(Object length, Object first) {
    return '$length 件失敗（$first）';
  }

  @override
  String shellSentFileSToSdcard(Object pushedFiles) {
    return '$pushedFiles 個のファイルを /sdcard/Download へ送信しました';
  }

  @override
  String shellInstalledApkS(Object installedApks) {
    return '$installedApks 個の APK をインストールしました';
  }

  @override
  String shellInstallingApk(Object v0, Object length, Object name) {
    return 'APK をインストール中 ($v0/$length): $name...';
  }

  @override
  String shellInstallingSplitApks(Object length) {
    return '$length 個の Split APKs をインストール中...';
  }

  @override
  String shellInstalling(Object first) {
    return '$first をインストール中...';
  }

  @override
  String shellTransferringSdcardDownload(
    Object v0,
    Object length,
    Object name,
  ) {
    return '転送中 ($v0/$length): $name -> /sdcard/Download...';
  }

  @override
  String get shellPreparingDroppedFiles => 'ドロップされたファイルを準備中...';

  @override
  String get shellNoInstallableApksOrUploadable =>
      'インストール可能な APK や転送可能なファイルが見つかりませんでした。';

  @override
  String get shellADragAndDropTransfer => 'ドラッグ＆ドロップ転送がすでに進行中です。';

  @override
  String get settingsProbeFailed => '検出に失敗しました';

  @override
  String get settingsReScan => '再スキャン';

  @override
  String get settingsRestoreAutoAdb => '自動 ADB 解決に戻す';

  @override
  String get settingsAlignWithAndroidStudioAdb => 'Android Studio の ADB に統一';

  @override
  String get settingsAndroidStudioSdkAdb => 'Android Studio SDK ADB';

  @override
  String get settingsFscrcpyActiveAdb => 'fScrcpy 使用中の ADB';

  @override
  String get settingsPreventsAdbServerVersionMismatch =>
      '「adb server version mismatch; killing...」による Android Studio のデバッガ、Logcat、Profiler の切断を防止します。';

  @override
  String get settingsAndroidStudioAdbAlignmentGuard =>
      'Android Studio ADB 競合ガード';

  @override
  String get settingsNotAvailable => '利用不可';

  @override
  String get settingsNoLocalAndroidStudioSdk =>
      'ローカルの Android Studio SDK が検出されませんでした';

  @override
  String get settingsScanningAndroidStudioSdk => 'Android Studio SDK をスキャン中...';

  @override
  String get settingsVersionsMatchDifferentBinaryPath =>
      'バージョン一致（バイナリパスが異なります）';

  @override
  String get settingsPlatformToolsVersionDiffersRecommended =>
      'Platform-Tools のバージョンが異なります（統一を推奨）';

  @override
  String get settingsProtocolConflictWillKillShared =>
      'プロトコル競合（共有 ADB Server が再起動されます）';

  @override
  String get settingsAlignedWithAndroidStudioConflict =>
      'Android Studio と統一済み（競合なし）';

  @override
  String get settingsOneClickInstallGuide => 'ワンクリック導入ガイド';

  @override
  String get settingsManageConnectedIdePlugin => '接続済み IDE とプラグインを管理';

  @override
  String settingsNotConnectedLocalBridgePort(Object port) {
    return '未接続 · ローカルブリッジポート $port';
  }

  @override
  String get settingsLightweight87KbIdeCompanion =>
      '複数プロジェクトの自動同期、ツールバーからの高 FPS ミラーリング、ガターからの Activity/DeepLink 起動、PSI ソースジャンプ、ワンクリックデバッガアタッチを実現する軽量 87 KB プラグイン。';

  @override
  String get settingsAndroidStudioCompanionPlugin => 'Android Studio 連携プラグイン';

  @override
  String get settingsSaveReProbe => '保存して再検出';

  @override
  String get settingsCustomScrcpyPath => 'カスタム scrcpy パス';

  @override
  String get settingsCustomAdbPath => 'カスタム adb パス';

  @override
  String get settingsLeaveBlankToResolveAutomatically =>
      '空欄の場合は自動解決されます：アプリデータディレクトリ -> 内蔵 -> システム PATH。';

  @override
  String get settingsExecutablePathOverrides => '実行ファイルパスの上書き';

  @override
  String get settingsResetDefault5037 => 'デフォルトに戻す (5037)';

  @override
  String get settingsTestConnection => '接続テスト';

  @override
  String get settingsSaveReconnect => '保存して再接続';

  @override
  String get settingsReusesHealthyAdbServersLike =>
      'Android Studio などの正常な ADB Server は自動で再利用し、非 ADB プロセスがポートを占有している場合のみ 5038+ へ切り替えます。';

  @override
  String get settingsAutoSwitchToAFree => 'ローカルポートが使用中の場合は空きポートへ自動切替';

  @override
  String get settingsAdbServerPort165535 => 'ADB Server ポート (1-65535)';

  @override
  String get settingsAdbServerHostOptional => 'ADB Server ホスト（任意）';

  @override
  String settingsActiveEndpoint(Object address, Object source) {
    return '有効なエンドポイント: $address ($source)';
  }

  @override
  String get settingsLeaveBlankToInheritAndroid =>
      '空欄の場合は ANDROID_ADB_SERVER_PORT（未設定時は 127.0.0.1:5037）を引き継ぎます。adb CLI、scrcpy ミラーリング、画面録画に自動適用されます。';

  @override
  String get settingsAdbServerHostPort => 'ADB Server ホストとポート';

  @override
  String get settingsSyncClipboard => 'クリップボード同期';

  @override
  String get settingsNotifications => '通知パネルを開く';

  @override
  String get settingsVolume => '音量 + / -';

  @override
  String get settingsToggleFullscreen => 'フルスクリーン切替';

  @override
  String get settingsWakePhoneScreen => '端末画面を点灯';

  @override
  String get settingsPhoneScreenOff => '端末画面をオフ';

  @override
  String get settingsRecents => 'アプリ履歴';

  @override
  String get settingsRecentsAppSwitch => 'アプリ履歴 / タスク切替';

  @override
  String get settingsShiftSide4 => 'Shift + サイドボタン 4';

  @override
  String get settingsHome => 'ホーム';

  @override
  String get settingsShiftMiddleClick => 'Shift + 中クリック';

  @override
  String get settingsBack => '戻る';

  @override
  String get settingsShiftRightClick => 'Shift + 右クリック';

  @override
  String get settingsForwardDirectlyToAndroidApp => 'Android アプリ／ゲームへ直接転送';

  @override
  String get settingsRightMiddleClick => '右 / 中クリック';

  @override
  String get settingsExpandNotifications => '通知パネルを展開';

  @override
  String get settingsShiftMiddleSide5 => 'Shift + 中 / サイドボタン 5';

  @override
  String get settingsShiftRightSide4 => 'Shift + 右 / サイドボタン 4';

  @override
  String get settingsRecentsAppSwitch2 => 'アプリ履歴 / タスク切替';

  @override
  String get settingsMiddleClick => '中クリック';

  @override
  String get settingsBackOrWakeScreen => '戻る（画面オフ時は点灯）';

  @override
  String get settingsRightClick => '右クリック';

  @override
  String get settingsSavesIntoTimemachineDevicePackage =>
      '上の保存先フォルダ内の timemachine_<Device>_<Package>_<Time>/ に保存されます';

  @override
  String get settingsWindowsSupportsUniversalCfDib =>
      'Windows では汎用 CF_DIB + ロスレス PNG 貼り付けに対応しています';

  @override
  String get settingsSavePath => '保存パス';

  @override
  String get settingsHandingOffToUpdaterRestarting => 'アップデータへ引き継ぎ再起動中...';

  @override
  String get settingsExtractingIntoIsolatedStagingDirectory =>
      '隔離ステージングディレクトリへ展開中...';

  @override
  String get settingsVerifyingSha256Checksum => 'SHA-256 チェックサムを検証中...';

  @override
  String settingsDownloadingMb(Object rxMb, Object totalMb, Object pct) {
    return 'ダウンロード中... $rxMb / $totalMb MB ($pct%)';
  }

  @override
  String get settingsViewReleaseNotesOnGithub => 'GitHub でリリースノートを見る';

  @override
  String get settingsDownloadUpdate => 'アップデートをダウンロード';

  @override
  String get settingsRestartUpdate => '再起動して更新';

  @override
  String get settingsCheckForUpdates => 'アップデートを確認';

  @override
  String get settingsReceiveEarlyAccessToBeta =>
      'GitHub Releases に公開される -beta や -rc ビルドを早期受信します。';

  @override
  String get settingsIncludeBetaPreReleaseBuilds => 'Beta / プレリリース版を含める';

  @override
  String get settingsCheckForUpdatesAutomaticallyOn => '起動時に自動でアップデートを確認する';

  @override
  String get settingsAlreadyUpToDate => '最新バージョンです';

  @override
  String settingsCurrent(Object display, Object modeBadge) {
    return '現在: $display · $modeBadge';
  }

  @override
  String get settingsDownloadsTheVerifiedPortableRelease =>
      'SHA-256 検証済みのポータブル版アーカイブをダウンロードし、再起動時にインプレースで置換します（portable.flag と portable_data/ を保持し、エラー時は自動ロールバック）。';

  @override
  String get settingsAppAutoUpdateInstallFree => 'アプリ自動更新（インストール不要）';

  @override
  String get settingsReadOnlyDirFallback => '読み取り専用フォールバック';

  @override
  String get settingsInstallFreeInPlaceSwap => 'インストール不要インプレース更新';

  @override
  String settingsCannotReachAdbServerAt(Object address, Object e) {
    return '$address の ADB Server に接続できません: $e';
  }

  @override
  String settingsConnectedToAdbServerAt(Object address, Object version) {
    return '$address の ADB Server に接続しました（プロトコル v$version）';
  }

  @override
  String get settingsInvalidPortNumber165535 => '無効なポート番号です（1-65535）。';

  @override
  String settingsAdbServerEndpointSavedReconnecting(Object address) {
    return 'ADB Server エンドポイントを保存しました（$address）。再接続中...';
  }

  @override
  String get settingsInvalidPortNumberPleaseEnter =>
      'ポート番号が無効です。1 から 65535 の整数を入力してください。';

  @override
  String get settingsRestoredAutomaticAdbResolution => 'ADB の自動解決を復元しました。';

  @override
  String settingsAlignedWithAndroidStudioAdb(Object studioAdbPath) {
    return 'Android Studio の ADB に統一しました: $studioAdbPath';
  }

  @override
  String get toolsPressEnterAutomaticallyAfterInput => '入力後に自動で Enter を送信';

  @override
  String get toolsMaskValueInListClick => '一覧で値をマスク表示（目のアイコンで表示）';

  @override
  String get toolsPasswordOptionalEnablesOneClick =>
      'パスワード（任意・入力すると アカウント -> Tab -> パスワード の一括入力が可能）';

  @override
  String get toolsSupportsAsciiChineseEmojiAnd =>
      'ASCII、日本語・中国語、絵文字、複数行テキストに対応';

  @override
  String get toolsTextContent => 'テキスト内容';

  @override
  String get toolsAccountPhoneEmail => 'アカウント / 電話番号 / メール';

  @override
  String get toolsEGChineseAddressJson => '例: テスト住所 / JSON ペイロード';

  @override
  String get toolsEGQaMainAccount => '例: QA メインアカウント';

  @override
  String get toolsTemplateName => 'テンプレート名';

  @override
  String get toolsEditTemplate => 'テンプレートを編集';

  @override
  String get toolsAddTestTextAccount => 'テストテキスト / アカウントを追加';

  @override
  String get toolsAdbShellCommand => 'ADB Shell コマンド';

  @override
  String get toolsEGClearAppCache => '例: アプリキャッシュをクリア';

  @override
  String get toolsSnippetName => 'スニペット名';

  @override
  String get toolsSaveShellSnippet => 'Shell スニペットを保存';

  @override
  String get toolsDelete => '削除';

  @override
  String get toolsEdit => '編集';

  @override
  String get toolsCopiedToClipboard => 'クリップボードにコピーしました';

  @override
  String get toolsCopyToPcClipboard => 'PC のクリップボードにコピー';

  @override
  String get toolsReveal => '表示';

  @override
  String get toolsHide => '隠す';

  @override
  String get toolsInput => '入力';

  @override
  String get toolsPass => 'パスワード';

  @override
  String get toolsUser => 'アカウント';

  @override
  String get toolsFillBoth => '一括入力';

  @override
  String get toolsChineseText => '多言語テスト文';

  @override
  String get toolsOtp884888 => '認証コード 884888';

  @override
  String get toolsQuickSamples => 'クイックサンプル:';

  @override
  String get toolsNoTemplatesInThisCategory => 'このカテゴリにテンプレートはありません。';

  @override
  String get toolsAll => 'すべて';

  @override
  String get toolsTipStartMirroringForAutomatic =>
      'ヒント：日本語・中国語や絵文字を自動貼り付けするにはミラーリングを開始してください';

  @override
  String get toolsSaveAsTemplate => 'テンプレートとして保存';

  @override
  String get toolsClearPhoneField => '端末の入力欄をクリア';

  @override
  String get toolsAutoEnter => '自動 Enter';

  @override
  String get toolsSend => '送信';

  @override
  String get toolsTestAccountPhoneChineseText =>
      'テストアカウント、電話番号、多言語テキスト、JSON、URL など...';

  @override
  String get toolsInstantInputTypeSendTo => '即時入力（端末のフォーカス中の入力欄へ送信）';

  @override
  String get toolsAddTemplate => 'テンプレート追加';

  @override
  String get toolsTypeAsciiPasswordsDirectlyEven =>
      'ASCII／パスワードを直接入力（貼り付け禁止欄にも対応）、またはミラーリングのクリップボード連携で多言語・絵文字を自動貼り付けします。';

  @override
  String get toolsQuickTestTextAccountLibrary => 'テストテキスト・アカウントライブラリ';

  @override
  String get toolsOutputCopied => '出力をコピーしました';

  @override
  String get toolsCopyOutput => '出力をコピー';

  @override
  String get toolsOutput => '出力';

  @override
  String get toolsRun => '実行';

  @override
  String get toolsSaveSnippet => 'スニペット保存';

  @override
  String get toolsExecuteShellCommandsDirectlyOver =>
      'ADB 5037 経由で Shell コマンドを直接実行し、再利用可能なスニペットとして保存できます。';

  @override
  String get toolsAdbShellCustomSnippets => 'ADB Shell とカスタムスニペット';

  @override
  String get toolsLaunch => '起動';

  @override
  String get toolsDispatchCustomSchemeOrHttps =>
      'カスタムスキームまたは HTTPS App Links を端末へ直接送信します。';

  @override
  String get toolsDeeplinkIntentLauncher => 'DeepLink / Intent ランチャー';

  @override
  String get toolsAutoClearManagedDeviceProxies =>
      'fScrcpy 終了時に管理中のデバイスプロキシを自動クリア（推奨）';

  @override
  String get toolsClear => 'クリア';

  @override
  String get toolsApply => '適用';

  @override
  String get toolsPort => 'ポート';

  @override
  String get toolsProxyHostIp => 'プロキシホスト IP';

  @override
  String get toolsPortPresets => 'ポートプリセット:';

  @override
  String get toolsHostLanIp => 'ホスト LAN IP:';

  @override
  String get toolsDirect => '直接接続';

  @override
  String get toolsActive => '有効';

  @override
  String get toolsSetsDeviceGlobalHttpProxy =>
      'ホスト LAN IP を自動検出し、デバイスのグローバル HTTP プロキシを設定します（アプリ終了時の自動解除に対応）。';

  @override
  String get toolsSafeHttpCaptureProxy => '安全な HTTP キャプチャプロキシ';

  @override
  String get toolsAnimation => 'アニメーション:';

  @override
  String get toolsAuto => '自動';

  @override
  String get toolsDarkMode => 'ダークモード:';

  @override
  String get toolsKillForegroundStateRestoreTest => 'フォアグラウンドを強制終了（状態復元テスト）';

  @override
  String get toolsForceRtlLayout => 'RTL レイアウト強制';

  @override
  String get toolsShowTouches => 'タップを表示';

  @override
  String get toolsPointerLocation => 'ポインタの位置';

  @override
  String get toolsGpuOverdraw => 'GPU オーバードロー';

  @override
  String get toolsLayoutBounds => 'レイアウト境界';

  @override
  String get toolsOneClickUiDebuggingLifecycle =>
      'ADB 5037 経由のワンクリック UI デバッグおよびライフサイクルテスト。';

  @override
  String get toolsDeveloperOptionsQuickMatrix => '開発者向けオプション クイック切替';

  @override
  String get toolsRefresh => '更新';

  @override
  String get toolsCopyActivity => 'Activity をコピー';

  @override
  String get toolsAttach => 'アタッチ';

  @override
  String toolsAttachAndroidStudioDebuggerTo(Object foregroundPackage) {
    return '$foregroundPackage に Android Studio デバッガをアタッチ';
  }

  @override
  String get toolsOpenInAs => 'AS で開く';

  @override
  String get toolsOpenForegroundActivityViaAndroid =>
      'Android Studio の PSI インデックス経由でフォアグラウンド Activity のソースを開く';

  @override
  String get toolsUnknown => '不明';

  @override
  String get toolsForeground => 'フォアグラウンド: ';

  @override
  String toolsDeviceIsNotReady(Object label) {
    return 'デバイスが準備できていません（$label）。';
  }

  @override
  String get toolsAttachDebuggerFailed => 'デバッガのアタッチに失敗しました';

  @override
  String toolsAttachedAndroidStudioDebuggerTo(Object pkg) {
    return '$pkg に Android Studio デバッガをアタッチしました';
  }

  @override
  String get toolsFailedToOpenInIde => 'IDE で開けませんでした';

  @override
  String get toolsUrl => 'テスト URL';

  @override
  String get toolsCodeToken => '認証コード / Token';

  @override
  String get toolsText => 'テキスト';

  @override
  String get toolsAccount => 'アカウント';

  @override
  String get toolsSentSelectAllDeleteTo => 'フォーカス中の入力欄に全選択・削除を送信しました';

  @override
  String get toolsCopiedToPcClipboardStart =>
      'PC クリップボードにコピーしました。Unicode 認証情報を自動貼り付けするにはミラーリングを開始してください。';

  @override
  String toolsFilledCredentialsAccountTabPassword(Object name) {
    return '認証情報「$name」を入力しました（アカウント -> Tab -> パスワード）';
  }

  @override
  String toolsCopiedToPcClipboardUnicode(Object tag) {
    return '$tag を PC クリップボードにコピーしました（Unicode の自動貼り付けにはミラーリングが必要です。ミラーリングを開始するかウィンドウ内で Ctrl+V を押してください）';
  }

  @override
  String toolsSyncedViaActiveMirroringPasted(Object tag) {
    return 'ミラーリング経由で同期し $tag を貼り付けました';
  }

  @override
  String toolsPastedViaAndroidClipboard(Object tag) {
    return 'Android クリップボード経由で $tag を貼り付けました';
  }

  @override
  String toolsSentViaDirectAdbInput(Object tag) {
    return 'ADB 直接入力で $tag を送信しました';
  }

  @override
  String toolsSentToBackgroundKilledProcess(Object pkg) {
    return '$pkg をバックグラウンドへ送りプロセスを終了しました。履歴から再度開いて状態復元をテストできます。';
  }

  @override
  String get toolsNoForegroundPackageDetectedRefresh =>
      'フォアグラウンドのパッケージが検出されませんでした。先に更新してください。';

  @override
  String get toolsDeeplinkDispatched => 'DeepLink を送信しました';

  @override
  String get toolsHttpProxyClearedDirectConnection => 'HTTP プロキシをクリアしました（直接接続）';

  @override
  String toolsHttpProxyApplied(Object endpoint) {
    return 'HTTP プロキシを適用しました: $endpoint';
  }

  @override
  String get toolsPleaseEnterAValidProxy =>
      '有効なプロキシホストとポート (1-65535) を入力してください。';

  @override
  String get appsInternalDir => '内部ディレクトリ';

  @override
  String get appsExternalDir => '外部ディレクトリ';

  @override
  String get appsLoadingPackageMetadata => 'パッケージ情報を読み込み中...';

  @override
  String appsAllGrantedPermissions(Object length) {
    return '付与済みのすべての権限 ($length)';
  }

  @override
  String get appsSystemFixed => 'システム固定';

  @override
  String get appsRevokeAll => 'すべて取り消す';

  @override
  String get appsGrantAll => 'すべて許可';

  @override
  String appsRuntimePermissions(Object length, Object length1) {
    return '実行時権限 ($length/$length1)';
  }

  @override
  String get appsSupportsSingleApkSplitApks =>
      '単一 APK、Split APKs、一括インストールに対応しています。';

  @override
  String appsDropToInstallApkS(Object apkCount, Object directoryCount) {
    return 'ドロップして $apkCount 個の APK をインストール + $directoryCount 個のフォルダをスキャン';
  }

  @override
  String get appsAutomaticallyDiscoversApkFilesInside =>
      'ドロップされたフォルダ内の .apk ファイルを自動検出します。';

  @override
  String get appsAutoDetectsSplitApksVs => 'Split APKs か順次一括インストールかを自動判定します。';

  @override
  String get appsInstallsImmediatelyWithOverwriteDowngrade =>
      '上書き・ダウングレード許可 (-r -d) で即時インストールします。';

  @override
  String appsNonApkFileSWill(Object otherCount) {
    return '$otherCount 個の非 APK ファイルは自動的に無視されます。';
  }

  @override
  String get appsSupportsSingleApkSplitApks2 =>
      '単一 APK、Split APKs、複数 APK 一括、APK フォルダに対応。';

  @override
  String get appsDropToInstallApk => 'ドロップして APK をインストール';

  @override
  String get appsDropApkFileSOr => '.apk ファイルまたは .apk を含むフォルダをドロップしてください。';

  @override
  String get appsUnsupportedFileType => '未対応のファイル形式';

  @override
  String get appsWaitForTheActiveInstall => '進行中のインストールが完了するまでお待ちください。';

  @override
  String get appsInstallationInProgress => 'インストール進行中';

  @override
  String get appsNoMatchingPackages => '一致するパッケージがありません';

  @override
  String get appsClearData => 'データ消去';

  @override
  String get appsForceStop => '強制停止';

  @override
  String get appsBrowse => '参照...';

  @override
  String get appsDragDropApkFilesSplit =>
      '.apk、Split APKs、または APK フォルダをこの画面のどこへでもドラッグ＆ドロップしてインストールできます';

  @override
  String get appsRefresh => '更新';

  @override
  String get appsInstallApk => 'APK インストール';

  @override
  String get appsPickOrDragAndDrop =>
      'クリックして選択、または .apk / Split APKs をこのタブへドラッグ＆ドロップ';

  @override
  String get appsGridView => 'グリッド表示';

  @override
  String get appsListView => 'リスト表示';

  @override
  String get appsSystem => 'システム';

  @override
  String get appsUser => 'ユーザー';

  @override
  String appsSearchAppNamePackageOr(Object length, Object length1) {
    return 'アプリ名、パッケージ名、APK パスで検索 ($length/$length1)...';
  }

  @override
  String appsDeviceIsNotReady(Object label) {
    return 'デバイスが準備できていません（$label）。';
  }

  @override
  String get appsUninstall => 'アンインストール';

  @override
  String get appsClearData2 => 'データを消去';

  @override
  String get appsCopyPackage => 'パッケージ名をコピー';

  @override
  String get appsInternalDirDebugRoot => '内部ディレクトリ (Debug/Root)';

  @override
  String get appsExternalDataDir => '外部データディレクトリ';

  @override
  String get appsCopied => 'コピー済み';

  @override
  String get appsMoreActions => 'その他の操作';

  @override
  String get appsPackageInfo => 'パッケージ情報';

  @override
  String get appsExportApk => 'APK をエクスポート';

  @override
  String get appsForceStop2 => '強制停止';

  @override
  String get appsLaunchApp => 'アプリを起動';

  @override
  String get appsUser2 => 'ユーザー';

  @override
  String get appsSystem2 => 'システム';

  @override
  String get appsTop => '前面';

  @override
  String get appsUninstall2 => 'アンインストール';

  @override
  String get appsInternalDataDirDebugRoot => '内部データディレクトリ (Debug / Root)';

  @override
  String get appsExternalDataDir2 => '外部データディレクトリ';

  @override
  String get appsOpenAppDirectory => 'アプリディレクトリを開く';

  @override
  String appsForceStopped(Object pkg) {
    return '$pkg を強制停止しました';
  }

  @override
  String appsLaunched(Object pkg) {
    return '$pkg を起動しました';
  }

  @override
  String appsUninstalled(Object pkg) {
    return '$pkg をアンインストールしました';
  }

  @override
  String get appsUninstall3 => 'アンインストール';

  @override
  String appsUninstallFrom(Object pkg, Object displayName) {
    return '$displayName から \"$pkg\" をアンインストールしますか？';
  }

  @override
  String get appsUninstallApp => 'アプリをアンインストール';

  @override
  String appsClearedDataFor(Object pkg) {
    return '$pkg のデータを消去しました';
  }

  @override
  String get appsClearData3 => 'データを消去';

  @override
  String appsClearAllLocalStorageAnd(Object pkg) {
    return '\"$pkg\" のすべてのローカルデータとキャッシュを消去しますか？';
  }

  @override
  String get appsClearAppData => 'アプリデータを消去';

  @override
  String appsExportFailed(Object e) {
    return 'エクスポートに失敗しました: $e';
  }

  @override
  String appsExportedApkMb(Object packageName, Object mb) {
    return '$packageName.apk をエクスポートしました ($mb MB)';
  }

  @override
  String appsExportingApk(Object packageName) {
    return '$packageName.apk をエクスポート中...';
  }

  @override
  String get appsApkInstallErrors => 'APK インストールエラー';

  @override
  String appsInstallFinishedSucceededFailed(Object succeeded, Object length) {
    return 'インストール完了：成功 $succeeded 件、失敗 $length 件。';
  }

  @override
  String appsBatchInstallFinishedApkS(Object succeeded, Object ignoredNote) {
    return '一括インストール完了：$succeeded 個の APK をインストールしました！$ignoredNote';
  }

  @override
  String appsInstalledSplitApksSuccessfully(Object length, Object ignoredNote) {
    return '$length 個の Split APKs のインストールに成功しました！$ignoredNote';
  }

  @override
  String appsInstalledSuccessfully(Object first, Object ignoredNote) {
    return '$first のインストールに成功しました！$ignoredNote';
  }

  @override
  String appsIgnoredNonApk(Object ignoredCount) {
    return '（非 APK $ignoredCount 件を無視）';
  }

  @override
  String appsStreaming(Object label) {
    return '$label を転送中...';
  }

  @override
  String appsStreaming2(
    Object label,
    Object pct,
    Object sentBytes,
    Object totalBytes,
    Object speed,
  ) {
    return '$label を転送中 · $pct% ($sentBytes/$totalBytes$speed)';
  }

  @override
  String appsVerifyingInstallingConfirmOnPhone(Object label) {
    return '$label を検証・インストール中（端末に確認ダイアログが出た場合は許可してください）...';
  }

  @override
  String appsInstalling1(Object length, Object first) {
    return 'インストール中 (1/$length): $first...';
  }

  @override
  String appsInstallingSplitApks(Object length) {
    return '$length 個の Split APKs をインストール中...';
  }

  @override
  String get appsStartInstall => 'インストール開始';

  @override
  String appsIgnoredNonApkItemS(Object length) {
    return '非 APK 項目 $length 件を無視しました。';
  }

  @override
  String get appsUsesAdbInstallRD =>
      '`adb install -r -d` を使用して各 APK を順番にインストールします。';

  @override
  String get appsUsesAdbInstallMultipleR =>
      '`adb install-multiple -r -d` を使用してすべての分割パッケージを 1 つのアプリとしてインストールします。';

  @override
  String appsInstallApkFiles(Object length) {
    return '$length 個の APK ファイルをインストール';
  }

  @override
  String get appsNoInstallableApkFilesFound =>
      'インストール可能な .apk ファイルが見つかりません。.apk または APK を含むフォルダをドロップしてください。';

  @override
  String get appsAnApkInstallationIsAlready =>
      'APK のインストールがすでに進行中です。完了までお待ちください。';

  @override
  String get filesPaneNew => '新規';

  @override
  String get filesPaneRename => '名前変更';

  @override
  String get filesPaneCopyPath => 'パスをコピー';

  @override
  String get filesPaneDownloadToPc => 'PC にダウンロード';

  @override
  String get filesPaneSelect => '選択';

  @override
  String get filesPaneDeselect => '選択解除';

  @override
  String get filesPaneQuickPreview => 'クイックプレビュー';

  @override
  String get filesPaneViewEdit => '表示 / 編集';

  @override
  String get filesPanePlayVideo => '動画を再生';

  @override
  String get filesPanePathCopied => 'パスをコピーしました';

  @override
  String get filesPaneActions => '操作';

  @override
  String get filesPaneDragSelectedItemSTo => '選択項目を反対側のペインへドラッグ';

  @override
  String get filesPaneDropOnOppositePaneCopy => '反対側ペインにドロップ（コピー / 切り取り）';

  @override
  String filesPaneItems(Object count) {
    return '$count 項目';
  }

  @override
  String filesPaneDropPcFiles(Object paneName) {
    return 'PC ファイルをドロップ → $paneName';
  }

  @override
  String filesPaneDropToUploadFileS(Object totalFiles, Object paneName) {
    return 'ドロップして $totalFiles 個のファイルをアップロード → $paneName';
  }

  @override
  String get filesPaneDropFilesNotFolders => 'フォルダではなくファイルをドロップしてください';

  @override
  String get filesPaneTransferInProgress => '転送進行中';

  @override
  String get filesPaneRightPane => '右ペイン';

  @override
  String get filesPaneLeftPane => '左ペイン';

  @override
  String get filesPaneHoldShiftToMove => '  ·  Shift を押しながらで移動';

  @override
  String filesPaneDropToCopyItemS(Object count, Object paneName) {
    return 'ドロップして $count 項目を $paneName へコピー';
  }

  @override
  String filesPaneDropToCutMoveItem(Object count, Object paneName) {
    return 'ドロップして $count 項目を $paneName へ移動';
  }

  @override
  String get filesPaneDoubleClickOpenDragTo => 'ダブルクリックで開く · ドラッグで選択';

  @override
  String filesPaneFoldersFiles(Object dirs, Object files) {
    return '$dirs フォルダ · $files ファイル';
  }

  @override
  String get filesPaneClearSelectionEsc => '選択を解除 (Esc)';

  @override
  String get filesPaneDeleteSelected => '選択項目を削除';

  @override
  String get filesPaneDownloadToPc2 => 'PC にダウンロード';

  @override
  String get filesPaneMove => '移動';

  @override
  String get filesPaneAll => 'すべて';

  @override
  String get filesPaneClear => '解除';

  @override
  String filesPaneSelected(Object length) {
    return '$length 項目選択中';
  }

  @override
  String get filesPaneEmptyFolder => '空のフォルダ';

  @override
  String get filesPaneNoMatchingItems => '一致する項目がありません';

  @override
  String get filesPaneExternal => '外部ストレージ';

  @override
  String get filesPaneDescending => '降順';

  @override
  String get filesPaneAscending => '昇順';

  @override
  String get filesPaneModifiedTime => '更新日時';

  @override
  String get filesPaneSize => 'サイズ';

  @override
  String get filesPaneName => '名前';

  @override
  String get filesPaneSortBy => '並び替え';

  @override
  String get filesPaneToggleHidden => '隠しファイルの表示切替';

  @override
  String get filesPaneClearSelectionEsc2 => '選択を解除 (Esc)';

  @override
  String filesPaneFilter(Object length) {
    return 'フィルタ ($length)...';
  }

  @override
  String get filesPaneRefresh => '更新';

  @override
  String get filesPaneUploadPcFilesHere => 'PC ファイルをここにアップロード';

  @override
  String get filesPaneNewFolder => '新しいフォルダ';

  @override
  String get filesPaneSyncLeftPaneToThis => '左ペインをこのフォルダに同期';

  @override
  String get filesPaneSyncRightPaneToThis => '右ペインをこのフォルダに同期';

  @override
  String get filesPaneEditPath => 'パスを編集';

  @override
  String get filesPaneParentFolder => '親フォルダ';

  @override
  String get filesPaneBack => '戻る';

  @override
  String get filesPaneRight => '右';

  @override
  String get filesPaneLeft => '左';

  @override
  String get filesPaneCopyToLeft => '左へコピー';

  @override
  String get filesPaneCopyToRight => '右へコピー';

  @override
  String get filesPaneMoveToLeft => '左へ移動';

  @override
  String get filesPaneMoveToRight => '右へ移動';

  @override
  String filesPaneDeletedItemS(Object deleted) {
    return '$deleted 項目を削除しました';
  }

  @override
  String filesPaneDeletedError(Object deleted, Object length, Object lastErr) {
    return '$deleted/$length 項目を削除しました。エラー: $lastErr';
  }

  @override
  String get filesPaneDeleteAll => 'すべて削除';

  @override
  String filesPanePermanentlyDeleteSelectedItemS(Object length) {
    return '選択した $length 項目を完全に削除しますか？';
  }

  @override
  String get filesPaneBatchDelete => '一括削除';

  @override
  String filesPaneDeleted(Object name) {
    return '$name を削除しました';
  }

  @override
  String get filesPaneDelete => '削除';

  @override
  String filesPanePermanentlyDelete(Object fullPath) {
    return '\"$fullPath\" を完全に削除しますか？';
  }

  @override
  String get filesPaneDeleteItem => '項目を削除';

  @override
  String get filesPaneNewName => '新しい名前';

  @override
  String get filesPaneFolderName => 'フォルダ名';

  @override
  String filesPaneMoreOpenFolderToBrowse(Object maxItems) {
    return 'ほか +$maxItems 件（フォルダを開いて閲覧）';
  }

  @override
  String get filesPaneNoSubfolders => 'サブフォルダはありません';

  @override
  String filesPaneCannotList(Object parentDir, Object e) {
    return '$parentDir を読み取れません: $e';
  }

  @override
  String filesPaneAndroidBlocksInternalStorageFor(Object clean) {
    return '非 Root デバイスでは、リリース版アプリの内部ストレージ ($clean) へのアクセスは Android により制限されています。';
  }

  @override
  String get filesPaneLargeFolderYouCanGo => '項目が多いフォルダです。いつでも戻る・切り替えが可能です。';

  @override
  String filesPaneOpening(Object name) {
    return '「$name」を開いています';
  }

  @override
  String get filesPaneReadingFolderContents => 'フォルダ内容を読み込み中...';

  @override
  String filesPaneReadItems(Object loadedCount) {
    return '$loadedCount 項目を読み込み済み...';
  }

  @override
  String get filesGuidePrevNextPhoto => '前 / 次の画像';

  @override
  String get filesGuideSaveEditToPhone => '編集を端末に保存';

  @override
  String get filesGuideVideosStreamIntoALocal =>
      '動画は高速 ADB sync でローカルキャッシュへ転送され、システムのハードウェア動画プレイヤーで自動再生されます。';

  @override
  String get filesGuidePhotosRenderLazyThumbnailsDouble =>
      '写真は遅延サムネイル表示に対応。ダブルクリックで拡大し ← / → キーで切り替えられます（HEIC/AVIF/SVG はシステムビューアで開けます）。';

  @override
  String get filesGuideDoubleClickJsonXmlYaml =>
      'JSON、XML、YAML、Kotlin、Dart、ログ、設定ファイルをダブルクリックすると、行番号・構文ハイライト付きプレビュー、JSON 整形、端末への直接保存編集が可能です。';

  @override
  String get filesGuideVideoCache => '動画キャッシュ';

  @override
  String get filesGuideGallery => 'ギャラリー ← →';

  @override
  String get filesGuideSyntaxHighlightedCodeEditorRich =>
      '構文ハイライト対応エディタとリッチメディアプレビュー';

  @override
  String get filesGuidePreviewEdit => 'プレビューと編集';

  @override
  String get filesGuideMove => '移動';

  @override
  String get filesGuidePaste => '貼り付け';

  @override
  String get filesGuideCut => '切り取り';

  @override
  String get filesGuideNewlyUploadedCopiedMovedOr =>
      '新規アップロード・コピー・移動・作成したファイルはエメラルド色でハイライトされ「新規」バッジが付き、自動でスクロール表示されます。';

  @override
  String get filesGuideDragFilesFromWindowsMacos =>
      'Windows / macOS / Linux のファイラーから左または右ペインへ直接ドラッグ＆ドロップして、そのフォルダへアップロードできます。';

  @override
  String get filesGuideSelectItemsFirstClickOr =>
      'まず項目を選択（クリックまたは範囲ドラッグ）し、反対側のペインへドラッグします。上部エリアでコピー、下部バー（または Shift 押下）で端末内移動になります。';

  @override
  String get filesGuideBottomStripCutMove => '下部バー：切り取り＆移動';

  @override
  String get filesGuideUpperZoneCopyHoldShift => '上部エリア：コピー\n（Shift 押下 = 移動）';

  @override
  String get filesGuideNewAutoScroll => '新規 · 自動スクロール';

  @override
  String get filesGuideDropPcFilesToLeft => 'PC ファイルを\n左または右へドロップ';

  @override
  String get filesGuideDragBetweenPanesToCopy =>
      'ペイン間ドラッグでコピー/移動、PC からの直接ドロップにも対応';

  @override
  String get filesGuideDragDrop => 'ドラッグ＆ドロップ';

  @override
  String get filesGuideClear => '解除';

  @override
  String get filesGuideDeleteConfirm => '削除（確認あり）';

  @override
  String get filesGuideRange => '範囲選択';

  @override
  String get filesGuideToggle => '複数選択切替';

  @override
  String get filesGuideSelectedItemsShowAClean =>
      '選択項目はハイライトとドラッグハンドルで表示され、下部の固定バーがその場で一括操作バーに切り替わるため、どの行をダブルクリックしてもズレません。';

  @override
  String get filesGuidePressAndDragAnywhereOver =>
      '未選択の行や空白部分をドラッグして範囲選択ボックスを描画できます（誤ドラッグを防止し、端で自動スクロールします）。';

  @override
  String get filesGuideMarqueeBox => '範囲選択ボックス';

  @override
  String get filesGuideDesktopNativeMultiSelectMarquee =>
      'デスクトップ標準の複数選択と範囲ドラッグ選択';

  @override
  String get filesGuideSelect => '選択';

  @override
  String get filesGuideBackUp => '戻る / 上へ';

  @override
  String get filesGuideOpenPreview => '開く / プレビュー';

  @override
  String get filesGuideDoubleClick => 'ダブルクリック';

  @override
  String get filesGuideDragTheLeftRailEdge =>
      '左端のサイドバー境界をドラッグしてアイコン表示に切り替えたり、中央ハンドルで左右ペインの幅を調整できます。';

  @override
  String get filesGuideClickAnyBreadcrumbSegmentTo =>
      'パンくずリストの各セグメントをクリックして上位へ移動、隣の「>」をクリックして兄弟・サブフォルダ一覧を開けます。';

  @override
  String get filesGuideUseEachPaneSSync =>
      '各ペインの同期ボタンで反対側を同じフォルダに合わせたり、上部バーの「ペイン入替」で左右を入れ替えられます。';

  @override
  String get filesGuideClickEitherPaneToMake =>
      '左右どちらかのペインをクリックするとアクティブ（枠ハイライト）になります。左サイドバーのブックマークはアクティブペインに移動します。';

  @override
  String get filesGuideDrag => 'ドラッグ調整';

  @override
  String get filesGuideLeftActive => '左 · アクティブ';

  @override
  String get filesGuideTwoIndependentAndroidFoldersSide =>
      '2 つの独立した Android フォルダを並べて表示';

  @override
  String get filesGuideDualPane => 'デュアルペイン';

  @override
  String get filesGuideNext => '次へ';

  @override
  String get filesGuideGotIt => '始める';

  @override
  String get filesGuidePrevious => '前へ';

  @override
  String get filesGuideSkip => 'スキップ';

  @override
  String get filesGuide4QuickTipsToMaster => 'デュアルペイン転送と編集を使いこなす 4 つのヒント';

  @override
  String get filesGuideFileManagerQuickGuide => 'ファイル管理クイックガイド';

  @override
  String get filesGuideWelcomeToMtDualPane => 'MT デュアルペインファイル管理へようこそ';

  @override
  String filesFoldersFiles(Object activeFolders, Object activeFiles) {
    return '$activeFolders フォルダ · $activeFiles ファイル';
  }

  @override
  String get filesActiveRight => 'アクティブ · 右';

  @override
  String get filesActiveLeft => 'アクティブ · 左';

  @override
  String get filesDeveloper => '開発者';

  @override
  String get filesStorage => 'ストレージ';

  @override
  String get filesCollapseToIconRailOr => 'アイコンレールに折りたたむ（境界ドラッグも可）';

  @override
  String get filesExpandSidebarOrDragEdge => 'サイドバーを展開（境界ドラッグも可）';

  @override
  String get filesPlaces => 'よく使う場所';

  @override
  String get filesQuickGuideShortcuts => 'クイックガイドとショートカット';

  @override
  String get filesSwapPanes => 'ペイン入替';

  @override
  String get filesClearClipboard => 'クリップボードをクリア';

  @override
  String get filesMtDualPaneExplorerCopy => 'MT デュアルペインエクスプローラ · 端末内で直接コピー＆移動';

  @override
  String get filesStorage2 => 'ストレージ';

  @override
  String filesDeviceIsNotReady(Object label) {
    return 'デバイスが準備できていません（$label）。';
  }

  @override
  String filesCopyingItemS(Object length, Object dstDir) {
    return '$length 項目をコピー中 → $dstDir';
  }

  @override
  String filesMovingItemS(Object length, Object dstDir) {
    return '$length 項目を移動中 → $dstDir';
  }

  @override
  String filesSourceAndDestinationFoldersAre(Object dstDir) {
    return '移動元と移動先が同じフォルダです（$dstDir）。';
  }

  @override
  String filesDownloadFailed(Object e) {
    return 'ダウンロードに失敗しました: $e';
  }

  @override
  String get filesDownloadCancelled => 'ダウンロードをキャンセルしました';

  @override
  String filesDownloadedFileSTo(Object done, Object targetDir) {
    return '$done 個のファイルを $targetDir にダウンロードしました';
  }

  @override
  String filesDownloading(Object name) {
    return '$name をダウンロード中';
  }

  @override
  String filesDownloading2(Object v0, Object length, Object name) {
    return 'ダウンロード中 ($v0/$length) $name';
  }

  @override
  String get filesPleaseSelectAtLeastOne =>
      'ファイルを 1 つ以上選択してください（フォルダのダウンロードは未対応です）。';

  @override
  String filesDownloaded(Object name, Object bytes) {
    return '$name をダウンロードしました ($bytes)';
  }

  @override
  String filesUploadFailed(Object e) {
    return 'アップロードに失敗しました: $e';
  }

  @override
  String get filesUploadCancelled => 'アップロードをキャンセルしました';

  @override
  String filesUploadedFileSTo(
    Object length,
    Object targetDir,
    Object skippedNote,
  ) {
    return '$length 個のファイルを $targetDir にアップロードしました$skippedNote';
  }

  @override
  String filesSkippedFolderS(Object skippedDirs) {
    return '（$skippedDirs 個のフォルダをスキップ）';
  }

  @override
  String filesUploading(Object name, Object targetDir) {
    return '$name をアップロード中 → $targetDir';
  }

  @override
  String filesUploading2(
    Object v0,
    Object length,
    Object name,
    Object targetDir,
  ) {
    return 'アップロード中 ($v0/$length) $name → $targetDir';
  }

  @override
  String filesCopiedItemSFocusDestination(Object length, Object mod) {
    return '$length 項目をコピーしました。移動先ペインを選択して $mod+V で貼り付けます。';
  }

  @override
  String filesCutItemSFocusDestination(Object length, Object mod) {
    return '$length 項目を切り取りました。移動先ペインを選択して $mod+V で移動します。';
  }

  @override
  String get filesFolderUploadIsNotSupported =>
      'フォルダの直接アップロードは未対応です。ファイルをドロップしてください。';

  @override
  String get filesAFileOperationIsAlready => '別のファイル操作が進行中です。完了までお待ちください。';

  @override
  String get filesPreviewSaveAs => '名前を付けて保存...';

  @override
  String get filesPreviewShowCache => 'キャッシュを表示';

  @override
  String get filesPreviewPlayAgain => 'もう一度再生';

  @override
  String get filesPreviewCachedLocallySoReopeningThis =>
      'ローカルにキャッシュ済みのため、次回以降は即座に再生されます。';

  @override
  String get filesPreviewOpenedInYourSystemVideo => 'システムの動画プレイヤーで開きました';

  @override
  String get filesPreviewCachingVideoForPlayback => '再生用に動画をキャッシュ中...';

  @override
  String get filesPreviewOpenWithSystemViewer => 'システムビューアで開く';

  @override
  String filesPreviewBuiltInRendererDoesNot(Object ext) {
    return '内蔵レンダラーは $ext の直接デコードに未対応です。システムの画像ビューアで開けます。';
  }

  @override
  String filesPreviewImageCachedLocally(Object ext) {
    return '$ext 画像をローカルにキャッシュしました';
  }

  @override
  String get filesPreviewDownload => 'ダウンロード';

  @override
  String get filesPreviewOpenInSystemApp => 'システムアプリで開く';

  @override
  String get filesPreviewNext => '次へ (→)';

  @override
  String get filesPreviewPrevious => '前へ (←)';

  @override
  String filesPreviewLoadingImage(Object rxBytes, Object totalBytes) {
    return '画像を読み込み中 ($rxBytes / $totalBytes)...';
  }

  @override
  String get filesPreviewSaveCtrlS => '保存 (Ctrl+S)';

  @override
  String get filesPreviewContentCopied => '内容をコピーしました';

  @override
  String get filesPreviewRevert => '元に戻す';

  @override
  String get filesPreviewFormatJson => 'JSON 整形';

  @override
  String get filesPreviewLargeFile260KbSyntax =>
      '大容量ファイル (>260 KB)：60fps の快適なスクロールと編集を維持するため構文ハイライトを一時停止しています。';

  @override
  String get filesPreviewBinaryBytesDetectedEditingIs =>
      'バイナリデータが検出されたため、ファイル破損を防ぐため編集は無効化されています。';

  @override
  String get filesPreviewView => 'プレビュー';

  @override
  String get filesPreviewEnableWordWrap => '自動折り返しを有効化';

  @override
  String get filesPreviewDisableWordWrap => '自動折り返しを無効化（行番号表示）';

  @override
  String get filesPreviewSyntaxHighlighting => '構文ハイライト';

  @override
  String get filesPreviewLines => '行';

  @override
  String get filesPreviewModified => '変更あり';

  @override
  String get filesPreviewDiscard => '破棄';

  @override
  String filesPreviewDiscardYourEditsTo(Object name) {
    return '\"$name\" への変更を破棄しますか？';
  }

  @override
  String get filesPreviewUnsavedChanges => '未保存の変更';

  @override
  String filesPreviewInvalidJson(Object e) {
    return '無効な JSON: $e';
  }

  @override
  String filesPreviewSaveFailed(Object e) {
    return '保存に失敗しました: $e';
  }

  @override
  String filesPreviewSavedToDevice(Object name) {
    return '$name を端末に保存しました';
  }

  @override
  String get logcatJumpToBottom => '最下部へ移動';

  @override
  String logcatLatest(Object unseenWhileScrolledUp) {
    return '最新 (+$unseenWhileScrolledUp)';
  }

  @override
  String get logcatFullLogLineCopied => 'ログ行全体をコピーしました';

  @override
  String get logcatWaitingForLogcatOutput => 'Logcat の出力を待機中...';

  @override
  String get logcatInvalidRegularExpression => '無効な正規表現です';

  @override
  String get logcatExportLog => '.log をエクスポート';

  @override
  String get logcatClearDeviceLogcatLogcatC => '端末の Logcat を消去 (logcat -c)';

  @override
  String get logcatClearView => '表示をクリア';

  @override
  String get logcatAutoScroll => '自動スクロール';

  @override
  String get logcatWrap => '折り返し';

  @override
  String get logcatPause => '一時停止';

  @override
  String get logcatResume => '再開';

  @override
  String get logcatReconnect => '再接続';

  @override
  String logcatLimit(Object maxCapacity) {
    return '上限 $maxCapacity';
  }

  @override
  String logcatLines(Object cap, Object cap1) {
    return '$cap 行 ($cap1)';
  }

  @override
  String get logcatAdjustLogcatBufferLineLimit => 'Logcat バッファの最大行数を調整';

  @override
  String get logcatUseRegex => '正規表現を使用';

  @override
  String get logcatInvalidRegularExpression2 => '無効な正規表現';

  @override
  String get logcatFilterByTagOrMessage => 'Tag またはメッセージでフィルタ...';

  @override
  String get logcatRegexFilter => '正規表現フィルタ...';

  @override
  String logcatDeviceIsNotReady(Object label) {
    return 'デバイスが準備できていません（$label）。';
  }

  @override
  String get logcatNoLogEntriesToExport => 'エクスポートするログがありません';

  @override
  String get logcatClearedDeviceLogcatBuffer => '端末の Logcat バッファを消去しました';

  @override
  String get logcatLockForegroundApp => 'フォアグラウンドアプリを固定';

  @override
  String get logcatClearAppFilter => 'アプリフィルタをクリア';

  @override
  String get logcatAllAppsPickByName => 'すべてのアプリ（名前で選択）...';

  @override
  String get logcatClickToSelectAnApp => 'クリックしてアプリ名またはパッケージ名で選択';

  @override
  String get logcatOffline => ' · 停止中';

  @override
  String logcatTrackingPackage(Object pkg) {
    return '追跡中のパッケージ: $pkg';
  }

  @override
  String logcatTracking(Object shownName, Object pkg) {
    return '追跡中: $shownName ($pkg)';
  }

  @override
  String get logcatNoForegroundAppDetected => 'フォアグラウンドアプリが検出されません';

  @override
  String get logcatCopyAll => 'すべてコピー';

  @override
  String logcatCopiedLines(Object length) {
    return '$length 行をコピーしました';
  }

  @override
  String logcatLogContextLinesFreeMulti(Object length) {
    return 'ログ前後コンテキスト（$length 行 · 複数行自由選択）';
  }

  @override
  String get logcatInspectContext40Lines => '前後コンテキストを表示 (±40 行)';

  @override
  String logcatFilterByTag(Object tag) {
    return 'Tag「$tag」でフィルタ';
  }

  @override
  String get logcatCopyFullLine => '行全体をコピー';

  @override
  String get logcatCopySelectionCtrlC => '選択範囲をコピー (Ctrl+C)';

  @override
  String get logcatSelectionCopied => '選択範囲をコピーしました';

  @override
  String logcatCopiedSelectedLines(Object lineCount) {
    return '選択した $lineCount 行をコピーしました';
  }

  @override
  String get logcatPickerSys => 'システム';

  @override
  String get logcatPickerFg => '前面';

  @override
  String logcatPickerIndexingAppNames(Object hydrateDone, Object hydrateTotal) {
    return 'アプリ名をインデックス中 ($hydrateDone/$hydrateTotal)...';
  }

  @override
  String logcatPickerTrackCustomPackageProcess(Object query) {
    return 'カスタムパッケージ／プロセスを追跡: \"$query\"';
  }

  @override
  String logcatPickerTrackDirectly(Object query) {
    return '\"$query\" を直接追跡';
  }

  @override
  String get logcatPickerSearchAllApps => 'すべてのアプリから検索';

  @override
  String get logcatPickerNoMatchingApps => '一致するアプリがありません';

  @override
  String logcatPickerNoMatchInCurrentTab(Object allCount) {
    return '現在のタブに一致なし。「すべて ($allCount)」を試しますか？';
  }

  @override
  String get logcatPickerLoadingInstalledApps => 'インストール済みアプリを読み込み中...';

  @override
  String get logcatPickerForeground => 'フォアグラウンド:';

  @override
  String get logcatPickerAllApps => 'すべてのアプリ';

  @override
  String logcatPickerAll(Object allCount) {
    return 'すべて ($allCount)';
  }

  @override
  String logcatPickerRunning(Object runningCount) {
    return '実行中 ($runningCount)';
  }

  @override
  String logcatPickerUser(Object userCount) {
    return 'ユーザー ($userCount)';
  }

  @override
  String get logcatPickerSearchAppNameOrPackage =>
      'アプリ名またはパッケージ名で検索（Enter で選択）...';

  @override
  String get logcatPickerRefreshAppList => 'アプリ一覧を更新';

  @override
  String get logcatPickerSearchByAppDisplayName =>
      '表示名またはパッケージ名で検索 · 実行中のアプリを先頭に表示';

  @override
  String get logcatPickerFilterLogcatByApp => 'アプリで Logcat をフィルタ';

  @override
  String get mirrorGuideChangesToMouseMappingApply =>
      'マウス操作マッピングの変更は次回のミラーリングから適用されます。';

  @override
  String get mirrorGuideChineseCjkTypingTipUhid =>
      '日本語・中国語 (CJK) 入力のヒント：既定で UHID 物理キーボードモードが有効です。Windows ではミラーリングウィンドウにフォーカスすると外部 IME によるキー奪取を防ぐためホスト IME が自動で英数になり、端末側の IME で直接入力できます（Alt+K でレイアウト設定）。adjustResize / imePadding のレイアウト検証で画面内ソフトキーボードが必要な場合は、再起動せずにミラーリングパネルの「ソフトキーボードを強制表示」を切り替えてください。';

  @override
  String get mirrorGuideClickTheMoonButtonOr =>
      '月アイコンをクリックするか Alt+O を押すと、ミラーリングを継続したまま端末の画面バックライトのみオフにできます。';

  @override
  String get mirrorGuideScreenOffMirroring => '画面オフミラーリング';

  @override
  String get mirrorGuidePushWindowToScreenTop =>
      'ウィンドウを画面最上部にドラッグすると自動で格納され、上端にカーソルを当てるとスライド表示されます。';

  @override
  String get mirrorGuideTopEdgeAutoHide => '上端で自動非表示';

  @override
  String get mirrorGuideGamePassthrough => 'ゲームパススルー';

  @override
  String get mirrorGuide3ButtonMRecents => '3ボタン（中=履歴）';

  @override
  String get mirrorGuideStandard => '標準';

  @override
  String get mirrorGuideNativeScrcpyMouseKeyboardShortcuts =>
      '低遅延な scrcpy ネイティブのマウス＆キーボードショートカット';

  @override
  String get mirrorGuidePhysicalKeyboardSettings => '物理キーボード設定';

  @override
  String get mirrorGuideRecentsAppSwitch => 'アプリ履歴 / タスク切替';

  @override
  String get mirrorPanel30sBuffer => '30秒バッファ';

  @override
  String get mirrorPanelKeepALowOverhead30s =>
      '低負荷な 30 秒リング録画バッファを常時維持し、突発的なバグを後から遡って保存できます';

  @override
  String get mirrorPanelStop30sTimeMachineRolling => '30 秒タイムマシンリングバッファを停止';

  @override
  String mirrorPanelSave30sS(Object secs) {
    return '直近30秒を保存 (${secs}s)';
  }

  @override
  String get mirrorPanelSaving30s => '直近30秒を保存中...';

  @override
  String get mirrorPanelSaveTheLast30sRolling =>
      '直近約 30 秒の録画クリップと同期 Logcat を保存';

  @override
  String mirrorPanelOpenedPhysicalKeyboardSettingsOn(Object displayName) {
    return '$displayName で物理キーボード設定を開きました。';
  }

  @override
  String get mirrorPanelPhoneKeyboardSettings => '端末キーボード設定';

  @override
  String get mirrorPanelPhoneKeyboardSettings2 => '端末キーボード設定';

  @override
  String get mirrorPanelOpenAndroidPhysicalKeyboardSettings =>
      'UHID 入力用の端末 IME を設定するため Android の物理キーボード設定を開きます（ウィンドウ内で Alt+K でも開けます）。';

  @override
  String get mirrorPanelForceSoftKeyboard => 'ソフトキーボードを強制表示';

  @override
  String get mirrorPanelForceAndroidToShowThe =>
      'フローティング入力バーに縮小せず、端末画面にフルサイズの仮想キーボードを強制表示します（adjustResize / imePadding レイアウト検証向け）。切断時に端末設定を自動復元します。';

  @override
  String get mirrorPanelPreferTextInput => 'テキスト入力を優先';

  @override
  String get mirrorPanelAoaHardwareUsb => 'AOA ハードウェア (USB)';

  @override
  String get mirrorPanelSdkInjectCompat => 'SDK 注入（互換モード）';

  @override
  String get mirrorPanelUhidPhysicalRecommended => 'UHID 物理キーボード（推奨）';

  @override
  String get mirrorPanelKeyboardInput => 'キーボード入力';

  @override
  String mirrorPanelSavedSClipLogcat(
    Object estimatedDurationSeconds,
    Object outputDir,
  ) {
    return '約 $estimatedDurationSeconds 秒のクリップと Logcat を保存しました: $outputDir';
  }

  @override
  String get mirrorPanelSaveLast30s => '直近30秒を保存';

  @override
  String get mirrorPanel30sTimeMachineRollingBuffer =>
      '30 秒タイムマシンリングバッファを開始しました（15 秒セグメント循環）';

  @override
  String get mirrorPanelStopped30sRollingBufferAnd =>
      '30 秒リングバッファを停止し一時ファイルを削除しました';

  @override
  String get mirrorPanel30sTimeMachineBuffer => '30 秒タイムマシンバッファ';

  @override
  String get mirrorPanelSoftKeyboardToggle => 'ソフトキーボード切替';

  @override
  String get mirrorPanelOnScreenSoftKeyboardHidden =>
      'UHID/AOA キーボード使用中は画面内ソフトキーボードを非表示にしました（即時適用）。';

  @override
  String get mirrorPanelOnScreenSoftKeyboardForced =>
      '画面内ソフトキーボードを強制表示にしました（レイアウト検証用にキーボード高さを保持・即時適用）。';

  @override
  String get bridgeDialogUninstallPlugin => 'プラグインをアンインストール';

  @override
  String get bridgeDialogOpenPluginsFolder => 'plugins フォルダを開く';

  @override
  String get bridgeDialogRunning => '実行中';

  @override
  String bridgeDialogInstalledV(Object installedVersion) {
    return 'インストール済み v$installedVersion';
  }

  @override
  String get bridgeDialogDisabledInIde => 'IDE で無効化中';

  @override
  String get bridgeDialogAfterRestartingAndroidStudioThis =>
      'Android Studio を再起動すると、3 秒以内にこのダイアログと下部の AS バッジが自動で有効になります。';

  @override
  String get bridgeDialogConnectedSwitchBetweenMultipleAndroid =>
      '接続済みです！複数の Android Studio ウィンドウ間をいつでも切り替えられます。';

  @override
  String get bridgeDialogRestartAndroidStudioToAuto =>
      'Android Studio を再起動して自動接続';

  @override
  String get bridgeDialogSelectAll => 'すべて選択';

  @override
  String get bridgeDialogDeselectAll => '選択解除';

  @override
  String bridgeDialogOneClickInstallToAndroid(Object length) {
    return 'Android Studio へワンクリック導入 ($length)';
  }

  @override
  String bridgeDialogReinstallRepair(Object length) {
    return '再インストール / 修復 ($length)';
  }

  @override
  String get bridgeDialogExtractsFscrcpyAndroidStudioCompanion =>
      '選択した plugins フォルダへ fscrcpy-android-studio-companion を直接展開します。';

  @override
  String get bridgeDialogOneClickInstall => 'ワンクリック導入';

  @override
  String get bridgeDialogNoStandardAndroidStudioConfig =>
      '標準の Android Studio 設定ディレクトリが自動検出されませんでした。下の「プラグイン ZIP をエクスポート」をクリックし、Android Studio の Settings -> Plugins -> 歯車アイコン -> Install Plugin from Disk... から導入してください。';

  @override
  String get bridgeDialogSelectTargetIdeVersionS =>
      '同梱の 87 KB プラグインをオフライン導入する対象 IDE バージョンを選択してください。';

  @override
  String get bridgeDialogDetectedLocalAndroidStudio =>
      '検出されたローカル Android Studio';

  @override
  String get bridgeDialogAttachDebugger => 'デバッガをアタッチ';

  @override
  String get bridgeDialogPsiJumpToSource => 'PSI ソースジャンプ';

  @override
  String get bridgeDialogGutterActivityDeeplink => 'ガターから Activity/DeepLink 起動';

  @override
  String get bridgeDialog1ClickMirror => '1クリックミラーリング';

  @override
  String bridgeDialogAlignedWithAndroidStudioAdb(Object studioAdb) {
    return 'Android Studio の ADB に統一しました: $studioAdb';
  }

  @override
  String bridgeDialogOpenProjects(Object length) {
    return '開いているプロジェクト ($length)';
  }

  @override
  String get bridgeDialogExportPluginZip => 'プラグイン ZIP をエクスポート';

  @override
  String get bridgeDialogPluginInstallationMultiIdeManagement =>
      'プラグイン導入とマルチ IDE 管理';

  @override
  String get bridgeDialogRescanAndroidStudio => 'Android Studio を再スキャン';

  @override
  String bridgeDialogConnectedToWs1270(
    Object ideName,
    Object ideVersion,
    Object port,
  ) {
    return '$ideName $ideVersion に接続済み · ws://127.0.0.1:$port';
  }

  @override
  String get bridgeDialogAndroidStudioCompanion => 'Android Studio 連携プラグイン';

  @override
  String bridgeDialogExportFailed(Object e) {
    return 'エクスポートに失敗しました: $e';
  }

  @override
  String bridgeDialogExportedPluginZipToIn(Object path) {
    return 'プラグイン ZIP を $path にエクスポートしました。Android Studio の Settings -> Plugins -> 歯車アイコン -> Install Plugin from Disk... から導入できます。';
  }

  @override
  String bridgeDialogCannotUninstallWhileIsRunning(Object displayName) {
    return '$displayName が実行中で JAR をロックしているためアンインストールできません。終了してから再試行してください。';
  }

  @override
  String bridgeDialogRemovedPluginFromRestartAndroid(Object displayName) {
    return '$displayName からプラグインを削除しました。反映するには Android Studio を再起動してください。';
  }

  @override
  String bridgeDialogOneClickInstallFailed(Object e) {
    return 'ワンクリック導入に失敗しました: $e';
  }

  @override
  String get bridgeDialogCouldNotOverwritePluginWhile =>
      'Android Studio が旧 JAR をロックしているため上書きできませんでした。Android Studio を閉じて再試行するか、「プラグイン ZIP をエクスポート」を使用してください。';

  @override
  String get diagUnauthorizedTitle => 'USB デバッグが認証されていません';

  @override
  String get diagUnauthorizedSuggestion =>
      '端末画面で「USB デバッグを許可」をタップしてからミラーリングを再試行してください。';

  @override
  String get diagDeviceNotFoundTitle => '対象の ADB デバイスが見つかりません';

  @override
  String get diagDeviceNotFoundSuggestion =>
      'デバイスが切断された可能性があります。USB ケーブルまたはワイヤレス接続を確認してください。';

  @override
  String get diagCodecUnsupportedTitle => '端末のビデオエンコーダがこの設定に対応していません';

  @override
  String get diagCodecUnsupportedSuggestion =>
      '一部の機種は H.265/AV1 や高解像度に対応していません。H.264 と低めの最大解像度へ切り替えて再試行してください。';

  @override
  String get diagAudioFailedTitle => '音声転送の初期化に失敗しました';

  @override
  String get diagAudioFailedSuggestion =>
      'Android 10 以下や一部 ROM はネイティブ音声転送に対応していません。音声転送をオフにして再試行してください。';

  @override
  String get diagReverseFailedTitle => 'ADB リバーストンネルの作成に失敗しました';

  @override
  String get diagReverseFailedSuggestion =>
      'ローカルポート競合、または端末が adb reverse に非対応の可能性があります。--force-adb-forward を有効にして再試行してください。';

  @override
  String get diagKeyboardInitFailedTitle => '物理キーボードエミュレーションの初期化に失敗しました';

  @override
  String get diagKeyboardInitFailedSuggestion =>
      '端末カーネルが UHID 非対応、またはワイヤレス接続で AOA 非対応の可能性があります。SDK キーボード注入に切り替えて再試行してください。';

  @override
  String get accentCobalt => 'コバルトブルー';

  @override
  String get accentEmerald => 'エメラルド';

  @override
  String get accentIndigo => 'インディゴ';

  @override
  String get accentCyan => 'シアン';

  @override
  String get accentAmber => 'アンバー';

  @override
  String get accentRose => 'ローズ';

  @override
  String get accentSlate => 'スレート';

  @override
  String wirelessFoundPairingService(String address) {
    return 'ペアリングサービス $address を検出、ペアリング中...';
  }

  @override
  String get wirelessPairedWaitingConnect => 'ペアリング完了！ワイヤレスデバッグの接続ポートを待機中...';

  @override
  String wirelessPairingFailed(String detail) {
    return 'ペアリングに失敗しました: $detail';
  }

  @override
  String wirelessConnectedTarget(String target) {
    return '接続完了: $target';
  }

  @override
  String get wirelessEnterIpPort =>
      'デバイスの IP:Port を入力してください（例: 192.168.1.25:5555）';

  @override
  String get wirelessConnectionRequestSent => '接続リクエストを送信しました';

  @override
  String get wirelessEnterPairIpAndCode => 'ペアリング IP:Port と 6 桁のコードを入力してください';

  @override
  String get wirelessPairFailedVerify => 'ペアリングに失敗しました。コードとポートが有効か確認してください。';

  @override
  String wirelessPairedAndConnected(String detail) {
    return 'ペアリング・接続完了: $detail';
  }

  @override
  String get wirelessPairedManualConnectHint =>
      'ペアリング完了！自動で表示されない場合は「IP 直接接続」タブから接続してください。';

  @override
  String get mirrorToastDropBusy => '転送または APK インストールがすでに実行中です...';

  @override
  String get mirrorToastDropEmpty => 'インストール可能な APK や転送可能なファイルがありません';

  @override
  String mirrorToastSendingInit(String label) {
    return '$label を送信中 (0%)...';
  }

  @override
  String mirrorToastSendingProgress(String label, int pct, String speedEta) {
    return '$label を送信中 · $pct%$speedEta';
  }

  @override
  String mirrorToastVerifyingInstall(String label) {
    return '$label を検証・インストール中（端末で確認が出た場合は許可）...';
  }

  @override
  String mirrorToastStreamingInit(String label) {
    return '$label を転送中 (0%)...';
  }

  @override
  String mirrorToastStreamingProgress(String label, int pct, String speedEta) {
    return '$label を転送中 · $pct%$speedEta';
  }

  @override
  String mirrorToastSplitApks(int count) {
    return '$count 個の Split APKs';
  }

  @override
  String mirrorToastInstalledApks(int count) {
    return '$count 個の APK をインストールしました';
  }

  @override
  String mirrorToastSentFiles(int count) {
    return '$count 個のファイルを送信 -> /sdcard/Download';
  }

  @override
  String mirrorToastFailedItems(int count, String firstError) {
    return '$count 件失敗（$firstError）';
  }

  @override
  String get mirrorToastDone => '✓ 完了';

  @override
  String mirrorToastEta(String eta) {
    return '残り $eta';
  }

  @override
  String mirrorToastInstallingApk(String name) {
    return '$name をインストール中...';
  }

  @override
  String get mirrorToastApkInstalled => '✓ APK をインストールしました';

  @override
  String mirrorToastSendingFile(String name) {
    return '$name を送信中...';
  }

  @override
  String get mirrorToastFilePushed => '✓ ファイルを端末に送信しました';

  @override
  String mirrorToastTransferFailed(String detail) {
    return '✕ 転送/インストール失敗: $detail';
  }

  @override
  String recordToastSaved(String fileName) {
    return '録画を保存しました: $fileName';
  }

  @override
  String recordToastFailed(String error) {
    return '録画に失敗しました: $error';
  }

  @override
  String get recordErrTooShort => '録画時間が短すぎるため、映像フレームを取得できませんでした。';

  @override
  String recordErrAbnormalExit(int exitCode) {
    return 'scrcpy 録画が異常終了しました (exitCode=$exitCode)';
  }

  @override
  String timeMachineToastSaved(String packageName) {
    return 'クラッシュスナップショットを保存: $packageName';
  }

  @override
  String shellJumpedInAs(String project) {
    return 'Android Studio でソースを開きました（$project）';
  }

  @override
  String get shellJumpedInAsSimple => 'Android Studio でソースを開きました';

  @override
  String shellNewVersionAvailable(String version) {
    return 'fScrcpy v$version が利用可能です（インストール不要更新）。';
  }

  @override
  String shellNewVersionBetaAvailable(String version) {
    return 'fScrcpy v$version (Beta) が利用可能です（インストール不要更新）。';
  }

  @override
  String shellDropInstallOrSendTo(String deviceName) {
    return 'ドロップして APK をインストール、または $deviceName へファイル送信';
  }

  @override
  String get appsBatchInstallRecommended => '一括インストール（推奨）';

  @override
  String get appsBatchInstallIndependent => '一括インストール（個別）';

  @override
  String get appsSplitApksRecommended => 'Split APKs（推奨）';

  @override
  String get appsSplitApksSingleApp => 'Split APKs（単一アプリ）';

  @override
  String appsSkippedProtectedPermissions(String permissions) {
    return 'システム保護権限をスキップしました: $permissions';
  }

  @override
  String bridgeInstalledSuccess(String version, String names) {
    return '$names に v$version をインストールしました。Android Studio を再起動すると自動で連携開始します！';
  }

  @override
  String bridgeInstalledSuccessReEnabled(String version, String names) {
    return '$names に v$version をインストールし、disabled_plugins.txt での無効化を解除しました。Android Studio を再起動すると自動で連携開始します！';
  }

  @override
  String bridgeInstalledPartialLocked(int okCount, int totalCount) {
    return '$okCount/$totalCount 個の IDE にインストールしました。ロックされた JAR を更新するには実行中の Android Studio を閉じるか、ZIP をエクスポートしてください。';
  }

  @override
  String bridgeInstalledPartialError(
    int okCount,
    int totalCount,
    String error,
  ) {
    return '$okCount/$totalCount 個の IDE にインストールしました。$error';
  }

  @override
  String bridgeLocalReady(String port) {
    return 'ローカルブリッジ待機中 (127.0.0.1:$port)';
  }

  @override
  String bridgeLocalReadyWithBundled(String port, String version) {
    return 'ローカルブリッジ待機中 (127.0.0.1:$port) · 同梱プラグイン v$version';
  }

  @override
  String bridgeAlignAsAdb(String name) {
    return 'AS ADB に統一 ($name)';
  }

  @override
  String bridgeUpdateAvailableOld(String version) {
    return '更新あり（$version）';
  }

  @override
  String get bridgeOldVersionFallback => '旧版';

  @override
  String filesPaneSelectAllShortcut(String shortcut) {
    return 'すべて選択 ($shortcut)';
  }

  @override
  String filesPaneDropCutMoveTo(int count, String paneName) {
    return 'ここにドロップして $count 項目を $paneName へ切り取り＆移動';
  }

  @override
  String get filesBookmarkStorage => 'ストレージ';

  @override
  String get filesBookmarkDownload => 'ダウンロード';

  @override
  String get filesBookmarkDcim => 'アルバム';

  @override
  String get filesBookmarkPictures => '画像';

  @override
  String get filesBookmarkDocuments => 'ドキュメント';

  @override
  String get filesBookmarkAppData => 'アプリデータ';

  @override
  String get filesBookmarkLocalTmp => '一時ディレクトリ';

  @override
  String filesCannotMoveIntoSelf(String name) {
    return '\"$name\" を自身のフォルダ内へ移動することはできません。';
  }

  @override
  String filesCannotCopyIntoSelf(String name) {
    return '\"$name\" を自身のフォルダ内へコピーすることはできません。';
  }

  @override
  String filesMovedPartial(int okCount, int totalCount, String error) {
    return '$okCount/$totalCount 項目を移動しました。エラー: $error';
  }

  @override
  String filesCopiedPartial(int okCount, int totalCount, String error) {
    return '$okCount/$totalCount 項目をコピーしました。エラー: $error';
  }

  @override
  String filesMovedItemsTo(int count, String dstDir) {
    return '$count 項目を $dstDir へ移動しました';
  }

  @override
  String filesCopiedItemsTo(int count, String dstDir) {
    return '$count 項目を $dstDir へコピーしました';
  }

  @override
  String filesPasteMoveToLeft(int count) {
    return '$count 件移動 → 左';
  }

  @override
  String filesPasteMoveToRight(int count) {
    return '$count 件移動 → 右';
  }

  @override
  String filesPasteCopyToLeft(int count) {
    return '$count 件貼付 → 左';
  }

  @override
  String filesPasteCopyToRight(int count) {
    return '$count 件貼付 → 右';
  }

  @override
  String filesActiveLeftSummary(int folders, int files) {
    return 'アクティブ（左）：$folders フォルダ · $files ファイル';
  }

  @override
  String filesActiveRightSummary(int folders, int files) {
    return 'アクティブ（右）：$folders フォルダ · $files ファイル';
  }

  @override
  String filesGuideShortcutsFullMac(String mod) {
    return '$mod+クリックで個別選択、Shift+クリックで範囲選択、$mod+A で全選択、Delete（または Cmd+Backspace）で確認付き削除、Esc で解除できます。';
  }

  @override
  String filesGuideShortcutsFull(String mod) {
    return '$mod+クリックで個別選択、Shift+クリックで範囲選択、$mod+A で全選択、Delete で確認付き削除、Esc で解除できます。';
  }

  @override
  String logcatExportedLines(String count) {
    return '$count 行のログをエクスポートしました';
  }

  @override
  String get logcatOpenContextTooltip => '前後コンテキストを開く (±40 行)';

  @override
  String logcatFilterByTagTooltip(String tag) {
    return 'Tag「$tag」でフィルタ';
  }

  @override
  String get logcatCopyFullLineTooltip => '行全体をコピー';

  @override
  String settingsNewVersionAvailable(String version) {
    return '新しいバージョンが利用可能: v$version';
  }

  @override
  String settingsNewVersionPrerelease(String version) {
    return '新しいバージョンが利用可能: v$version（プレリリース）';
  }

  @override
  String get settingsMouseStandard => '標準';

  @override
  String get settingsMouseThreeButton => '3ボタン（中=履歴）';

  @override
  String get settingsMouseGamePassthrough => 'ゲームパススルー';

  @override
  String get settingsShortcutsKeyboardDesc =>
      'ミラーリングウィンドウにフォーカスがある間、直接利用できる scrcpy 標準ショートカットです。';

  @override
  String toolsOpenedInAs(String project) {
    return 'Android Studio で開きました（$project）';
  }

  @override
  String get toolsOpenedInAsSimple => 'Android Studio で開きました';

  @override
  String get toolsProbeTopActivity => '最前面 Activity';

  @override
  String get toolsProbeDisplayDpi => '解像度・DPI';

  @override
  String get toolsProbeWlanIp => 'WLAN IP';

  @override
  String get toolsProbeBatteryInfo => 'バッテリー情報';

  @override
  String get toolsSampleTestPhone => 'テスト電話番号';

  @override
  String get toolsSampleOtpCode => '認証コード';

  @override
  String get toolsSampleChineseText => '多言語テスト文';

  @override
  String toolsSnippetAccountLabel(String name) {
    return '$name · アカウント';
  }

  @override
  String toolsSnippetPasswordLabel(String name) {
    return '$name · パスワード';
  }

  @override
  String get mirrorToastScreenshotSavedCopied => 'スクリーンショットを保存＆コピーしました';

  @override
  String get mirrorToastScreenshotSaved => 'スクリーンショットを保存しました';

  @override
  String get mirrorToastRecordingStarted => '録画を開始しました...';

  @override
  String get mirrorToastScreenOff => '画面オフ（Alt+Shift+O で点灯）';

  @override
  String get mirrorToastScreenOn => '端末の画面を点灯しました';

  @override
  String mirrorToastActionFailed(String error) {
    return '操作に失敗しました: $error';
  }

  @override
  String get iosNavTitle => 'iOS / iPadOS';

  @override
  String get iosNavSubtitleDefault => 'AirPlay 2 + WDA 操作';

  @override
  String get iosNavSubtitleMirroring => 'AirPlay ミラーリング中';

  @override
  String get iosNavSubtitleListening => 'AirPlay 待機中...';

  @override
  String get iosNavSubtitleControlled => 'WDA 操作接続済み';

  @override
  String get iosWorkspaceTitle => 'iOS / iPadOS ミラーリング＆操作';

  @override
  String get iosWorkspaceSubtitle =>
      'Android とは完全分離：AirPlay 2 ワイヤレスミラーリング + WebDriverAgent (WDA) タッチ＆キーボード操作。';

  @override
  String get iosRefreshEnv => '環境を再検出';

  @override
  String get iosAirPlayCardTitle => 'AirPlay 2 ワイヤレスミラーリング';

  @override
  String get iosAirPlayCardDesc =>
      'ケーブル不要・署名不要。UxPlay により iPhone / iPad の 60fps 映像と音声をミラーリングします。';

  @override
  String get iosAirPlayStart => 'AirPlay 受信を開始';

  @override
  String get iosAirPlayStop => '受信を停止';

  @override
  String get iosAirPlayStatusStopped => '停止中';

  @override
  String get iosAirPlayStatusStarting => '起動中...';

  @override
  String get iosAirPlayStatusListening => 'iPhone / iPad の接続を待機中';

  @override
  String get iosAirPlayStatusMirroring => 'ミラーリング中';

  @override
  String get iosAirPlayStatusError => 'エラー';

  @override
  String iosEnvUxPlayReady(String source) {
    return 'UxPlay 準備完了 ($source)';
  }

  @override
  String get iosEnvUxPlayMissing => 'UxPlay が見つかりません';

  @override
  String get iosEnvUxPlayMissingHint =>
      'UxPlay をインストールしてください（Windows: uxplay-windows / MSYS2、macOS: brew install uxplay、Linux: apt install uxplay）。または実行ファイルを直接指定できます。';

  @override
  String get iosEnvBrowseUxPlay => 'uxplay を選択';

  @override
  String get iosEnvClearUxPlay => 'リセット';

  @override
  String get iosEnvBonjourNative => 'mDNS: macOS 標準対応';

  @override
  String get iosEnvBonjourRunning => 'Bonjour: 実行中';

  @override
  String get iosEnvBonjourStopped => 'Bonjour: 停止中';

  @override
  String get iosEnvBonjourMissing => 'Bonjour: 未導入（Windows の AirPlay 検出に必要）';

  @override
  String iosEnvUsbBridgeReady(String tool) {
    return 'USB 転送ツール: $tool';
  }

  @override
  String get iosEnvUsbBridgeMissing => 'USB 転送: なし（Wi-Fi WDA は利用可能）';

  @override
  String get iosReceiverNameLabel => 'AirPlay 受信機名';

  @override
  String get iosResolutionLabel => '解像度';

  @override
  String get iosFpsLabel => 'フレームレート';

  @override
  String get iosAudioToggle => 'デバイス音声を転送';

  @override
  String get iosLowLatencyToggle => '低遅延モード';

  @override
  String get iosPinToggle => '4桁 PIN コードを要求';

  @override
  String get iosPinCodeHint => '4桁の数字（空欄で自動生成）';

  @override
  String iosActivePinBanner(String pin) {
    return '現在の AirPlay PIN: $pin';
  }

  @override
  String iosConnectedDeviceLabel(String name) {
    return '接続済み: $name';
  }

  @override
  String get iosAirPlayGuideTitle => 'ミラーリング手順（iPhone / iPad 共通）';

  @override
  String iosAirPlayGuideSteps(String name) {
    return '1. PC と iPhone / iPad を同じ Wi-Fi に接続します。\n2. 上の「AirPlay 受信を開始」をクリックします。\n3. iPhone / iPad のコントロールセンター →「画面ミラーリング」→「$name」を選択します。';
  }

  @override
  String get iosAirPlayConsoleTitle => 'AirPlay 受信ログ';

  @override
  String get iosWdaCardTitle => 'ソフトウェアによるタッチ＆キーボード操作 (WDA)';

  @override
  String get iosWdaCardDesc =>
      '専用ハードウェア不要。iOS / iPadOS のタップ・スワイプ・スクロール・文字入力・物理ボタンを正確に操作できます。';

  @override
  String get iosWdaEndpointLabel => 'WDA エンドポイント URL';

  @override
  String get iosWdaMjpegPortLabel => 'MJPEG ポート';

  @override
  String get iosWdaAutoForwardUsb => 'USB ポート自動転送 (8100 / 9100)';

  @override
  String get iosWdaConnect => 'WDA に接続';

  @override
  String get iosWdaConnecting => '接続中...';

  @override
  String get iosWdaDisconnect => '切断';

  @override
  String get iosWdaStatusConnected => 'WDA 接続済み';

  @override
  String get iosWdaStatusDisconnected => '未接続';

  @override
  String get iosWdaTransportMjpeg => 'ライブ MJPEG';

  @override
  String get iosWdaTransportPoll => 'スクリーンショット同期';

  @override
  String get iosWdaUsbForwardedBadge => 'USB トンネル';

  @override
  String get iosWdaCanvasEmptyTitle => 'iOS / iPadOS インタラクティブ操作キャンバス';

  @override
  String get iosWdaCanvasEmptyHint =>
      '上の「WDA に接続」を押すと、iPhone / iPad の画面を直接クリック・長押し・ドラッグ・スクロール・文字入力できます。\nヒント：左の AirPlay 2 と併用すると 60fps 映像＆音声＋高精度操作が可能です。';

  @override
  String get iosWdaCanvasInteractionHint =>
      'クリック = タップ · 長押し = ホールド · ドラッグ = スワイプ · ホイール = スクロール';

  @override
  String get iosWdaActionHome => 'ホーム';

  @override
  String get iosWdaActionLock => 'ロック';

  @override
  String get iosWdaActionUnlock => 'ロック解除';

  @override
  String get iosWdaActionVolDown => '音量 -';

  @override
  String get iosWdaActionVolUp => '音量 +';

  @override
  String get iosWdaActionRefreshSize => '回転を同期';

  @override
  String get iosWdaActionScreenshot => 'スクショ';

  @override
  String iosWdaScreenshotSaved(String path) {
    return 'iOS スクリーンショットを保存しました: $path';
  }

  @override
  String get iosWdaTypeHint => 'iPhone / iPad に送信するテキストを入力（日本語・英語対応）...';

  @override
  String get iosWdaSendTextBtn => '送信';

  @override
  String get iosWdaSetupGuideTitle => 'WDA 操作のセットアップ手順（初回のみ）';

  @override
  String get iosWdaSetupGuideBody =>
      '1. iPhone / iPad でデベロッパモードを有効化します（設定 → プライバシーとセキュリティ → デベロッパモード）。\n2. デバイスに Appium WebDriverAgent (WDA) をインストールして起動します。\n3. USB 接続（iproxy / pymobiledevice3 / go-ios があれば 127.0.0.1:8100 へ自動転送）するか、デバイスの Wi-Fi WDA URL を直接入力します。';

  @override
  String get iosTabAirPlay => 'Apple AirPlay';

  @override
  String get iosDownloadUxPlay => 'UxPlay をワンクリック導入';

  @override
  String get iosInstallUxPlayBrew => 'Homebrew でインストール';

  @override
  String get iosImportUxPlayZip => 'オフライン ZIP を導入';

  @override
  String get iosRuntimeCardTitle => 'iOS / iPadOS AirPlay ランタイム (UxPlay)';

  @override
  String get iosRuntimeCardDesc =>
      'Windows 配布版に同梱、またはワンクリックでダウンロード可能（優先順: カスタム → 管理 → 同梱 → PATH）。';

  @override
  String get iosAirPlayListeningTileTitle => 'AirPlay 待機中';

  @override
  String iosAirPlayListeningTileSubtitle(String name) {
    return '画面ミラーリング → $name';
  }

  @override
  String get iosSourceBundled => '内蔵';

  @override
  String get iosSourceManaged => 'ダウンロード済み';

  @override
  String get iosSourceCustom => 'カスタム';

  @override
  String get iosOpenIosPanel => '操作パネルを開く';

  @override
  String get iosOnboardingBtn => 'iPhone / iPad をミラーリング';

  @override
  String get iosOnboardingCardTitle => 'iOS / iPadOS ミラーリング＆操作に対応';

  @override
  String get iosOnboardingCardSubtitle =>
      '署名不要の AirPlay 2 (60fps+音声) と WDA タッチ・キーボード操作。USB 接続または AirPlay 開始でデバイス一覧に自動表示されます。';

  @override
  String get guideBtnTooltip => 'クイックガイド・機能一覧';

  @override
  String get guideDialogTitle => 'fScrcpy クイックスタートガイド';

  @override
  String get guideDialogSubtitle =>
      'いつでも主要機能を確認し、Android / iOS / IDE プラグイン / ファイル管理ガイドへ直接移動できます。';

  @override
  String get guideAndroidTitle => 'Android ミラーリング＆ワイヤレスデバッグ';

  @override
  String get guideAndroidDesc =>
      'USB 接続または Android 11+ QR/コードで接続。サイドバーのデバイスをダブルクリックして UHID キーボード付きでミラーリングできます。';

  @override
  String get guideAndroidShortcutsBtn => '操作ガイド';

  @override
  String get guideIosSettingsBtn => 'iOS 設定';

  @override
  String get guideFilesTitle => '2ペインファイル管理・Logcat・クラッシュタイムマシン';

  @override
  String get guideFilesDesc =>
      '2ペインのドラッグ操作・アプリ名検索対応 Logcat・30秒リング録画・クラッシュ自動スナップショットを備えています。';

  @override
  String get guideFilesBtn => 'ファイル操作ガイド';
}
