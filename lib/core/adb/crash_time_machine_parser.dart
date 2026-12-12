import '../app_version.dart';
import 'models/adb_device.dart';

/// Category of application crash captured by the Crash Time Machine.
enum CrashKind {
  javaException('Java/Kotlin Fatal Exception'),
  nativeCrash('Native Crash (Signal / Tombstone)'),
  anr('ANR (Application Not Responding)');

  const CrashKind(this.label);
  final String label;
}

/// One structured Android Activity / Task / Process lifecycle breadcrumb parsed
/// from the real-time `logcat -b events` stream.
class ActivityTimelineEntry {
  const ActivityTimelineEntry({
    required this.timestamp,
    required this.eventType,
    required this.packageName,
    required this.component,
    required this.details,
    required this.rawLine,
    this.taskId,
  });

  final String timestamp;
  final String eventType;
  final String packageName;
  final String component;
  final String? taskId;
  final String details;
  final String rawLine;

  bool get isForegroundActivityEvent =>
      eventType == 'RESUMED' ||
      eventType == 'ON_RESUME' ||
      eventType == 'CREATE';
}

/// Parsed crash trigger emitted from live `main` / `crash` / `events` streams.
class DetectedCrashSignal {
  const DetectedCrashSignal({
    required this.kind,
    required this.summary,
    required this.triggerLine,
    required this.detectedAt,
    this.packageName,
    this.processName,
    this.pid,
  });

  final CrashKind kind;
  final String? packageName;
  final String? processName;
  final int? pid;
  final String summary;
  final String triggerLine;
  final DateTime detectedAt;

  DetectedCrashSignal copyWith({
    String? packageName,
    String? processName,
    int? pid,
    String? summary,
  }) {
    return DetectedCrashSignal(
      kind: kind,
      packageName: packageName ?? this.packageName,
      processName: processName ?? this.processName,
      pid: pid ?? this.pid,
      summary: summary ?? this.summary,
      triggerLine: triggerLine,
      detectedAt: detectedAt,
    );
  }
}

/// Structured summary extracted from `dumpsys activity activities` and
/// `dumpsys activity top`.
class ActivityStackSnapshot {
  const ActivityStackSnapshot({
    this.topResumedActivity,
    this.focusedApp,
    this.taskStackLines = const [],
    this.activeFragments = const [],
    this.topActivityHeaderLines = const [],
  });

  final String? topResumedActivity;
  final String? focusedApp;
  final List<String> taskStackLines;
  final List<String> activeFragments;
  final List<String> topActivityHeaderLines;
}

/// Pure-Dart parsers and Markdown report generator for the Crash Time Machine.
class CrashTimeMachineParser {
  const CrashTimeMachineParser._();

  static final RegExp _threadtimePattern = RegExp(
    r'^(\d{2}-\d{2}\s+\d{2}:\d{2}:\d{2}\.\d{3})\s+(\d+)\s+(\d+)\s+([VDIWEFA])\s+([^\s:]+)\s*:\s*(.*)$',
  );
  static final RegExp _javaProcessPattern = RegExp(
    r'Process:\s*([a-zA-Z0-9_.:-]+),\s*PID:\s*(\d+)',
  );
  static final RegExp _nativeProcArrowsPattern = RegExp(
    r'>>>\s*([a-zA-Z0-9_.:-]+)\s*<<<',
  );
  static final RegExp _nativeFatalSignalPattern = RegExp(
    r'Fatal signal\s+(\d+\s*\([^)]+\))',
    caseSensitive: false,
  );
  static final RegExp _nativeFatalPidPattern = RegExp(
    r'pid\s+(\d+)\s*\(([^)]+)\)',
    caseSensitive: false,
  );
  static final RegExp _anrInPattern = RegExp(
    r'ANR in\s+([a-zA-Z0-9_.:-]+)(?:\s*\(([^)]+)\))?',
  );

  /// Normalizes a process name such as `com.foo.bar:push` into its base
  /// Android application package (`com.foo.bar`).
  static String normalizePackageName(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '';
    final slashIdx = trimmed.indexOf('/');
    final withoutComponent =
        slashIdx > 0 ? trimmed.substring(0, slashIdx) : trimmed;
    final colonIdx = withoutComponent.indexOf(':');
    return colonIdx > 0
        ? withoutComponent.substring(0, colonIdx)
        : withoutComponent;
  }

