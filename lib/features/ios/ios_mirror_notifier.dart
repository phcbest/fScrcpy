import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/ios/airplay_receiver_driver.dart';
import '../../core/ios/ios_device.dart';
import '../../core/ios/ios_runtime_resolver.dart';
import '../../core/ios/usbmuxd_client.dart';
import '../../core/ios/uxplay_runtime_manager.dart';
import '../../core/storage/app_settings_store.dart';

/// Stateless runtime resolver for iOS / iPadOS dependencies.
final iosRuntimeResolverProvider = Provider<IosRuntimeResolver>((ref) {
  return const IosRuntimeResolver();
});

final uxPlayRuntimeManagerProvider = Provider<UxPlayRuntimeManager>((ref) {
  return const UxPlayRuntimeManager();
});

final usbmuxdClientProvider = Provider<UsbmuxdClient>((ref) {
  return const UsbmuxdClient();
});

/// State for in-app 1-click UxPlay download / offline ZIP import / Homebrew install.
class UxPlayInstallState {
  const UxPlayInstallState({
    this.stage = UxPlayInstallStage.idle,
    this.message = '',
    this.fraction,
    this.errorMessage,
  });

  final UxPlayInstallStage stage;
  final String message;
  final double? fraction;
  final String? errorMessage;

  bool get isBusy =>
      stage == UxPlayInstallStage.fetchingMetadata ||
      stage == UxPlayInstallStage.downloading ||
      stage == UxPlayInstallStage.extracting;
}

class UxPlayInstallerNotifier extends Notifier<UxPlayInstallState> {
  @override
  UxPlayInstallState build() => const UxPlayInstallState();

  Future<bool> downloadLatestWindows() async {
    if (state.isBusy) return false;
    final mirrorPrefix =
        ref.read(appSettingsProvider).value?.runtimeMirrorPrefix;
    try {
      await ref.read(uxPlayRuntimeManagerProvider).downloadLatestWindows(
            mirrorPrefix: mirrorPrefix,
            onProgress: (p) {
              state = UxPlayInstallState(
                stage: p.stage,
                message: p.message,
                fraction: p.fraction,
              );
            },
          );
      // Clear any stale custom path so the newly installed managed runtime wins.
      final settings =
          ref.read(appSettingsProvider).value ?? const AppSettings();
      if (settings.iosMirrorConfig.customUxPlayPath != null) {
        await ref.read(appSettingsProvider.notifier).setIosMirrorConfig(
              settings.iosMirrorConfig.copyWith(clearCustomUxPlayPath: true),
            );
      }
      await ref.read(iosEnvironmentProvider.notifier).refresh();
      return true;
    } catch (e) {
      state = UxPlayInstallState(
        stage: UxPlayInstallStage.failed,
        message: '',
        errorMessage: '$e',
      );
      return false;
    }
  }

  Future<bool> importOfflineZip(String zipPath) async {
    if (state.isBusy) return false;
    try {
      await ref.read(uxPlayRuntimeManagerProvider).importOfflineZip(
            zipPath,
            onProgress: (p) {
              state = UxPlayInstallState(
                stage: p.stage,
                message: p.message,
                fraction: p.fraction,
              );
            },
          );
      final settings =
          ref.read(appSettingsProvider).value ?? const AppSettings();
      if (settings.iosMirrorConfig.customUxPlayPath != null) {
        await ref.read(appSettingsProvider.notifier).setIosMirrorConfig(
              settings.iosMirrorConfig.copyWith(clearCustomUxPlayPath: true),
            );
      }
      await ref.read(iosEnvironmentProvider.notifier).refresh();
      return true;
    } catch (e) {
      state = UxPlayInstallState(
        stage: UxPlayInstallStage.failed,
        message: '',
        errorMessage: '$e',
      );
      return false;
    }
  }

