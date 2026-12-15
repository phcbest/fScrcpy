import 'dart:async';
import 'dart:collection';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../../app/providers.dart';
import '../../core/adb/crash_time_machine_parser.dart';
import '../../core/adb/models/adb_device.dart';
import '../../core/bridge/companion_bridge_models.dart';
import '../../core/storage/app_settings_store.dart';
import '../devices/device_registry_notifier.dart';

/// Immutable record of one automatically captured Crash Time Machine snapshot.
class CrashTimeMachineRecord {
  const CrashTimeMachineRecord({
    required this.id,
    required this.deviceUid,
    required this.deviceSerial,
    required this.deviceName,
    required this.packageName,
    required this.crashKind,
    required this.summary,
    required this.folderPath,
    required this.reportPath,
    required this.activityCount,
    required this.hasScreenshot,
    required this.capturedAt,
    this.topActivity,
    this.stackFrames = const <CrashStackFrameRef>[],
  });

  final String id;
  final String deviceUid;
  final String deviceSerial;
  final String deviceName;
  final String packageName;
  final CrashKind crashKind;
  final String summary;
  final String folderPath;
  final String reportPath;
  final int activityCount;
  final bool hasScreenshot;
  final DateTime capturedAt;
  final String? topActivity;
  final List<CrashStackFrameRef> stackFrames;
}

/// Live monitoring state exposed to the status bar and snackbar listener.
class CrashTimeMachineState {
  const CrashTimeMachineState({
    this.enabled = true,
    this.watchedDeviceCount = 0,
    this.capturingCount = 0,
    this.records = const [],
  });

  final bool enabled;
  final int watchedDeviceCount;
  final int capturingCount;
  final List<CrashTimeMachineRecord> records;

  CrashTimeMachineRecord? get latestRecord =>
      records.isEmpty ? null : records.first;

  CrashTimeMachineState copyWith({
    bool? enabled,
    int? watchedDeviceCount,
    int? capturingCount,
    List<CrashTimeMachineRecord>? records,
  }) {
    return CrashTimeMachineState(
      enabled: enabled ?? this.enabled,
      watchedDeviceCount: watchedDeviceCount ?? this.watchedDeviceCount,
      capturingCount: capturingCount ?? this.capturingCount,
      records: records ?? this.records,
    );
  }
}

class _DeviceWatchContext {
  _DeviceWatchContext({
    required this.deviceUid,
    required this.device,
  });

  final String deviceUid;
  ManagedDevice device;
  StreamSubscription<String>? logSub;
  Timer? reconnectTimer;
  Timer? crashDebounceTimer;
  int retrySeconds = 2;

  final ListQueue<ActivityTimelineEntry> activityTrail =
      ListQueue<ActivityTimelineEntry>();
  final ListQueue<String> recentLogLines = ListQueue<String>();
  final Map<String, DateTime> recentForegroundPackages = <String, DateTime>{};
  String? currentForegroundPackage;
  String? currentForegroundActivity;

  DetectedCrashSignal? pendingCrash;
  String? lastCapturedKey;
  DateTime? lastCapturedAt;
  bool disposed = false;

  void addActivityEntry(ActivityTimelineEntry entry) {
    activityTrail.addLast(entry);
    while (activityTrail.length > 150) {
      activityTrail.removeFirst();
    }
    if (entry.isForegroundActivityEvent && entry.packageName.isNotEmpty) {
      currentForegroundPackage = entry.packageName;
      currentForegroundActivity = entry.component;
      recentForegroundPackages[entry.packageName] = DateTime.now();
      _pruneRecentForeground();
    }
  }

  void addLogLine(String line) {
    recentLogLines.addLast(line);
    while (recentLogLines.length > 450) {
      recentLogLines.removeFirst();
    }
  }

  void seedForeground(String? activityComponent) {
    if (activityComponent == null || activityComponent.trim().isEmpty) return;
    final pkg = CrashTimeMachineParser.normalizePackageName(activityComponent);
    if (pkg.isEmpty) return;
    currentForegroundPackage ??= pkg;
    currentForegroundActivity ??= activityComponent.trim();
    recentForegroundPackages.putIfAbsent(pkg, DateTime.now);
  }

