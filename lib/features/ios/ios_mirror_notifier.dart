import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../../app/providers.dart';
import '../../core/ios/airplay_receiver_driver.dart';
import '../../core/ios/ios_runtime_resolver.dart';
import '../../core/ios/ios_usb_forwarder.dart';
import '../../core/ios/wda_control_client.dart';
import '../../core/storage/app_data_paths.dart';
import '../../core/storage/app_settings_store.dart';

/// Stateless runtime resolver for iOS / iPadOS dependencies.
final iosRuntimeResolverProvider = Provider<IosRuntimeResolver>((ref) {
  return const IosRuntimeResolver();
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

/// Connection states for the decoupled iOS / iPadOS WDA control session.
enum IosWdaStatus {
  disconnected,
  connecting,
  connected,
  error,
}

/// Active video transport powering the interactive WDA control canvas.
enum IosPreviewTransport {
  none,
  mjpeg,
  screenshotPoll,
}

/// Immutable state for the decoupled iOS / iPadOS WDA control bridge.
class IosWdaState {
  const IosWdaState({
    this.status = IosWdaStatus.disconnected,
    this.deviceInfo,
    this.previewTransport = IosPreviewTransport.none,
    this.latestFrameBytes,
    this.frameSequence = 0,
    this.usbForwarded = false,
    this.busyAction = false,
    this.errorMessage,
    this.lastSavedScreenshotPath,
  });

  final IosWdaStatus status;
  final WdaDeviceInfo? deviceInfo;
  final IosPreviewTransport previewTransport;
  final Uint8List? latestFrameBytes;
  final int frameSequence;
  final bool usbForwarded;
  final bool busyAction;
  final String? errorMessage;
  final String? lastSavedScreenshotPath;

  bool get isConnected =>
      status == IosWdaStatus.connected && deviceInfo != null;

  IosWdaState copyWith({
    IosWdaStatus? status,
    WdaDeviceInfo? deviceInfo,
    bool clearDeviceInfo = false,
    IosPreviewTransport? previewTransport,
    Uint8List? latestFrameBytes,
    bool clearFrame = false,
    int? frameSequence,
    bool? usbForwarded,
    bool? busyAction,
    String? errorMessage,
    bool clearError = false,
    String? lastSavedScreenshotPath,
  }) {
    return IosWdaState(
      status: status ?? this.status,
      deviceInfo: clearDeviceInfo ? null : (deviceInfo ?? this.deviceInfo),
      previewTransport: previewTransport ?? this.previewTransport,
      latestFrameBytes:
          clearFrame ? null : (latestFrameBytes ?? this.latestFrameBytes),
      frameSequence: frameSequence ?? this.frameSequence,
      usbForwarded: usbForwarded ?? this.usbForwarded,
      busyAction: busyAction ?? this.busyAction,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      lastSavedScreenshotPath:
          lastSavedScreenshotPath ?? this.lastSavedScreenshotPath,
    );
  }
}

/// Manages pure-software W3C WebDriverAgent control + live interactive preview
/// frames for iOS & iPadOS, with optional automatic USB port forwarding.
class IosWdaControllerNotifier extends Notifier<IosWdaState> {
  final WdaControlClient _client = WdaControlClient();
  final IosUsbForwarder _usbForwarder = IosUsbForwarder();
  StreamSubscription<Uint8List>? _mjpegSub;
  Timer? _pollTimer;
  bool _pollInFlight = false;

  @override
  IosWdaState build() {
    ref.onDispose(() {
      unawaited(_stopStreamsAndForwarder());
      _client.close();
    });
    return const IosWdaState();
  }

  Future<void> _stopStreamsAndForwarder() async {
    _pollTimer?.cancel();
    _pollTimer = null;
    _pollInFlight = false;
    await _mjpegSub?.cancel();
    _mjpegSub = null;
    await _usbForwarder.stopAll();
  }

  Future<void> connect({String? selectedUdid}) async {
    final settings =
        ref.read(appSettingsProvider).value ?? const AppSettings();
    final config = settings.iosMirrorConfig;

    await _stopStreamsAndForwarder();
    state = state.copyWith(
      status: IosWdaStatus.connecting,
      clearError: true,
      clearFrame: true,
      usbForwarded: false,
      previewTransport: IosPreviewTransport.none,
    );

    var usbForwarded = false;
    try {
      final baseUrl = config.normalizedWdaEndpoint;
      final mjpegUrl = config.resolvedMjpegUrl;
      final uri = Uri.tryParse(baseUrl);
      final isLoopback = uri != null &&
          (uri.host == '127.0.0.1' ||
              uri.host == 'localhost' ||
              uri.host == '::1');

      if (config.autoForwardUsb && isLoopback) {
        final env = ref.read(iosEnvironmentProvider).value ??
            await ref
                .read(iosRuntimeResolverProvider)
                .inspect(customUxPlayPath: config.customUxPlayPath);
        if (env.usbForwarder.isAvailable && env.usbForwarderKind != null) {
          final controlPort = uri.hasPort ? uri.port : 8100;
          await _usbForwarder.startForwarding(
            executablePath: env.usbForwarder.executablePath!,
            kind: env.usbForwarderKind!,
            controlPort: controlPort,
            mjpegPort: config.wdaMjpegPort,
            udid: selectedUdid,
          );
          usbForwarded = true;
        }
      }

      final info = await _client.connect(
        baseUrl: baseUrl,
        mjpegUrl: mjpegUrl,
      );

      state = state.copyWith(
        status: IosWdaStatus.connected,
        deviceInfo: info,
        usbForwarded: usbForwarded,
        clearError: true,
      );

      _startPreviewStream(info);
    } catch (e) {
      await _usbForwarder.stopAll();
      state = state.copyWith(
        status: IosWdaStatus.error,
        clearDeviceInfo: true,
        usbForwarded: false,
        previewTransport: IosPreviewTransport.none,
        errorMessage: '$e',
      );
    }
  }

  void _startPreviewStream(WdaDeviceInfo info) {
    _mjpegSub?.cancel();
    _pollTimer?.cancel();

    var receivedMjpegFrame = false;
    state = state.copyWith(previewTransport: IosPreviewTransport.mjpeg);

    _mjpegSub = _client.streamMjpegFrames(info.mjpegUrl).listen(
      (frame) {
        receivedMjpegFrame = true;
        state = state.copyWith(
          previewTransport: IosPreviewTransport.mjpeg,
          latestFrameBytes: frame,
          frameSequence: state.frameSequence + 1,
        );
      },
      onError: (_) {
        if (state.isConnected) {
          _startScreenshotPolling(info);
        }
      },
      onDone: () {
        if (state.isConnected && !receivedMjpegFrame) {
          _startScreenshotPolling(info);
        }
      },
      cancelOnError: true,
    );

    // If MJPEG does not produce a frame within 2.5s, fall back seamlessly to
    // WDA /screenshot polling so control canvas always shows a live picture.
    Timer(const Duration(milliseconds: 2500), () {
      if (state.isConnected && !receivedMjpegFrame && _pollTimer == null) {
        unawaited(_mjpegSub?.cancel());
        _mjpegSub = null;
        _startScreenshotPolling(info);
      }
    });
  }

  void _startScreenshotPolling(WdaDeviceInfo info) {
    _pollTimer?.cancel();
    state = state.copyWith(
      previewTransport: IosPreviewTransport.screenshotPoll,
    );
    Future<void> tick() async {
      if (!state.isConnected || _pollInFlight) return;
      _pollInFlight = true;
      try {
        final png = await _client.captureScreenshotPng(info);
        if (!state.isConnected) return;
        state = state.copyWith(
          latestFrameBytes: png,
          frameSequence: state.frameSequence + 1,
        );
      } catch (_) {
        // Ignore transient single-frame screenshot failure.
      } finally {
        _pollInFlight = false;
      }
    }

    unawaited(tick());
    _pollTimer = Timer.periodic(
      const Duration(milliseconds: 650),
      (_) => unawaited(tick()),
    );
  }

  Future<void> disconnect() async {
    await _stopStreamsAndForwarder();
    state = const IosWdaState();
  }

  Future<void> refreshGeometry() async {
    final info = state.deviceInfo;
    if (info == null) return;
    try {
      final (w, h) = await _client.getWindowSize(info.baseUrl, info.sessionId);
      final ori = await _client.getOrientation(info.baseUrl, info.sessionId);
      state = state.copyWith(
        deviceInfo: info.copyWith(
          screenWidth: w,
          screenHeight: h,
          orientation: ori,
        ),
        clearError: true,
      );
    } catch (e) {
      state = state.copyWith(errorMessage: '$e');
    }
  }

  Future<void> _runControl(Future<void> Function(WdaDeviceInfo info) op) async {
    final info = state.deviceInfo;
    if (info == null) return;
    try {
      await op(info);
    } catch (e) {
      state = state.copyWith(errorMessage: '$e');
    }
  }

  Future<void> tap(double x, double y) =>
      _runControl((info) => _client.tap(info, x, y));

  Future<void> longPress(double x, double y) =>
      _runControl((info) => _client.longPress(info, x, y));

  Future<void> swipe({
    required double fromX,
    required double fromY,
    required double toX,
    required double toY,
    int durationMs = 260,
  }) =>
      _runControl(
        (info) => _client.swipe(
          info,
          fromX: fromX,
          fromY: fromY,
          toX: toX,
          toY: toY,
          durationMs: durationMs,
        ),
      );

  Future<void> scrollAt(double x, double y, double scrollDeltaY) {
    final info = state.deviceInfo;
    if (info == null) return Future<void>.value();
    final step = (info.screenHeight * 0.22).clamp(90.0, 260.0);
    final dir = scrollDeltaY > 0 ? -1.0 : 1.0;
    final targetY = (y + dir * step).clamp(12.0, info.screenHeight - 12.0);
    return swipe(
      fromX: x,
      fromY: y,
      toX: x,
      toY: targetY,
      durationMs: 220,
    );
  }

  Future<void> typeText(String text) =>
      _runControl((info) => _client.typeText(info, text));

  Future<void> pressHome() => _runControl(_client.pressHome);

  Future<void> lockDevice() => _runControl(_client.lock);

  Future<void> unlockDevice() => _runControl(_client.unlock);

  Future<void> volumeUp() =>
      _runControl((info) => _client.pressButton(info, 'volumeUp'));

  Future<void> volumeDown() =>
      _runControl((info) => _client.pressButton(info, 'volumeDown'));

  Future<Directory> _resolveIosCaptureDir(String? customDir) async {
    final trimmed = customDir?.trim();
    if (trimmed != null && trimmed.isNotEmpty) {
      final dir = Directory(trimmed);
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }
      return dir;
    }
    final home = Platform.environment['USERPROFILE'] ??
        Platform.environment['HOME'] ??
        '';
    if (home.isNotEmpty) {
      final desktop = Directory(p.join(home, 'Desktop'));
      if (await desktop.exists()) {
        return desktop;
      }
    }
    return AppDataPaths.resolveAppDataDir();
  }

  Future<String?> saveScreenshot() async {
    final info = state.deviceInfo;
    if (info == null) return null;
    state = state.copyWith(busyAction: true, clearError: true);
    try {
      final png = await _client.captureScreenshotPng(info);
      final settings =
          ref.read(appSettingsProvider).value ?? const AppSettings();
      final outDir = await _resolveIosCaptureDir(settings.captureSaveDir);
      final now = DateTime.now();
      String pad(int n) => n.toString().padLeft(2, '0');
      final stamp =
          '${now.year}${pad(now.month)}${pad(now.day)}_${pad(now.hour)}${pad(now.minute)}${pad(now.second)}';
      final filePath = p.join(outDir.path, 'ios_screenshot_$stamp.png');
      await File(filePath).writeAsBytes(png, flush: true);

      if (settings.copyScreenshotToClipboard) {
        unawaited(
          ref
              .read(mirrorOverlayBridgeProvider)
              .copyImageToClipboard(filePath)
              .catchError((_) => false),
        );
      }

      state = state.copyWith(
        busyAction: false,
        lastSavedScreenshotPath: filePath,
      );
      return filePath;
    } catch (e) {
      state = state.copyWith(busyAction: false, errorMessage: '$e');
      return null;
    }
  }
}

final iosWdaControllerProvider =
    NotifierProvider<IosWdaControllerNotifier, IosWdaState>(
  IosWdaControllerNotifier.new,
);
