import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:window_manager/window_manager.dart';

import 'app/app.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  if (Platform.isWindows || Platform.isMacOS || Platform.isLinux) {
    final window = WindowManager.instance.getCurrent();
    if (window != null) {
      window.title = 'fScrcpy';
      window.minimumSize = const Size(920, 620).toNative();
      if (Platform.isLinux) {
        window.setSize(const Size(1180, 760).toNative(), false);
        window.center();
        window.show();
      }
    }
  }

  runApp(
    const ProviderScope(
      child: FScrcpyApp(enableWindowCloseGuard: true),
    ),
  );
}