  bool isPackageForegroundOrRecent(String pkg) {
    if (pkg.isEmpty) return false;
    if (currentForegroundPackage == pkg) return true;
    _pruneRecentForeground();
    final seenAt = recentForegroundPackages[pkg];
    if (seenAt == null) return false;
    return DateTime.now().difference(seenAt) <= const Duration(seconds: 15);
  }

  void _pruneRecentForeground() {
    final now = DateTime.now();
    recentForegroundPackages.removeWhere(
      (_, at) => now.difference(at) > const Duration(seconds: 20),
    );
  }

  Future<void> dispose() async {
    disposed = true;
    reconnectTimer?.cancel();
    reconnectTimer = null;
    crashDebounceTimer?.cancel();
    crashDebounceTimer = null;
    final sub = logSub;
    logSub = null;
    if (sub != null) {
      await sub.cancel();
    }
  }
}

/// Continuously records lightweight per-device Activity lifecycle trails over
/// pure ADB 5037 TCP and automatically dumps a rich forensic bundle (Markdown
/// report + Activity stack/Fragment dump + crash logcat + screenshot) whenever
/// the active Android application crashes.
class CrashTimeMachineNotifier extends Notifier<CrashTimeMachineState> {
  static const int _maxInMemoryRecords = 30;
  static const Duration _crashBurstWindow = Duration(milliseconds: 750);
  static const Duration _sameCrashCooldown = Duration(seconds: 6);

  final Map<String, _DeviceWatchContext> _watchers =
      <String, _DeviceWatchContext>{};
  int _seq = 0;

  @override
  CrashTimeMachineState build() {
    ref.listen<AsyncValue<AppSettings>>(appSettingsProvider, (_, next) {
      final settings = next.asData?.value;
      if (settings != null) {
        _reconcileWatchers(
          settings: settings,
          registry: ref.read(deviceRegistryProvider),
        );
      }
    });

    ref.listen<DeviceRegistryState>(deviceRegistryProvider, (_, next) {
      final settings = _currentSettings;
      _reconcileWatchers(settings: settings, registry: next);
    });

    ref.onDispose(() {
      final all = _watchers.values.toList(growable: false);
      _watchers.clear();
      for (final ctx in all) {
        unawaited(ctx.dispose());
      }
    });

    final initialSettings = _currentSettings;
    final initialRegistry = ref.read(deviceRegistryProvider);
    Future<void>.microtask(() {
      _reconcileWatchers(
        settings: initialSettings,
        registry: initialRegistry,
      );
    });

    return CrashTimeMachineState(
      enabled: initialSettings.crashTimeMachineEnabled,
    );
  }

  AppSettings get _currentSettings {
    return ref.read(appSettingsProvider).value ??
        ref.read(initialAppSettingsProvider) ??
        const AppSettings();
  }

  bool get _isEnglishUi {
    final lang = _currentSettings.language;
    return switch (lang) {
      AppLanguage.en => true,
      AppLanguage.zh => false,
      AppLanguage.system => Platform.localeName.toLowerCase().startsWith('en'),
    };
  }

  void _reconcileWatchers({
    required AppSettings settings,
    required DeviceRegistryState registry,
  }) {
    if (!settings.crashTimeMachineEnabled) {
      if (_watchers.isNotEmpty) {
        final existing = _watchers.values.toList(growable: false);
        _watchers.clear();
        for (final ctx in existing) {
          unawaited(ctx.dispose());
        }
      }
      if (state.enabled || state.watchedDeviceCount != 0) {
        state = state.copyWith(enabled: false, watchedDeviceCount: 0);
      }
      return;
    }

    // Deduplicate by physical deviceUid so a phone connected over both USB and
    // Wi-Fi gets only one logcat stream and never produces duplicate reports.
    final desiredByUid = <String, ManagedDevice>{};
    for (final group in registry.deviceGroups) {
      if (group.primaryDevice.state.isReady) {
        desiredByUid[group.deviceUid] = group.primaryDevice;
      }
    }

    // Tear down watchers for devices that went offline or disappeared.
    for (final uid in _watchers.keys.toList(growable: false)) {
      if (!desiredByUid.containsKey(uid)) {
        final removed = _watchers.remove(uid);
        if (removed != null) {
          unawaited(removed.dispose());
        }
      }
    }

    // Start or rebind watchers for online devices.
    for (final entry in desiredByUid.entries) {
      final uid = entry.key;
      final device = entry.value;
      final existing = _watchers[uid];
      if (existing == null) {
        final ctx = _DeviceWatchContext(deviceUid: uid, device: device);
        _watchers[uid] = ctx;
        _startLogStream(ctx);
        unawaited(_seedInitialForeground(ctx));
      } else {
        final serialChanged = existing.device.serial != device.serial;
        existing.device = device;
        if (serialChanged) {
          unawaited(existing.logSub?.cancel());
          existing.logSub = null;
          existing.reconnectTimer?.cancel();
          existing.reconnectTimer = null;
          _startLogStream(existing);
        }
      }
    }

    if (!state.enabled || state.watchedDeviceCount != _watchers.length) {
      state = state.copyWith(
        enabled: true,
        watchedDeviceCount: _watchers.length,
      );
    }
  }

