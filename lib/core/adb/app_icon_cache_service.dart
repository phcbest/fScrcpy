import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'adb_socket_client.dart';
import 'apk_icon_extractor.dart';
import 'app_icon_normalizer.dart';

/// Cached visual identity of an installed Android package: normalized 96x96
/// squircle-ready PNG icon + localized display name (`android:label`).
class AppVisualInfo {
  const AppVisualInfo({
    this.iconBytes,
    this.label,
  });

  final Uint8List? iconBytes;
  final String? label;

  bool get isEmpty => iconBytes == null && (label == null || label!.isEmpty);
}

/// Two-level (in-memory LRU + persistent disk) cache for normalized app icons
/// and localized app display names, with bounded ADB concurrency.
class AppIconCacheService {
  AppIconCacheService(
    this._adbClient, {
    int maxConcurrent = 3,
    int maxMemoryEntries = 450,
    Future<Directory> Function()? cacheDirectoryProvider,
    Future<Uint8List> Function({
      required Uint8List rawIconBytes,
      Uint8List? backgroundBytes,
      int? backgroundColorArgb,
      bool isAdaptiveForeground,
    })? iconNormalizer,
  })  : _maxConcurrent = maxConcurrent,
        _maxMemoryEntries = maxMemoryEntries,
        _cacheDirectoryProvider = cacheDirectoryProvider,
        _iconNormalizer = iconNormalizer ?? AppIconNormalizer.normalize;

  static const String _diskCacheVersion = 'v2';

  final AdbSocketClient _adbClient;
  final int _maxConcurrent;
  final int _maxMemoryEntries;
  final Future<Directory> Function()? _cacheDirectoryProvider;
  final Future<Uint8List> Function({
    required Uint8List rawIconBytes,
    Uint8List? backgroundBytes,
    int? backgroundColorArgb,
    bool isAdaptiveForeground,
  }) _iconNormalizer;

  final LinkedHashMap<String, AppVisualInfo> _memoryCache =
      LinkedHashMap<String, AppVisualInfo>();
  final Map<String, Future<AppVisualInfo>> _inFlight =
      <String, Future<AppVisualInfo>>{};
  final Queue<Completer<void>> _waitQueue = Queue<Completer<void>>();
  int _activeWorkers = 0;

  Directory? _resolvedCacheDir;

  static String cacheKey(
    String packageName,
    String apkPath, {
    bool preferEnglish = false,
  }) {
    final lang = preferEnglish ? 'en' : 'zh';
    return '$packageName|$apkPath|$lang';
  }

  /// Synchronously peeks cached visual info from memory (prevents frame-1
  /// flicker during scroll/filter/layout switches).
  AppVisualInfo? peekVisualMemory(
    String packageName,
    String apkPath, {
    bool preferEnglish = false,
  }) {
    final key = cacheKey(packageName, apkPath, preferEnglish: preferEnglish);
    if (!_memoryCache.containsKey(key)) return null;
    final value = _memoryCache.remove(key)!;
    _memoryCache[key] = value;
    return value;
  }

  /// Backward-compatible synchronous memory peek for icon bytes only.
  Uint8List? peekMemory(
    String packageName,
    String apkPath, {
    bool preferEnglish = false,
  }) {
    return peekVisualMemory(
      packageName,
      apkPath,
      preferEnglish: preferEnglish,
    )?.iconBytes;
  }

  bool hasResolvedInMemory(
    String packageName,
    String apkPath, {
    bool preferEnglish = false,
  }) {
    return _memoryCache.containsKey(
      cacheKey(packageName, apkPath, preferEnglish: preferEnglish),
    );
  }

  /// Loads normalized icon + localized display name from memory -> disk -> device.
  Future<AppVisualInfo> getVisualInfo({
    required String serial,
    required String packageName,
    required String apkPath,
    bool preferEnglish = false,
  }) {
    final key = cacheKey(packageName, apkPath, preferEnglish: preferEnglish);
    if (_memoryCache.containsKey(key)) {
      return Future<AppVisualInfo>.value(
        peekVisualMemory(packageName, apkPath, preferEnglish: preferEnglish)!,
      );
    }
    final existing = _inFlight[key];
    if (existing != null) return existing;

    final future = _loadVisualInfoImpl(
      key: key,
      serial: serial,
      packageName: packageName,
      apkPath: apkPath,
      preferEnglish: preferEnglish,
    ).whenComplete(() {
      _inFlight.remove(key);
    });
    _inFlight[key] = future;
    return future;
  }

  /// Backward-compatible helper returning only normalized icon bytes.
  Future<Uint8List?> getIcon({
    required String serial,
    required String packageName,
    required String apkPath,
    bool preferEnglish = false,
  }) async {
    final info = await getVisualInfo(
      serial: serial,
      packageName: packageName,
      apkPath: apkPath,
      preferEnglish: preferEnglish,
    );
    return info.iconBytes;
  }

  /// Quickly hydrates cached labels (and icons) from local disk for a list of
  /// packages so instant search by app name works even before scrolling.
  Future<Map<String, String>> preloadDiskLabels(
    Iterable<({String packageName, String apkPath})> packages, {
    bool preferEnglish = false,
  }) async {
    final labels = <String, String>{};
    final dir = await _getCacheDir();
    if (dir == null) return labels;

    for (final pkg in packages) {
      final mem = peekVisualMemory(
        pkg.packageName,
        pkg.apkPath,
        preferEnglish: preferEnglish,
      );
      if (mem?.label != null && mem!.label!.isNotEmpty) {
        labels[pkg.packageName] = mem.label!;
        continue;
      }
      final key =
          cacheKey(pkg.packageName, pkg.apkPath, preferEnglish: preferEnglish);
      final meta = await _readMetaFromDisk(dir, key);
      if (meta != null && meta.label != null && meta.label!.isNotEmpty) {
        labels[pkg.packageName] = meta.label!;
      }
    }
    return labels;
  }

