import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/adb/adb_cli_runner.dart';
import '../core/adb/adb_server_endpoint.dart';
import '../core/adb/adb_socket_client.dart';
import '../core/adb/adb_sync_client.dart';
import '../core/adb/app_icon_cache_service.dart';
import '../core/adb/device_apps_service.dart';
import '../core/adb/device_quick_actions.dart';
import '../core/adb/device_shortcuts_service.dart';
import '../core/binary/binary_info.dart';
import '../core/binary/binary_manager.dart';
import '../core/binary/runtime_manager.dart';
import '../core/ios/ios_mirror_config.dart';
import '../core/scrcpy/mirror_driver.dart';
import '../core/scrcpy/mirror_overlay_bridge.dart';
import '../core/scrcpy/scrcpy_cli_driver.dart';
import '../core/scrcpy/scrcpy_launch_config.dart';
import '../core/storage/app_settings_store.dart';
import '../core/update/app_update_manager.dart';
import '../core/bridge/studio_plugin_installer.dart';
import '../features/bridge/companion_bridge_notifier.dart';
import '../features/devices/device_registry_notifier.dart';
import '../features/mirroring/crash_time_machine_notifier.dart';
import '../features/mirroring/mirror_session_notifier.dart';
import '../features/mirroring/rolling_record_notifier.dart';
import '../features/mirroring/screen_recording_notifier.dart';
import '../features/settings/app_update_notifier.dart';
import '../features/settings/runtime_updater_notifier.dart';

final appSettingsStoreProvider = Provider<AppSettingsStore>((ref) {
  return AppSettingsStore();
});

/// Preloaded settings injected before `runApp()` so frame 1 renders with the
/// user's exact theme, accent color, and locale without any flash.
final initialAppSettingsProvider = Provider<AppSettings?>((ref) => null);

final runtimeManagerProvider = Provider<RuntimeManager>((ref) {
  return const RuntimeManager();
});

final appUpdateManagerProvider = Provider<AppUpdateManager>((ref) {
  return const AppUpdateManager();
});

final binaryManagerProvider = Provider<BinaryManager>((ref) {
  return BinaryManager(runtimeManager: ref.watch(runtimeManagerProvider));
});

class AppSettingsNotifier extends AsyncNotifier<AppSettings> {
  @override
  Future<AppSettings> build() async {
    final preloaded = ref.read(initialAppSettingsProvider);
    if (preloaded != null) return preloaded;
    return ref.read(appSettingsStoreProvider).load();
  }

  Future<void> setBinaryPaths({
    String? adbPath,
    String? scrcpyPath,
  }) async {
    final current = state.asData?.value ?? const AppSettings();
    final trimmedAdb = adbPath?.trim();
    final trimmedScrcpy = scrcpyPath?.trim();

    final updated = current.copyWith(
      customAdbPath: trimmedAdb,
      clearCustomAdbPath: trimmedAdb == null || trimmedAdb.isEmpty,
      customScrcpyPath: trimmedScrcpy,
      clearCustomScrcpyPath: trimmedScrcpy == null || trimmedScrcpy.isEmpty,
    );
    state = AsyncData(updated);
    await ref.read(appSettingsStoreProvider).save(updated);
  }

  Future<void> setAdbServerConfig({
    String? host,
    int? port,
    bool? autoFallbackPort,
  }) async {
    final current = state.asData?.value ?? const AppSettings();
    final trimmedHost = host?.trim();
    final validPort = port != null && port >= 1 && port <= 65535 ? port : null;

    final updated = current.copyWith(
      adbServerHost: trimmedHost,
      clearAdbServerHost: trimmedHost == null || trimmedHost.isEmpty,
      adbServerPort: validPort,
      clearAdbServerPort: validPort == null,
      autoFallbackAdbPort: autoFallbackPort ?? current.autoFallbackAdbPort,
    );
    state = AsyncData(updated);
    await ref.read(appSettingsStoreProvider).save(updated);
  }

  Future<void> setAppUpdatePreferences({
    bool? autoCheckAppUpdates,
    bool? includePrereleaseUpdates,
  }) async {
    final current = state.asData?.value ?? const AppSettings();
    final updated = current.copyWith(
      autoCheckAppUpdates: autoCheckAppUpdates ?? current.autoCheckAppUpdates,
      includePrereleaseUpdates:
          includePrereleaseUpdates ?? current.includePrereleaseUpdates,
    );
    state = AsyncData(updated);
    await ref.read(appSettingsStoreProvider).save(updated);
  }

