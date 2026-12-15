import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';

/// Action emitted when the user clicks a button on the native right-side toolbar.
class MirrorToolbarActionEvent {
  const MirrorToolbarActionEvent({
    required this.sessionId,
    required this.action,
  });

  final String sessionId;
  final String action;
}

/// Event emitted when files or APKs are dropped directly onto a scrcpy window.
class MirrorFilesDroppedEvent {
  const MirrorFilesDroppedEvent({
    required this.sessionId,
    required this.paths,
  });

  final String sessionId;
  final List<String> paths;
}

/// Event emitted when a Windows-managed recording process exits.
class RecordingProcessExitEvent {
  const RecordingProcessExitEvent({
    required this.recordId,
    required this.exitCode,
    required this.stopRequested,
    required this.output,
  });

  final String recordId;
  final int exitCode;
  final bool stopRequested;
  final String output;
}

/// Bridges Dart mirroring sessions with the native Windows Win32 companion
/// toolbar, system tray, clipboard image writer, and graceful recording runner
/// (`fscrcpy/mirror_overlay`).
class MirrorOverlayBridge {
  MirrorOverlayBridge() {
    _channel.setMethodCallHandler(_handleNativeCall);
  }

  static const MethodChannel _channel = MethodChannel('fscrcpy/mirror_overlay');

  final StreamController<MirrorToolbarActionEvent> _actionController =
      StreamController<MirrorToolbarActionEvent>.broadcast();
  final StreamController<MirrorFilesDroppedEvent> _fileDropController =
      StreamController<MirrorFilesDroppedEvent>.broadcast();
  final StreamController<void> _trayExitController =
      StreamController<void>.broadcast();
  final StreamController<RecordingProcessExitEvent> _recordExitController =
      StreamController<RecordingProcessExitEvent>.broadcast();

  Stream<MirrorToolbarActionEvent> get actions => _actionController.stream;
  Stream<MirrorFilesDroppedEvent> get fileDrops => _fileDropController.stream;
  Stream<void> get trayExitRequests => _trayExitController.stream;
  Stream<RecordingProcessExitEvent> get recordingExits =>
      _recordExitController.stream;

  bool get isSupported => Platform.isWindows;

  Future<void> attachSession({
    required String sessionId,
    required int pid,
    required bool alwaysOnTop,
    required bool isDark,
    required bool showToolbar,
    bool isRecording = false,
    bool isScreenOff = false,
    bool autoHideOnTopEdge = true,
  }) async {
    if (!isSupported) return;
    try {
      await _channel.invokeMethod<void>('attachSession', <String, Object>{
        'sessionId': sessionId,
        'pid': pid,
        'alwaysOnTop': alwaysOnTop,
        'isDark': isDark,
        'showToolbar': showToolbar,
        'isRecording': isRecording,
        'isScreenOff': isScreenOff,
        'autoHideOnTopEdge': autoHideOnTopEdge,
      });
    } on MissingPluginException {
      // Safe no-op during headless unit/widget tests.
    } catch (_) {}
  }

  Future<void> detachSession(String sessionId) async {
    if (!isSupported) return;
    try {
      await _channel.invokeMethod<void>('detachSession', <String, Object>{
        'sessionId': sessionId,
      });
    } on MissingPluginException {
      // Safe no-op during tests.
    } catch (_) {}
  }

  Future<void> detachAll() async {
    if (!isSupported) return;
    try {
      await _channel.invokeMethod<void>('detachAll');
    } on MissingPluginException {
      // Safe no-op during tests.
    } catch (_) {}
  }

  Future<void> setTheme({required bool isDark, int? bgColorArgb}) async {
    if (!isSupported) return;
    try {
      await _channel.invokeMethod<void>('setTheme', <String, Object>{
        'isDark': isDark,
        'bgColor': ?bgColorArgb,
      });
    } on MissingPluginException {
      // Safe no-op during tests.
    } catch (_) {}
  }

  /// Signals the native host window that Flutter's first themed frame has been
  /// presented, allowing the window to reveal cleanly with matching chrome.
  Future<void> notifyFirstFrameReady({
    required bool isDark,
    required int bgColorArgb,
  }) async {
    if (!isSupported) return;
    try {
      await _channel.invokeMethod<void>(
        'notifyFirstFrameReady',
        <String, Object>{
          'isDark': isDark,
          'bgColor': bgColorArgb,
        },
      );
    } on MissingPluginException {
      // Safe no-op during tests.
    } catch (_) {}
  }

