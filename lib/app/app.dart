import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:window_manager/window_manager.dart';

import '../core/storage/app_settings_store.dart';
import '../features/settings/close_action_dialog.dart';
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
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  Window? _window;
  ListenerId? _closeListenerId;
  bool _handlingClose = false;

  bool _isDesktopPlatform() =>
      Platform.isWindows || Platform.isMacOS || Platform.isLinux;

  @override
  void initState() {
    super.initState();
    if (widget.enableWindowCloseGuard && _isDesktopPlatform()) {
      final window = WindowManager.instance.getCurrent();
      _window = window;
      _closeListenerId = window?.addListener((event) {
        if (event is WindowCloseRequestedEvent) {
          _onWindowCloseRequested(event);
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

  void _onWindowCloseRequested(WindowCloseRequestedEvent event) {
    final settings = ref.read(appSettingsProvider).value ?? const AppSettings();

    if (settings.closeBehavior == WindowCloseBehavior.minimize) {
      event.request.cancel();
      _window?.minimize();
      return;
    }

    if (_handlingClose) {
      event.request.cancel();
      return;
    }

    final decision = event.request.defer();
    if (decision == null) return;

    _handlingClose = true;
    unawaited(_resolveCloseDecision(decision, settings.closeBehavior));
  }

  Future<void> _resolveCloseDecision(
    EventDecision decision,
    WindowCloseBehavior behavior,
  ) async {
    try {
      if (behavior == WindowCloseBehavior.exit) {
        await _cleanupBeforeExit();
        decision.accept();
        return;
      }

      final navContext = _navigatorKey.currentContext;
      if (navContext == null) {
        await _cleanupBeforeExit();
        decision.accept();
        return;
      }

      final activeMirrors =
          ref.read(mirrorSessionsProvider.notifier).activeSessions.length;

      final result = await showDialog<CloseActionResult>(
        context: navContext,
        builder: (_) => CloseActionDialog(activeMirrorCount: activeMirrors),
      );

      if (result == null) {
        decision.cancel();
        return;
      }

      if (result.remember) {
        await ref.read(appSettingsProvider.notifier).setCloseBehavior(
              result.choice == CloseActionChoice.minimize
                  ? WindowCloseBehavior.minimize
                  : WindowCloseBehavior.exit,
            );
      }

      if (result.choice == CloseActionChoice.minimize) {
        decision.cancel();
        _window?.minimize();
      } else {
        await _cleanupBeforeExit();
        decision.accept();
      }
    } finally {
      decision.dispose();
      _handlingClose = false;
    }
  }

  Future<void> _cleanupBeforeExit() async {
    // Gracefully stop managed scrcpy sessions without killing adb server.
    try {
      await ref.read(mirrorSessionsProvider.notifier).stopAllSessions();
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider).value ?? const AppSettings();
    final themeMode = settings.themeMode;
    final seedColor = settings.accentColor.color;

    final isDark = switch (themeMode) {
      ThemeMode.dark => true,
      ThemeMode.light => false,
      ThemeMode.system =>
        MediaQuery.platformBrightnessOf(context) == Brightness.dark,
    };
    ref.read(mirrorOverlayBridgeProvider).setTheme(isDark: isDark);

    return MaterialApp(
      navigatorKey: _navigatorKey,
      title: 'fScrcpy',
      debugShowCheckedModeBanner: false,
      locale: settings.language.toLocale(),
      supportedLocales: const [
        Locale('zh', 'CN'),
        Locale('en', 'US'),
      ],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      themeMode: themeMode,
      theme: AppTypography.buildTheme(Brightness.light, seedColor: seedColor),
      darkTheme:
          AppTypography.buildTheme(Brightness.dark, seedColor: seedColor),
      home: const ShellPage(),
    );
  }
}
