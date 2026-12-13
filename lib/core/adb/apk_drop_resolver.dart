import 'dart:io';

import 'package:path/path.dart' as p;

/// How multiple APK files should be installed via `adb`.
enum ApkInstallMode {
  /// Install each APK independently via sequential `adb install -r -d`.
  batchSequential,

  /// Install all APKs together as Split APKs via `adb install-multiple -r -d`.
  splitMultiple,
}

/// Lightweight preview computed while files are hovering over the Apps tab.
class ApkHoverSummary {
  const ApkHoverSummary({
    required this.apkCount,
    required this.directoryCount,
    required this.otherCount,
    this.firstApkName,
    this.isUnknownBeforeDrop = false,
  });

  final int apkCount;
  final int directoryCount;
  final int otherCount;
  final String? firstApkName;

  /// True on platforms (e.g., Linux GTK3) where file paths are only revealed
  /// once the user releases the drag.
  final bool isUnknownBeforeDrop;

  bool get canAccept =>
      isUnknownBeforeDrop || apkCount > 0 || directoryCount > 0;
}

/// Resolved APK installation plan produced from dropped or picked paths.
class ApkDropResolution {
  const ApkDropResolution({
    required this.apkPaths,
    required this.ignoredPaths,
    required this.recommendedMode,
    required this.scannedDirectoryCount,
  });

  final List<String> apkPaths;
  final List<String> ignoredPaths;
  final ApkInstallMode recommendedMode;
  final int scannedDirectoryCount;

  bool get hasApks => apkPaths.isNotEmpty;
}

/// Resolves dropped or selected filesystem paths into a clean APK installation
/// plan (including 1-level directory discovery and Split APK heuristics).
class ApkDropResolver {
  const ApkDropResolver._();

  static bool isApkFileName(String filePath) {
    return p.extension(filePath).toLowerCase() == '.apk';
  }

  /// Fast hover-time inspection used to render instant visual feedback without
  /// scanning directory contents on every pointer event.
  static ApkHoverSummary inspectHoverPaths(
    List<String> rawPaths, {
    bool Function(String path)? isDirectoryCheck,
  }) {
    if (rawPaths.isEmpty) {
      return const ApkHoverSummary(
        apkCount: 0,
        directoryCount: 0,
        otherCount: 0,
        isUnknownBeforeDrop: true,
      );
    }

    final checkDir = isDirectoryCheck ?? FileSystemEntity.isDirectorySync;
    var apkCount = 0;
    var dirCount = 0;
    var otherCount = 0;
    String? firstApkName;

    // Cap synchronous stat probes during hover to keep UI responsive even if
    // the user drags hundreds of files.
    const maxDirProbes = 24;
    var dirProbes = 0;

    for (final raw in rawPaths) {
      final trimmed = raw.trim();
      if (trimmed.isEmpty) continue;
      if (isApkFileName(trimmed)) {
        apkCount++;
        firstApkName ??= p.basename(trimmed);
      } else if (dirProbes < maxDirProbes && checkDir(trimmed)) {
        dirProbes++;
        dirCount++;
      } else {
        otherCount++;
      }
    }

    return ApkHoverSummary(
      apkCount: apkCount,
      directoryCount: dirCount,
      otherCount: otherCount,
      firstApkName: firstApkName,
    );
  }

  /// Resolves dropped or picked files/directories into deduplicated, sorted
  /// `.apk` paths and recommends whether to use batch or Split APK mode.
  static Future<ApkDropResolution> resolvePaths(List<String> rawPaths) async {
    final seen = <String>{};
    final apks = <String>[];
    final ignored = <String>[];
    var scannedDirs = 0;

    void addApk(String filePath) {
      final normalized = p.normalize(filePath);
      final key = Platform.isWindows ? normalized.toLowerCase() : normalized;
      if (seen.add(key)) {
        apks.add(normalized);
      }
    }

    for (final raw in rawPaths) {
      final trimmed = raw.trim();
      if (trimmed.isEmpty) continue;
      final type = await FileSystemEntity.type(trimmed, followLinks: true);
      if (type == FileSystemEntityType.directory) {
        scannedDirs++;
        final dir = Directory(trimmed);
        var foundInDir = false;
        try {
          await for (final entity in dir.list(followLinks: false)) {
            if (entity is File && isApkFileName(entity.path)) {
              addApk(entity.path);
              foundInDir = true;
            }
          }
        } catch (_) {
          // Ignore unreadable directory entries.
        }
        if (!foundInDir) {
          ignored.add(trimmed);
        }
      } else if (type == FileSystemEntityType.file && isApkFileName(trimmed)) {
        addApk(trimmed);
      } else {
        ignored.add(trimmed);
      }
    }

    apks.sort(_compareApkPaths);
    final mode = looksLikeSplitApks(apks)
        ? ApkInstallMode.splitMultiple
        : ApkInstallMode.batchSequential;

    return ApkDropResolution(
      apkPaths: List<String>.unmodifiable(apks),
      ignoredPaths: List<String>.unmodifiable(ignored),
      recommendedMode: mode,
      scannedDirectoryCount: scannedDirs,
    );
  }

  /// Heuristic detection for Android App Bundle Split APK sets (e.g.
  /// `base.apk` + `split_config.arm64_v8a.apk` + `config.xxhdpi.apk`).
  static bool looksLikeSplitApks(List<String> apkPaths) {
    if (apkPaths.length <= 1) return false;
    final names =
        apkPaths.map((path) => p.basename(path).toLowerCase()).toList();

    final hasBase = names.any(
      (n) => n == 'base.apk' || n.endsWith('-base.apk') || n.startsWith('base-'),
    );
    final hasSplitToken = names.any(
      (n) =>
          n.startsWith('split_') ||
          n.startsWith('config.') ||
          n.contains('.config.') ||
          n.contains('split_config') ||
          RegExp(r'(arm64_v8a|armeabi_v7a|x86_64|xxhdpi|xhdpi|xxxhdpi)\.apk$')
              .hasMatch(n),
    );
    return hasBase || hasSplitToken;
  }

  static int _compareApkPaths(String a, String b) {
    final nameA = p.basename(a).toLowerCase();
    final nameB = p.basename(b).toLowerCase();
    final aIsBase = nameA == 'base.apk';
    final bIsBase = nameB == 'base.apk';
    if (aIsBase != bIsBase) {
      return aIsBase ? -1 : 1;
    }
    return nameA.compareTo(nameB);
  }
}