  static List<String> _splitBracketPayload(String message) {
    final trimmed = message.trim();
    if (trimmed.startsWith('[') && trimmed.endsWith(']')) {
      final inner = trimmed.substring(1, trimmed.length - 1);
      return inner.split(',').map((e) => e.trim()).toList(growable: false);
    }
    return <String>[trimmed];
  }

  static String _packageFromComponentOrClass(String component) {
    final clean = component.trim();
    if (clean.isEmpty) return '';
    if (clean.contains('/')) {
      return normalizePackageName(clean);
    }
    final parts = clean.split('.');
    if (parts.length >= 3) {
      // Heuristic for `wm_on_resume_called` which logs full class name without `/`:
      // drop trailing CamelCase Activity class segment(s).
      var end = parts.length - 1;
      while (end > 2 &&
          parts[end - 1].isNotEmpty &&
          parts[end - 1][0] == parts[end - 1][0].toUpperCase() &&
          parts[end - 1][0] != parts[end - 1][0].toLowerCase()) {
        end--;
      }
      return parts.sublist(0, end).join('.');
    }
    return clean;
  }

  /// Parses an Android `events` buffer line into a structured Activity / Task /
  /// Process timeline breadcrumb, or returns `null` for non-Activity lines.
  static ActivityTimelineEntry? parseActivityEventLine(String line) {
    final match = _threadtimePattern.firstMatch(line);
    if (match == null) return null;

    final timestamp = match.group(1)!;
    final tag = match.group(5)!;
    final msg = match.group(6)!;

    switch (tag) {
      case 'wm_create_activity':
      case 'am_create_activity':
        // [User, Token, Task ID, Component Name, Action, MIME Type, URI, Flags]
        final parts = _splitBracketPayload(msg);
        if (parts.length < 4) return null;
        final taskId = parts[2];
        final comp = parts[3];
        final action = parts.length > 4 ? parts[4] : '';
        final uri = parts.length > 6 ? parts[6] : '';
        final flags = parts.length > 7 ? parts[7] : '';
        final details = <String>[
          if (action.isNotEmpty && action != 'NULL') 'action=$action',
          if (uri.isNotEmpty && uri != 'NULL') 'uri=$uri',
          if (flags.isNotEmpty && flags != '0') 'flags=$flags',
        ].join(' · ');
        return ActivityTimelineEntry(
          timestamp: timestamp,
          eventType: 'CREATE',
          packageName: _packageFromComponentOrClass(comp),
          component: comp,
          taskId: taskId,
          details: details,
          rawLine: line,
        );

      case 'wm_set_resumed_activity':
      case 'am_set_resumed_activity':
        // [User, Component Name, Reason]
        final parts = _splitBracketPayload(msg);
        if (parts.length < 2) return null;
        final comp = parts[1];
        final reason = parts.length > 2 ? parts[2] : '';
        return ActivityTimelineEntry(
          timestamp: timestamp,
          eventType: 'RESUMED',
          packageName: _packageFromComponentOrClass(comp),
          component: comp,
          details: reason,
          rawLine: line,
        );

      case 'wm_on_create_called':
      case 'wm_on_start_called':
      case 'wm_on_resume_called':
      case 'wm_on_paused_called':
      case 'wm_on_stop_called':
      case 'wm_on_destroy_called':
      case 'wm_on_restart_called':
      case 'wm_on_top_resumed_gained_called':
      case 'wm_on_top_resumed_lost_called':
      case 'am_on_create_called':
      case 'am_on_resume_called':
      case 'am_on_paused_called':
      case 'am_on_stop_called':
        // [Token/User, Component Name, Reason, (optional duration ms)]
        final parts = _splitBracketPayload(msg);
        if (parts.length < 2) return null;
        final comp = parts[1];
        final reason = parts.length > 2 ? parts[2] : '';
        final ms = parts.length > 3 ? '${parts[3]}ms' : '';
        final label = switch (tag) {
          'wm_on_create_called' || 'am_on_create_called' => 'ON_CREATE',
          'wm_on_start_called' => 'ON_START',
          'wm_on_resume_called' || 'am_on_resume_called' => 'ON_RESUME',
          'wm_on_paused_called' || 'am_on_paused_called' => 'ON_PAUSE',
          'wm_on_stop_called' || 'am_on_stop_called' => 'ON_STOP',
          'wm_on_destroy_called' => 'ON_DESTROY',
          'wm_on_restart_called' => 'ON_RESTART',
          'wm_on_top_resumed_gained_called' => 'TOP_RESUMED_GAINED',
          'wm_on_top_resumed_lost_called' => 'TOP_RESUMED_LOST',
          _ => tag.toUpperCase(),
        };
        final details = [
          if (reason.isNotEmpty) reason,
          if (ms.isNotEmpty) ms,
        ].join(' · ');
        return ActivityTimelineEntry(
          timestamp: timestamp,
          eventType: label,
          packageName: _packageFromComponentOrClass(comp),
          component: comp,
          details: details,
          rawLine: line,
        );

      case 'wm_finish_activity':
      case 'am_finish_activity':
      case 'wm_destroy_activity':
      case 'am_destroy_activity':
      case 'wm_pause_activity':
      case 'am_pause_activity':
      case 'wm_stop_activity':
      case 'am_stop_activity':
      case 'wm_restart_activity':
      case 'wm_new_intent':
      case 'am_new_intent':
        // [User, Token, Task ID, Component Name, Reason/Action...]
        final parts = _splitBracketPayload(msg);
        if (parts.length < 4) return null;
        final taskId = parts[2];
        final comp = parts[3];
        final extra = parts.length > 4 ? parts.sublist(4).join(', ') : '';
        final label = switch (tag) {
          'wm_finish_activity' || 'am_finish_activity' => 'FINISH',
          'wm_destroy_activity' || 'am_destroy_activity' => 'DESTROY',
          'wm_pause_activity' || 'am_pause_activity' => 'PAUSE',
          'wm_stop_activity' || 'am_stop_activity' => 'STOP',
          'wm_restart_activity' => 'RESTART',
          'wm_new_intent' || 'am_new_intent' => 'NEW_INTENT',
          _ => tag.toUpperCase(),
        };
        return ActivityTimelineEntry(
          timestamp: timestamp,
          eventType: label,
          packageName: _packageFromComponentOrClass(comp),
          component: comp,
          taskId: taskId,
          details: extra,
          rawLine: line,
        );

      case 'am_proc_start':
        // [User, PID, UID, Process Name, Type, Component]
        final parts = _splitBracketPayload(msg);
        if (parts.length < 4) return null;
        final pid = parts[1];
        final proc = parts[3];
        final type = parts.length > 4 ? parts[4] : '';
        final comp = parts.length > 5 ? parts[5] : proc;
        return ActivityTimelineEntry(
          timestamp: timestamp,
          eventType: 'PROC_START',
          packageName: normalizePackageName(proc),
          component: comp,
          details: 'pid=$pid${type.isNotEmpty ? " · $type" : ""}',
          rawLine: line,
        );

      case 'am_proc_died':
        // [User, PID, Process Name, OomAdj, ProcState]
        final parts = _splitBracketPayload(msg);
        if (parts.length < 3) return null;
        return ActivityTimelineEntry(
          timestamp: timestamp,
          eventType: 'PROC_DIED',
          packageName: normalizePackageName(parts[2]),
          component: parts[2],
          details: 'pid=${parts[1]}',
          rawLine: line,
        );

      case 'am_crash':
        // [User, PID, Process Name, Flags, Exception, Message, File, Line]
        final parts = _splitBracketPayload(msg);
        if (parts.length < 5) return null;
        final proc = parts[2];
        final exc = parts[4];
        final errMsg = parts.length > 5 ? parts[5] : '';
        final file = parts.length > 6 ? parts[6] : '';
        final lineNo = parts.length > 7 ? parts[7] : '';
        final loc = file.isNotEmpty ? ' ($file:$lineNo)' : '';
        return ActivityTimelineEntry(
          timestamp: timestamp,
          eventType: 'CRASH',
          packageName: normalizePackageName(proc),
          component: proc,
          details: '$exc: $errMsg$loc',
          rawLine: line,
        );

      case 'am_anr':
        // [User, PID, Package Name, Flags, Reason]
        final parts = _splitBracketPayload(msg);
        if (parts.length < 3) return null;
        final pkg = parts[2];
        final reason = parts.length > 4 ? parts.sublist(4).join(', ') : '';
        return ActivityTimelineEntry(
          timestamp: timestamp,
          eventType: 'ANR',
          packageName: normalizePackageName(pkg),
          component: pkg,
          details: reason,
          rawLine: line,
        );
    }

    return null;
  }

