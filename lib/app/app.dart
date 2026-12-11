import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:window_manager/window_manager.dart';

import 'app_typography.dart';
import 'providers.dart';
import 'shell_page.dart';

class FScrcpyApp extends ConsumerStatefulWidget {
  const FScrcpyApp({
    super.key,
    this.enableWindowCloseGuard = false,
  });

  final bool enableWindowCloseGuard;

  @override
  ConsumerState<FScrcpyApp> createState() => _FScrcpyAppState();
}

class _FScrcpyAppState extends ConsumerState<FScrcpyApp> {
  Window? _window;
  ListenerId? _closeListenerId;

  bool _isDesktopPlatform() =>
      Platform.isWindows || Platform.isMacOS || Platform.isLinux;

  @override
  void initState() {
    super.initState();
    if (widget.enableWindowCloseGuard && _isDesktopPlatform()) {
      final window = WindowManager.instance.getCurrent();
      _window = window;
      _closeListenerId = window?.addListener((event) async {
        if (event is WindowCloseRequestedEvent) {
          // Gracefully stop managed scrcpy sessions without killing adb server.
          try {
            await ref.read(mirrorSessionsProvider.notifier).stopAllSessions();
          } catch (_) {}
        }
      });
    }
  }

  @override
  void dispose() {
    final id = _closeListenerId;
    if (id != null) {
      _window?.removeListener(id);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final themeMode =
        ref.watch(appSettingsProvider).asData?.value.themeMode ??
            ThemeMode.system;

    return MaterialApp(
      title: 'fScrcpy',
      debugShowCheckedModeBanner: false,
      themeMode: themeMode,
      theme: AppTypography.buildTheme(Brightness.light),
      darkTheme: AppTypography.buildTheme(Brightness.dark),
      home: const ShellPage(),
    );
  }
}
