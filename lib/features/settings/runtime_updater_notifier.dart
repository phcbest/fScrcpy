import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/binary/runtime_models.dart';

/// UI state for embedded & hot-updatable scrcpy runtime management.
class RuntimeUpdaterState {
  const RuntimeUpdaterState({
    this.inventory,
    this.latestRelease,
    this.progress = const RuntimeUpdateProgress(
      stage: RuntimeUpdateStage.idle,
      message: '',
    ),
    this.errorMessage,
  });

  final RuntimeInventory? inventory;
  final RuntimeReleaseInfo? latestRelease;
  final RuntimeUpdateProgress progress;
  final String? errorMessage;

  bool get isBusy =>
      progress.stage == RuntimeUpdateStage.checking ||
      progress.stage == RuntimeUpdateStage.downloading ||
      progress.stage == RuntimeUpdateStage.verifying ||
      progress.stage == RuntimeUpdateStage.extracting ||
      progress.stage == RuntimeUpdateStage.validating ||
      progress.stage == RuntimeUpdateStage.switching;

  RuntimeUpdaterState copyWith({
    RuntimeInventory? inventory,
    RuntimeReleaseInfo? latestRelease,
    bool clearLatestRelease = false,
    RuntimeUpdateProgress? progress,
    String? errorMessage,
    bool clearErrorMessage = false,
  }) {
    return RuntimeUpdaterState(
      inventory: inventory ?? this.inventory,
      latestRelease:
          clearLatestRelease ? null : (latestRelease ?? this.latestRelease),
      progress: progress ?? this.progress,
      errorMessage:
          clearErrorMessage ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class RuntimeUpdaterNotifier extends Notifier<RuntimeUpdaterState> {
  RuntimeCancelToken? _cancelToken;

  @override
  RuntimeUpdaterState build() {
    Future<void>.microtask(refreshInventory);
    return const RuntimeUpdaterState();
  }

  Future<void> refreshInventory() async {
    try {
      final inv = await ref.read(runtimeManagerProvider).getInventory();
      state = state.copyWith(inventory: inv);
    } catch (_) {}
  }

  Future<void> checkLatestRelease({
    String? mirrorPrefixOverride,
    String? customManifestOverride,
  }) async {
    if (state.isBusy) return;
    final settings = ref.read(appSettingsProvider).asData?.value;
    final mirror = mirrorPrefixOverride ?? settings?.runtimeMirrorPrefix;
    final manifest =
        customManifestOverride ?? settings?.runtimeCustomManifestUrl;

    state = state.copyWith(
      progress: const RuntimeUpdateProgress(
        stage: RuntimeUpdateStage.checking,
        message: '正在查询最新 scrcpy 官方版本...',
      ),
      clearErrorMessage: true,
    );

    try {
      final release = await ref.read(runtimeManagerProvider).checkLatestRelease(
            mirrorPrefix: mirror,
            customManifestUrl: manifest,
          );
      state = state.copyWith(
        latestRelease: release,
        progress: RuntimeUpdateProgress(
          stage: RuntimeUpdateStage.idle,
          message: '发现最新版本 scrcpy v${release.version}',
        ),
        clearErrorMessage: true,
      );
    } catch (e) {
      state = state.copyWith(
        progress: const RuntimeUpdateProgress(
          stage: RuntimeUpdateStage.failed,
          message: '检查更新失败',
        ),
        errorMessage: e.toString(),
      );
    }
  }

  Future<void> downloadAndInstall(
    RuntimeReleaseInfo release, {
    String? mirrorPrefixOverride,
  }) async {
    if (state.isBusy) return;
    final settings = ref.read(appSettingsProvider).asData?.value;
    final mirror = mirrorPrefixOverride ?? settings?.runtimeMirrorPrefix;

    final token = RuntimeCancelToken();
    _cancelToken = token;
    state = state.copyWith(clearErrorMessage: true);

    try {
      await ref.read(runtimeManagerProvider).installOnlineRelease(
            release,
            mirrorPrefix: mirror,
            cancelToken: token,
            onProgress: (p) {
              state = state.copyWith(progress: p);
            },
          );
      await refreshInventory();
      await ref.read(environmentStatusProvider.notifier).refresh();
    } catch (e) {
      state = state.copyWith(
        errorMessage: token.isCancelled ? null : e.toString(),
      );
    } finally {
      _cancelToken = null;
    }
  }

  Future<void> importLocalArchive(String archivePath) async {
    if (state.isBusy) return;
    state = state.copyWith(clearErrorMessage: true);

    try {
      await ref.read(runtimeManagerProvider).installFromLocalArchive(
            archivePath,
            onProgress: (p) {
              state = state.copyWith(progress: p);
            },
          );
      await refreshInventory();
      await ref.read(environmentStatusProvider.notifier).refresh();
    } catch (e) {
      state = state.copyWith(
        progress: const RuntimeUpdateProgress(
          stage: RuntimeUpdateStage.failed,
          message: '离线包导入失败',
        ),
        errorMessage: e.toString(),
      );
    }
  }

  Future<void> switchToVersion(String version) async {
    if (state.isBusy) return;
    try {
      await ref.read(runtimeManagerProvider).switchToVersion(version);
      await refreshInventory();
      await ref.read(environmentStatusProvider.notifier).refresh();
      state = state.copyWith(
        progress: RuntimeUpdateProgress(
          stage: RuntimeUpdateStage.completed,
          message: '已切换至 scrcpy v$version',
        ),
        clearErrorMessage: true,
      );
    } catch (e) {
      state = state.copyWith(errorMessage: e.toString());
    }
  }

  Future<void> resetToBundled() async {
    if (state.isBusy) return;
    try {
      await ref.read(runtimeManagerProvider).resetToBundledOrSystem();
      await refreshInventory();
      await ref.read(environmentStatusProvider.notifier).refresh();
      state = state.copyWith(
        progress: const RuntimeUpdateProgress(
          stage: RuntimeUpdateStage.completed,
          message: '已恢复使用内嵌标准版 / 系统 PATH 运行时',
        ),
        clearErrorMessage: true,
      );
    } catch (e) {
      state = state.copyWith(errorMessage: e.toString());
    }
  }

  void cancelActiveDownload() {
    _cancelToken?.cancel();
  }
}