  Future<void> setAutoClearProxyOnExit(bool enabled) async {
    final current = state.asData?.value ?? const AppSettings();
    final updated = current.copyWith(autoClearProxyOnExit: enabled);
    state = AsyncData(updated);
    await ref.read(appSettingsStoreProvider).save(updated);
  }

  Future<void> setAppsGridView(bool gridView) async {
    final current = state.asData?.value ?? const AppSettings();
    if (current.appsGridView == gridView) return;
    final updated = current.copyWith(appsGridView: gridView);
    state = AsyncData(updated);
    await ref.read(appSettingsStoreProvider).save(updated);
  }

  Future<void> setFilesGridView(bool gridView) async {
    final current = state.asData?.value ?? const AppSettings();
    if (current.filesGridView == gridView) return;
    final updated = current.copyWith(filesGridView: gridView);
    state = AsyncData(updated);
    await ref.read(appSettingsStoreProvider).save(updated);
  }

  Future<void> setFilesRailWidth(double width) async {
    final clamped = width.clamp(64.0, 240.0);
    final current = state.asData?.value ?? const AppSettings();
    if ((current.filesRailWidth - clamped).abs() < 0.5) return;
    final updated = current.copyWith(filesRailWidth: clamped);
    state = AsyncData(updated);
    await ref.read(appSettingsStoreProvider).save(updated);
  }

  Future<void> setLogcatMaxLines(int maxLines) async {
    final clamped = maxLines.clamp(5000, 500000);
    final current = state.asData?.value ?? const AppSettings();
    if (current.logcatMaxLines == clamped) return;
    final updated = current.copyWith(logcatMaxLines: clamped);
    state = AsyncData(updated);
    await ref.read(appSettingsStoreProvider).save(updated);
  }

  Future<void> setLogcatSoftWrap(bool softWrap) async {
    final current = state.asData?.value ?? const AppSettings();
    if (current.logcatSoftWrap == softWrap) return;
    final updated = current.copyWith(logcatSoftWrap: softWrap);
    state = AsyncData(updated);
    await ref.read(appSettingsStoreProvider).save(updated);
  }

  Future<void> saveShellSnippet(ShellSnippet snippet) async {
    final current = state.asData?.value ?? const AppSettings();
    final next = <ShellSnippet>[
      for (final item in current.shellSnippets)
        if (item.id != snippet.id) item,
      snippet,
    ];
    final updated = current.copyWith(
      shellSnippets: List<ShellSnippet>.unmodifiable(next),
    );
    state = AsyncData(updated);
    await ref.read(appSettingsStoreProvider).save(updated);
  }

  Future<void> deleteShellSnippet(String id) async {
    final current = state.asData?.value ?? const AppSettings();
    final next = current.shellSnippets
        .where((item) => item.id != id)
        .toList(growable: false);
    final updated = current.copyWith(
      shellSnippets: List<ShellSnippet>.unmodifiable(next),
    );
    state = AsyncData(updated);
    await ref.read(appSettingsStoreProvider).save(updated);
  }

  Future<void> recordRecentDeepLink(String uri) async {
    final trimmed = uri.trim();
    if (trimmed.isEmpty) return;
    final current = state.asData?.value ?? const AppSettings();
    final next = <String>[
      trimmed,
      ...current.recentDeepLinks.where((e) => e != trimmed),
    ].take(8).toList(growable: false);
    final updated = current.copyWith(
      recentDeepLinks: List<String>.unmodifiable(next),
    );
    state = AsyncData(updated);
    await ref.read(appSettingsStoreProvider).save(updated);
  }

  Future<void> setRuntimeUpdateSource({
    String? mirrorPrefix,
    String? customManifestUrl,
  }) async {
    final current = state.asData?.value ?? const AppSettings();
    final trimmedMirror = mirrorPrefix?.trim();
    final trimmedManifest = customManifestUrl?.trim();

    final updated = current.copyWith(
      runtimeMirrorPrefix: trimmedMirror,
      clearRuntimeMirrorPrefix: trimmedMirror == null || trimmedMirror.isEmpty,
      runtimeCustomManifestUrl: trimmedManifest,
      clearRuntimeCustomManifestUrl:
          trimmedManifest == null || trimmedManifest.isEmpty,
    );
    state = AsyncData(updated);
    await ref.read(appSettingsStoreProvider).save(updated);
  }

  Future<void> setDeviceAlias(String deviceUid, String? alias) async {
    final current = state.asData?.value ?? const AppSettings();
    final nextAliases = Map<String, String>.of(current.deviceAliases);
    final trimmed = alias?.trim();
    if (trimmed == null || trimmed.isEmpty) {
      nextAliases.remove(deviceUid);
    } else {
      nextAliases[deviceUid] = trimmed;
    }
    final updated = current.copyWith(
      deviceAliases: Map<String, String>.unmodifiable(nextAliases),
    );
    state = AsyncData(updated);
    await ref.read(appSettingsStoreProvider).save(updated);
  }