  Future<void> _seedInitialForeground(_DeviceWatchContext ctx) async {
    try {
      final adb = ref.read(adbSocketClientProvider);
      final dump = await adb.shell(
        ctx.device.serial,
        'dumpsys activity activities',
        timeout: const Duration(seconds: 4),
      );
      if (ctx.disposed) return;
      final parsed = CrashTimeMachineParser.parseActivityDumps(
        activitiesDump: dump,
        topDump: '',
      );
      ctx.seedForeground(parsed.topResumedActivity ?? parsed.focusedApp);
    } catch (_) {
      // Best-effort seed; live events stream will populate on next transition.
    }
  }

  void _startLogStream(_DeviceWatchContext ctx) {
    if (ctx.disposed) return;
    final adb = ref.read(adbSocketClientProvider);
    final stream = adb.watchShellLines(
      ctx.device.serial,
      'logcat -b main -b crash -b events -v threadtime -T 1',
    );

    ctx.logSub = stream.listen(
      (line) {
        if (ctx.disposed) return;
        ctx.retrySeconds = 2;
        _onLogLine(ctx, line);
      },
      onError: (_) {
        _scheduleWatcherReconnect(ctx);
      },
      onDone: () {
        _scheduleWatcherReconnect(ctx);
      },
      cancelOnError: true,
    );
  }

  void _scheduleWatcherReconnect(_DeviceWatchContext ctx) {
    if (ctx.disposed || !_watchers.containsKey(ctx.deviceUid)) return;
    if (!_currentSettings.crashTimeMachineEnabled) return;
    ctx.logSub = null;
    ctx.reconnectTimer?.cancel();
    final delay = Duration(seconds: ctx.retrySeconds);
    ctx.retrySeconds = (ctx.retrySeconds * 2).clamp(2, 10);
    ctx.reconnectTimer = Timer(delay, () {
      ctx.reconnectTimer = null;
      if (ctx.disposed || !_watchers.containsKey(ctx.deviceUid)) return;
      if (!_currentSettings.crashTimeMachineEnabled) return;
      _startLogStream(ctx);
    });
  }

