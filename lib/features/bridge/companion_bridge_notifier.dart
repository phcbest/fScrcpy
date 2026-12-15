import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/adb/device_shortcuts_service.dart';
import '../../core/adb/models/adb_device.dart';
import '../../core/bridge/companion_bridge_models.dart';
import '../../core/bridge/companion_bridge_server.dart';
import '../../core/storage/app_settings_store.dart';

/// Immutable UI snapshot of the local IDE Companion Bridge.
class CompanionBridgeState {
  const CompanionBridgeState({
    this.isListening = false,
    this.port,
    this.clients = const <IdeClientSnapshot>[],
    this.lastEventSummary,
    this.lastEventSeq = 0,
  });

  final bool isListening;
  final int? port;
  final List<IdeClientSnapshot> clients;
  final String? lastEventSummary;
  final int lastEventSeq;

  bool get isIdeConnected => clients.isNotEmpty;

  IdeClientSnapshot? get primaryClient {
    for (final c in clients) {
      if (c.projects.any((p) => p.focused)) return c;
    }
    return clients.isNotEmpty ? clients.last : null;
  }

  IdeProjectInfo? get focusedProject => primaryClient?.focusedProject;

  String? get studioAdbPath {
    for (final c in clients) {
      if (c.adbPath != null && c.adbPath!.isNotEmpty) {
        return c.adbPath;
      }
    }
    return null;
  }

  List<IdeProjectInfo> get allProjects => [
        for (final c in clients) ...c.projects,
      ];

  /// Finds the open Android Studio project matching [packageName], falling back
  /// to the currently focused project.
  IdeProjectInfo? matchProjectForPackage(String? packageName) {
    final pkg = packageName?.trim();
    if (pkg != null && pkg.isNotEmpty) {
      for (final p in allProjects) {
        if (p.applicationIds.contains(pkg)) {
          return p;
        }
      }
    }
    return focusedProject;
  }

  CompanionBridgeState copyWith({
    bool? isListening,
    int? port,
    List<IdeClientSnapshot>? clients,
    String? lastEventSummary,
    int? lastEventSeq,
  }) {
    return CompanionBridgeState(
      isListening: isListening ?? this.isListening,
      port: port ?? this.port,
      clients: clients ?? this.clients,
      lastEventSummary: lastEventSummary ?? this.lastEventSummary,
      lastEventSeq: lastEventSeq ?? this.lastEventSeq,
    );
  }
}

/// Hosts the local loopback JSON-RPC bridge server and dispatches bidirectional
/// actions between Android Studio and fScrcpy.
class CompanionBridgeNotifier extends Notifier<CompanionBridgeState> {
  CompanionBridgeServer? _server;
  bool _started = false;

  @override
  CompanionBridgeState build() {
    ref.onDispose(() {
      unawaited(stop());
    });
    Future<void>.microtask(_ensureStarted);
    return const CompanionBridgeState();
  }

  Future<void> _ensureStarted() async {
    if (_started) return;
    _started = true;
    final server = CompanionBridgeServer(
      onIncomingRpc: _handleIncomingRpc,
      onClientsChanged: (clients) {
        state = state.copyWith(clients: clients);
      },
    );
    _server = server;
    try {
      final info = await server.start();
      state = state.copyWith(
        isListening: true,
        port: info.port,
      );
    } catch (_) {
      _started = false;
      state = state.copyWith(isListening: false);
    }
  }

  Future<void> stop() async {
    final srv = _server;
    _server = null;
    _started = false;
    if (srv != null) {
      await srv.stop();
    }
  }

  ManagedDevice? _resolveTargetDevice(String? requestedSerial) {
    final registry = ref.read(deviceRegistryProvider);
    final req = requestedSerial?.trim();
    if (req != null && req.isNotEmpty) {
      for (final d in registry.devices) {
        if (d.serial == req && d.state.isReady) {
          return d;
        }
      }
    }
    final selected = registry.selectedDevice;
    if (selected != null && selected.state.isReady) {
      return selected;
    }
    for (final d in registry.devices) {
      if (d.state.isReady) return d;
    }
    return null;
  }

