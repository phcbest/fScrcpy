import 'dart:io';

import 'package:path/path.dart' as p;

import 'apk_drop_resolver.dart';

/// Fast hover-time preview for mixed APK + regular file drop zones (used by
/// the main control center workspace and Files tab).
class TransferHoverSummary {
  const TransferHoverSummary({
    required this.apkCount,
    required this.regularFileCount,
    required this.directoryCount,
    this.firstApkName,
    this.firstRegularFileName,
    this.isUnknownBeforeDrop = false,
  });

  final int apkCount;
  final int regularFileCount;
  final int directoryCount;
  final String? firstApkName;
  final String? firstRegularFileName;

  /// True on platforms (e.g. Linux GTK3) where dropped paths are only provided
  /// once the user releases the mouse button.
  final bool isUnknownBeforeDrop;

  int get totalFiles => apkCount + regularFileCount;
  bool get hasApks => apkCount > 0;
  bool get hasRegularFiles => regularFileCount > 0;
  bool get isMixed => apkCount > 0 && regularFileCount > 0;
  bool get canAcceptForGeneral =>
      isUnknownBeforeDrop ||
      apkCount > 0 ||
      regularFileCount > 0 ||
      directoryCount > 0;
  bool get canAcceptForFilesTab =>
      isUnknownBeforeDrop || apkCount > 0 || regularFileCount > 0;
}

/// Resolved payload separating installable `.apk` files from regular files to
/// be pushed via ADB `sync:`.
class DroppedTransferPlan {
  const DroppedTransferPlan({
    required this.apkPaths,
    required this.regularFilePaths,
    required this.skippedDirectories,
    required this.recommendedApkMode,
  });

  final List<String> apkPaths;
  final List<String> regularFilePaths;
  final List<String> skippedDirectories;
  final ApkInstallMode recommendedApkMode;

  bool get hasApks => apkPaths.isNotEmpty;
  bool get hasRegularFiles => regularFilePaths.isNotEmpty;
  bool get isEmpty => apkPaths.isEmpty && regularFilePaths.isEmpty;
}

/// Classifies OS-dropped paths into installable APKs and pushable regular files.
class DroppedTransferClassifier {
  const DroppedTransferClassifier._();

  static const String defaultPushDir = '/sdcard/Download';

  static TransferHoverSummary inspectHoverPaths(
    List<String> rawPaths, {
    bool Function(String path)? isDirectoryCheck,
  }) {
    if (rawPaths.isEmpty) {
      return const TransferHoverSummary(
        apkCount: 0,
        regularFileCount: 0,
        directoryCount: 0,
        isUnknownBeforeDrop: true,
      );
    }

    final checkDir = isDirectoryCheck ?? FileSystemEntity.isDirectorySync;
    var apkCount = 0;
    var regularCount = 0;
    var dirCount = 0;
    String? firstApk;
    String? firstRegular;

    const maxDirProbes = 24;
    var dirProbes = 0;

    for (final raw in rawPaths) {
      final trimmed = raw.trim();
      if (trimmed.isEmpty) continue;
      if (ApkDropResolver.isApkFileName(trimmed)) {
        apkCount++;
        firstApk ??= p.basename(trimmed);
      } else if (dirProbes < maxDirProbes && checkDir(trimmed)) {
        dirProbes++;
        dirCount++;
      } else {
        regularCount++;
        firstRegular ??= p.basename(trimmed);
      }
    }

    return TransferHoverSummary(
      apkCount: apkCount,
      regularFileCount: regularCount,
      directoryCount: dirCount,
      firstApkName: firstApk,
      firstRegularFileName: firstRegular,
    );
  }

  /// Resolves dropped paths for general control-window / mirror-window drops:
  /// - `.apk` files -> `apkPaths`
  /// - regular files -> `regularFilePaths`
  /// - directories -> immediate child `.apk` files are extracted if present;
  ///   otherwise recorded in `skippedDirectories` (prevents accidentally pushing
  ///   giant nested trees to the phone).
  static Future<DroppedTransferPlan> resolveForGeneralDrop(
    List<String> rawPaths,
  ) async {
    final seenApks = <String>{};
    final seenFiles = <String>{};
    final apkPaths = <String>[];
    final regularPaths = <String>[];
    final skippedDirs = <String>[];

    void addApk(String path) {
      final normalized = p.normalize(path);
      final key = Platform.isWindows ? normalized.toLowerCase() : normalized;
      if (seenApks.add(key)) {
        apkPaths.add(normalized);
      }
    }

    void addRegular(String path) {
      final normalized = p.normalize(path);
      final key = Platform.isWindows ? normalized.toLowerCase() : normalized;
      if (seenFiles.add(key)) {
        regularPaths.add(normalized);
      }
    }

    for (final raw in rawPaths) {
      final trimmed = raw.trim();
      if (trimmed.isEmpty) continue;
      final type = await FileSystemEntity.type(trimmed, followLinks: true);
      if (type == FileSystemEntityType.directory) {
        var foundApk = false;
        try {
          await for (final entity in Directory(trimmed).list(followLinks: false)) {
            if (entity is File && ApkDropResolver.isApkFileName(entity.path)) {
              addApk(entity.path);
              foundApk = true;
            }
          }
        } catch (_) {
          // Ignore unreadable directories.
        }
        if (!foundApk) {
          skippedDirs.add(trimmed);
        }
      } else if (type == FileSystemEntityType.file) {
        if (ApkDropResolver.isApkFileName(trimmed)) {
          addApk(trimmed);
        } else {
          addRegular(trimmed);
        }
      }
    }

    apkPaths.sort((a, b) {
      final na = p.basename(a).toLowerCase();
      final nb = p.basename(b).toLowerCase();
      if (na == 'base.apk' && nb != 'base.apk') return -1;
      if (nb == 'base.apk' && na != 'base.apk') return 1;
      return na.compareTo(nb);
    });

    final mode = ApkDropResolver.looksLikeSplitApks(apkPaths)
        ? ApkInstallMode.splitMultiple
        : ApkInstallMode.batchSequential;

    return DroppedTransferPlan(
      apkPaths: List<String>.unmodifiable(apkPaths),
      regularFilePaths: List<String>.unmodifiable(regularPaths),
      skippedDirectories: List<String>.unmodifiable(skippedDirs),
      recommendedApkMode: mode,
    );
  }

  /// Resolves dropped paths for the Files tab, where every file (including
  /// `.apk` files) is treated as a file to upload into the current directory.
  static Future<({List<String> filePaths, List<String> skippedDirectories})>
      resolveForFileUpload(List<String> rawPaths) async {
    final seen = <String>{};
    final files = <String>[];
    final skippedDirs = <String>[];

    for (final raw in rawPaths) {
      final trimmed = raw.trim();
      if (trimmed.isEmpty) continue;
      final type = await FileSystemEntity.type(trimmed, followLinks: true);
      if (type == FileSystemEntityType.file) {
        final normalized = p.normalize(trimmed);
        final key = Platform.isWindows ? normalized.toLowerCase() : normalized;
        if (seen.add(key)) {
          files.add(normalized);
        }
      } else if (type == FileSystemEntityType.directory) {
        skippedDirs.add(trimmed);
      }
    }

    return (
      filePaths: List<String>.unmodifiable(files),
      skippedDirectories: List<String>.unmodifiable(skippedDirs),
    );
  }
}