  void _onLogLine(_DeviceWatchContext ctx, String line) {
    if (line.isEmpty) return;

    // 1. Parse structured Activity / Process lifecycle breadcrumbs from events.
    final activityEntry = CrashTimeMachineParser.parseActivityEventLine(line);
    if (activityEntry != null) {
      ctx.addActivityEntry(activityEntry);
    } else {
      ctx.addLogLine(line);
    }

    // 2. Enrich any armed crash signal with Java `Process:` or Native `>>> pkg <<<`.
    final pending = ctx.pendingCrash;
    if (pending != null) {
      final javaMeta = CrashTimeMachineParser.extractJavaProcessMeta(line);
      if (javaMeta != null &&
          (pending.pid == null ||
              javaMeta.pid == null ||
              pending.pid == javaMeta.pid)) {
        ctx.pendingCrash = pending.copyWith(
          packageName: javaMeta.packageName,
          processName: javaMeta.processName,
          pid: javaMeta.pid ?? pending.pid,
        );
      } else {
        final nativeProc = CrashTimeMachineParser.extractNativeProcessName(line);
        if (nativeProc != null && nativeProc.contains('.')) {
          ctx.pendingCrash = pending.copyWith(
            packageName: CrashTimeMachineParser.normalizePackageName(nativeProc),
            processName: nativeProc,
          );
        }
      }
    }

    // 3. Detect fresh crash triggers (Java Fatal / am_crash / Native / ANR).
    final signal = CrashTimeMachineParser.detectCrashSignal(line);
    if (signal == null) return;

    if (ctx.pendingCrash == null) {
      ctx.pendingCrash = signal;
      ctx.crashDebounceTimer?.cancel();
      ctx.crashDebounceTimer = Timer(_crashBurstWindow, () {
        ctx.crashDebounceTimer = null;
        final readySignal = ctx.pendingCrash;
        ctx.pendingCrash = null;
        if (readySignal != null && !ctx.disposed) {
          unawaited(_processDetectedCrash(ctx, readySignal));
        }
      });
    } else {
      // Merge complementary signals emitted by the same crash (e.g.
      // `AndroidRuntime: FATAL EXCEPTION` followed 5ms later by `am_crash`).
      final cur = ctx.pendingCrash!;
      final mergedPkg =
          (cur.packageName != null && cur.packageName!.isNotEmpty)
              ? cur.packageName
              : signal.packageName;
      final mergedProc =
          (cur.processName != null && cur.processName!.isNotEmpty)
              ? cur.processName
              : signal.processName;
      final mergedSummary =
          cur.summary.startsWith('FATAL EXCEPTION:') &&
                  signal.summary.isNotEmpty &&
                  !signal.summary.startsWith('FATAL EXCEPTION:')
              ? '${cur.summary} · ${signal.summary}'
              : cur.summary;
      ctx.pendingCrash = cur.copyWith(
        packageName: mergedPkg,
        processName: mergedProc,
        pid: cur.pid ?? signal.pid,
        summary: mergedSummary,
      );
    }
  }

  Future<void> _processDetectedCrash(
    _DeviceWatchContext ctx,
    DetectedCrashSignal rawSignal,
  ) async {
    final settings = _currentSettings;
    if (!settings.crashTimeMachineEnabled) return;

    final resolvedPkg =
        (rawSignal.packageName != null && rawSignal.packageName!.isNotEmpty)
            ? rawSignal.packageName!
            : (ctx.currentForegroundPackage ?? '');
    final signal = resolvedPkg.isNotEmpty && rawSignal.packageName == null
        ? rawSignal.copyWith(packageName: resolvedPkg)
        : rawSignal;

    // Respect "foreground application only" toggle to avoid noisy OEM/GMS
    // background service crashes when the user only cares about their active app.
    if (settings.crashTimeMachineForegroundOnly &&
        resolvedPkg.isNotEmpty &&
        ctx.currentForegroundPackage != null &&
        !ctx.isPackageForegroundOrRecent(resolvedPkg)) {
      return;
    }

    final dedupKey = '${resolvedPkg}_${signal.pid ?? 0}_${signal.kind.name}';
    final now = DateTime.now();
    if (ctx.lastCapturedKey == dedupKey &&
        ctx.lastCapturedAt != null &&
        now.difference(ctx.lastCapturedAt!) < _sameCrashCooldown) {
      return;
    }
    ctx.lastCapturedKey = dedupKey;
    ctx.lastCapturedAt = now;

    // Snapshot rolling buffers immediately before async ADB dumps run.
    final activityTrailSnapshot =
        List<ActivityTimelineEntry>.unmodifiable(ctx.activityTrail);
    final recentMainSnapshot = List<String>.unmodifiable(ctx.recentLogLines);
    final preCrashTopActivity = ctx.currentForegroundActivity;

    state = state.copyWith(capturingCount: state.capturingCount + 1);
    try {
      final record = await _captureAndWriteBundle(
        device: ctx.device,
        signal: signal,
        activityTrail: activityTrailSnapshot,
        recentMainLines: recentMainSnapshot,
        preCrashTopActivity: preCrashTopActivity,
        customSaveDir: settings.captureSaveDir,
      );

      final nextRecords = <CrashTimeMachineRecord>[
        record,
        ...state.records,
      ];
      if (nextRecords.length > _maxInMemoryRecords) {
        nextRecords.removeRange(_maxInMemoryRecords, nextRecords.length);
      }
      state = state.copyWith(
        records: List<CrashTimeMachineRecord>.unmodifiable(nextRecords),
      );
      _notifyMirrorOverlays(record);
    } catch (_) {
      // Never propagate background crash-capture I/O errors to the UI thread.
    } finally {
      state = state.copyWith(
        capturingCount: (state.capturingCount - 1).clamp(0, 999),
      );
    }
  }