  /// Detects a Java/Kotlin fatal exception, Native signal crash, or ANR line
  /// from a combined `main`/`crash`/`events` threadtime logcat stream.
  static DetectedCrashSignal? detectCrashSignal(
    String line, {
    DateTime? now,
  }) {
    final ts = now ?? DateTime.now();
    final match = _threadtimePattern.firstMatch(line);
    if (match == null) return null;

    final pidFromHeader = int.tryParse(match.group(2)!);
    final level = match.group(4)!;
    final tag = match.group(5)!;
    final msg = match.group(6)!;

    // 1. Structured `am_crash` event in events buffer.
    if (tag == 'am_crash') {
      final parts = _splitBracketPayload(msg);
      if (parts.length >= 5) {
        final pid = int.tryParse(parts[1]) ?? pidFromHeader;
        final proc = parts[2];
        final exc = parts[4];
        final errMsg = parts.length > 5 ? parts[5] : '';
        final file = parts.length > 6 ? parts[6] : '';
        final lineNo = parts.length > 7 ? parts[7] : '';
        final loc = file.isNotEmpty ? ' ($file:$lineNo)' : '';
        return DetectedCrashSignal(
          kind: CrashKind.javaException,
          packageName: normalizePackageName(proc),
          processName: proc,
          pid: pid,
          summary: '$exc: $errMsg$loc'.trim(),
          triggerLine: line,
          detectedAt: ts,
        );
      }
    }

    // 2. Java/Kotlin `AndroidRuntime: FATAL EXCEPTION: ...`.
    if (tag == 'AndroidRuntime' &&
        (level == 'E' || level == 'F') &&
        msg.startsWith('FATAL EXCEPTION:')) {
      return DetectedCrashSignal(
        kind: CrashKind.javaException,
        pid: pidFromHeader,
        summary: msg.trim(),
        triggerLine: line,
        detectedAt: ts,
      );
    }

    // 3. Structured `am_anr` event or `ActivityManager: ANR in <pkg>`.
    if (tag == 'am_anr') {
      final parts = _splitBracketPayload(msg);
      if (parts.length >= 3) {
        final pid = int.tryParse(parts[1]) ?? pidFromHeader;
        final proc = parts[2];
        final reason = parts.length > 4 ? parts.sublist(4).join(', ') : 'ANR';
        return DetectedCrashSignal(
          kind: CrashKind.anr,
          packageName: normalizePackageName(proc),
          processName: proc,
          pid: pid,
          summary: reason,
          triggerLine: line,
          detectedAt: ts,
        );
      }
    }

    if (tag == 'ActivityManager' && msg.startsWith('ANR in ')) {
      final anrMatch = _anrInPattern.firstMatch(msg);
      final proc = anrMatch?.group(1);
      return DetectedCrashSignal(
        kind: CrashKind.anr,
        packageName: proc != null ? normalizePackageName(proc) : null,
        processName: proc,
        pid: pidFromHeader,
        summary: msg.trim(),
        triggerLine: line,
        detectedAt: ts,
      );
    }

    // 4. Native crash (`DEBUG` / `libc` Fatal signal).
    if ((tag == 'DEBUG' || tag == 'libc') &&
        (level == 'F' || level == 'A' || level == 'E') &&
        msg.contains('Fatal signal')) {
      final sigMatch = _nativeFatalSignalPattern.firstMatch(msg);
      final pidMatch = _nativeFatalPidPattern.firstMatch(msg);
      final sigName = sigMatch?.group(1) ?? 'Fatal signal';
      final pid = (pidMatch?.group(1) != null
              ? int.tryParse(pidMatch!.group(1)!)
              : null) ??
          pidFromHeader;
      final proc = pidMatch?.group(2)?.trim();
      return DetectedCrashSignal(
        kind: CrashKind.nativeCrash,
        packageName: proc != null && proc.contains('.')
            ? normalizePackageName(proc)
            : null,
        processName: proc,
        pid: pid,
        summary: 'Fatal signal $sigName',
        triggerLine: line,
        detectedAt: ts,
      );
    }

    return null;
  }

