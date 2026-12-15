import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:fscrcpy/core/scrcpy/rolling_record_ring.dart';
import 'package:path/path.dart' as p;

void main() {
  group('RollingRecordRing', () {
    test('prunes expired segments on disk and selects recent 30s window',
        () async {
      final tmp = await Directory.systemTemp.createTemp('fscrcpy_ring_test_');
      try {
        final ring = RollingRecordRing(
          tempDir: tmp,
          segmentSeconds: 15,
          maxWindowSeconds: 30,
          maxRetainedSegments: 3,
        );

        final createdPaths = <String>[];
        final baseTime = DateTime(2026, 12, 15, 15, 0, 0);
        for (var i = 0; i < 4; i++) {
          final alloc = await ring.allocateNextSegmentPath();
          final file = File(alloc.path);
          await file.writeAsBytes(List<int>.filled(1024 * (i + 1), i + 1));
          createdPaths.add(alloc.path);
          await ring.addFinalizedSegment(
            RollingRecordSegment(
              index: alloc.index,
              filePath: alloc.path,
              startedAt: baseTime.add(Duration(seconds: i * 15)),
              endedAt: baseTime.add(Duration(seconds: (i + 1) * 15)),
              sizeBytes: 1024 * (i + 1),
            ),
          );
        }

        // Only 3 newest segments retained; oldest evicted and deleted from disk.
        expect(ring.segments, hasLength(3));
        expect(await File(createdPaths[0]).exists(), isFalse);
        expect(await File(createdPaths[1]).exists(), isTrue);
        expect(await File(createdPaths[3]).exists(), isTrue);

        // Selecting 30s window returns the newest 2 segments (2 x 15s = 30s) in order.
        final window = ring.selectSegmentsForWindow(30);
        expect(window, hasLength(2));
        expect(window[0].index, 3);
        expect(window[1].index, 4);

        await ring.clearAndDispose();
        expect(await tmp.exists(), isFalse);
      } finally {
        if (await tmp.exists()) {
          await tmp.delete(recursive: true);
        }
      }
    });

    test('exports merged single MP4 when concat succeeds, and multi-clip fallback otherwise',
        () async {
      final tmp = await Directory.systemTemp.createTemp('fscrcpy_ring_exp_');
      try {
        final ringDir = Directory(p.join(tmp.path, 'ring'));
        final ring = RollingRecordRing(tempDir: ringDir);
        final baseTime = DateTime(2026, 12, 15, 15, 10, 0);

        for (var i = 0; i < 2; i++) {
          final alloc = await ring.allocateNextSegmentPath();
          await File(alloc.path).writeAsBytes(List<int>.filled(2048, 0x41 + i));
          await ring.addFinalizedSegment(
            RollingRecordSegment(
              index: alloc.index,
              filePath: alloc.path,
              startedAt: baseTime.add(Duration(seconds: i * 15)),
              endedAt: baseTime.add(Duration(seconds: (i + 1) * 15)),
              sizeBytes: 2048,
            ),
          );
        }

        // Case 1: Concat succeeds -> single last_30s.mp4 + logcat_window.txt
        final mergedOut = Directory(p.join(tmp.path, 'out_merged'));
        final mergedRes = await ring.exportSnapshot(
          outputDir: mergedOut,
          logcatContent: '12-15 15:10:01.000 I/Demo: hello\n',
          tryConcatMp4: (inputs, outPath) async {
            expect(inputs, hasLength(2));
            await File(outPath).writeAsBytes(List<int>.filled(4096, 0x66));
            return true;
          },
        );
        expect(mergedRes.mergedSingleFile, isTrue);
        expect(mergedRes.videoPaths, hasLength(1));
        expect(p.basename(mergedRes.videoPaths.first), 'last_30s.mp4');
        expect(mergedRes.logcatPath, isNotNull);
        expect(await File(mergedRes.logcatPath!).exists(), isTrue);

        // Case 2: No ffmpeg (concat returns false) -> fallback clip_01.mp4 & clip_02.mp4
        final fallbackOut = Directory(p.join(tmp.path, 'out_fallback'));
        final fallbackRes = await ring.exportSnapshot(
          outputDir: fallbackOut,
          logcatContent: '12-15 15:10:02.000 E/Demo: glitch\n',
          tryConcatMp4: (_, _) async => false,
        );
        expect(fallbackRes.mergedSingleFile, isFalse);
        expect(fallbackRes.videoPaths, hasLength(2));
        expect(p.basename(fallbackRes.videoPaths[0]), 'clip_01.mp4');
        expect(p.basename(fallbackRes.videoPaths[1]), 'clip_02.mp4');
        expect(await File(p.join(fallbackOut.path, 'clip_info.txt')).exists(), isTrue);

        await ring.clearAndDispose();
      } finally {
        if (await tmp.exists()) {
          await tmp.delete(recursive: true);
        }
      }
    });
  });
}
