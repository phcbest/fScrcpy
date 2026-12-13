import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../../app/providers.dart';
import '../../core/storage/app_settings_store.dart';
import '../../core/update/app_update_models.dart';

/// Reactive UI state for install-free in-place application updates.
class AppUpdateState {
  const AppUpdateState({
    this.progress = const AppUpdateProgress(
      stage: AppUpdateStage.idle,
      message: '',
    ),
    this.availableRelease,
    this.stagedUpdate,
    this.canApplyInPlace,
    this.bannerDismissed = false,
    this.errorMessage,
    this.lastCheckedAt,
  });

  final AppUpdateProgress progress;
  final AppReleaseInfo? availableRelease;
  final StagedAppUpdate? stagedUpdate;
  final bool? canApplyInPlace;
  final bool bannerDismissed;
  final String? errorMessage;
  final DateTime? lastCheckedAt;

  bool get isBusy =>
      progress.stage == AppUpdateStage.checking ||
      progress.stage == AppUpdateStage.downloading ||
      progress.stage == AppUpdateStage.verifying ||
      progress.stage == AppUpdateStage.staging ||
      progress.stage == AppUpdateStage.applying;

  bool get hasUpdateAvailable => availableRelease != null;

  bool get isReadyToApply =>
      stagedUpdate != null && progress.stage == AppUpdateStage.readyToApply;

  bool get shouldShowBanner =>
      !bannerDismissed &&
      (hasUpdateAvailable || isReadyToApply) &&
      progress.stage != AppUpdateStage.upToDate;

  AppUpdateState copyWith({
    AppUpdateProgress? progress,
    AppReleaseInfo? availableRelease,
    bool clearAvailableRelease = false,
    StagedAppUpdate? stagedUpdate,
    bool clearStagedUpdate = false,
    bool? canApplyInPlace,
    bool? bannerDismissed,
    String? errorMessage,
    bool clearErrorMessage = false,
    DateTime? lastCheckedAt,
  }) {
    return AppUpdateState(
      progress: progress ?? this.progress,
      availableRelease: clearAvailableRelease
          ? null
          : (availableRelease ?? this.availableRelease),
      stagedUpdate:
          clearStagedUpdate ? null : (stagedUpdate ?? this.stagedUpdate),
      canApplyInPlace: canApplyInPlace ?? this.canApplyInPlace,
      bannerDismissed: bannerDismissed ?? this.bannerDismissed,
      errorMessage:
          clearErrorMessage ? null : (errorMessage ?? this.errorMessage),
      lastCheckedAt: lastCheckedAt ?? this.lastCheckedAt,
    );
  }
}

/// Manages update checks, SHA-256 verified downloads, isolated staging, and
/// graceful process handoff so `fScrcpy` updates itself without an installer UI.
class AppUpdateNotifier extends Notifier<AppUpdateState> {
  AppUpdateCancelToken? _cancelToken;
  Timer? _startupCheckTimer;
  bool _disposed = false;

  @override
  AppUpdateState build() {
    _disposed = false;
    ref.onDispose(() {
      _disposed = true;
      _startupCheckTimer?.cancel();
      _startupCheckTimer = null;
      _cancelToken?.cancel();
      _cancelToken = null;
    });

    return const AppUpdateState();
  }

  /// Schedules a single silent background check shortly after desktop launch.
  void scheduleStartupCheckIfEnabled() {
    if (_startupCheckTimer != null || state.lastCheckedAt != null) return;
    unawaited(_probeWritability());
    final settings = ref.read(appSettingsProvider).value ?? const AppSettings();
    if (!settings.autoCheckAppUpdates) return;

    _startupCheckTimer = Timer(const Duration(seconds: 4), () {
      if (_disposed) return;
      final latestSettings =
          ref.read(appSettingsProvider).value ?? const AppSettings();
      if (!latestSettings.autoCheckAppUpdates) return;
      unawaited(checkForUpdates(silent: true));
    });
  }

  Future<void> _probeWritability() async {
    try {
      final writable =
          await ref.read(appUpdateManagerProvider).canApplyInPlaceUpdate();
      if (_disposed) return;
      state = state.copyWith(canApplyInPlace: writable);
    } catch (_) {}
  }

  void dismissBanner() {
    state = state.copyWith(bannerDismissed: true);
  }

  Future<void> checkForUpdates({bool silent = false}) async {
    if (state.isBusy) return;
    final settings = ref.read(appSettingsProvider).value ?? const AppSettings();
    final manager = ref.read(appUpdateManagerProvider);

    if (!silent) {
      state = state.copyWith(
        progress: const AppUpdateProgress(
          stage: AppUpdateStage.checking,
          message: 'Checking for updates...',
        ),
        clearErrorMessage: true,
      );
    }

    try {
      final writable = await manager.canApplyInPlaceUpdate();
      final latest = await manager.checkLatestRelease(
        includePrerelease: settings.includePrereleaseUpdates,
        mirrorPrefix: settings.runtimeMirrorPrefix,
      );
      if (_disposed) return;

      final now = DateTime.now();
      if (latest != null && manager.isNewerVersion(latest.version)) {
        state = state.copyWith(
          canApplyInPlace: writable,
          availableRelease: latest,
          bannerDismissed: false,
          lastCheckedAt: now,
          progress: AppUpdateProgress(
            stage: AppUpdateStage.available,
            message: 'v${latest.version}',
          ),
          clearErrorMessage: true,
        );
      } else {
        state = state.copyWith(
          canApplyInPlace: writable,
          clearAvailableRelease: true,
          clearStagedUpdate: true,
          lastCheckedAt: now,
          progress: AppUpdateProgress(
            stage: silent ? AppUpdateStage.idle : AppUpdateStage.upToDate,
            message: '',
          ),
          clearErrorMessage: true,
        );
      }
    } catch (e) {
      if (_disposed) return;
      if (silent) {
        state = state.copyWith(lastCheckedAt: DateTime.now());
      } else {
        state = state.copyWith(
          progress: const AppUpdateProgress(
            stage: AppUpdateStage.failed,
            message: 'Update check failed',
          ),
          errorMessage: e.toString(),
          lastCheckedAt: DateTime.now(),
        );
      }
    }
  }