  void _emitEventSummary(String summary) {
    state = state.copyWith(
      lastEventSummary: summary,
      lastEventSeq: state.lastEventSeq + 1,
    );
  }

  Future<Map<String, dynamic>> _handleIncomingRpc(
    String clientId,
    String method,
    Map<String, dynamic> params,
  ) async {
    switch (method) {
      case 'fscrcpy.getDevices':
        final registry = ref.read(deviceRegistryProvider);
        final activeSerials = ref
            .read(mirrorSessionsProvider)
            .values
            .where((s) => s.isActive)
            .map((s) => s.deviceSerial)
            .toSet();
        return <String, dynamic>{
          'devices': [
            for (final d in registry.devices)
              <String, dynamic>{
                'serial': d.serial,
                'deviceUid': d.deviceUid,
                'displayName': d.displayName,
                'ready': d.state.isReady,
                'mirroring': activeSerials.contains(d.serial),
                'selected': registry.selectedDevice?.serial == d.serial,
              },
          ],
        };

      case 'fscrcpy.focusMainWindow':
        await ref.read(mirrorOverlayBridgeProvider).restoreFromTray();
        return <String, dynamic>{'ok': true};

      case 'fscrcpy.launchMirror':
        final serial = params['serial']?.toString();
        final device = _resolveTargetDevice(serial);
        if (device == null) {
          throw StateError('No online Android device connected in fScrcpy.');
        }
        ref.read(deviceRegistryProvider.notifier).selectDevice(device.serial);
        final mirrorNotifier = ref.read(mirrorSessionsProvider.notifier);
        final active = mirrorNotifier.activeSessionForSerial(device.serial);
        if (active != null) {
          // Bring existing mirroring window to front cleanly by focusing or notifying.
          await ref.read(mirrorOverlayBridgeProvider).showSessionToast(
                sessionId: active.sessionId,
                message: 'Android Studio -> ${device.displayName}',
              );
          _emitEventSummary('AS 唤起投屏窗口：${device.displayName}');
          return <String, dynamic>{
            'ok': true,
            'alreadyRunning': true,
            'serial': device.serial,
            'sessionId': active.sessionId,
          };
        }

        final settings =
            ref.read(appSettingsProvider).value ?? const AppSettings();
        final cfg = settings.mirrorConfigFor(device.deviceUid);
        final sessionId = await mirrorNotifier.startMirroring(device, cfg);
        _emitEventSummary('AS 已启动独立高帧投屏：${device.displayName}');
        return <String, dynamic>{
          'ok': true,
          'alreadyRunning': false,
          'serial': device.serial,
          'sessionId': sessionId,
        };

      case 'fscrcpy.openDeepLink':
        final uri = params['uri']?.toString().trim() ?? '';
        if (uri.isEmpty) {
          throw ArgumentError('Missing required parameter: uri');
        }
        final device = _resolveTargetDevice(params['serial']?.toString());
        if (device == null) {
          throw StateError('No online Android device connected in fScrcpy.');
        }
        final out = await ref
            .read(deviceShortcutsServiceProvider)
            .launchDeepLink(device.serial, uri);
        await ref.read(appSettingsProvider.notifier).recordRecentDeepLink(uri);
        _emitEventSummary('AS 发射 DeepLink：$uri');
        return <String, dynamic>{
          'ok': true,
          'serial': device.serial,
          'output': out.trim(),
        };

      case 'fscrcpy.launchActivity':
        final pkg = params['packageName']?.toString().trim() ?? '';
        final act = params['activityName']?.toString().trim() ?? '';
        if (pkg.isEmpty || act.isEmpty) {
          throw ArgumentError('packageName and activityName are required.');
        }
        final device = _resolveTargetDevice(params['serial']?.toString());
        if (device == null) {
          throw StateError('No online Android device connected in fScrcpy.');
        }
        final component = '$pkg/$act';
        final out = await ref
            .read(deviceShortcutsServiceProvider)
            .runShellCommand(
              device.serial,
              'am start -W -n ${DeviceShortcutsService.shellSingleQuote(component)}',
            );
        _emitEventSummary('AS 拉起页面：$component');
        return <String, dynamic>{
          'ok': true,
          'serial': device.serial,
          'component': component,
          'output': out.trim(),
        };

      case 'fscrcpy.installApk':
        final rawPaths = params['apkPaths'];
        final paths = <String>[];
        if (rawPaths is List) {
          for (final item in rawPaths) {
            final s = item?.toString().trim();
            if (s != null && s.isNotEmpty) paths.add(s);
          }
        }
        if (paths.isEmpty) {
          throw ArgumentError('apkPaths cannot be empty.');
        }
        final installAll = params['installAllDevices'] == true;
        final registry = ref.read(deviceRegistryProvider);
        final targets = installAll
            ? registry.devices.where((d) => d.state.isReady).toList()
            : <ManagedDevice>[
                ?_resolveTargetDevice(params['serial']?.toString()),
              ];
        if (targets.isEmpty) {
          throw StateError('No online Android device connected in fScrcpy.');
        }
        final appsService = ref.read(deviceAppsServiceProvider);
        final installed = <String>[];
        for (final target in targets) {
          await appsService.installApks(target.serial, paths);
          installed.add(target.displayName);
        }
        _emitEventSummary('AS 已推送安装 APK 到 ${installed.join("、")}');
        return <String, dynamic>{
          'ok': true,
          'installedDevices': installed,
        };

      default:
        throw UnsupportedError('Unsupported bridge method: $method');
    }
  }

