import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:window_manager/window_manager.dart';

import '../core/storage/app_settings_store.dart';
import '../features/ios/ios_mirror_notifier.dart';
import '../features/settings/close_action_dialog.dart';
import '../l10n/generated/app_localizations.dart';
import 'app_localizations.dart';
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
  StreamSubscription<void>? _trayExitSub;
  bool _handlingClose = false;
  bool _notifiedFirstFrame = false;
  bool? _lastSyncedDark;
  int? _lastSyncedBgArgb;
  bool? _lastSyncedEn;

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
      _trayExitSub = ref
          .read(mirrorOverlayBridgeProvider)
          .trayExitRequests
          .listen((_) => unawaited(_handleTrayExit()));
      Future<void>.microtask(() {
        if (!mounted) return;
        ref.read(appUpdateProvider.notifier).scheduleStartupCheckIfEnabled();
      });
    }
  }

  @override
  void dispose() {
    unawaited(_trayExitSub?.cancel());
    _trayExitSub = null;
    final id = _closeListenerId;
    if (id != null) {
      _window?.removeListener(id);
    }
    super.dispose();
  }

  Future<void> _minimizeMainWindowToTray() async {
    final hiddenToTray =
        await ref.read(mirrorOverlayBridgeProvider).minimizeToTray();
    if (!hiddenToTray) {
      _window?.minimize();
    }
  }

  Future<void> _handleTrayExit() async {
    if (_handlingClose) return;
    _handlingClose = true;
    try {
      await _cleanupBeforeExit();
      await ref.read(mirrorOverlayBridgeProvider).forceExitApp();
    } finally {
      _handlingClose = false;
    }
  }

  void _onWindowCloseRequested(WindowCloseRequestedEvent event) {
    final settings = ref.read(appSettingsProvider).value ?? const AppSettings();

    if (settings.closeBehavior == WindowCloseBehavior.minimize) {
      event.request.cancel();
      unawaited(_minimizeMainWindowToTray());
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
        await _minimizeMainWindowToTray();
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
    // Gracefully finalize active recordings, clear managed capture proxies (if
    // enabled), and stop managed scrcpy sessions without killing adb server.
    try {
      final settings =
          ref.read(appSettingsProvider).value ?? const AppSettings();
      if (settings.autoClearProxyOnExit) {
        await ref
            .read(deviceShortcutsServiceProvider)
            .clearAllManagedProxies();
      }
    } catch (_) {}
    try {
      await ref.read(companionBridgeProvider.notifier).stop();
    } catch (_) {}
    try {
      await ref.read(rollingRecordProvider.notifier).stopAll();
    } catch (_) {}
    try {
      await ref.read(screenRecordingProvider.notifier).stopAllRecordings();
    } catch (_) {}
    try {
      await ref.read(mirrorSessionsProvider.notifier).stopAllSessions();
    } catch (_) {}
    try {
      await ref.read(iosAirPlayProvider.notifier).stopReceiver();
    } catch (_) {}
    try {
      await ref.read(iosWdaControllerProvider.notifier).disconnect();
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final preloaded = ref.read(initialAppSettingsProvider);
    final settings =
        ref.watch(appSettingsProvider).value ?? preloaded ?? const AppSettings();
    final themeMode = settings.themeMode;
    final seedColor = settings.accentColor.color;

    final isDark = switch (themeMode) {
      ThemeMode.dark => true,
      ThemeMode.light => false,
      ThemeMode.system =>
        MediaQuery.platformBrightnessOf(context) == Brightness.dark,
    };
    final effectiveLocale = AppStrings.resolveSupportedLocale(
      settings.language.toLocale() ??
          WidgetsBinding.instance.platformDispatcher.locale,
    );
    final isEn = effectiveLocale.languageCode.toLowerCase() != 'zh';

    final lightTheme =
        AppTypography.buildTheme(Brightness.light, seedColor: seedColor);
    final darkTheme =
        AppTypography.buildTheme(Brightness.dark, seedColor: seedColor);
    final surfaceArgb =
        (isDark ? darkTheme : lightTheme).colorScheme.surface.toARGB32();

    final overlayBridge = ref.read(mirrorOverlayBridgeProvider);
    if (_lastSyncedDark != isDark || _lastSyncedBgArgb != surfaceArgb) {
      _lastSyncedDark = isDark;
      _lastSyncedBgArgb = surfaceArgb;
      unawaited(
        overlayBridge.setTheme(isDark: isDark, bgColorArgb: surfaceArgb),
      );
    }
    if (_lastSyncedEn != isEn) {
      _lastSyncedEn = isEn;
      unawaited(overlayBridge.setLocale(isEn: isEn));
    }

    if (!_notifiedFirstFrame) {
      _notifiedFirstFrame = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          unawaited(
            overlayBridge.notifyFirstFrameReady(
              isDark: _lastSyncedDark ?? isDark,
              bgColorArgb: _lastSyncedBgArgb ?? surfaceArgb,
            ),
          );
        });
        WidgetsBinding.instance.scheduleFrame();
      });
    }

    return MaterialApp(
      navigatorKey: _navigatorKey,
      title: 'fScrcpy',
      debugShowCheckedModeBanner: false,
      locale: settings.language.toLocale(),
      supportedLocales: AppLocalizations.supportedLocales,
      localeResolutionCallback: (locale, _) =>
          AppStrings.resolveSupportedLocale(locale),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      themeMode: themeMode,
      theme: lightTheme,
      darkTheme: darkTheme,
      home: const ShellPage(),
    );
  }
}