  Future<void> setLocale({required bool isEn}) async {
    if (!isSupported) return;
    try {
      await _channel.invokeMethod<void>('setLocale', <String, Object>{
        'isEn': isEn,
      });
    } on MissingPluginException {
      // Safe no-op during tests.
    } catch (_) {}
  }

  Future<void> setRecordingState({
    required String sessionId,
    required bool isRecording,
    String duration = '',
  }) async {
    if (!isSupported) return;
    try {
      await _channel.invokeMethod<void>('setRecordingState', <String, Object>{
        'sessionId': sessionId,
        'isRecording': isRecording,
        'duration': duration,
      });
    } on MissingPluginException {
      // Safe no-op during tests.
    } catch (_) {}
  }

  /// Displays a lightweight HUD toast near the mirroring window.
  ///
  /// When [persistent] is true the toast stays visible until replaced by a
  /// non-persistent completion/error toast. Set [progress] in `0.0..1.0` for a
  /// determinate progress bar, or leave it `null` with `persistent: true` for
  /// an animated indeterminate progress bar (e.g. during `adb install`).
  Future<void> showSessionToast({
    required String sessionId,
    required String message,
    bool isError = false,
    bool persistent = false,
    double? progress,
  }) async {
    if (!isSupported) return;
    try {
      await _channel.invokeMethod<void>('showSessionToast', <String, Object>{
        'sessionId': sessionId,
        'message': message,
        'isError': isError,
        'persistent': persistent,
        'progress': progress ?? -1.0,
      });
    } on MissingPluginException {
      // Safe no-op during tests.
    } catch (_) {}
  }

  /// Restores (un-minimizes / undocks) and brings an active mirroring window to
  /// the foreground on Windows.
  Future<bool> focusSession(String sessionId) async {
    if (!isSupported) return false;
    try {
      final focused = await _channel.invokeMethod<bool>(
        'focusSession',
        <String, Object>{'sessionId': sessionId},
      );
      return focused ?? false;
    } on MissingPluginException {
      return false;
    } catch (_) {
      return false;
    }
  }

  /// Arranges all active mirroring windows side by side without overlap.
  Future<int> tileActiveWindows() async {
    if (!isSupported) return 0;
    try {
      final count = await _channel.invokeMethod<int>('tileActiveWindows');
      return count ?? 0;
    } on MissingPluginException {
      return 0;
    } catch (_) {
      return 0;
    }
  }

  Future<void> setAutoHideTopEdge({
    required String sessionId,
    required bool enabled,
  }) async {
    if (!isSupported) return;
    try {
      await _channel.invokeMethod<void>('setAutoHideTopEdge', <String, Object>{
        'sessionId': sessionId,
        'enabled': enabled,
      });
    } on MissingPluginException {
      // Safe no-op during tests.
    } catch (_) {}
  }

  Future<void> toggleScreenOff({required String sessionId}) async {
    if (!isSupported) return;
    try {
      await _channel.invokeMethod<void>('toggleScreenOff', <String, Object>{
        'sessionId': sessionId,
      });
    } on MissingPluginException {
      // Safe no-op during tests.
    } catch (_) {}
  }

  /// Triggers the native shutter flash over the scrcpy window and animates the
  /// screenshot toolbar button (`phase`: `'start'`, `'success'`, `'error'`, `'idle'`).
  Future<void> triggerScreenshotFeedback({
    required String sessionId,
    required String phase,
  }) async {
    if (!isSupported) return;
    try {
      await _channel.invokeMethod<void>(
        'triggerScreenshotFeedback',
        <String, Object>{
          'sessionId': sessionId,
          'phase': phase,
        },
      );
    } on MissingPluginException {
      // Safe no-op during tests.
    } catch (_) {}
  }

  /// Copies a local PNG image file to the Windows system clipboard as both
  /// `CF_DIB` and raw `PNG` format.
  Future<bool> copyImageToClipboard(String imagePath) async {
    if (!isSupported) return false;
    try {
      final result = await _channel.invokeMethod<bool>(
        'copyImageToClipboard',
        <String, Object>{'path': imagePath},
      );
      return result ?? false;
    } on MissingPluginException {
      return false;
    } catch (_) {
      return false;
    }
  }