  /// Extracts `(processName, pid)` from `AndroidRuntime: Process: <pkg>, PID: <pid>`.
  static ({String processName, String packageName, int? pid})?
      extractJavaProcessMeta(String line) {
    final m = _javaProcessPattern.firstMatch(line);
    if (m == null) return null;
    final proc = m.group(1)!;
    return (
      processName: proc,
      packageName: normalizePackageName(proc),
      pid: int.tryParse(m.group(2)!),
    );
  }

  /// Extracts `processName` from native tombstone header `>>> com.pkg <<<`.
  static String? extractNativeProcessName(String line) {
    final m = _nativeProcArrowsPattern.firstMatch(line);
    return m?.group(1)?.trim();
  }

  /// Extracts a clean crash stack block from recent log lines + crash buffer dump.
  static List<String> extractCrashStackBlock({
    required List<String> crashBufferLines,
    required List<String> recentMainLines,
    required DetectedCrashSignal signal,
  }) {
    final source =
        crashBufferLines.isNotEmpty ? crashBufferLines : recentMainLines;
    final lines = <String>[];

    // Prefer collecting contiguous lines matching the crashed PID or AndroidRuntime/DEBUG tags.
    final targetPidStr = signal.pid?.toString();
    var capturing = false;
    for (final raw in source) {
      final m = _threadtimePattern.firstMatch(raw);
      if (m == null) {
        if (capturing && raw.trim().isNotEmpty) {
          lines.add(raw);
        }
        continue;
      }
      final pid = m.group(2)!;
      final tag = m.group(5)!;
      final msg = m.group(6)!;

      final isCrashTag = tag == 'AndroidRuntime' ||
          tag == 'DEBUG' ||
          tag == 'libc' ||
          tag == 'ActivityManager';
      final pidMatch = targetPidStr == null || pid == targetPidStr;

      if (msg.startsWith('FATAL EXCEPTION:') ||
          msg.startsWith('*** *** ***') ||
          msg.startsWith('ANR in ')) {
        if (pidMatch ||
            (signal.packageName != null &&
                raw.contains(signal.packageName!))) {
          lines.clear();
          capturing = true;
        }
      }

      if (capturing && isCrashTag && (pidMatch || tag == 'DEBUG' || tag == 'ActivityManager')) {
        lines.add(raw);
        if (lines.length >= 160) break;
      }
    }

    if (lines.isNotEmpty) return lines;

    // Fallback: grab last 60 lines from crash buffer or matching trigger lines.
    final fallback = source.length > 60 ? source.sublist(source.length - 60) : source;
    if (fallback.isNotEmpty) return fallback;
    return <String>[signal.triggerLine];
  }