  Future<bool> installViaHomebrew() async {
    if (state.isBusy) return false;
    try {
      await ref.read(uxPlayRuntimeManagerProvider).installViaHomebrew(
            onProgress: (p) {
              state = UxPlayInstallState(
                stage: p.stage,
                message: p.message,
                fraction: p.fraction,
              );
            },
          );
      await ref.read(iosEnvironmentProvider.notifier).refresh();
      return true;
    } catch (e) {
      state = UxPlayInstallState(
        stage: UxPlayInstallStage.failed,
        message: '',
        errorMessage: '$e',
      );
      return false;
    }
  }
}

final uxPlayInstallerProvider =
    NotifierProvider<UxPlayInstallerNotifier, UxPlayInstallState>(
  UxPlayInstallerNotifier.new,
);

/// Real-time registry of USB-attached Apple devices streamed directly from the
/// host `usbmuxd` daemon (`127.0.0.1:27015` on Windows / `/var/run/usbmuxd` on
/// macOS & Linux) with zero external CLI polling.
class IosUsbDevicesNotifier extends Notifier<Map<int, UsbmuxdDevice>> {
  StreamSubscription<UsbmuxdEvent>? _sub;
  Timer? _retryTimer;
  bool _disposed = false;

  @override
  Map<int, UsbmuxdDevice> build() {
    _disposed = false;
    ref.onDispose(() {
      _disposed = true;
      _retryTimer?.cancel();
      unawaited(_sub?.cancel());
    });
    _connect();
    return const <int, UsbmuxdDevice>{};
  }

  void reconnect() {
    _retryTimer?.cancel();
    unawaited(_sub?.cancel());
    _sub = null;
    _connect();
  }

  void _connect() {
    if (_disposed) return;
    _sub?.cancel();
    _sub = ref.read(usbmuxdClientProvider).watchDevices().listen(
      (event) {
        if (_disposed) return;
        if (event is UsbmuxdAttachedEvent) {
          state = Map<int, UsbmuxdDevice>.unmodifiable(<int, UsbmuxdDevice>{
            ...state,
            event.device.deviceId: event.device,
          });
        } else if (event is UsbmuxdDetachedEvent) {
          if (state.containsKey(event.deviceId)) {
            final next = Map<int, UsbmuxdDevice>.of(state)
              ..remove(event.deviceId);
            state = Map<int, UsbmuxdDevice>.unmodifiable(next);
          }
        }
      },
      onError: (_) {
        if (_disposed) return;
        if (state.isNotEmpty) state = const <int, UsbmuxdDevice>{};
        _scheduleRetry();
      },
      onDone: () {
        if (_disposed) return;
        if (state.isNotEmpty) state = const <int, UsbmuxdDevice>{};
        _scheduleRetry();
      },
    );
  }

  void _scheduleRetry() {
    _retryTimer?.cancel();
    _retryTimer = Timer(const Duration(seconds: 6), _connect);
  }
}

final iosUsbDevicesProvider =
    NotifierProvider<IosUsbDevicesNotifier, Map<int, UsbmuxdDevice>>(
  IosUsbDevicesNotifier.new,
);

