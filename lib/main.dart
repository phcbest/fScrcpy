import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:window_manager/window_manager.dart';

import 'app/app.dart';
import 'app/providers.dart';
import 'core/storage/app_settings_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Preload persisted user theme, accent color, and language before frame 1
  // so Flutter paints the final visual theme immediately without flashing.
  final preloadedSettings = await AppSettingsStore().load();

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
    ProviderScope(
      overrides: [
        initialAppSettingsProvider.overrideWithValue(preloadedSettings),
      ],
      child: const FScrcpyApp(enableWindowCloseGuard: true),
    ),
  );
}
