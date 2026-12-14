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

    test('supports live resizing, monotonic seq, and O(batch) incremental filtering', () {
      final buf = LogcatRingBuffer(maxCapacity: 5);
      final visible = IndexedRingBuffer<LogcatEntry>(maxCapacity: 5);
      final matcher = LogcatFilterMatcher(minLevel: LogcatLevel.warn);

      final batch1 = buf.addRawLines(const [
        '12-13 10:00:00.001  100  100 I TagA: info1',
        '12-13 10:00:00.002  100  100 W TagA: warn1',
        '12-13 10:00:00.003  100  100 E TagA: err1',
        '12-13 10:00:00.004  100  100 D TagA: dbg1',
        '12-13 10:00:00.005  100  100 W TagA: warn2',
      ]);
      for (final e in batch1) {
        if (matcher.matches(e)) visible.addLast(e);
      }
      expect(buf.length, 5);
      expect(buf.firstSeq, 1);
      expect(visible.map((e) => e.message).toList(), ['warn1', 'err1', 'warn2']);

      // Shrink capacity from 5 -> 3: keeps newest 3 entries (seq 3, 4, 5).
      final evicted = buf.setMaxCapacity(3);
      expect(evicted, 2);
      expect(buf.length, 3);
      expect(buf.firstSeq, 3);
      while (visible.isNotEmpty && visible.first.seq < buf.firstSeq) {
        visible.removeFirst();
      }
      expect(visible.map((e) => e.message).toList(), ['err1', 'warn2']);

      // Expand capacity back to 10 without losing retained entries.
      expect(buf.setMaxCapacity(10), 0);
      expect(buf.maxCapacity, 10);
      expect(buf.length, 3);
      expect(buf[0].message, 'err1');
      expect(buf[2].message, 'warn2');
    });
  });

  group('IndexedRingBuffer', () {
    test('grows lazily, wraps around accurately, and indexes in O(1)', () {
      final ring = IndexedRingBuffer<int>(maxCapacity: 600);
      for (var i = 0; i < 1000; i++) {
        ring.addLast(i);
      }
      expect(ring.length, 600);
      expect(ring.first, 400);
      expect(ring.last, 999);
      expect(ring[0], 400);
      expect(ring[299], 699);
      expect(ring[599], 999);
    });
  });
}
