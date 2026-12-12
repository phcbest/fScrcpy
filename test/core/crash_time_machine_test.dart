import 'package:flutter_test/flutter_test.dart';
import 'package:fscrcpy/core/adb/crash_time_machine_parser.dart';
import 'package:fscrcpy/core/adb/models/adb_device.dart';
import 'package:fscrcpy/core/storage/app_settings_store.dart';

void main() {
  group('CrashTimeMachineParser - Activity events', () {
    test('parses wm_create_activity with TaskId, Action, and URI', () {
      const line =
          '12-13 01:12:36.200  1234  5678 I wm_create_activity: '
          '[0,87654321,42,com.example.shop/.ui.OrderDetailActivity,'
          'android.intent.action.VIEW,NULL,shop://order/9527,268435456]';

      final entry = CrashTimeMachineParser.parseActivityEventLine(line);
      expect(entry, isNotNull);
      expect(entry!.timestamp, '12-13 01:12:36.200');
      expect(entry.eventType, 'CREATE');
      expect(entry.packageName, 'com.example.shop');
      expect(entry.component, 'com.example.shop/.ui.OrderDetailActivity');
      expect(entry.taskId, '42');
      expect(entry.details, contains('action=android.intent.action.VIEW'));
      expect(entry.details, contains('uri=shop://order/9527'));
      expect(entry.isForegroundActivityEvent, isTrue);
    });

    test('parses wm_on_resume_called class name into packageName', () {
      const line =
          '12-13 01:12:36.410  9988  9988 I wm_on_resume_called: '
          '[87654321,com.example.shop.ui.OrderDetailActivity,RESUME_ACTIVITY,6]';

      final entry = CrashTimeMachineParser.parseActivityEventLine(line);
      expect(entry, isNotNull);
      expect(entry!.eventType, 'ON_RESUME');
      expect(entry.packageName, 'com.example.shop.ui');
      expect(entry.details, contains('6ms'));
    });

    test('parses wm_set_resumed_activity and wm_finish_activity', () {
      const resumed =
          '12-13 01:12:36.420  1234  5678 I wm_set_resumed_activity: '
          '[0,com.example.shop/.ui.OrderDetailActivity,resumeTopActivity]';
      const finished =
          '12-13 01:12:38.100  1234  5678 I wm_finish_activity: '
          '[0,87654321,42,com.example.shop/.ui.OrderDetailActivity,app-request]';

      final r = CrashTimeMachineParser.parseActivityEventLine(resumed);
      expect(r?.eventType, 'RESUMED');
      expect(r?.packageName, 'com.example.shop');

      final f = CrashTimeMachineParser.parseActivityEventLine(finished);
      expect(f?.eventType, 'FINISH');
      expect(f?.taskId, '42');
      expect(f?.details, 'app-request');
    });
  });

  group('CrashTimeMachineParser - Crash detection', () {
    test('detects Java FATAL EXCEPTION and extracts Process/PID metadata', () {
      const fatalLine =
          '12-13 01:14:10.123  9988  9988 E AndroidRuntime: '
          'FATAL EXCEPTION: main';
      const processLine =
          '12-13 01:14:10.124  9988  9988 E AndroidRuntime: '
          'Process: com.example.shop:checkout, PID: 9988';

      final signal = CrashTimeMachineParser.detectCrashSignal(fatalLine);
      expect(signal, isNotNull);
      expect(signal!.kind, CrashKind.javaException);
      expect(signal.pid, 9988);

      final meta = CrashTimeMachineParser.extractJavaProcessMeta(processLine);
      expect(meta, isNotNull);
      expect(meta!.processName, 'com.example.shop:checkout');
      expect(meta.packageName, 'com.example.shop');
      expect(meta.pid, 9988);
    });

    test('detects structured am_crash event', () {
      const amCrash =
          '12-13 01:14:10.140  1234  5678 I am_crash: '
          '[0,9988,com.example.shop,818462278,java.lang.IllegalStateException,'
          'Fragment not attached,OrderDetailActivity.kt,142]';

      final signal = CrashTimeMachineParser.detectCrashSignal(amCrash);
      expect(signal, isNotNull);
      expect(signal!.kind, CrashKind.javaException);
      expect(signal.packageName, 'com.example.shop');
      expect(signal.pid, 9988);
      expect(signal.summary, contains('IllegalStateException'));
      expect(signal.summary, contains('OrderDetailActivity.kt:142'));
    });

    test('detects native signal crash and tombstone process line', () {
      const sigLine =
          '12-13 01:14:12.001  7777  7788 F libc    : '
          'Fatal signal 11 (SIGSEGV), code 1 (SEGV_MAPERR), fault addr 0x0 in tid 7788 (RenderThread), pid 7777 (com.example.shop)';
      const procLine =
          '12-13 01:14:12.110  2222  2222 F DEBUG   : '
          'pid: 7777, tid: 7788, name: RenderThread  >>> com.example.shop <<<';

      final signal = CrashTimeMachineParser.detectCrashSignal(sigLine);
      expect(signal, isNotNull);
      expect(signal!.kind, CrashKind.nativeCrash);
      expect(signal.pid, 7777);
      expect(signal.packageName, 'com.example.shop');

      expect(
        CrashTimeMachineParser.extractNativeProcessName(procLine),
        'com.example.shop',
      );
    });

    test('detects ANR from ActivityManager and am_anr', () {
      const anrLine =
          '12-13 01:15:00.500  1234  1288 E ActivityManager: '
          'ANR in com.example.shop (com.example.shop/.ui.MainActivity)';
      final signal = CrashTimeMachineParser.detectCrashSignal(anrLine);
      expect(signal, isNotNull);
      expect(signal!.kind, CrashKind.anr);
      expect(signal.packageName, 'com.example.shop');
    });
  });

  group('CrashTimeMachineParser - Dumpsys & Markdown report', () {
    test('parses Activity stack and active Fragments and renders report.md', () {
      const activitiesDump = '''
Display #0 (activities from top to bottom):
  * Task{abc123 #42 type=standard A=10234:com.example.shop}
    * Hist #1: ActivityRecord{def456 u0 com.example.shop/.ui.OrderDetailActivity t42}
      Intent { act=android.intent.action.VIEW dat=shop://order/9527 cmp=com.example.shop/.ui.OrderDetailActivity }
      mState=RESUMED
    * Hist #0: ActivityRecord{ghi789 u0 com.example.shop/.ui.MainActivity t42}
      mState=STOPPED
  topResumedActivity=ActivityRecord{def456 u0 com.example.shop/.ui.OrderDetailActivity t42}
''';
      const topDump = '''
TASK 10234:com.example.shop id=42 userId=0
  ACTIVITY com.example.shop/.ui.OrderDetailActivity def456 pid=9988
    Local Activity 112233 State:
      mResumed=true mStopped=false
    Active Fragments:
      #0: OrderSummaryFragment{aa11bb} (id=0x7f090123)
      #1: PaymentSheetDialogFragment{cc22dd} (tag=pay_sheet)
    View Hierarchy:
      DecorView@123456
''';

      final snapshot = CrashTimeMachineParser.parseActivityDumps(
        activitiesDump: activitiesDump,
        topDump: topDump,
      );
      expect(
        snapshot.topResumedActivity,
        'com.example.shop/.ui.OrderDetailActivity',
      );
      expect(snapshot.taskStackLines.any((l) => l.contains('Hist #1')), isTrue);
      expect(
        snapshot.activeFragments.any((l) => l.contains('OrderSummaryFragment')),
        isTrue,
      );

      const device = ManagedDevice(
        deviceUid: '9defb867',
        raw: AdbDeviceRaw(
          serial: '9defb867',
          state: DeviceConnectionState.device,
          model: 'MI 9',
        ),
      );
      final report = CrashTimeMachineParser.buildMarkdownReport(
        device: device,
        signal: DetectedCrashSignal(
          kind: CrashKind.javaException,
          packageName: 'com.example.shop',
          processName: 'com.example.shop',
          pid: 9988,
          summary: 'NullPointerException: order is null',
          triggerLine: 'FATAL EXCEPTION: main',
          detectedAt: DateTime(2026, 12, 13, 1, 15),
        ),
        activityTimeline: const [
          ActivityTimelineEntry(
            timestamp: '12-13 01:14:58.100',
            eventType: 'CREATE',
            packageName: 'com.example.shop',
            component: 'com.example.shop/.ui.OrderDetailActivity',
            taskId: '42',
            details: 'uri=shop://order/9527',
            rawLine: 'raw',
          ),
        ],
        crashStackLines: const [
          'FATAL EXCEPTION: main',
          'java.lang.NullPointerException: order is null',
        ],
        stackSnapshot: snapshot,
        foregroundActivityBeforeCrash: 'com.example.shop/.ui.OrderDetailActivity',
        hasScreenshot: true,
        capturedAt: DateTime(2026, 12, 13, 1, 15, 1),
      );

      expect(report, contains('# fScrcpy Crash Time Machine Report'));
      expect(report, contains('com.example.shop/.ui.OrderDetailActivity'));
      expect(report, contains('OrderSummaryFragment'));
      expect(report, contains('[screenshot.png](./screenshot.png)'));
      expect(report, contains('NullPointerException: order is null'));
    });

    test('persists crashTimeMachine settings in AppSettings JSON', () {
      const disabled = AppSettings(
        crashTimeMachineEnabled: false,
        crashTimeMachineForegroundOnly: false,
      );
      final restored = AppSettings.fromJson(disabled.toJson());
      expect(restored.crashTimeMachineEnabled, isFalse);
      expect(restored.crashTimeMachineForegroundOnly, isFalse);

      final defaults = AppSettings.fromJson(const <String, dynamic>{});
      expect(defaults.crashTimeMachineEnabled, isTrue);
      expect(defaults.crashTimeMachineForegroundOnly, isTrue);
    });
  });
}