  /// Updates the shared global mirroring configuration used across all devices.
  /// Per-device window bounds are stored independently via [setDeviceWindowBounds].
  Future<void> setGlobalMirrorConfig(ScrcpyLaunchConfig config) async {
    final current = state.asData?.value ?? const AppSettings();
    final updated = current.copyWith(
      globalMirrorConfig: config.withoutWindowBounds(),
    );
    state = AsyncData(updated);
    await ref.read(appSettingsStoreProvider).save(updated);
  }

  /// Persists or clears remembered window bounds independently for [deviceUid].
  Future<void> setDeviceWindowBounds(
    String deviceUid,
    DeviceWindowBounds? bounds,
  ) async {
    final current = state.asData?.value ?? const AppSettings();
    final nextBounds =
        Map<String, DeviceWindowBounds>.of(current.deviceWindowBounds);
    if (bounds == null || !bounds.isValid) {
      if (!nextBounds.containsKey(deviceUid)) return;
      nextBounds.remove(deviceUid);
    } else {
      nextBounds[deviceUid] = bounds;
    }
    final updated = current.copyWith(
      deviceWindowBounds:
          Map<String, DeviceWindowBounds>.unmodifiable(nextBounds),
    );
    state = AsyncData(updated);
    await ref.read(appSettingsStoreProvider).save(updated);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    final current = state.asData?.value ?? const AppSettings();
    final updated = current.copyWith(themeMode: mode);
    state = AsyncData(updated);
    await ref.read(appSettingsStoreProvider).save(updated);
  }

  Future<void> setAccentColor(AppAccentColor accentColor) async {
    final current = state.value ?? const AppSettings();
    final updated = current.copyWith(accentColor: accentColor);
    state = AsyncData(updated);
    await ref.read(appSettingsStoreProvider).save(updated);
  }

  Future<void> setLanguage(AppLanguage language) async {
    final current = state.value ?? const AppSettings();
    final updated = current.copyWith(language: language);
    state = AsyncData(updated);
    await ref.read(appSettingsStoreProvider).save(updated);
  }

  Future<void> setCloseBehavior(WindowCloseBehavior behavior) async {
    final current = state.value ?? const AppSettings();
    final updated = current.copyWith(closeBehavior: behavior);
    state = AsyncData(updated);
    await ref.read(appSettingsStoreProvider).save(updated);
  }

  Future<void> setCaptureSaveDir(String? dirPath) async {
    final current = state.value ?? const AppSettings();
    final trimmed = dirPath?.trim();
    final updated = current.copyWith(
      captureSaveDir: trimmed,
      clearCaptureSaveDir: trimmed == null || trimmed.isEmpty,
    );
    state = AsyncData(updated);
    await ref.read(appSettingsStoreProvider).save(updated);
  }

  Future<void> setCopyScreenshotToClipboard(bool enabled) async {
    final current = state.value ?? const AppSettings();
    final updated = current.copyWith(copyScreenshotToClipboard: enabled);
    state = AsyncData(updated);
    await ref.read(appSettingsStoreProvider).save(updated);
  }

  Future<void> setRecordPreferences({
    bool? recordWithAudio,
    String? recordFormat,
  }) async {
    final current = state.value ?? const AppSettings();
    final updated = current.copyWith(
      recordWithAudio: recordWithAudio ?? current.recordWithAudio,
      recordFormat: recordFormat ?? current.recordFormat,
    );
    state = AsyncData(updated);
    await ref.read(appSettingsStoreProvider).save(updated);
  }

  Future<void> setMouseBindPreset(ScrcpyMouseBindPreset preset) async {
    final current = state.value ?? const AppSettings();
    if (current.mouseBindPreset == preset) return;
    final updated = current.copyWith(mouseBindPreset: preset);
    state = AsyncData(updated);
    await ref.read(appSettingsStoreProvider).save(updated);
  }

  Future<void> markMirrorGuideSeen() async {
    final current = state.value ?? const AppSettings();
    if (current.hasSeenMirrorGuide) return;
    final updated = current.copyWith(hasSeenMirrorGuide: true);
    state = AsyncData(updated);
    await ref.read(appSettingsStoreProvider).save(updated);
  }

