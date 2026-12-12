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

/// Bridges Dart mirroring sessions with the native Windows Win32 companion
/// toolbar and custom window icon injector (`fscrcpy/mirror_overlay`).
class MirrorOverlayBridge {
  MirrorOverlayBridge() {
    _channel.setMethodCallHandler(_handleNativeCall);
  }

  static const MethodChannel _channel = MethodChannel('fscrcpy/mirror_overlay');

  final StreamController<MirrorToolbarActionEvent> _actionController =
      StreamController<MirrorToolbarActionEvent>.broadcast();

  Stream<MirrorToolbarActionEvent> get actions => _actionController.stream;

  bool get isSupported => Platform.isWindows;

  Future<void> attachSession({
    required String sessionId,
    required int pid,
    required bool alwaysOnTop,
    required bool isDark,
    required bool showToolbar,
  }) async {
    if (!isSupported) return;
    try {
      await _channel.invokeMethod<void>('attachSession', <String, Object>{
        'sessionId': sessionId,
        'pid': pid,
        'alwaysOnTop': alwaysOnTop,
        'isDark': isDark,
        'showToolbar': showToolbar,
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

  Future<void> setTheme({required bool isDark}) async {
    if (!isSupported) return;
    try {
      await _channel.invokeMethod<void>('setTheme', <String, Object>{
        'isDark': isDark,
      });
    } on MissingPluginException {
      // Safe no-op during tests.
    } catch (_) {}
  }

  Future<void> _handleNativeCall(MethodCall call) async {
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
  }
}
