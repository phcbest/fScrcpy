import 'dart:io';

import 'package:path/path.dart' as p;

/// Metadata for one finalized MP4 segment inside a rolling capture ring.
class RollingRecordSegment {
  const RollingRecordSegment({
    required this.index,
    required this.filePath,
    required this.startedAt,
    required this.endedAt,
    required this.sizeBytes,
  });

  final int index;
  final String filePath;
  final DateTime startedAt;
  final DateTime endedAt;
  final int sizeBytes;

  int get durationSeconds {
    final secs = endedAt.difference(startedAt).inSeconds;
    return secs < 1 ? 1 : secs;
  }
}

/// Result of exporting the most recent ~30s rolling clip + synchronized logcat.
class RollingRecordExportResult {
  const RollingRecordExportResult({
    required this.outputDir,
    required this.videoPaths,
    required this.mergedSingleFile,
    required this.estimatedDurationSeconds,
    this.logcatPath,
  });

  final String outputDir;
  final List<String> videoPaths;
  final bool mergedSingleFile;
  final int estimatedDurationSeconds;
  final String? logcatPath;

  String get primaryPath =>
      videoPaths.isNotEmpty ? videoPaths.first : outputDir;
}

/// Pure-Dart circular MP4 segment ring manager.
///
/// Keeps only the most recent finalized segments needed to cover
/// [maxWindowSeconds] (plus one safety segment during rollover) and prunes
/// expired segment files on disk automatically.
class RollingRecordRing {
  RollingRecordRing({
    required this.tempDir,
    this.segmentSeconds = 15,
    this.maxWindowSeconds = 30,
    this.maxRetainedSegments = 3,
  });

  final Directory tempDir;
  final int segmentSeconds;
  final int maxWindowSeconds;
  final int maxRetainedSegments;

  final List<RollingRecordSegment> _segments = <RollingRecordSegment>[];
  int _nextIndex = 0;

  List<RollingRecordSegment> get segments =>
      List<RollingRecordSegment>.unmodifiable(_segments);

  int get totalBufferedSeconds {
    var sum = 0;
    for (final s in _segments) {
      sum += s.durationSeconds;
    }
    return sum;
  }

  /// Allocates the next segment path inside [tempDir].
  Future<({int index, String path})> allocateNextSegmentPath() async {
    if (!await tempDir.exists()) {
      await tempDir.create(recursive: true);
    }
    final idx = ++_nextIndex;
    final name = 'seg_${idx.toString().padLeft(4, '0')}.mp4';
    return (index: idx, path: p.join(tempDir.path, name));
  }

  /// Registers a finalized segment and immediately deletes expired old segments.
  Future<void> addFinalizedSegment(RollingRecordSegment segment) async {
    if (segment.sizeBytes <= 0) {
      await _safeDeleteFile(segment.filePath);
      return;
    }
    _segments.add(segment);
    await pruneExpiredSegments();
  }

  /// Drops segments beyond [maxRetainedSegments] and deletes their backing files.
  Future<void> pruneExpiredSegments() async {
    while (_segments.length > maxRetainedSegments) {
      final evicted = _segments.removeAt(0);
      await _safeDeleteFile(evicted.filePath);
    }
  }

  /// Selects the newest finalized segments (returned in chronological order)
  /// covering at least [targetSeconds].
  List<RollingRecordSegment> selectSegmentsForWindow([int? targetSeconds]) {
    final target = targetSeconds ?? maxWindowSeconds;
    if (_segments.isEmpty) return const <RollingRecordSegment>[];
    final chosen = <RollingRecordSegment>[];
    var accumulated = 0;
    for (var i = _segments.length - 1; i >= 0; i--) {
      final seg = _segments[i];
      chosen.add(seg);
      accumulated += seg.durationSeconds;
      if (accumulated >= target) break;
    }
    return chosen.reversed.toList(growable: false);
  }

  /// Exports the recent rolling window into [outputDir], optionally merging
  /// multiple segments losslessly via [tryConcatMp4] (e.g. `ffmpeg -c copy`).
  Future<RollingRecordExportResult> exportSnapshot({
    required Directory outputDir,
    String? logcatContent,
    List<String> extraMetadataLines = const <String>[],
    Future<bool> Function(List<String> inputPaths, String outputPath)?
        tryConcatMp4,
  }) async {
    final selected = selectSegmentsForWindow(maxWindowSeconds);
    final existing = <RollingRecordSegment>[];
    for (final seg in selected) {
      final f = File(seg.filePath);
      if (await f.exists() && await f.length() > 0) {
        existing.add(seg);
      }
    }
    if (existing.isEmpty) {
      throw StateError('No finalized rolling recording segments available yet.');
    }

    await outputDir.create(recursive: true);

    var estSeconds = 0;
    for (final s in existing) {
      estSeconds += s.durationSeconds;
    }

    final exportedVideos = <String>[];
    var mergedSingle = false;

    if (existing.length == 1) {
      final dest = p.join(outputDir.path, 'last_30s.mp4');
      await File(existing.first.filePath).copy(dest);
      exportedVideos.add(dest);
      mergedSingle = true;
    } else {
      final mergedDest = p.join(outputDir.path, 'last_30s.mp4');
      var concatOk = false;
      if (tryConcatMp4 != null) {
        try {
          concatOk = await tryConcatMp4(
            existing.map((e) => e.filePath).toList(growable: false),
            mergedDest,
          );
        } catch (_) {
          concatOk = false;
        }
      }
      if (concatOk &&
          await File(mergedDest).exists() &&
          await File(mergedDest).length() > 0) {
        exportedVideos.add(mergedDest);
        mergedSingle = true;
      } else {
        for (var i = 0; i < existing.length; i++) {
          final dest = p.join(
            outputDir.path,
            'clip_${(i + 1).toString().padLeft(2, '0')}.mp4',
          );
          await File(existing[i].filePath).copy(dest);
          exportedVideos.add(dest);
        }
      }
    }

    String? logcatPath;
    if (logcatContent != null && logcatContent.trim().isNotEmpty) {
      final logFile = File(p.join(outputDir.path, 'logcat_window.txt'));
      await logFile.writeAsString(logcatContent, flush: true);
      logcatPath = logFile.path;
    }

    final meta = StringBuffer()
      ..writeln('fScrcpy Time Machine 30s Rolling Clip')
      ..writeln('Exported At: ${DateTime.now().toIso8601String()}')
      ..writeln('Estimated Window: ~${estSeconds}s (${existing.length} segment(s))')
      ..writeln('Merged Single MP4: $mergedSingle');
    for (final line in extraMetadataLines) {
      meta.writeln(line);
    }
    meta.writeln('Files:');
    for (final v in exportedVideos) {
      meta.writeln('  - ${p.basename(v)}');
    }
    if (logcatPath != null) {
      meta.writeln('  - ${p.basename(logcatPath)}');
    }
    await File(p.join(outputDir.path, 'clip_info.txt'))
        .writeAsString(meta.toString(), flush: true);

    return RollingRecordExportResult(
      outputDir: outputDir.path,
      videoPaths: List<String>.unmodifiable(exportedVideos),
      mergedSingleFile: mergedSingle,
      estimatedDurationSeconds: estSeconds,
      logcatPath: logcatPath,
    );
  }

  /// Removes all buffered segments and deletes [tempDir].
  Future<void> clearAndDispose() async {
    _segments.clear();
    try {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    } catch (_) {}
  }

  static Future<void> _safeDeleteFile(String path) async {
    try {
      final f = File(path);
      if (await f.exists()) {
        await f.delete();
      }
    } catch (_) {}
  }
}