  Future<void> markFilesGuideSeen() async {
    final current = state.value ?? const AppSettings();
    if (current.hasSeenFilesGuide) return;
    final updated = current.copyWith(hasSeenFilesGuide: true);
    state = AsyncData(updated);
    await ref.read(appSettingsStoreProvider).save(updated);
  }

  Future<void> setAutoReconnectMirror(bool enabled) async {
    final current = state.value ?? const AppSettings();
    if (current.autoReconnectMirror == enabled) return;
    final updated = current.copyWith(autoReconnectMirror: enabled);
    state = AsyncData(updated);
    await ref.read(appSettingsStoreProvider).save(updated);
  }

  Future<void> setCrashTimeMachine({
    bool? enabled,
    bool? foregroundOnly,
  }) async {
    final current = state.value ?? const AppSettings();
    final updated = current.copyWith(
      crashTimeMachineEnabled: enabled ?? current.crashTimeMachineEnabled,
      crashTimeMachineForegroundOnly:
          foregroundOnly ?? current.crashTimeMachineForegroundOnly,
    );
    state = AsyncData(updated);
    await ref.read(appSettingsStoreProvider).save(updated);
  }

  Future<void> saveQuickTextSnippet(QuickTextSnippet snippet) async {
    final current = state.value ?? const AppSettings();
    final next = List<QuickTextSnippet>.of(current.quickTextSnippets);
    final idx = next.indexWhere((e) => e.id == snippet.id);
    if (idx >= 0) {
      next[idx] = snippet;
    } else {
      next.insert(0, snippet);
    }
    final updated = current.copyWith(
      quickTextSnippets: List<QuickTextSnippet>.unmodifiable(next),
    );
    state = AsyncData(updated);
    await ref.read(appSettingsStoreProvider).save(updated);
  }

  Future<void> deleteQuickTextSnippet(String id) async {
    final current = state.value ?? const AppSettings();
    final next = current.quickTextSnippets.where((e) => e.id != id).toList();
    final updated = current.copyWith(
      quickTextSnippets: List<QuickTextSnippet>.unmodifiable(next),
    );
    state = AsyncData(updated);
    await ref.read(appSettingsStoreProvider).save(updated);
  }

  Future<void> setIosMirrorConfig(IosAirPlayConfig config) async {
    final current = state.asData?.value ?? const AppSettings();
    final updated = current.copyWith(iosMirrorConfig: config);
    state = AsyncData(updated);
    await ref.read(appSettingsStoreProvider).save(updated);
  }
}

final appSettingsProvider =
    AsyncNotifierProvider<AppSettingsNotifier, AppSettings>(
  AppSettingsNotifier.new,
);

class EnvironmentStatusNotifier extends AsyncNotifier<EnvironmentStatus> {
  @override
  Future<EnvironmentStatus> build() async {
    final paths = await ref.watch(
      appSettingsProvider.selectAsync(
        (s) => (s.customAdbPath, s.customScrcpyPath),
      ),
    );
    return ref.read(binaryManagerProvider).inspect(
          customAdbPath: paths.$1,
          customScrcpyPath: paths.$2,
        );
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    final settings =
        ref.read(appSettingsProvider).value ?? const AppSettings();
    state = await AsyncValue.guard(
      () => ref.read(binaryManagerProvider).inspect(
            customAdbPath: settings.customAdbPath,
            customScrcpyPath: settings.customScrcpyPath,
          ),
    );
  }
}

final environmentStatusProvider =
    AsyncNotifierProvider<EnvironmentStatusNotifier, EnvironmentStatus>(
  EnvironmentStatusNotifier.new,
);

String? _resolveAdbExecutable(Ref ref) {
  final env = ref.read(environmentStatusProvider).value;
  if (env != null && env.adb.isAvailable) {
    return env.adb.path;
  }
  final custom = ref.read(appSettingsProvider).value?.customAdbPath;
  if (custom != null && custom.isNotEmpty) {
    return custom;
  }
  return 'adb';
}

final configuredAdbEndpointProvider = Provider<AdbServerEndpoint>((ref) {
  final settings = ref.watch(appSettingsProvider).value ?? const AppSettings();
  return AdbServerEndpoint.resolve(
    customHost: settings.adbServerHost,
    customPort: settings.adbServerPort,
  );
});

class ActiveAdbEndpointNotifier extends Notifier<AdbServerEndpoint> {
  @override
  AdbServerEndpoint build() {
    return ref.watch(configuredAdbEndpointProvider);
  }

  void reportResolvedEndpoint(AdbServerEndpoint endpoint) {
    if (state != endpoint) {
      state = endpoint;
    }
  }
}