  Future<AppVisualInfo> _loadVisualInfoImpl({
    required String key,
    required String serial,
    required String packageName,
    required String apkPath,
    required bool preferEnglish,
  }) async {
    // Level 2: Persistent disk cache (instant across restarts).
    final diskHit = await _readFromDisk(key);
    if (diskHit != null) {
      _putMemory(key, diskHit);
      return diskHit;
    }

    // Level 3: Bounded remote ZIP range extraction + icon normalization.
    await _acquireSlot();
    try {
      final raw = await ApkIconExtractor.extractVisualMetadataFromDevice(
        adbClient: _adbClient,
        serial: serial,
        apkPath: apkPath,
        preferEnglish: preferEnglish,
      );
      Uint8List? normalizedIcon;
      if (raw.iconBytes != null) {
        normalizedIcon = await _iconNormalizer(
          rawIconBytes: raw.iconBytes!,
          backgroundBytes: raw.backgroundBytes,
          backgroundColorArgb: raw.backgroundColorArgb,
          isAdaptiveForeground: raw.isAdaptiveForeground,
        );
      }

      final info = AppVisualInfo(
        iconBytes: normalizedIcon,
        label: raw.label,
      );
      _putMemory(key, info);
      if (!info.isEmpty) {
        unawaited(_writeToDisk(key, info));
      }
      return info;
    } catch (_) {
      const empty = AppVisualInfo();
      _putMemory(key, empty);
      return empty;
    } finally {
      _releaseSlot();
    }
  }

  void _putMemory(String key, AppVisualInfo value) {
    _memoryCache.remove(key);
    _memoryCache[key] = value;
    while (_memoryCache.length > _maxMemoryEntries) {
      _memoryCache.remove(_memoryCache.keys.first);
    }
  }

  Future<void> _acquireSlot() async {
    if (_activeWorkers < _maxConcurrent) {
      _activeWorkers++;
      return;
    }
    final completer = Completer<void>();
    _waitQueue.addLast(completer);
    await completer.future;
  }

  void _releaseSlot() {
    if (_waitQueue.isNotEmpty) {
      final next = _waitQueue.removeFirst();
      if (!next.isCompleted) {
        next.complete();
      }
    } else if (_activeWorkers > 0) {
      _activeWorkers--;
    }
  }

  Future<Directory?> _getCacheDir() async {
    if (_resolvedCacheDir != null) return _resolvedCacheDir;
    try {
      final base = _cacheDirectoryProvider != null
          ? await _cacheDirectoryProvider()
          : await getApplicationSupportDirectory();
      final dir = Directory(p.join(base.path, 'app_icon_cache'));
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }
      _resolvedCacheDir = dir;
      return dir;
    } catch (_) {
      return null;
    }
  }

  String _diskBaseName(String key) {
    final hash = sha1.convert(utf8.encode(key)).toString();
    return '${_diskCacheVersion}_$hash';
  }

  Future<({String? label, bool hasIcon})?> _readMetaFromDisk(
    Directory dir,
    String key,
  ) async {
    try {
      final metaFile = File(p.join(dir.path, '${_diskBaseName(key)}.json'));
      if (!await metaFile.exists()) return null;
      final decoded = jsonDecode(await metaFile.readAsString());
      if (decoded is! Map<String, dynamic>) return null;
      final rawLabel = decoded['label']?.toString().trim();
      final hasIcon = decoded['hasIcon'] == true;
      return (
        label: (rawLabel == null || rawLabel.isEmpty) ? null : rawLabel,
        hasIcon: hasIcon,
      );
    } catch (_) {
      return null;
    }
  }

  Future<AppVisualInfo?> _readFromDisk(String key) async {
    try {
      final dir = await _getCacheDir();
      if (dir == null) return null;
      final meta = await _readMetaFromDisk(dir, key);
      if (meta == null) return null;

      Uint8List? iconBytes;
      if (meta.hasIcon) {
        final iconFile = File(p.join(dir.path, '${_diskBaseName(key)}.png'));
        if (!await iconFile.exists()) return null;
        final bytes = await iconFile.readAsBytes();
        if (!ApkIconExtractor.isSupportedRasterImage(bytes)) return null;
        iconBytes = bytes;
      }

      return AppVisualInfo(iconBytes: iconBytes, label: meta.label);
    } catch (_) {
      return null;
    }
  }

  Future<void> _writeToDisk(String key, AppVisualInfo info) async {
    try {
      final dir = await _getCacheDir();
      if (dir == null) return;
      final base = _diskBaseName(key);
      if (info.iconBytes != null) {
        await File(p.join(dir.path, '$base.png'))
            .writeAsBytes(info.iconBytes!, flush: false);
      }
      await File(p.join(dir.path, '$base.json')).writeAsString(
        jsonEncode(<String, Object?>{
          'label': info.label,
          'hasIcon': info.iconBytes != null,
        }),
        flush: false,
      );
    } catch (_) {
      // Non-fatal: disk cache is best-effort.
    }
  }
}