  /// Parses `dumpsys activity activities` and `dumpsys activity top` into
  /// structured Activity back-stack & Fragment diagnostics.
  static ActivityStackSnapshot parseActivityDumps({
    required String activitiesDump,
    required String topDump,
  }) {
    String? topResumed;
    String? focusedApp;
    final taskStackLines = <String>[];
    final activeFragments = <String>[];
    final topHeaderLines = <String>[];

    final resumedRegex = RegExp(
      r'(?:topResumedActivity|mResumedActivity|ResumedActivity)\s*[:=]\s*ActivityRecord\{[^\s]+\s+\S+\s+([^\s}]+)',
    );
    final focusedRegex = RegExp(
      r'mFocusedApp\s*=\s*ActivityRecord\{[^\s]+\s+\S+\s+([^\s}]+)',
    );

    for (final raw in activitiesDump.split(RegExp(r'\r?\n'))) {
      final trimmed = raw.trim();
      if (trimmed.isEmpty) continue;

      if (topResumed == null) {
        final rm = resumedRegex.firstMatch(trimmed);
        if (rm != null) topResumed = rm.group(1);
      }
      if (focusedApp == null) {
        final fm = focusedRegex.firstMatch(trimmed);
        if (fm != null) focusedApp = fm.group(1);
      }

      if (trimmed.startsWith('Display #') ||
          trimmed.startsWith('* Task{') ||
          trimmed.startsWith('Task{') ||
          trimmed.startsWith('* Hist #') ||
          trimmed.startsWith('Hist #') ||
          trimmed.startsWith('Intent {') ||
          trimmed.startsWith('intent={') ||
          trimmed.startsWith('mState=') ||
          trimmed.startsWith('state=') ||
          trimmed.startsWith('launchMode=') ||
          trimmed.startsWith('taskAffinity=') ||
          trimmed.startsWith('realActivity=') ||
          trimmed.startsWith('topResumedActivity=') ||
          trimmed.startsWith('mResumedActivity=')) {
        if (taskStackLines.length < 180) {
          taskStackLines.add(raw.trimRight());
        }
      }
    }

    var inFragmentBlock = false;
    var inTopHeader = false;
    for (final raw in topDump.split(RegExp(r'\r?\n'))) {
      final trimmed = raw.trim();
      if (trimmed.startsWith('ACTIVITY ')) {
        inTopHeader = true;
        inFragmentBlock = false;
        if (topHeaderLines.length < 40) {
          topHeaderLines.add(trimmed);
        }
        continue;
      }
      if (inTopHeader) {
        if (trimmed.startsWith('View Hierarchy:') ||
            trimmed.startsWith('Looper (')) {
          inTopHeader = false;
        } else if (trimmed.isNotEmpty && topHeaderLines.length < 40) {
          topHeaderLines.add(raw.trimRight());
        }
      }

      if (trimmed.startsWith('Active Fragments:') ||
          trimmed.startsWith('Added Fragments:') ||
          trimmed.startsWith('Back Stack:') ||
          trimmed.startsWith('FragmentManager misc state:')) {
        inFragmentBlock = true;
        if (activeFragments.length < 120) {
          activeFragments.add(trimmed);
        }
        continue;
      }
      if (inFragmentBlock) {
        if (trimmed.isEmpty ||
            trimmed.startsWith('View Hierarchy:') ||
            trimmed.startsWith('Looper (') ||
            trimmed.startsWith('AutofillManager:')) {
          inFragmentBlock = false;
        } else if (activeFragments.length < 120) {
          activeFragments.add(raw.trimRight());
        }
      }
    }

    return ActivityStackSnapshot(
      topResumedActivity: topResumed,
      focusedApp: focusedApp,
      taskStackLines: List<String>.unmodifiable(taskStackLines),
      activeFragments: List<String>.unmodifiable(activeFragments),
      topActivityHeaderLines: List<String>.unmodifiable(topHeaderLines),
    );
  }

