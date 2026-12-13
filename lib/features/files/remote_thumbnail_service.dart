import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../core/adb/adb_sync_client.dart';

/// Disk-backed, bounded-concurrency remote thumbnail loader for Android images.
///
/// Shares the exact same deterministic fingerprint cache directory
/// (`<TempDir>/fscrcpy_preview/`) as [RemoteImagePreviewDialog], so clicking a
/// thumbnailed photo opens the full-resolution viewer in 0ms while keeping Dart
/// heap memory tiny (stores only file paths, never raw multi-MB byte buffers).
class RemoteThumbnailService {
  RemoteThumbnailService({
    required AdbSyncClient syncClient,
    this.maxConcurrent = 2,
    this.maxAutoThumbBytes = 8 * 1024 * 1024,
  }) : _syncClient = syncClient;

  final AdbSyncClient _syncClient;
  final int maxConcurrent;
  final int maxAutoThumbBytes;

  final LinkedHashMap<String, String> _pathCache =
      LinkedHashMap<String, String>();
  final Map<String, Future<String?>> _inFlight = <String, Future<String?>>{};
  final List<_ThumbJob> _queue = <_ThumbJob>[];

  int _activeWorkers = 0;
  int _epoch = 0;
  String? _cacheDirPath;

  static const int _maxMemEntries = 400;

  static bool supportsAutoThumbnail(
    AdbSyncEntry entry, {
    int maxBytes = 8 * 1024 * 1024,
  }) {
    if (entry.isDirectory || entry.isSymlink) return false;
    if (entry.size <= 0 || entry.size > maxBytes) return false;
    final ext = p.extension(entry.name).toLowerCase();
    return ext == '.png' ||
        ext == '.jpg' ||
        ext == '.jpeg' ||
        ext == '.webp' ||
        ext == '.gif' ||
        ext == '.bmp';
  }

  /// Drops queued thumbnail requests from a previous folder or device so newly
  /// visible thumbnails take immediate priority over stale ones.
  void resetQueue() {
    _epoch++;
    for (final job in _queue) {
      if (!job.completer.isCompleted) {
        job.completer.complete(null);
      }
      _inFlight.remove(job.key);
    }
    _queue.clear();
  }

  /// Computes the deterministic cache path shared with full-resolution preview.
  static Future<String> resolveSharedCachePath(
    String serial,
    AdbSyncEntry entry,
  ) async {
    final tempRoot = await getTemporaryDirectory();
    final cacheDir = Directory(p.join(tempRoot.path, 'fscrcpy_preview'));
    if (!await cacheDir.exists()) {
      await cacheDir.create(recursive: true);
    }
    final fingerprint = _fingerprint(serial, entry);
    final safeName = entry.name.replaceAll(RegExp(r'[<>:"/\\|?*]'), '_');
    return p.join(cacheDir.path, '${fingerprint}_$safeName');
  }

  static String _fingerprint(String serial, AdbSyncEntry entry) {
    return sha1
        .convert(
          utf8.encode(
            '$serial|${entry.fullPath}|${entry.size}|${entry.modifiedAt.millisecondsSinceEpoch}',
          ),
        )
        .toString()
        .substring(0, 12);
  }

  /// Synchronously returns a cached local file path if already resolved in RAM.
  String? peekCachedPath(String serial, AdbSyncEntry entry) {
    final key = _fingerprint(serial, entry);
    final hit = _pathCache.remove(key);
    if (hit != null) {
      _pathCache[key] = hit;
    }
    return hit;
  }

  /// Loads (or returns cached) local file path for [entry]. Returns `null` if
  /// unsupported, cancelled due to navigation, or unreadable.
  Future<String?> getThumbnailFilePath({
    required String serial,
    required AdbSyncEntry entry,
    bool isRunAs = false,
  }) {
    if (isRunAs || !supportsAutoThumbnail(entry, maxBytes: maxAutoThumbBytes)) {
      return Future<String?>.value(null);
    }

    final key = _fingerprint(serial, entry);
    final memHit = peekCachedPath(serial, entry);
    if (memHit != null) {
      return Future<String?>.value(memHit);
    }

    final existing = _inFlight[key];
    if (existing != null) return existing;

    final completer = Completer<String?>();
    final job = _ThumbJob(
      key: key,
      serial: serial,
      entry: entry,
      epoch: _epoch,
      completer: completer,
    );
    _inFlight[key] = completer.future;
    _queue.add(job);
    _pump();
    return completer.future;
  }

  void _pump() {
    while (_activeWorkers < maxConcurrent && _queue.isNotEmpty) {
      // LIFO order prioritizes items most recently scrolled into the viewport.
      final job = _queue.removeLast();
      if (job.epoch != _epoch) {
        if (!job.completer.isCompleted) {
          job.completer.complete(null);
        }
        _inFlight.remove(job.key);
        continue;
      }
      _activeWorkers++;
      unawaited(_execute(job));
    }
  }