  Future<CrashTimeMachineRecord> _captureAndWriteBundle({
    required ManagedDevice device,
    required DetectedCrashSignal signal,
    required List<ActivityTimelineEntry> activityTrail,
    required List<String> recentMainLines,
    required String? preCrashTopActivity,
    required String? customSaveDir,
  }) async {
    final adb = ref.read(adbSocketClientProvider);
    final quickActions = ref.read(deviceQuickActionsProvider);
    final serial = device.serial;
    final capturedAt = DateTime.now();

    Future<String> safeShell(String cmd) async {
      try {
        return await adb.shell(
          serial,
          cmd,
          timeout: const Duration(seconds: 4),
        );
      } catch (e) {
        return '[fScrcpy] command "$cmd" failed: $e';
      }
    }

    Future<Uint8List?> safeScreenshot() async {
      try {
        final bytes = await adb.execRaw(
          serial,
          'screencap -p',
          timeout: const Duration(seconds: 5),
        );
        if (bytes.length >= 8 &&
            bytes[0] == 0x89 &&
            bytes[1] == 0x50 &&
            bytes[2] == 0x4E &&
            bytes[3] == 0x47) {
          return bytes;
        }
      } catch (_) {}
      return null;
    }

    // Collect screenshot, full Activity/Task/Fragment dumps, and crash buffer
    // concurrently to minimize capture latency right after the crash.
    final results = await Future.wait<Object?>([
      safeScreenshot(),
      safeShell('dumpsys activity activities'),
      safeShell('dumpsys activity top'),
      safeShell('logcat -b crash -d -v threadtime -t 200'),
    ]);

    final pngBytes = results[0] as Uint8List?;
    final activitiesDump = (results[1] as String?) ?? '';
    final topDump = (results[2] as String?) ?? '';
    final crashBufRaw = (results[3] as String?) ?? '';
    final crashBufferLines = crashBufRaw
        .split(RegExp(r'\r?\n'))
        .where((l) => l.trim().isNotEmpty)
        .toList(growable: false);

    final stackSnapshot = CrashTimeMachineParser.parseActivityDumps(
      activitiesDump: activitiesDump,
      topDump: topDump,
    );
    final crashStackLines = CrashTimeMachineParser.extractCrashStackBlock(
      crashBufferLines: crashBufferLines,
      recentMainLines: recentMainLines,
      signal: signal,
    );

    final saveRoot =
        await quickActions.resolveCaptureDir(customDir: customSaveDir);
    final pkgLabel = _sanitizePathPart(signal.packageName ?? 'app');
    final devLabel = _sanitizePathPart(device.displayName);
    final stamp = _formatStamp(capturedAt);
    final folderName = 'timemachine_${devLabel}_${pkgLabel}_$stamp';
    final bundleDir = Directory(p.join(saveRoot.path, folderName));
    if (!await bundleDir.exists()) {
      await bundleDir.create(recursive: true);
    }

    var hasScreenshot = false;
    if (pngBytes != null) {
      final shotFile = File(p.join(bundleDir.path, 'screenshot.png'));
      await shotFile.writeAsBytes(pngBytes, flush: true);
      hasScreenshot = true;
    }

    final activityDumpFile =
        File(p.join(bundleDir.path, 'activity_stack_dump.txt'));
    final dumpBuf = StringBuffer()
      ..writeln('===== dumpsys activity top =====')
      ..writeln(topDump)
      ..writeln()
      ..writeln('===== dumpsys activity activities =====')
      ..writeln(activitiesDump);
    await activityDumpFile.writeAsString(dumpBuf.toString(), flush: true);

    final logcatFile = File(p.join(bundleDir.path, 'logcat_crash.txt'));
    final logBuf = StringBuffer()
      ..writeln('===== logcat -b crash (latest 200 lines) =====')
      ..writeln(crashBufRaw)
      ..writeln()
      ..writeln(
        '===== rolling main/crash logcat before crash (${recentMainLines.length} lines) =====',
      );
    for (final line in recentMainLines) {
      logBuf.writeln(line);
    }
    logBuf
      ..writeln()
      ..writeln(
        '===== raw Activity/Process events (${activityTrail.length} lines) =====',
      );
    for (final ev in activityTrail) {
      logBuf.writeln(ev.rawLine);
    }
    await logcatFile.writeAsString(logBuf.toString(), flush: true);

    var markdown = CrashTimeMachineParser.buildMarkdownReport(
      device: device,
      signal: signal,
      activityTimeline: activityTrail,
      crashStackLines: crashStackLines,
      stackSnapshot: stackSnapshot,
      foregroundActivityBeforeCrash: preCrashTopActivity,
      hasScreenshot: hasScreenshot,
      capturedAt: capturedAt,
    );
    final matchedIdeProject = ref
        .read(companionBridgeProvider)
        .matchProjectForPackage(signal.packageName);
    if (matchedIdeProject != null) {
      final ideSection = StringBuffer()
        ..writeln()
        ..writeln('## Android Studio Project Context')
        ..writeln()
        ..writeln('- **Project**: `${matchedIdeProject.name}`');
      if (matchedIdeProject.activeVariant != null) {
        ideSection.writeln('- **Build Variant**: `${matchedIdeProject.activeVariant}`');
      }
      if (matchedIdeProject.gitBranch != null) {
        ideSection.writeln('- **Git Branch**: `${matchedIdeProject.gitBranch}`');
      }
      if (matchedIdeProject.gitCommit != null) {
        ideSection.writeln('- **Git Commit**: `${matchedIdeProject.gitCommit}`');
      }
      markdown = '$markdown$ideSection';
    }
    final reportFile = File(p.join(bundleDir.path, 'report.md'));
    await reportFile.writeAsString(markdown, flush: true);

    return CrashTimeMachineRecord(
      id: 'tm_${capturedAt.millisecondsSinceEpoch}_${++_seq}',
      deviceUid: device.deviceUid,
      deviceSerial: device.serial,
      deviceName: device.displayName,
      packageName: signal.packageName ?? 'unknown',
      crashKind: signal.kind,
      summary: signal.summary,
      folderPath: bundleDir.path,
      reportPath: reportFile.path,
      activityCount: activityTrail.length,
      hasScreenshot: hasScreenshot,
      capturedAt: capturedAt,
      topActivity: preCrashTopActivity ?? stackSnapshot.topResumedActivity,
      stackFrames: CrashStackFrameRef.extractTopFrames(crashStackLines),
    );
  }