  /// Generates a complete, engineer-friendly Markdown forensic crash report.
  static String buildMarkdownReport({
    required ManagedDevice device,
    required DetectedCrashSignal signal,
    required List<ActivityTimelineEntry> activityTimeline,
    required List<String> crashStackLines,
    required ActivityStackSnapshot stackSnapshot,
    required String? foregroundActivityBeforeCrash,
    required bool hasScreenshot,
    required DateTime capturedAt,
  }) {
    final buf = StringBuffer();
    final pkg = signal.packageName ?? 'unknown';
    final proc = signal.processName ?? pkg;
    final details = device.details;

    buf.writeln('# fScrcpy Crash Time Machine Report');
    buf.writeln();
    buf.writeln('## 1. Crash Overview');
    buf.writeln();
    buf.writeln('| Field | Value |');
    buf.writeln('| :--- | :--- |');
    buf.writeln('| **Captured At** | `${capturedAt.toIso8601String()}` |');
    buf.writeln('| **fScrcpy Version** | `${AppVersion.full}` |');
    buf.writeln('| **Crash Type** | `${signal.kind.label}` |');
    buf.writeln('| **Application Package** | `$pkg` |');
    buf.writeln('| **Process / PID** | `$proc` (PID: `${signal.pid ?? "unknown"}`) |');
    buf.writeln('| **Summary** | ${_escapeMdCell(signal.summary)} |');
    buf.writeln(
      '| **Top Activity (Pre-Crash)** | `${foregroundActivityBeforeCrash ?? stackSnapshot.topResumedActivity ?? "unknown"}` |',
    );
    buf.writeln(
      '| **Top Resumed (At Dump)** | `${stackSnapshot.topResumedActivity ?? "unknown"}` |',
    );
    buf.writeln(
      '| **Device** | `${device.displayName}` (`${device.serial}`, UID: `${device.deviceUid}`) |',
    );
    if (details != null) {
      buf.writeln(
        '| **Android / API / ABI** | Android `${details.androidVersion ?? "?"}` (API `${details.sdkInt ?? "?"}`) · `${details.abi ?? "?"}` |',
      );
      buf.writeln(
        '| **Display / Battery** | `${details.screenResolution ?? "?"}` (${details.screenDensity ?? "?"} dpi) · Battery `${details.batteryLevel ?? "?"}%` |',
      );
    }
    buf.writeln();

    buf.writeln('## 2. Artifacts in This Folder');
    buf.writeln();
    if (hasScreenshot) {
      buf.writeln('- **Crash Moment Screenshot**: [screenshot.png](./screenshot.png)');
    }
    buf.writeln('- **Full Activity / Task / Fragment / View Dump**: [activity_stack_dump.txt](./activity_stack_dump.txt)');
    buf.writeln('- **Full Rolling + Crash Logcat**: [logcat_crash.txt](./logcat_crash.txt)');
    buf.writeln();

    buf.writeln('## 3. Exception & Stack Trace');
    buf.writeln();
    buf.writeln('```text');
    for (final line in crashStackLines) {
      buf.writeln(line);
    }
    buf.writeln('```');
    buf.writeln();

    buf.writeln('## 4. Activity Lifecycle Timeline (Time Machine Trail)');
    buf.writeln();
    if (activityTimeline.isEmpty) {
      buf.writeln('_No Activity lifecycle events were observed prior to this crash._');
    } else {
      buf.writeln(
        'Recorded **${activityTimeline.length}** Activity/Process lifecycle events leading up to the crash:',
      );
      buf.writeln();
      buf.writeln('| Timestamp | Event | Package | Component / Activity | Task | Details |');
      buf.writeln('| :--- | :--- | :--- | :--- | :--- | :--- |');
      for (final item in activityTimeline) {
        final isTarget = pkg != 'unknown' && item.packageName == pkg;
        final evCell = isTarget ? '**`${item.eventType}`**' : '`${item.eventType}`';
        buf.writeln(
          '| `${item.timestamp}` | $evCell | `${_escapeMdCell(item.packageName)}` | `${_escapeMdCell(item.component)}` | `${item.taskId ?? "-"}` | ${_escapeMdCell(item.details)} |',
        );
      }
    }
    buf.writeln();

    buf.writeln('## 5. Task & Activity Back Stack Snapshot');
    buf.writeln();
    if (stackSnapshot.taskStackLines.isEmpty) {
      buf.writeln('_No task stack entries parsed (see `activity_stack_dump.txt` for raw output)._');
    } else {
      buf.writeln('```text');
      for (final line in stackSnapshot.taskStackLines) {
        buf.writeln(line);
      }
      buf.writeln('```');
    }
    buf.writeln();

    buf.writeln('## 6. Top Activity & Active Fragments (`dumpsys activity top`)');
    buf.writeln();
    if (stackSnapshot.topActivityHeaderLines.isNotEmpty) {
      buf.writeln('### Top Activity Header');
      buf.writeln('```text');
      for (final line in stackSnapshot.topActivityHeaderLines) {
        buf.writeln(line);
      }
      buf.writeln('```');
      buf.writeln();
    }
    if (stackSnapshot.activeFragments.isNotEmpty) {
      buf.writeln('### Active / Added Fragments & Back Stack');
      buf.writeln('```text');
      for (final line in stackSnapshot.activeFragments) {
        buf.writeln(line);
      }
      buf.writeln('```');
      buf.writeln();
    } else {
      buf.writeln('_No active Fragments reported in top Activity dump._');
      buf.writeln();
    }

    return buf.toString();
  }

  static String _escapeMdCell(String value) {
    return value.replaceAll('|', '\\|').replaceAll('\n', ' ').trim();
  }
}