  Future<void> _execute(_ThumbJob job) async {
    try {
      final cacheDir = await _ensureCacheDir();
      final safeName = job.entry.name.replaceAll(RegExp(r'[<>:"/\\|?*]'), '_');
      final cachePath = p.join(cacheDir, '${job.key}_$safeName');
      final cacheFile = File(cachePath);

      if (await cacheFile.exists() &&
          await cacheFile.length() == job.entry.size) {
        _remember(job.key, cachePath);
        if (!job.completer.isCompleted) {
          job.completer.complete(cachePath);
        }
        return;
      }

      if (job.epoch != _epoch) {
        if (!job.completer.isCompleted) {
          job.completer.complete(null);
        }
        return;
      }

      final partPath = '$cachePath.thumbpart';
      final partFile = File(partPath);
      try {
        await _syncClient.pullFile(
          serial: job.serial,
          remotePath: job.entry.fullPath,
          localPath: partPath,
        );
        if (await cacheFile.exists()) {
          await cacheFile.delete();
        }
        await partFile.rename(cachePath);
        _remember(job.key, cachePath);
        if (!job.completer.isCompleted) {
          job.completer.complete(cachePath);
        }
      } catch (_) {
        if (await partFile.exists()) {
          try {
            await partFile.delete();
          } catch (_) {}
        }
        if (!job.completer.isCompleted) {
          job.completer.complete(null);
        }
      }
    } catch (_) {
      if (!job.completer.isCompleted) {
        job.completer.complete(null);
      }
    } finally {
      _inFlight.remove(job.key);
      _activeWorkers--;
      _pump();
    }
  }

  Future<String> _ensureCacheDir() async {
    final cached = _cacheDirPath;
    if (cached != null) return cached;
    final tempRoot = await getTemporaryDirectory();
    final dir = Directory(p.join(tempRoot.path, 'fscrcpy_preview'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    _cacheDirPath = dir.path;
    return dir.path;
  }

  void _remember(String key, String path) {
    _pathCache.remove(key);
    _pathCache[key] = path;
    while (_pathCache.length > _maxMemEntries) {
      _pathCache.remove(_pathCache.keys.first);
    }
  }
}

class _ThumbJob {
  _ThumbJob({
    required this.key,
    required this.serial,
    required this.entry,
    required this.epoch,
    required this.completer,
  });

  final String key;
  final String serial;
  final AdbSyncEntry entry;
  final int epoch;
  final Completer<String?> completer;
}

/// Renders a lazy-loaded, downscaled thumbnail for an Android image entry,
/// smoothly falling back to [fallback] while loading or for non-image files.
class RemoteImageThumbnail extends StatefulWidget {
  const RemoteImageThumbnail({
    super.key,
    required this.serial,
    required this.entry,
    required this.service,
    required this.isRunAs,
    required this.width,
    required this.height,
    required this.borderRadius,
    required this.fallback,
  });

  final String serial;
  final AdbSyncEntry entry;
  final RemoteThumbnailService service;
  final bool isRunAs;
  final double width;
  final double height;
  final double borderRadius;
  final Widget fallback;

  @override
  State<RemoteImageThumbnail> createState() => _RemoteImageThumbnailState();
}

class _RemoteImageThumbnailState extends State<RemoteImageThumbnail> {
  String? _filePath;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _resolve();
  }

  @override
  void didUpdateWidget(covariant RemoteImageThumbnail oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.serial != widget.serial ||
        oldWidget.entry.fullPath != widget.entry.fullPath ||
        oldWidget.entry.size != widget.entry.size ||
        oldWidget.entry.modifiedAt != widget.entry.modifiedAt ||
        oldWidget.isRunAs != widget.isRunAs) {
      _filePath = null;
      _failed = false;
      _resolve();
    }
  }

  void _resolve() {
    if (widget.isRunAs || !RemoteThumbnailService.supportsAutoThumbnail(widget.entry)) {
      return;
    }
    final instant = widget.service.peekCachedPath(widget.serial, widget.entry);
    if (instant != null) {
      _filePath = instant;
      return;
    }
    final targetPath = widget.entry.fullPath;
    final targetSerial = widget.serial;
    unawaited(
      widget.service
          .getThumbnailFilePath(
            serial: targetSerial,
            entry: widget.entry,
            isRunAs: widget.isRunAs,
          )
          .then((resolved) {
        if (!mounted ||
            resolved == null ||
            widget.entry.fullPath != targetPath ||
            widget.serial != targetSerial) {
          return;
        }
        setState(() => _filePath = resolved);
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final path = _filePath;
    if (path == null || _failed) {
      return widget.fallback;
    }

    final dpr = MediaQuery.devicePixelRatioOf(context).clamp(1.0, 2.5);
    final decodeW = (widget.width * dpr).round().clamp(64, 320);

    return ClipRRect(
      borderRadius: BorderRadius.circular(widget.borderRadius),
      child: SizedBox(
        width: widget.width,
        height: widget.height,
        child: Image.file(
          File(path),
          key: ValueKey(path),
          width: widget.width,
          height: widget.height,
          fit: BoxFit.cover,
          cacheWidth: decodeW,
          filterQuality: FilterQuality.low,
          gaplessPlayback: true,
          errorBuilder: (_, _, _) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted && !_failed) {
                setState(() => _failed = true);
              }
            });
            return widget.fallback;
          },
        ),
      ),
    );
  }
}