/// Unified, decoupled list of discovered Apple devices (USB via `usbmuxd` +
/// live AirPlay 2 clients) ready to be rendered inside the main sidebar
/// alongside Android devices.
final managedIosDevicesProvider = Provider<List<ManagedIosDevice>>((ref) {
  final usbMap = ref.watch(iosUsbDevicesProvider);
  final airPlay = ref.watch(iosAirPlayProvider);

  final list = <ManagedIosDevice>[];

  // 1. Add all USB-attached iPhones / iPads discovered via pure-Dart usbmuxd.
  for (final usb in usbMap.values) {
    final isAirPlayActive = airPlay.status == AirPlayReceiverState.mirroring;
    final name = (isAirPlayActive && airPlay.connectedClientName != null)
        ? airPlay.connectedClientName!
        : usb.defaultDisplayName;
    final isPad = usb.looksLikeIpad || name.toLowerCase().contains('ipad');

    list.add(
      ManagedIosDevice(
        id: usb.udid,
        displayName: name,
        usbmuxDeviceId: usb.deviceId,
        udid: usb.udid,
        isPad: isPad,
        hasUsb: true,
        hasAirPlay: isAirPlayActive && usbMap.length == 1,
        streamResolution: isAirPlayActive ? airPlay.streamResolution : null,
      ),
    );
  }

  // 2. If an AirPlay session is active with no USB entry matching it,
  // expose it directly as a live wireless Apple device in the sidebar.
  if (list.isEmpty &&
      (airPlay.status == AirPlayReceiverState.mirroring ||
          airPlay.connectedClientName != null)) {
    final name = airPlay.connectedClientName ?? 'iPhone / iPad';
    final isPad = name.toLowerCase().contains('ipad');
    list.add(
      ManagedIosDevice(
        id: 'wireless_apple_device',
        displayName: name,
        isPad: isPad,
        hasUsb: false,
        hasAirPlay: true,
        streamResolution: airPlay.streamResolution,
      ),
    );
  }

  return List<ManagedIosDevice>.unmodifiable(list);
});

/// Probed local environment status for iOS / iPadOS (AirPlay + Bonjour + USB).
class IosEnvironmentNotifier extends AsyncNotifier<IosEnvironmentStatus> {
  @override
  Future<IosEnvironmentStatus> build() async {
    final customPath = await ref.watch(
      appSettingsProvider.selectAsync(
        (s) => s.iosMirrorConfig.customUxPlayPath,
      ),
    );
    return ref
        .read(iosRuntimeResolverProvider)
        .inspect(customUxPlayPath: customPath);
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    final customPath = ref
        .read(appSettingsProvider)
        .value
        ?.iosMirrorConfig
        .customUxPlayPath;
    state = await AsyncValue.guard(
      () => ref
          .read(iosRuntimeResolverProvider)
          .inspect(customUxPlayPath: customPath),
    );
  }
}

final iosEnvironmentProvider =
    AsyncNotifierProvider<IosEnvironmentNotifier, IosEnvironmentStatus>(
  IosEnvironmentNotifier.new,
);

/// Immutable state for the decoupled iOS / iPadOS AirPlay 2 receiver.
class IosAirPlayState {
  const IosAirPlayState({
    this.status = AirPlayReceiverState.stopped,
    this.pid,
    this.connectedClientName,
    this.activePin,
    this.streamResolution,
    this.errorMessage,
    this.logs = const <String>[],
  });

  final AirPlayReceiverState status;
  final int? pid;
  final String? connectedClientName;
  final String? activePin;
  final String? streamResolution;
  final String? errorMessage;
  final List<String> logs;

  bool get isActive =>
      status == AirPlayReceiverState.starting ||
      status == AirPlayReceiverState.listening ||
      status == AirPlayReceiverState.mirroring;

  IosAirPlayState copyWith({
    AirPlayReceiverState? status,
    int? pid,
    bool clearPid = false,
    String? connectedClientName,
    bool clearClient = false,
    String? activePin,
    bool clearPin = false,
    String? streamResolution,
    bool clearResolution = false,
    String? errorMessage,
    bool clearError = false,
    List<String>? logs,
  }) {
    return IosAirPlayState(
      status: status ?? this.status,
      pid: clearPid ? null : (pid ?? this.pid),
      connectedClientName: clearClient
          ? null
          : (connectedClientName ?? this.connectedClientName),
      activePin: clearPin ? null : (activePin ?? this.activePin),
      streamResolution: clearResolution
          ? null
          : (streamResolution ?? this.streamResolution),
      errorMessage:
          clearError ? null : (errorMessage ?? this.errorMessage),
      logs: logs ?? this.logs,
    );
  }
}

/// Manages the lifecycle of the decoupled AirPlay 2 receiver (`uxplay`).
class IosAirPlayNotifier extends Notifier<IosAirPlayState> {
  static const int _maxLogs = 250;
  final AirPlayReceiverDriver _driver = AirPlayReceiverDriver();
  bool _manualStop = false;