  Future<void> downloadAndStageUpdate() async {
    final release = state.availableRelease;
    if (release == null || state.isBusy) return;

    final settings = ref.read(appSettingsProvider).value ?? const AppSettings();
    final manager = ref.read(appUpdateManagerProvider);
    final token = AppUpdateCancelToken();
    _cancelToken = token;

    state = state.copyWith(
      clearErrorMessage: true,
      clearStagedUpdate: true,
    );

    try {
      final staged = await manager.downloadAndStageUpdate(
        release,
        mirrorPrefix: settings.runtimeMirrorPrefix,
        cancelToken: token,
        onProgress: (p) {
          if (_disposed) return;
          state = state.copyWith(progress: p);
        },
      );
      if (_disposed) return;
      state = state.copyWith(
        stagedUpdate: staged,
        progress: AppUpdateProgress(
          stage: AppUpdateStage.readyToApply,
          message: 'v${release.version}',
        ),
        clearErrorMessage: true,
      );
    } catch (e) {
      if (_disposed) return;
      if (token.isCancelled) {
        state = state.copyWith(
          progress: AppUpdateProgress(
            stage: AppUpdateStage.available,
            message: 'v${release.version}',
          ),
          clearErrorMessage: true,
        );
      } else {
        state = state.copyWith(
          progress: const AppUpdateProgress(
            stage: AppUpdateStage.failed,
            message: 'Download failed',
          ),
          errorMessage: e.toString(),
        );
      }
    } finally {
      _cancelToken = null;
    }
  }

  void cancelDownload() {
    _cancelToken?.cancel();
  }

  /// Gracefully stops managed mirroring & recording sessions, spawns the
  /// detached install-free handoff updater, and exits so files unlock cleanly.
  Future<void> applyStagedUpdateAndRestart() async {
    final staged = state.stagedUpdate;
    if (staged == null || state.isBusy) return;

    if (staged.applyMode == AppUpdateApplyMode.manualPackage) {
      await openStagedFileFolder();
      return;
    }

    state = state.copyWith(
      progress: const AppUpdateProgress(
        stage: AppUpdateStage.applying,
        message: 'Applying update and restarting...',
      ),
      clearErrorMessage: true,
    );

    try {
      final settings =
          ref.read(appSettingsProvider).value ?? const AppSettings();
      if (settings.autoClearProxyOnExit) {
        try {
          await ref
              .read(deviceShortcutsServiceProvider)
              .clearAllManagedProxies();
        } catch (_) {}
      }
      await ref.read(screenRecordingProvider.notifier).stopAllRecordings();
      await ref.read(mirrorSessionsProvider.notifier).stopAllSessions();
      await ref.read(mirrorOverlayBridgeProvider).detachAll();

      final launched =
          await ref.read(appUpdateManagerProvider).launchStagedUpdate(staged);
      if (!launched) return;

      if (Platform.isWindows) {
        await ref.read(mirrorOverlayBridgeProvider).forceExitApp();
      } else {
        exit(0);
      }
    } catch (e) {
      if (_disposed) return;
      state = state.copyWith(
        progress: const AppUpdateProgress(
          stage: AppUpdateStage.failed,
          message: 'Failed to apply update',
        ),
        errorMessage: e.toString(),
      );
    }
  }

  /// Opens the folder containing the downloaded fallback package (e.g. `.deb`).
  Future<void> openStagedFileFolder() async {
    final filePath = state.stagedUpdate?.downloadedFilePath;
    if (filePath == null || filePath.isEmpty) return;
    final dirPath = p.dirname(filePath);
    try {
      if (Platform.isWindows) {
        await Process.start('explorer.exe', ['/select,', filePath]);
      } else if (Platform.isMacOS) {
        await Process.start('open', ['-R', filePath]);
      } else {
        await Process.start('xdg-open', [dirPath]);
      }
    } catch (_) {}
  }

  /// Opens the GitHub Release URL in the OS default browser.
  Future<void> openReleaseUrl(String url) async {
    final trimmed = url.trim();
    if (trimmed.isEmpty) return;
    try {
      if (Platform.isWindows) {
        await Process.start('cmd', ['/c', 'start', '', trimmed]);
      } else if (Platform.isMacOS) {
        await Process.start('open', [trimmed]);
      } else {
        await Process.start('xdg-open', [trimmed]);
      }
    } catch (_) {}
  }
}