final activeAdbEndpointProvider =
    NotifierProvider<ActiveAdbEndpointNotifier, AdbServerEndpoint>(
  ActiveAdbEndpointNotifier.new,
);

final adbSocketClientProvider = Provider<AdbSocketClient>((ref) {
  var disposed = false;
  ref.onDispose(() {
    disposed = true;
  });
  return AdbSocketClient(
    adbPathProvider: () => _resolveAdbExecutable(ref),
    endpointProvider: () => ref.read(configuredAdbEndpointProvider),
    autoFallbackPortProvider: () =>
        ref.read(appSettingsProvider).value?.autoFallbackAdbPort ?? true,
    onActiveEndpointChanged: (endpoint) {
      Future<void>.microtask(() {
        if (disposed) return;
        ref
            .read(activeAdbEndpointProvider.notifier)
            .reportResolvedEndpoint(endpoint);
      });
    },
  );
});

final adbCliRunnerProvider = Provider<AdbCliRunner>((ref) {
  return AdbCliRunner(
    adbPathProvider: () => _resolveAdbExecutable(ref),
    endpointProvider: () => ref.read(activeAdbEndpointProvider),
  );
});

final deviceQuickActionsProvider = Provider<DeviceQuickActionsService>((ref) {
  final bridge = ref.watch(mirrorOverlayBridgeProvider);
  return DeviceQuickActionsService(
    ref.watch(adbSocketClientProvider),
    nativeCopyImageToClipboard: bridge.copyImageToClipboard,
  );
});

final deviceShortcutsServiceProvider = Provider<DeviceShortcutsService>((ref) {
  return DeviceShortcutsService(ref.watch(adbSocketClientProvider));
});

final deviceAppsServiceProvider = Provider<DeviceAppsService>((ref) {
  return DeviceAppsService(
    ref.watch(adbSocketClientProvider),
    ref.watch(adbCliRunnerProvider),
  );
});

final appIconCacheServiceProvider = Provider<AppIconCacheService>((ref) {
  return AppIconCacheService(ref.watch(adbSocketClientProvider));
});

final adbSyncClientProvider = Provider<AdbSyncClient>((ref) {
  return AdbSyncClient(ref.watch(adbSocketClientProvider));
});

final mirrorOverlayBridgeProvider = Provider<MirrorOverlayBridge>((ref) {
  final bridge = MirrorOverlayBridge();
  ref.onDispose(() {
    bridge.dispose();
  });
  return bridge;
});

final mirrorDriverProvider = Provider<MirrorSessionDriver>((ref) {
  return ScrcpyCliDriver(
    scrcpyPathProvider: () {
      final env = ref.read(environmentStatusProvider).value;
      if (env != null && env.scrcpy.isAvailable) {
        return env.scrcpy.path;
      }
      return null;
    },
    adbPathProvider: () => _resolveAdbExecutable(ref),
    adbEndpointProvider: () => ref.read(activeAdbEndpointProvider),
  );
});

final deviceRegistryProvider =
    NotifierProvider<DeviceRegistryNotifier, DeviceRegistryState>(
  DeviceRegistryNotifier.new,
);

final mirrorSessionsProvider =
    NotifierProvider<MirrorSessionNotifier, Map<String, MirrorSessionRecord>>(
  MirrorSessionNotifier.new,
);

final screenRecordingProvider =
    NotifierProvider<ScreenRecordingNotifier, Map<String, ScreenRecordingRecord>>(
  ScreenRecordingNotifier.new,
);

final rollingRecordProvider = NotifierProvider<RollingRecordNotifier,
    Map<String, RollingRecordSessionState>>(
  RollingRecordNotifier.new,
);

final crashTimeMachineProvider =
    NotifierProvider<CrashTimeMachineNotifier, CrashTimeMachineState>(
  CrashTimeMachineNotifier.new,
);

final studioPluginInstallerProvider = Provider<StudioPluginInstaller>((ref) {
  return StudioPluginInstaller();
});

final bundledStudioPluginVersionProvider = FutureProvider<String>((ref) {
  return ref.watch(studioPluginInstallerProvider).resolveBundledPluginVersion();
});

final companionBridgeProvider =
    NotifierProvider<CompanionBridgeNotifier, CompanionBridgeState>(
  CompanionBridgeNotifier.new,
);

final runtimeUpdaterProvider =
    NotifierProvider<RuntimeUpdaterNotifier, RuntimeUpdaterState>(
  RuntimeUpdaterNotifier.new,
);

final appUpdateProvider =
    NotifierProvider<AppUpdateNotifier, AppUpdateState>(
  AppUpdateNotifier.new,
);
