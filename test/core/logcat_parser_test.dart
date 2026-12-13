import 'package:flutter_test/flutter_test.dart';
import 'package:fscrcpy/core/adb/logcat_parser.dart';

void main() {
  group('LogcatParser', () {
    test('parses standard threadtime lines and preserves continuation metadata', () {
      final first = LogcatParser.parseLine(
        '12-13 16:45:12.345  1234  5678 E AndroidRuntime: FATAL EXCEPTION: main',
      );
      expect(first.timestamp, '12-13 16:45:12.345');
      expect(first.pid, 1234);
      expect(first.tid, 5678);
      expect(first.level, LogcatLevel.error);
      expect(first.tag, 'AndroidRuntime');
      expect(first.message, 'FATAL EXCEPTION: main');

      final cont = LogcatParser.parseLine(
        '\tat com.example.MainActivity.onCreate(MainActivity.kt:42)',
        previous: first,
      );
      expect(cont.pid, 1234);
      expect(cont.level, LogcatLevel.error);
      expect(cont.tag, 'AndroidRuntime');
    });
  });

  group('LogcatRingBuffer', () {
    test('evicts oldest entries once maxCapacity is exceeded', () {
      final buf = LogcatRingBuffer(maxCapacity: 3);
      buf.addRawLines(const [
        '12-13 10:00:00.001  100  100 I TagA: msg1',
        '12-13 10:00:00.002  100  100 I TagA: msg2',
        '12-13 10:00:00.003  100  100 I TagA: msg3',
        '12-13 10:00:00.004  200  200 W TagB: msg4',
      ]);
      expect(buf.length, 3);
      final all = buf.filter();
      expect(all.map((e) => e.message).toList(), ['msg2', 'msg3', 'msg4']);
    });

    test('filters by level, tracked PID, keyword, and regex safely', () {
      final buf = LogcatRingBuffer(maxCapacity: 20);
      buf.addRawLines(const [
        '12-13 10:00:00.001  100  100 D Net: GET /api/v1/user',
        '12-13 10:00:00.002  100  100 W Net: retry attempt 2',
        '12-13 10:00:00.003  200  200 E Auth: token expired 401',
      ]);

      expect(buf.filter(minLevel: LogcatLevel.warn).length, 2);
      expect(buf.filter(trackedPids: {100}).length, 2);
      expect(buf.filter(query: 'token', useRegex: false).length, 1);
      expect(buf.filter(query: r'attempt\s+\d+', useRegex: true).length, 1);
      // Invalid regex while typing must return empty cleanly without throwing.
      expect(buf.filter(query: '[unclosed(', useRegex: true), isEmpty);
    });
  });
}