  @override
  IosAirPlayState build() {
    ref.onDispose(() {
      unawaited(_driver.stop());
    });
    return const IosAirPlayState();
  }

  void _appendLog(String line) {
    final next = List<String>.of(state.logs)..add(line);
    if (next.length > _maxLogs) {
      next.removeRange(0, next.length - _maxLogs);
    }
    state = state.copyWith(logs: List<String>.unmodifiable(next));
  }

  void clearLogs() {
    state = state.copyWith(logs: const <String>[]);
  }

  Future<void> startReceiver() async {
    final settings =
        ref.read(appSettingsProvider).value ?? const AppSettings();
    final config = settings.iosMirrorConfig;

    var env = ref.read(iosEnvironmentProvider).value;
    env ??= await ref
        .read(iosRuntimeResolverProvider)
        .inspect(customUxPlayPath: config.customUxPlayPath);

    if (!env.uxPlay.isAvailable) {
      state = state.copyWith(
        status: AirPlayReceiverState.error,
        errorMessage: 'uxplay executable not found. Configure path or install UxPlay.',
      );
      return;
    }

    _manualStop = false;
    final fixedPin = config.enablePin &&
            config.pinCode.replaceAll(RegExp(r'[^0-9]'), '').length == 4
        ? config.pinCode.replaceAll(RegExp(r'[^0-9]'), '')
        : null;

    state = IosAirPlayState(
      status: AirPlayReceiverState.starting,
      activePin: fixedPin,
      logs: state.logs,
    );

    try {
      await _driver.start(
        executablePath: env.uxPlay.executablePath!,
        config: config,
        onLog: _appendLog,
        onParsedUpdate: (update) {
          var next = state;
          if (update.nextState != null) {
            next = next.copyWith(status: update.nextState, clearError: true);
          }
          if (update.clearClient) {
            next = next.copyWith(clearClient: true, clearResolution: true);
          }
          if (update.clientName != null) {
            next = next.copyWith(connectedClientName: update.clientName);
          }
          if (update.activePin != null) {
            next = next.copyWith(activePin: update.activePin);
          }
          if (update.resolutionLabel != null) {
            next = next.copyWith(streamResolution: update.resolutionLabel);
          }
          state = next;
        },
        onExit: (code) {
          final wasManual = _manualStop;
          _manualStop = false;
          _appendLog('[airplay] exited (code=$code)');
          state = state.copyWith(
            status: (wasManual || code == 0)
                ? AirPlayReceiverState.stopped
                : AirPlayReceiverState.error,
            clearPid: true,
            clearClient: true,
            clearResolution: true,
            errorMessage: (wasManual || code == 0)
                ? null
                : 'uxplay exited unexpectedly (exitCode=$code)',
            clearError: wasManual || code == 0,
          );
        },
      );

      // If process is still alive after startup settle, mark as listening unless
      // log parser already promoted it to mirroring.
      if (_driver.isRunning && state.status == AirPlayReceiverState.starting) {
        state = state.copyWith(
          status: AirPlayReceiverState.listening,
          pid: _driver.pid,
          clearError: true,
        );
      } else if (_driver.isRunning) {
        state = state.copyWith(pid: _driver.pid);
      }
    } catch (e) {
      _appendLog('[airplay] launch failed: $e');
      state = state.copyWith(
        status: AirPlayReceiverState.error,
        clearPid: true,
        errorMessage: '$e',
      );
    }
  }

  Future<void> stopReceiver() async {
    _manualStop = true;
    await _driver.stop();
    state = state.copyWith(
      status: AirPlayReceiverState.stopped,
      clearPid: true,
      clearClient: true,
      clearPin: true,
      clearResolution: true,
      clearError: true,
    );
  }
}

final iosAirPlayProvider =
    NotifierProvider<IosAirPlayNotifier, IosAirPlayState>(
  IosAirPlayNotifier.new,
);