  void _notifyMirrorOverlays(CrashTimeMachineRecord record) {
    final sessions = ref.read(mirrorSessionsProvider);
    final bridge = ref.read(mirrorOverlayBridgeProvider);
    final isEn = _isEnglishUi;
    final msg = isEn
        ? 'Time Machine saved crash: ${record.packageName}'
        : '时光机已保存崩溃现场: ${record.packageName}';
    for (final session in sessions.values) {
      if (session.deviceUid == record.deviceUid && session.isActive) {
        unawaited(
          bridge.showSessionToast(
            sessionId: session.sessionId,
            message: msg,
            isError: true,
          ),
        );
      }
    }
  }

  Future<void> openRecordFolder(String folderPath) async {
    if (Platform.isWindows) {
      await Process.start('explorer.exe', [folderPath], runInShell: false);
    } else if (Platform.isMacOS) {
      await Process.start('open', [folderPath], runInShell: false);
    } else if (Platform.isLinux) {
      await Process.start('xdg-open', [folderPath], runInShell: false);
    }
  }

  static String _formatStamp(DateTime dt) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${dt.year}-${two(dt.month)}-${two(dt.day)}_'
        '${two(dt.hour)}-${two(dt.minute)}-${two(dt.second)}';
  }

  static String _sanitizePathPart(String raw) {
    final safe = raw
        .replaceAll(RegExp(r'[^0-9a-zA-Z\u4e00-\u9fa5._-]'), '_')
        .trim();
    if (safe.isEmpty) return 'unknown';
    return safe.length > 42 ? safe.substring(0, 42) : safe;
  }
}