  /// Launches a headless recording process in its own hidden Windows console
  /// process group so `stopRecordingProcess` can send `CTRL_C_EVENT` cleanly.
  Future<int?> startRecordingProcess({
    required String recordId,
    required String executable,
    required List<String> args,
    required String workingDir,
    String? adbPath,
    String? adbServerHost,
    int? adbServerPort,
  }) async {
    if (!isSupported) return null;
    final pid = await _channel.invokeMethod<int>(
      'startRecordingProcess',
      <String, Object>{
        'recordId': recordId,
        'executable': executable,
        'args': args,
        'workingDir': workingDir,
        'adbPath': adbPath ?? '',
        'adbServerHost': adbServerHost ?? '',
        'adbServerPort': adbServerPort ?? 0,
      },
    );
    return pid;
  }

  /// Sends a graceful `CTRL_C_EVENT` to a Windows-managed recording process
  /// so FFmpeg/scrcpy flushes the MP4 trailer cleanly.
  Future<bool> stopRecordingProcess(String recordId) async {
    if (!isSupported) return false;
    try {
      final ok = await _channel.invokeMethod<bool>(
        'stopRecordingProcess',
        <String, Object>{'recordId': recordId},
      );
      return ok ?? false;
    } on MissingPluginException {
      return false;
    } catch (_) {
      return false;
    }
  }

  /// Hides the main window from taskbar and shows a Windows system tray icon.
  Future<bool> minimizeToTray() async {
    if (!isSupported) return false;
    try {
      await _channel.invokeMethod<void>('minimizeToTray');
      return true;
    } on MissingPluginException {
      return false;
    } catch (_) {
      return false;
    }
  }

  Future<void> restoreFromTray() async {
    if (!isSupported) return;
    try {
      await _channel.invokeMethod<void>('restoreFromTray');
    } on MissingPluginException {
      // Safe no-op during tests.
    } catch (_) {}
  }

  Future<void> forceExitApp() async {
    if (!isSupported) return;
    try {
      await _channel.invokeMethod<void>('forceExitApp');
    } on MissingPluginException {
      // Safe no-op during tests.
    } catch (_) {}
  }

  Future<void> _handleNativeCall(MethodCall call) async {
    if (call.method == 'onTrayExitRequested') {
      if (!_trayExitController.isClosed) {
        _trayExitController.add(null);
      }
      return;
    }
    if (call.method == 'onRecordingProcessExited' && call.arguments is Map) {
      final map = call.arguments as Map;
      final recordId = map['recordId']?.toString();
      if (recordId != null && !_recordExitController.isClosed) {
        final rawCode = map['exitCode'];
        final exitCode = rawCode is int ? rawCode : -1;
        final stopRequested = map['stopRequested'] == true;
        final output = map['output']?.toString() ?? '';
        _recordExitController.add(
          RecordingProcessExitEvent(
            recordId: recordId,
            exitCode: exitCode,
            stopRequested: stopRequested,
            output: output,
          ),
        );
      }
      return;
    }
    if (call.method == 'onSessionFilesDropped' && call.arguments is Map) {
      final map = call.arguments as Map;
      final sessionId = map['sessionId']?.toString();
      final rawPaths = map['paths'];
      if (sessionId != null &&
          rawPaths is List &&
          !_fileDropController.isClosed) {
        final paths = rawPaths
            .whereType<String>()
            .map((p) => p.trim())
            .where((p) => p.isNotEmpty)
            .toList(growable: false);
        if (paths.isNotEmpty) {
          _fileDropController.add(
            MirrorFilesDroppedEvent(sessionId: sessionId, paths: paths),
          );
        }
      }
      return;
    }
    if (call.method == 'onToolbarAction' && call.arguments is Map) {
      final map = call.arguments as Map;
      final sessionId = map['sessionId']?.toString();
      final action = map['action']?.toString();
      if (sessionId != null && action != null && !_actionController.isClosed) {
        _actionController.add(
          MirrorToolbarActionEvent(sessionId: sessionId, action: action),
        );
      }
    }
  }

  Future<void> dispose() async {
    _channel.setMethodCallHandler(null);
    await _actionController.close();
    await _fileDropController.close();
    await _trayExitController.close();
    await _recordExitController.close();
  }
}