  /// Requests Android Studio to jump to [className] / [fileName] at [lineNumber]
  /// using IntelliJ PSI across all open project windows.
  Future<IdeRpcActionResult> openSymbolInIde({
    String? className,
    String? fileName,
    int? lineNumber,
    String? packageName,
  }) async {
    final server = _server;
    if (server == null || !state.isIdeConnected) {
      return const IdeRpcActionResult(
        ok: false,
        message: 'Android Studio Companion 插件未连接',
      );
    }
    try {
      final res = await server.sendRequestToIde(
        'ide.openSymbol',
        <String, dynamic>{
          if (className != null && className.isNotEmpty) 'className': className,
          if (fileName != null && fileName.isNotEmpty) 'fileName': fileName,
          if (lineNumber != null && lineNumber > 0) 'lineNumber': lineNumber,
          if (packageName != null && packageName.isNotEmpty)
            'packageName': packageName,
        },
        preferredPackageName: packageName,
      );
      return IdeRpcActionResult(
        ok: res['ok'] == true,
        message: res['message']?.toString(),
        projectName: res['projectName']?.toString(),
        filePath: res['filePath']?.toString(),
        lineNumber: res['lineNumber'] is int ? res['lineNumber'] as int : null,
        data: res,
      );
    } catch (e) {
      return IdeRpcActionResult(ok: false, message: e.toString());
    }
  }

  /// Requests Android Studio to attach its debugger to [packageName] on [serial].
  Future<IdeRpcActionResult> attachDebuggerInIde({
    required String serial,
    required String packageName,
  }) async {
    final server = _server;
    if (server == null || !state.isIdeConnected) {
      return const IdeRpcActionResult(
        ok: false,
        message: 'Android Studio Companion 插件未连接',
      );
    }
    try {
      final res = await server.sendRequestToIde(
        'ide.attachDebugger',
        <String, dynamic>{
          'serial': serial,
          'packageName': packageName,
        },
        preferredPackageName: packageName,
        timeout: const Duration(seconds: 10),
      );
      return IdeRpcActionResult(
        ok: res['ok'] == true,
        message: res['message']?.toString(),
        projectName: res['projectName']?.toString(),
        data: res,
      );
    } catch (e) {
      return IdeRpcActionResult(ok: false, message: e.toString());
    }
  }
}
