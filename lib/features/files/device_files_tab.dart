import 'dart:async';
import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../../app/app_localizations.dart';
import '../../app/app_typography.dart';
import '../../app/providers.dart';
import '../../core/adb/adb_socket_client.dart';
import '../../core/adb/adb_sync_client.dart';
import '../../core/adb/device_shortcuts_service.dart';
import '../../core/adb/dropped_transfer_classifier.dart';
import '../../core/adb/models/adb_device.dart';
import '../../core/platform/desktop_file_drop_service.dart';
import 'device_directory_pane.dart';
import 'files_manager_guide_dialog.dart';
import 'remote_thumbnail_service.dart';

class _BookmarkItem {
  const _BookmarkItem({
    required this.labelZh,
    required this.labelEn,
    required this.path,
    required this.icon,
    this.isDeveloper = false,
  });

  final String labelZh;
  final String labelEn;
  final String path;
  final IconData icon;
  final bool isDeveloper;
}

/// MT-Manager-style dual-device-pane Android file explorer powered by the
/// pure-Dart ADB `sync:` protocol (`LIST`, `STAT`, `SEND`, `RECV`) and
/// zero-roundtrip on-device cross-pane copy/move (`cp -r` / `mv`), with
/// resizable Places Rail, syntax-highlighted editor, media preview, and
/// drag-and-drop desktop uploads.
class DeviceFilesTab extends ConsumerStatefulWidget {
  const DeviceFilesTab({
    super.key,
    required this.device,
    this.fileDropService,
    this.requestedDirectory,
    this.navigationRequestId = 0,
    this.isActiveTab = true,
  });

  final ManagedDevice device;
  final DesktopFileDropService? fileDropService;
  final String? requestedDirectory;
  final int navigationRequestId;
  final bool isActiveTab;

  @override
  ConsumerState<DeviceFilesTab> createState() => _DeviceFilesTabState();
}

class _DeviceFilesTabState extends ConsumerState<DeviceFilesTab>
    with AutomaticKeepAliveClientMixin<DeviceFilesTab> {
  @override
  bool get wantKeepAlive => true;

  // Dual Android device panes (MT Manager left & right windows)
  final DeviceDirectoryPaneController _leftCtrl =
      DeviceDirectoryPaneController();
  final DeviceDirectoryPaneController _rightCtrl =
      DeviceDirectoryPaneController();
  bool _leftActive = true;

  double _dualSplitRatio = 0.5;
  bool _draggingDualSplit = false;
  bool _hoveringDualSplit = false;

  // Resizable M3 places rail (compact icon-only 64px <-> expanded 140..240px)
  static const double _railCollapsedWidth = 64.0;
  static const double _railCollapseThreshold = 112.0;
  static const double _railMinExpandedWidth = 140.0;
  static const double _railDefaultExpandedWidth = 176.0;
  static const double _railMaxWidth = 240.0;

  double? _draggingRailWidth;
  bool _isDraggingRail = false;
  bool _hoveringRailHandle = false;

  late final RemoteThumbnailService _thumbService;
  ({int usedBytes, int totalBytes})? _storageStats;

  // Per-pane external desktop drag-and-drop hover state
  bool _leftDropHovering = false;
  TransferHoverSummary? _leftHoverSummary;
  bool _rightDropHovering = false;
  TransferHoverSummary? _rightHoverSummary;

  // Shared in-app MT clipboard for Ctrl/Cmd + C / X / V across panes
  ({
    List<AdbSyncEntry> entries,
    DeviceDirectoryPaneController srcCtrl,
    String? srcRunAsPkg,
    bool isCut,
  })? _clipboard;

  // Active transfer / cross-pane operation state
  String? _transferLabel;
  int _transferredBytes = 0;
  int _totalBytes = 0;
  double _transferBytesPerSec = 0;
  AdbSyncCancelToken? _cancelToken;
  bool _runningCrossPaneOp = false;
  bool _guidePromptAttempted = false;

  DeviceDirectoryPaneController get _activeCtrl =>
      _leftActive ? _leftCtrl : _rightCtrl;

  String get _activeDir => _activeCtrl.currentDir;

  bool get _isBusy => _cancelToken != null || _runningCrossPaneOp;

  static const List<_BookmarkItem> _bookmarks = <_BookmarkItem>[
    _BookmarkItem(
      labelZh: '内部存储',
      labelEn: 'Storage',
      path: '/sdcard',
      icon: Icons.smartphone_rounded,
    ),
    _BookmarkItem(
      labelZh: '下载',
      labelEn: 'Download',
      path: '/sdcard/Download',
      icon: Icons.download_rounded,
    ),
    _BookmarkItem(
      labelZh: '相册',
      labelEn: 'DCIM',
      path: '/sdcard/DCIM',
      icon: Icons.photo_library_outlined,
    ),
    _BookmarkItem(
      labelZh: '图片',
      labelEn: 'Pictures',
      path: '/sdcard/Pictures',
      icon: Icons.image_outlined,
    ),
    _BookmarkItem(
      labelZh: '文档',
      labelEn: 'Documents',
      path: '/sdcard/Documents',
      icon: Icons.description_outlined,
    ),
    _BookmarkItem(
      labelZh: '应用数据',
      labelEn: 'App Data',
      path: '/sdcard/Android/data',
      icon: Icons.apps_outage_outlined,
      isDeveloper: true,
    ),
    _BookmarkItem(
      labelZh: '临时目录',
      labelEn: 'Local tmp',
      path: '/data/local/tmp',
      icon: Icons.terminal_rounded,
      isDeveloper: true,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _thumbService = RemoteThumbnailService(
      syncClient: ref.read(adbSyncClientProvider),
    );
    unawaited(_loadStorageStats());
    _scheduleFirstTimeGuideCheck();
  }

  @override
  void didUpdateWidget(covariant DeviceFilesTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.device.serial != widget.device.serial) {
      _cancelToken?.cancel();
      _thumbService.resetQueue();
      _storageStats = null;
      _clipboard = null;
      _leftDropHovering = false;
      _rightDropHovering = false;
      unawaited(_loadStorageStats());
    } else if (widget.navigationRequestId != oldWidget.navigationRequestId &&
        (widget.requestedDirectory?.trim().isNotEmpty ?? false)) {
      unawaited(_activeCtrl.navigateTo(widget.requestedDirectory!.trim()));
    }
    if ((!oldWidget.isActiveTab && widget.isActiveTab) ||
        (!oldWidget.device.state.isReady && widget.device.state.isReady)) {
      _scheduleFirstTimeGuideCheck();
    }
  }

  void _scheduleFirstTimeGuideCheck() {
    if (_guidePromptAttempted ||
        !widget.isActiveTab ||
        !widget.device.state.isReady) {
      return;
    }
    final settings = ref.read(appSettingsProvider).asData?.value;
    if (settings == null || settings.hasSeenFilesGuide) return;
    _guidePromptAttempted = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !widget.isActiveTab || !widget.device.state.isReady) {
        return;
      }
      unawaited(_openGuideDialog(isFirstTime: true));
    });
  }

  Future<void> _openGuideDialog({required bool isFirstTime}) async {
    if (isFirstTime) {
      unawaited(ref.read(appSettingsProvider.notifier).markFilesGuideSeen());
    }
    await showDialog<void>(
      context: context,
      builder: (_) => FilesManagerGuideDialog(isFirstTime: isFirstTime),
    );
  }

  @override
  void dispose() {
    _cancelToken?.cancel();
    _thumbService.resetQueue();
    super.dispose();
  }

  Future<void> _loadStorageStats() async {
    if (!widget.device.state.isReady) return;
    final serial = widget.device.serial;
    try {
      final raw = await ref.read(adbSocketClientProvider).shell(
            serial,
            'df -k /sdcard 2>/dev/null',
            timeout: const Duration(seconds: 6),
          );
      if (!mounted || widget.device.serial != serial) return;
      final lines = raw
          .split(RegExp(r'\r?\n'))
          .map((l) => l.trim())
          .where((l) => l.isNotEmpty)
          .toList(growable: false);
      if (lines.length < 2) return;
      final parts = lines.last.split(RegExp(r'\s+'));
      if (parts.length < 4) return;
      final totalKb = int.tryParse(parts[1]);
      final usedKb = int.tryParse(parts[2]);
      if (totalKb != null && usedKb != null && totalKb > 0) {
        setState(() {
          _storageStats = (
            usedBytes: usedKb * 1024,
            totalBytes: totalKb * 1024,
          );
        });
      }
    } catch (_) {
      // Storage summary is purely informational.
    }
  }

  void _onPaneExternalDragState(
    bool isLeft,
    bool hovering,
    List<String> previewPaths,
  ) {
    if (!mounted) return;
    final summary = hovering
        ? DroppedTransferClassifier.inspectHoverPaths(previewPaths)
        : null;
    setState(() {
      if (isLeft) {
        _leftDropHovering = hovering;
        _leftHoverSummary = summary;
      } else {
        _rightDropHovering = hovering;
        _rightHoverSummary = summary;
      }
    });
  }

  Future<void> _handleDroppedPathsForPane(
    List<String> rawPaths, {
    required bool isLeft,
  }) async {
    final s = AppStrings.of(context);
    if (!widget.device.state.isReady) return;
    if (_leftActive != isLeft) {
      setState(() => _leftActive = isLeft);
    }
    if (_isBusy) {
      _showSnack(
        s.isEn
            ? 'A file operation is already in progress. Please wait.'
            : '当前正在执行文件传输，请等待完成后再拖入。',
      );
      return;
    }

    final resolved =
        await DroppedTransferClassifier.resolveForFileUpload(rawPaths);
    if (!mounted) return;

    if (resolved.filePaths.isEmpty) {
      _showSnack(
        s.isEn
            ? 'Folder upload is not supported directly yet. Please drop files.'
            : '暂不支持直接拖拽文件夹上传，请拖入文件。',
      );
      return;
    }

    await _uploadLocalPathsToPane(
      resolved.filePaths,
      targetCtrl: isLeft ? _leftCtrl : _rightCtrl,
      skippedDirs: resolved.skippedDirectories.length,
    );
  }

  void _stageClipboard({
    required List<AdbSyncEntry> entries,
    required DeviceDirectoryPaneController srcCtrl,
    required String? srcRunAsPkg,
    required bool isCut,
  }) {
    if (entries.isEmpty) return;
    final s = AppStrings.of(context);
    setState(() {
      _clipboard = (
        entries: entries,
        srcCtrl: srcCtrl,
        srcRunAsPkg: srcRunAsPkg,
        isCut: isCut,
      );
    });
    final mod = Platform.isMacOS ? 'Cmd' : 'Ctrl';
    _showSnack(
      isCut
          ? (s.isEn
              ? 'Cut ${entries.length} item(s). Focus destination pane and press $mod+V.'
              : '已剪切 ${entries.length} 项，点击目标栏按 $mod+V 即可移动。')
          : (s.isEn
              ? 'Copied ${entries.length} item(s). Focus destination pane and press $mod+V.'
              : '已复制 ${entries.length} 项，点击目标栏按 $mod+V 即可粘贴。'),
    );
  }

  Future<void> _pasteClipboardToPane(
    DeviceDirectoryPaneController dstCtrl,
  ) async {
    final clip = _clipboard;
    if (clip == null || _isBusy) return;
    final wasCut = clip.isCut;
    await _transferBetweenPanes(
      entries: clip.entries,
      srcCtrl: clip.srcCtrl,
      dstCtrl: dstCtrl,
      srcRunAsPkg: clip.srcRunAsPkg,
      isMove: wasCut,
    );
    if (wasCut && mounted) {
      setState(() => _clipboard = null);
    }
  }

  Future<void> _uploadFilesToPane(
    DeviceDirectoryPaneController targetCtrl,
  ) async {
    if (_isBusy) return;
    final files = await openFiles();
    if (files.isEmpty || !mounted) return;
    await _uploadLocalPathsToPane(
      files.map((f) => f.path).toList(growable: false),
      targetCtrl: targetCtrl,
    );
  }

  Future<void> _uploadLocalPathsToPane(
    List<String> localPaths, {
    required DeviceDirectoryPaneController targetCtrl,
    int skippedDirs = 0,
  }) async {
    final s = AppStrings.of(context);
    if (_isBusy || localPaths.isEmpty) return;

    final targetDir = targetCtrl.currentDir;
    final token = AdbSyncCancelToken();
    _cancelToken = token;
    final uploadedRemotePaths = <String>[];

    try {
      for (var i = 0; i < localPaths.length; i++) {
        if (token.isCancelled) break;
        final localPath = localPaths[i];
        final name = p.basename(localPath);
        final remotePath = AdbSyncClient.joinRemotePath(targetDir, name);
        final sw = Stopwatch()..start();
        var lastUiMs = 0;

        setState(() {
          _transferLabel = localPaths.length > 1
              ? (s.isEn
                  ? 'Uploading (${i + 1}/${localPaths.length}) $name → $targetDir'
                  : '正在上传 (${i + 1}/${localPaths.length}) $name → $targetDir')
              : (s.isEn
                  ? 'Uploading $name → $targetDir'
                  : '正在上传 $name → $targetDir');
          _transferredBytes = 0;
          _totalBytes = 0;
          _transferBytesPerSec = 0;
        });

        await ref.read(adbSyncClientProvider).pushFile(
              serial: widget.device.serial,
              localPath: localPath,
              remotePath: remotePath,
              cancelToken: token,
              onProgress: (rx, total) {
                if (!mounted) return;
                final nowMs = DateTime.now().millisecondsSinceEpoch;
                if (nowMs - lastUiMs < 80 && rx < total) return;
                lastUiMs = nowMs;
                final sec = sw.elapsedMilliseconds / 1000.0;
                setState(() {
                  _transferredBytes = rx;
                  _totalBytes = total;
                  _transferBytesPerSec = sec > 0.1 ? rx / sec : 0;
                });
              },
            );
        uploadedRemotePaths.add(remotePath);
      }
      if (!mounted) return;
      if (uploadedRemotePaths.isNotEmpty) {
        final skippedNote = skippedDirs > 0
            ? (s.isEn
                ? ' (skipped $skippedDirs folder(s))'
                : '（已跳过 $skippedDirs 个文件夹）')
            : '';
        _showSnack(
          s.isEn
              ? 'Uploaded ${uploadedRemotePaths.length} file(s) to $targetDir$skippedNote'
              : '已上传 ${uploadedRemotePaths.length} 个文件到 $targetDir$skippedNote',
        );
        await _refreshMatchingPanes(
          targetDir,
          highlightPaths: uploadedRemotePaths,
        );
        unawaited(_loadStorageStats());
      }
    } on AdbSyncCancelledException {
      if (mounted) {
        _showSnack(s.isEn ? 'Upload cancelled' : '上传已取消');
      }
    } catch (e) {
      if (mounted) {
        _showSnack(s.isEn ? 'Upload failed: $e' : '上传失败：$e');
      }
    } finally {
      _cancelToken = null;
      if (mounted) {
        setState(() {
          _transferLabel = null;
          _transferredBytes = 0;
          _totalBytes = 0;
          _transferBytesPerSec = 0;
        });
      }
    }
  }

  Future<void> _downloadSingleEntry(
    AdbSyncEntry entry,
    String? runAsPkg,
  ) async {
    final s = AppStrings.of(context);
    if (_isBusy) return;
    final loc = await getSaveLocation(suggestedName: entry.name);
    if (loc == null || !mounted) return;

    final token = AdbSyncCancelToken();
    _cancelToken = token;
    final sw = Stopwatch()..start();
    var lastUiMs = 0;

    setState(() {
      _transferLabel =
          s.isEn ? 'Downloading ${entry.name}' : '正在下载 ${entry.name}';
      _transferredBytes = 0;
      _totalBytes = entry.size;
      _transferBytesPerSec = 0;
    });

    try {
      final int bytes;
      final internalInfo =
          runAsPkg != null ? parseInternalAppDataPath(entry.fullPath) : null;
      if (internalInfo != null) {
        final qPkg =
            DeviceShortcutsService.shellSingleQuote(internalInfo.packageName);
        final qRel =
            DeviceShortcutsService.shellSingleQuote(internalInfo.relativePath);
        final raw = await ref.read(adbSocketClientProvider).execRaw(
              widget.device.serial,
              'run-as $qPkg cat $qRel',
              timeout: const Duration(minutes: 2),
            );
        await File(loc.path).writeAsBytes(raw, flush: true);
        bytes = raw.length;
      } else {
        bytes = await ref.read(adbSyncClientProvider).pullFile(
              serial: widget.device.serial,
              remotePath: entry.fullPath,
              localPath: loc.path,
              cancelToken: token,
              onProgress: (rx, total) {
                if (!mounted) return;
                final nowMs = DateTime.now().millisecondsSinceEpoch;
                if (nowMs - lastUiMs < 80 && rx < total) return;
                lastUiMs = nowMs;
                final sec = sw.elapsedMilliseconds / 1000.0;
                setState(() {
                  _transferredBytes = rx;
                  _totalBytes = total > 0 ? total : entry.size;
                  _transferBytesPerSec = sec > 0.1 ? rx / sec : 0;
                });
              },
            );
      }
      if (!mounted) return;
      _showSnack(
        s.isEn
            ? 'Downloaded ${entry.name} (${formatFileSize(bytes)})'
            : '下载完成：${entry.name}（${formatFileSize(bytes)}）',
      );
    } on AdbSyncCancelledException {
      if (mounted) {
        _showSnack(s.isEn ? 'Download cancelled' : '下载已取消');
      }
    } catch (e) {
      if (mounted) {
        _showSnack(s.isEn ? 'Download failed: $e' : '下载失败：$e');
      }
    } finally {
      _cancelToken = null;
      if (mounted) {
        setState(() {
          _transferLabel = null;
          _transferredBytes = 0;
          _totalBytes = 0;
          _transferBytesPerSec = 0;
        });
      }
    }
  }

  Future<void> _batchDownloadToPc(
    List<AdbSyncEntry> entries,
    String? runAsPkg,
  ) async {
    final s = AppStrings.of(context);
    if (_isBusy) return;
    final files = entries.where((e) => !e.isDirectory).toList(growable: false);
    if (files.isEmpty) {
      _showSnack(
        s.isEn
            ? 'Please select at least one file (folder download not supported yet).'
            : '请至少选择一个文件（暂不支持直接下载整个文件夹）。',
      );
      return;
    }

    final targetDir = await getDirectoryPath();
    if (targetDir == null || targetDir.isEmpty || !mounted) return;

    final token = AdbSyncCancelToken();
    _cancelToken = token;
    var done = 0;

    try {
      for (var i = 0; i < files.length; i++) {
        if (token.isCancelled) break;
        final entry = files[i];
        final destPath = p.join(targetDir, entry.name);
        final sw = Stopwatch()..start();
        var lastUiMs = 0;

        setState(() {
          _transferLabel = files.length > 1
              ? (s.isEn
                  ? 'Downloading (${i + 1}/${files.length}) ${entry.name}'
                  : '正在下载 (${i + 1}/${files.length}) ${entry.name}')
              : (s.isEn ? 'Downloading ${entry.name}' : '正在下载 ${entry.name}');
          _transferredBytes = 0;
          _totalBytes = entry.size;
          _transferBytesPerSec = 0;
        });

        final internalInfo =
            runAsPkg != null ? parseInternalAppDataPath(entry.fullPath) : null;
        if (internalInfo != null) {
          final qPkg =
              DeviceShortcutsService.shellSingleQuote(internalInfo.packageName);
          final qRel = DeviceShortcutsService.shellSingleQuote(
            internalInfo.relativePath,
          );
          final raw = await ref.read(adbSocketClientProvider).execRaw(
                widget.device.serial,
                'run-as $qPkg cat $qRel',
                timeout: const Duration(minutes: 2),
              );
          await File(destPath).writeAsBytes(raw, flush: true);
        } else {
          await ref.read(adbSyncClientProvider).pullFile(
                serial: widget.device.serial,
                remotePath: entry.fullPath,
                localPath: destPath,
                cancelToken: token,
                onProgress: (rx, total) {
                  if (!mounted) return;
                  final nowMs = DateTime.now().millisecondsSinceEpoch;
                  if (nowMs - lastUiMs < 80 && rx < total) return;
                  lastUiMs = nowMs;
                  final sec = sw.elapsedMilliseconds / 1000.0;
                  setState(() {
                    _transferredBytes = rx;
                    _totalBytes = total > 0 ? total : entry.size;
                    _transferBytesPerSec = sec > 0.1 ? rx / sec : 0;
                  });
                },
              );
        }
        done++;
      }
      if (!mounted) return;
      if (done > 0) {
        _showSnack(
          s.isEn
              ? 'Downloaded $done file(s) to $targetDir'
              : '已批量下载 $done 个文件到 $targetDir',
        );
      }
    } on AdbSyncCancelledException {
      if (mounted) {
        _showSnack(s.isEn ? 'Download cancelled' : '下载已取消');
      }
    } catch (e) {
      if (mounted) {
        _showSnack(s.isEn ? 'Download failed: $e' : '下载失败：$e');
      }
    } finally {
      _cancelToken = null;
      if (mounted) {
        setState(() {
          _transferLabel = null;
          _transferredBytes = 0;
          _totalBytes = 0;
          _transferBytesPerSec = 0;
        });
      }
    }
  }

  /// Executes instant on-device copy (`cp -r`) or move (`mv`) between the left
  /// and right Android panes without routing data through the desktop host.
  Future<void> _transferBetweenPanes({
    required List<AdbSyncEntry> entries,
    required DeviceDirectoryPaneController srcCtrl,
    required DeviceDirectoryPaneController dstCtrl,
    required String? srcRunAsPkg,
    required bool isMove,
  }) async {
    final s = AppStrings.of(context);
    if (_isBusy || entries.isEmpty) return;

    final srcDir = srcCtrl.currentDir;
    final dstDir = dstCtrl.currentDir;
    final dstRunAsPkg = dstCtrl.runAsPackage;

    if (srcDir == dstDir) {
      _showSnack(
        s.isEn
            ? 'Source and destination folders are the same ($dstDir).'
            : '左右两栏当前为同一目录（$dstDir），请先切换目标目录。',
      );
      return;
    }

    setState(() {
      _runningCrossPaneOp = true;
      _transferLabel = isMove
          ? (s.isEn
              ? 'Moving ${entries.length} item(s) → $dstDir'
              : '正在移动 ${entries.length} 项 → $dstDir')
          : (s.isEn
              ? 'Copying ${entries.length} item(s) → $dstDir'
              : '正在复制 ${entries.length} 项 → $dstDir');
      _transferredBytes = 0;
      _totalBytes = 0;
      _transferBytesPerSec = 0;
    });

    final adb = ref.read(adbSocketClientProvider);
    final serial = widget.device.serial;
    final createdDstPaths = <String>[];
    String? lastError;

    try {
      for (final entry in entries) {
        final srcPath = entry.fullPath;
        final dstPath = AdbSyncClient.joinRemotePath(dstDir, entry.name);

        // Guard against copying/moving a folder into itself.
        if (entry.isDirectory &&
            (dstDir == srcPath || dstDir.startsWith('$srcPath/'))) {
          lastError = s.isEn
              ? 'Cannot ${isMove ? "move" : "copy"} "${entry.name}" into itself.'
              : '不能将文件夹 "${entry.name}" ${isMove ? "移动" : "复制"}到其自身子目录中。';
          continue;
        }

        try {
          await _executeDeviceCopyOrMove(
            adb: adb,
            serial: serial,
            entry: entry,
            dstPath: dstPath,
            srcRunAsPkg: srcRunAsPkg,
            dstRunAsPkg: dstRunAsPkg,
            isMove: isMove,
          );
          createdDstPaths.add(dstPath);
        } catch (e) {
          lastError = e.toString();
        }
      }

      if (!mounted) return;
      final okCount = createdDstPaths.length;
      if (okCount > 0) {
        await Future.wait(<Future<void>>[
          dstCtrl.refreshAndHighlight(createdDstPaths),
          if (isMove) srcCtrl.refresh(),
        ]);
        unawaited(_loadStorageStats());
      }

      if (lastError != null) {
        _showSnack(
          s.isEn
              ? '${isMove ? "Moved" : "Copied"} $okCount/${entries.length}. Error: $lastError'
              : '已${isMove ? "移动" : "复制"} $okCount/${entries.length} 项，部分失败：$lastError',
        );
      } else if (okCount > 0) {
        _showSnack(
          s.isEn
              ? '${isMove ? "Moved" : "Copied"} $okCount item(s) to $dstDir'
              : '已${isMove ? "移动" : "复制"} $okCount 项到 $dstDir',
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _runningCrossPaneOp = false;
          _transferLabel = null;
        });
      }
    }
  }

  Future<void> _executeDeviceCopyOrMove({
    required AdbSocketClient adb,
    required String serial,
    required AdbSyncEntry entry,
    required String dstPath,
    required String? srcRunAsPkg,
    required String? dstRunAsPkg,
    required bool isMove,
  }) async {
    final srcInternal =
        srcRunAsPkg != null ? parseInternalAppDataPath(entry.fullPath) : null;
    final dstInternal =
        dstRunAsPkg != null ? parseInternalAppDataPath(dstPath) : null;

    // Case 1: Both sides are normal ADB-accessible paths (vast majority)
    if (srcInternal == null && dstInternal == null) {
      final qSrc = DeviceShortcutsService.shellSingleQuote(entry.fullPath);
      final qDst = DeviceShortcutsService.shellSingleQuote(dstPath);
      final cmd = isMove
          ? 'mv $qSrc $qDst 2>&1; echo "__RC:\$?"'
          : 'cp -r $qSrc $qDst 2>&1; echo "__RC:\$?"';
      final out = await adb.shell(
        serial,
        cmd,
        timeout: const Duration(minutes: 2),
      );
      if (!out.contains('__RC:0')) {
        final cleaned = out.replaceAll(RegExp(r'__RC:\d+'), '').trim();
        throw StateError(cleaned.isEmpty ? 'Operation failed' : cleaned);
      }
      return;
    }

    // Case 2: Both sides inside the same debuggable app sandbox
    if (srcInternal != null &&
        dstInternal != null &&
        srcInternal.packageName == dstInternal.packageName) {
      final qPkg =
          DeviceShortcutsService.shellSingleQuote(srcInternal.packageName);
      final qSrc =
          DeviceShortcutsService.shellSingleQuote(srcInternal.relativePath);
      final qDst =
          DeviceShortcutsService.shellSingleQuote(dstInternal.relativePath);
      final cmd = isMove
          ? 'run-as $qPkg mv $qSrc $qDst 2>&1; echo "__RC:\$?"'
          : 'run-as $qPkg cp -r $qSrc $qDst 2>&1; echo "__RC:\$?"';
      final out = await adb.shell(
        serial,
        cmd,
        timeout: const Duration(minutes: 2),
      );
      if (!out.contains('__RC:0')) {
        final cleaned = out.replaceAll(RegExp(r'__RC:\d+'), '').trim();
        throw StateError(cleaned.isEmpty ? 'run-as operation failed' : cleaned);
      }
      return;
    }

    // Case 3: Cross sandbox boundary (single file piped between run-as and normal storage)
    if (entry.isDirectory) {
      throw StateError(
        'Cross-sandbox folder transfer requires same storage boundary.',
      );
    }

    if (srcInternal != null && dstInternal == null) {
      final qPkg =
          DeviceShortcutsService.shellSingleQuote(srcInternal.packageName);
      final qSrc =
          DeviceShortcutsService.shellSingleQuote(srcInternal.relativePath);
      final qDst = DeviceShortcutsService.shellSingleQuote(dstPath);
      final out = await adb.shell(
        serial,
        'run-as $qPkg cat $qSrc > $qDst 2>&1; echo "__RC:\$?"',
        timeout: const Duration(minutes: 2),
      );
      if (!out.contains('__RC:0')) {
        final cleaned = out.replaceAll(RegExp(r'__RC:\d+'), '').trim();
        throw StateError(cleaned.isEmpty ? 'Copy from sandbox failed' : cleaned);
      }
      if (isMove) {
        await adb.shell(
          serial,
          'run-as $qPkg rm -f $qSrc',
          timeout: const Duration(seconds: 15),
        );
      }
      return;
    }

    if (srcInternal == null && dstInternal != null) {
      final qSrc = DeviceShortcutsService.shellSingleQuote(entry.fullPath);
      final qPkg =
          DeviceShortcutsService.shellSingleQuote(dstInternal.packageName);
      final qDst =
          DeviceShortcutsService.shellSingleQuote(dstInternal.relativePath);
      final out = await adb.shell(
        serial,
        'cat $qSrc | run-as $qPkg sh -c \'cat > "\$1"\' _ $qDst 2>&1; echo "__RC:\$?"',
        timeout: const Duration(minutes: 2),
      );
      if (!out.contains('__RC:0')) {
        final cleaned = out.replaceAll(RegExp(r'__RC:\d+'), '').trim();
        throw StateError(cleaned.isEmpty ? 'Copy into sandbox failed' : cleaned);
      }
      if (isMove) {
        await adb.shell(
          serial,
          'rm -f $qSrc',
          timeout: const Duration(seconds: 15),
        );
      }
      return;
    }

    throw StateError('Unsupported cross-package sandbox transfer.');
  }

  Future<void> _refreshMatchingPanes(
    String dir, {
    Iterable<String> highlightPaths = const <String>[],
  }) async {
    final tasks = <Future<void>>[];
    if (_leftCtrl.currentDir == dir) {
      tasks.add(
        highlightPaths.isNotEmpty
            ? _leftCtrl.refreshAndHighlight(highlightPaths)
            : _leftCtrl.refresh(),
      );
    }
    if (_rightCtrl.currentDir == dir) {
      tasks.add(
        highlightPaths.isNotEmpty
            ? _rightCtrl.refreshAndHighlight(highlightPaths)
            : _rightCtrl.refresh(),
      );
    }
    if (tasks.isEmpty) {
      tasks.add(
        highlightPaths.isNotEmpty
            ? _activeCtrl.refreshAndHighlight(highlightPaths)
            : _activeCtrl.refresh(),
      );
    }
    await Future.wait(tasks);
  }

  void _swapPaneDirectories() {
    final leftDir = _leftCtrl.currentDir;
    final rightDir = _rightCtrl.currentDir;
    if (leftDir == rightDir) return;
    unawaited(_leftCtrl.navigateTo(rightDir));
    unawaited(_rightCtrl.navigateTo(leftDir));
  }

  void _toggleRailExpanded(double currentWidth) {
    final target = currentWidth < _railCollapseThreshold
        ? _railDefaultExpandedWidth
        : _railCollapsedWidth;
    setState(() => _draggingRailWidth = null);
    unawaited(
      ref.read(appSettingsProvider.notifier).setFilesRailWidth(target),
    );
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), duration: const Duration(seconds: 3)),
    );
  }

  static String _formatSpeed(double bytesPerSec) {
    if (bytesPerSec < 1024) return '';
    if (bytesPerSec < 1024 * 1024) {
      return '${(bytesPerSec / 1024).toStringAsFixed(0)} KB/s';
    }
    return '${(bytesPerSec / (1024 * 1024)).toStringAsFixed(1)} MB/s';
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    ref.listen(appSettingsProvider, (_, next) {
      if (next.hasValue && !_guidePromptAttempted) {
        _scheduleFirstTimeGuideCheck();
      }
    });
    final s = AppStrings.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final isGridView = ref.watch(
      appSettingsProvider.select((v) => v.asData?.value.filesGridView ?? false),
    );
    final savedRailWidth = ref.watch(
      appSettingsProvider.select(
        (v) => v.asData?.value.filesRailWidth ?? _railCollapsedWidth,
      ),
    );
    final activeRailWidth =
        (_draggingRailWidth ?? savedRailWidth).clamp(
      _railCollapsedWidth,
      _railMaxWidth,
    );

    if (!widget.device.state.isReady) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerHigh,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.usb_off_rounded,
                size: 28,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              s.isEn
                  ? 'Device is not ready (${widget.device.state.label}).'
                  : '设备当前未就绪（${widget.device.state.label}），连接恢复后可浏览文件。',
              style: TextStyle(color: colorScheme.onSurfaceVariant),
            ),
          ],
        ),
      );
    }

    final initialLeftDir = (widget.requestedDirectory?.trim().isNotEmpty ?? false)
        ? widget.requestedDirectory!.trim()
        : '/sdcard';
    final transferFraction = _totalBytes > 0
        ? (_transferredBytes / _totalBytes).clamp(0.0, 1.0)
        : null;

    final dropEnabled = widget.device.state.isReady && widget.isActiveTab;

    return LayoutBuilder(
      builder: (context, constraints) {
        final showSideRail = constraints.maxWidth >= 820;
        final dualRegionWidth = (constraints.maxWidth -
                (showSideRail ? activeRailWidth + 7 : 0) -
                20)
            .clamp(280.0, 6000.0);
        final minPane = dualRegionWidth >= 600
            ? 260.0
            : (dualRegionWidth * 0.35).clamp(130.0, 260.0);
        final maxLeft =
            (dualRegionWidth - minPane - 12).clamp(minPane, 6000.0);
        final leftWidth =
            (dualRegionWidth * _dualSplitRatio).clamp(minPane, maxLeft);

        return Row(
          children: [
            if (showSideRail) ...[
              _buildNavigationRail(
                s: s,
                colorScheme: colorScheme,
                railWidth: activeRailWidth,
              ),
              _buildRailResizeHandle(
                colorScheme: colorScheme,
                currentWidth: activeRailWidth,
              ),
            ],
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
                child: Column(
                  children: [
                    // Global MT top utility bar: Storage + Clipboard + Swap + View Toggle
                    _buildGlobalBar(
                      s: s,
                      colorScheme: colorScheme,
                      isGridView: isGridView,
                      showCompactBookmarks: !showSideRail,
                    ),
                    const SizedBox(height: 8),
                    // Pure MT Dual Android Device Panes (floating transfer HUD prevents any vertical jump)
                    Expanded(
                      child: Stack(
                        children: [
                          Row(
                            children: [
                          SizedBox(
                            width: leftWidth,
                            child: DesktopFileDropZone(
                              service: widget.fileDropService,
                              enabled: dropEnabled,
                              allowNullPosition: _leftActive,
                              onDragStateChanged: (hovering, paths) =>
                                  _onPaneExternalDragState(
                                true,
                                hovering,
                                paths,
                              ),
                              onFilesDropped: (paths) => unawaited(
                                _handleDroppedPathsForPane(paths, isLeft: true),
                              ),
                              child: DeviceDirectoryPane(
                                key: const ValueKey('mt-left-device-pane'),
                                isLeftPane: true,
                                isActive: _leftActive,
                                device: widget.device,
                                initialDir: initialLeftDir,
                                otherPaneDir: _rightCtrl.currentDir,
                                isGridView: isGridView,
                                isBusy: _isBusy,
                                controller: _leftCtrl,
                                thumbService: _thumbService,
                                externalDragHovering: _leftDropHovering,
                                externalHoverSummary: _leftHoverSummary,
                                onActivated: () {
                                  if (!_leftActive) {
                                    setState(() => _leftActive = true);
                                  }
                                },
                                onStateChanged: () {
                                  if (mounted) setState(() {});
                                },
                                onCopyToOtherPane: (entries, srcRunAs) =>
                                    _transferBetweenPanes(
                                  entries: entries,
                                  srcCtrl: _leftCtrl,
                                  dstCtrl: _rightCtrl,
                                  srcRunAsPkg: srcRunAs,
                                  isMove: false,
                                ),
                                onMoveToOtherPane: (entries, srcRunAs) =>
                                    _transferBetweenPanes(
                                  entries: entries,
                                  srcCtrl: _leftCtrl,
                                  dstCtrl: _rightCtrl,
                                  srcRunAsPkg: srcRunAs,
                                  isMove: true,
                                ),
                                onReceivePaneDrop: (payload, isMove) =>
                                    _transferBetweenPanes(
                                  entries: payload.entries,
                                  srcCtrl: _rightCtrl,
                                  dstCtrl: _leftCtrl,
                                  srcRunAsPkg: payload.sourceRunAsPackage,
                                  isMove: isMove,
                                ),
                                onClipboardStage: (entries, srcRunAs, isCut) =>
                                    _stageClipboard(
                                  entries: entries,
                                  srcCtrl: _leftCtrl,
                                  srcRunAsPkg: srcRunAs,
                                  isCut: isCut,
                                ),
                                onClipboardPaste: () => unawaited(
                                  _pasteClipboardToPane(_leftCtrl),
                                ),
                                onSyncOtherPaneToHere: () => unawaited(
                                  _rightCtrl.navigateTo(
                                    _leftCtrl.currentDir,
                                  ),
                                ),
                                onUploadHere: () =>
                                    unawaited(_uploadFilesToPane(_leftCtrl)),
                                onDownloadEntry: _downloadSingleEntry,
                                onBatchDownload: _batchDownloadToPc,
                                onStorageChanged: () =>
                                    unawaited(_loadStorageStats()),
                              ),
                            ),
                          ),
                          _buildDualPaneSplitter(
                            colorScheme: colorScheme,
                            totalSplitWidth: dualRegionWidth,
                          ),
                          Expanded(
                            child: DesktopFileDropZone(
                              service: widget.fileDropService,
                              enabled: dropEnabled,
                              allowNullPosition: !_leftActive,
                              onDragStateChanged: (hovering, paths) =>
                                  _onPaneExternalDragState(
                                false,
                                hovering,
                                paths,
                              ),
                              onFilesDropped: (paths) => unawaited(
                                _handleDroppedPathsForPane(
                                  paths,
                                  isLeft: false,
                                ),
                              ),
                              child: DeviceDirectoryPane(
                                key: const ValueKey('mt-right-device-pane'),
                                isLeftPane: false,
                                isActive: !_leftActive,
                                device: widget.device,
                                initialDir: '/sdcard/Download',
                                otherPaneDir: _leftCtrl.currentDir,
                                isGridView: isGridView,
                                isBusy: _isBusy,
                                controller: _rightCtrl,
                                thumbService: _thumbService,
                                externalDragHovering: _rightDropHovering,
                                externalHoverSummary: _rightHoverSummary,
                                onActivated: () {
                                  if (_leftActive) {
                                    setState(() => _leftActive = false);
                                  }
                                },
                                onStateChanged: () {
                                  if (mounted) setState(() {});
                                },
                                onCopyToOtherPane: (entries, srcRunAs) =>
                                    _transferBetweenPanes(
                                  entries: entries,
                                  srcCtrl: _rightCtrl,
                                  dstCtrl: _leftCtrl,
                                  srcRunAsPkg: srcRunAs,
                                  isMove: false,
                                ),
                                onMoveToOtherPane: (entries, srcRunAs) =>
                                    _transferBetweenPanes(
                                  entries: entries,
                                  srcCtrl: _rightCtrl,
                                  dstCtrl: _leftCtrl,
                                  srcRunAsPkg: srcRunAs,
                                  isMove: true,
                                ),
                                onReceivePaneDrop: (payload, isMove) =>
                                    _transferBetweenPanes(
                                  entries: payload.entries,
                                  srcCtrl: _leftCtrl,
                                  dstCtrl: _rightCtrl,
                                  srcRunAsPkg: payload.sourceRunAsPackage,
                                  isMove: isMove,
                                ),
                                onClipboardStage: (entries, srcRunAs, isCut) =>
                                    _stageClipboard(
                                  entries: entries,
                                  srcCtrl: _rightCtrl,
                                  srcRunAsPkg: srcRunAs,
                                  isCut: isCut,
                                ),
                                onClipboardPaste: () => unawaited(
                                  _pasteClipboardToPane(_rightCtrl),
                                ),
                                onSyncOtherPaneToHere: () => unawaited(
                                  _leftCtrl.navigateTo(
                                    _rightCtrl.currentDir,
                                  ),
                                ),
                                onUploadHere: () => unawaited(
                                  _uploadFilesToPane(_rightCtrl),
                                ),
                                onDownloadEntry: _downloadSingleEntry,
                                onBatchDownload: _batchDownloadToPc,
                                onStorageChanged: () =>
                                    unawaited(_loadStorageStats()),
                              ),
                            ),
                          ),
                            ],
                          ),
                          if (_transferLabel != null)
                            Positioned(
                              left: 16,
                              right: 16,
                              bottom: 18,
                              child: Center(
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: 480,
                                  ),
                                  child: _buildTransferCard(
                                    s: s,
                                    colorScheme: colorScheme,
                                    transferFraction: transferFraction,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildGlobalBar({
    required AppStrings s,
    required ColorScheme colorScheme,
    required bool isGridView,
    required bool showCompactBookmarks,
  }) {
    final stats = _storageStats;
    final ratio = stats != null
        ? (stats.usedBytes / stats.totalBytes).clamp(0.0, 1.0)
        : null;
    final isHigh = ratio != null && ratio >= 0.88;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showCompactBookmarks) ...[
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final bm in _bookmarks)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      avatar: Icon(bm.icon, size: 14),
                      visualDensity: VisualDensity.compact,
                      label: Text(
                        s.isEn ? bm.labelEn : bm.labelZh,
                        style: const TextStyle(fontSize: 11),
                      ),
                      selected: _activeDir == bm.path,
                      onSelected: (_) =>
                          unawaited(_activeCtrl.navigateTo(bm.path)),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 6),
        ],
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: colorScheme.outlineVariant.withValues(alpha: 0.45),
            ),
          ),
          child: Row(
            children: [
              Icon(
                Icons.sd_storage_outlined,
                size: 15,
                color: isHigh ? colorScheme.error : colorScheme.primary,
              ),
              const SizedBox(width: 6),
              if (stats != null && ratio != null) ...[
                Text(
                  s.isEn ? 'Storage' : '手机存储',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      value: ratio,
                      minHeight: 5,
                      backgroundColor: colorScheme.surfaceContainerHighest,
                      color: isHigh ? colorScheme.error : colorScheme.primary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${formatFileSize(stats.usedBytes)} / ${formatFileSize(stats.totalBytes)} (${(ratio * 100).round()}%)',
                  style: AppTypography.mono(
                    context,
                    fontSize: 11,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ] else ...[
                Expanded(
                  child: Text(
                    s.isEn
                        ? 'MT Dual-Pane Explorer · Copy & Move directly on device'
                        : 'MT 双栏设备文件管理 · 支持左右目录直传复制/移动、语法高亮编辑与媒体预览',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
              const SizedBox(width: 8),
              if (_clipboard != null) ...[
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    backgroundColor: _clipboard!.isCut
                        ? colorScheme.tertiaryContainer
                        : colorScheme.primaryContainer,
                    foregroundColor: _clipboard!.isCut
                        ? colorScheme.onTertiaryContainer
                        : colorScheme.onPrimaryContainer,
                  ),
                  onPressed: _isBusy
                      ? null
                      : () => unawaited(_pasteClipboardToPane(_activeCtrl)),
                  icon: Icon(
                    _clipboard!.isCut
                        ? Icons.content_cut_rounded
                        : Icons.content_paste_rounded,
                    size: 14,
                  ),
                  label: Text(
                    _clipboard!.isCut
                        ? (s.isEn
                            ? 'Move ${_clipboard!.entries.length} → ${_leftActive ? "L" : "R"}'
                            : '粘贴移动 ${_clipboard!.entries.length}项→${_leftActive ? "左" : "右"}')
                        : (s.isEn
                            ? 'Paste ${_clipboard!.entries.length} → ${_leftActive ? "L" : "R"}'
                            : '粘贴 ${_clipboard!.entries.length}项→${_leftActive ? "左" : "右"}'),
                    style: const TextStyle(fontSize: 11),
                  ),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  constraints: const BoxConstraints(
                    minWidth: 24,
                    minHeight: 24,
                  ),
                  padding: EdgeInsets.zero,
                  tooltip: s.isEn ? 'Clear clipboard' : '清空剪贴板',
                  onPressed: () => setState(() => _clipboard = null),
                  icon: const Icon(Icons.close_rounded, size: 14),
                ),
                const SizedBox(width: 4),
              ],
              FilledButton.tonalIcon(
                style: FilledButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                ),
                onPressed: _swapPaneDirectories,
                icon: const Icon(Icons.swap_horiz_rounded, size: 15),
                label: Text(
                  s.isEn ? 'Swap Panes' : '交换左右栏',
                  style: const TextStyle(fontSize: 11.5),
                ),
              ),
              const SizedBox(width: 6),
              SegmentedButton<bool>(
                showSelectedIcon: false,
                style: const ButtonStyle(
                  visualDensity: VisualDensity.compact,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                segments: [
                  ButtonSegment<bool>(
                    value: false,
                    icon: Tooltip(
                      message: s.isEn ? 'List view' : '列表布局',
                      child: const Icon(Icons.view_list_rounded, size: 16),
                    ),
                  ),
                  ButtonSegment<bool>(
                    value: true,
                    icon: Tooltip(
                      message: s.isEn ? 'Grid view' : '网格布局',
                      child: const Icon(Icons.grid_view_rounded, size: 16),
                    ),
                  ),
                ],
                selected: <bool>{isGridView},
                onSelectionChanged: (sel) {
                  if (sel.isEmpty) return;
                  unawaited(
                    ref
                        .read(appSettingsProvider.notifier)
                        .setFilesGridView(sel.first),
                  );
                },
              ),
              const SizedBox(width: 4),
              IconButton(
                visualDensity: VisualDensity.compact,
                constraints: const BoxConstraints(
                  minWidth: 30,
                  minHeight: 30,
                ),
                padding: EdgeInsets.zero,
                tooltip: s.isEn ? 'Quick Guide & Shortcuts' : '操作引导与快捷键',
                onPressed: () => unawaited(_openGuideDialog(isFirstTime: false)),
                icon: Icon(
                  Icons.help_outline_rounded,
                  size: 18,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTransferCard({
    required AppStrings s,
    required ColorScheme colorScheme,
    required double? transferFraction,
  }) {
    return Material(
      elevation: 8,
      borderRadius: BorderRadius.circular(16),
      color: colorScheme.surfaceContainerHigh,
      shadowColor: Colors.black.withValues(alpha: 0.28),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: colorScheme.primary.withValues(alpha: 0.45),
          ),
        ),
        child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: colorScheme.primary.withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.swap_vert_rounded,
              size: 16,
              color: colorScheme.primary,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        _transferLabel!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (_totalBytes > 0) ...[
                      const SizedBox(width: 8),
                      Text(
                        '${formatFileSize(_transferredBytes)} / ${formatFileSize(_totalBytes)}'
                        '${transferFraction != null ? " · ${(transferFraction * 100).round()}%" : ""}'
                        '${_transferBytesPerSec >= 1024 ? " · ${_formatSpeed(_transferBytesPerSec)}" : ""}',
                        style: AppTypography.mono(
                          context,
                          fontSize: 11,
                          color: colorScheme.onPrimaryContainer,
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 5),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: transferFraction,
                    minHeight: 4,
                  ),
                ),
              ],
            ),
          ),
          if (_cancelToken != null) ...[
            const SizedBox(width: 10),
            FilledButton.tonal(
              style: FilledButton.styleFrom(
                visualDensity: VisualDensity.compact,
              ),
              onPressed: () => _cancelToken?.cancel(),
              child: Text(s.cancel),
            ),
          ],
        ],
      ),
      ),
    );
  }

  Widget _buildDualPaneSplitter({
    required ColorScheme colorScheme,
    required double totalSplitWidth,
  }) {
    final highlighted = _draggingDualSplit || _hoveringDualSplit;
    return MouseRegion(
      cursor: SystemMouseCursors.resizeColumn,
      onEnter: (_) => setState(() => _hoveringDualSplit = true),
      onExit: (_) => setState(() => _hoveringDualSplit = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onDoubleTap: () => setState(() => _dualSplitRatio = 0.5),
        onHorizontalDragStart: (_) => setState(() => _draggingDualSplit = true),
        onHorizontalDragUpdate: (details) {
          if (totalSplitWidth <= 0) return;
          final next =
              (_dualSplitRatio + details.delta.dx / totalSplitWidth).clamp(
            0.28,
            0.72,
          );
          setState(() => _dualSplitRatio = next);
        },
        onHorizontalDragEnd: (_) => setState(() => _draggingDualSplit = false),
        onHorizontalDragCancel: () =>
            setState(() => _draggingDualSplit = false),
        child: SizedBox(
          width: 12,
          child: Center(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 120),
              width: highlighted ? 6 : 4,
              height: highlighted ? 44 : 32,
              decoration: BoxDecoration(
                color: highlighted
                    ? colorScheme.primary
                    : colorScheme.outlineVariant.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(99),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRailResizeHandle({
    required ColorScheme colorScheme,
    required double currentWidth,
  }) {
    final highlighted = _isDraggingRail || _hoveringRailHandle;
    return MouseRegion(
      cursor: SystemMouseCursors.resizeColumn,
      onEnter: (_) => setState(() => _hoveringRailHandle = true),
      onExit: (_) => setState(() => _hoveringRailHandle = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onDoubleTap: () => _toggleRailExpanded(currentWidth),
        onHorizontalDragStart: (_) {
          setState(() {
            _isDraggingRail = true;
            _draggingRailWidth = currentWidth;
          });
        },
        onHorizontalDragUpdate: (details) {
          final next = ((_draggingRailWidth ?? currentWidth) + details.delta.dx)
              .clamp(_railCollapsedWidth, _railMaxWidth);
          setState(() => _draggingRailWidth = next);
        },
        onHorizontalDragEnd: (_) {
          final raw = _draggingRailWidth ?? currentWidth;
          final snapped = raw < _railCollapseThreshold
              ? _railCollapsedWidth
              : raw.clamp(_railMinExpandedWidth, _railMaxWidth);
          setState(() {
            _isDraggingRail = false;
            _draggingRailWidth = null;
          });
          unawaited(
            ref.read(appSettingsProvider.notifier).setFilesRailWidth(snapped),
          );
        },
        onHorizontalDragCancel: () {
          setState(() {
            _isDraggingRail = false;
            _draggingRailWidth = null;
          });
        },
        child: SizedBox(
          width: 7,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: highlighted ? 2 : 1,
                color: highlighted
                    ? colorScheme.primary.withValues(alpha: 0.75)
                    : colorScheme.outlineVariant.withValues(alpha: 0.55),
              ),
              AnimatedOpacity(
                opacity: highlighted ? 1.0 : 0.35,
                duration: const Duration(milliseconds: 120),
                child: Container(
                  width: 3,
                  height: 28,
                  decoration: BoxDecoration(
                    color: highlighted
                        ? colorScheme.primary
                        : colorScheme.onSurfaceVariant,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavigationRail({
    required AppStrings s,
    required ColorScheme colorScheme,
    required double railWidth,
  }) {
    final storageItems =
        _bookmarks.where((b) => !b.isDeveloper).toList(growable: false);
    final devItems =
        _bookmarks.where((b) => b.isDeveloper).toList(growable: false);
    final activeFolders = _activeCtrl.folderCount;
    final activeFiles = _activeCtrl.fileCount;

    return AnimatedContainer(
      duration: _isDraggingRail
          ? Duration.zero
          : const Duration(milliseconds: 160),
      curve: Curves.easeOutCubic,
      width: railWidth,
      decoration: BoxDecoration(color: colorScheme.surfaceContainerLow),
      clipBehavior: Clip.hardEdge,
      child: LayoutBuilder(
        builder: (context, railConstraints) {
          final isCompact = railConstraints.maxWidth < _railCollapseThreshold;
          return Column(
            crossAxisAlignment:
                isCompact ? CrossAxisAlignment.center : CrossAxisAlignment.start,
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(
                  isCompact ? 0 : 12,
                  10,
                  isCompact ? 0 : 8,
                  2,
                ),
                child: Row(
                  mainAxisAlignment: isCompact
                      ? MainAxisAlignment.center
                      : MainAxisAlignment.spaceBetween,
                  children: [
                    if (!isCompact)
                      Flexible(
                        child: Text(
                          s.isEn ? 'PLACES' : '常用位置',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.6,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: isCompact
                          ? (s.isEn
                              ? 'Expand sidebar (or drag edge)'
                              : '展开常用位置（也可拖动右侧边缘）')
                          : (s.isEn
                              ? 'Collapse to icon rail (or drag edge)'
                              : '折叠为紧凑图标栏（也可拖动右侧边缘）'),
                      onPressed: () => _toggleRailExpanded(railWidth),
                      icon: Icon(
                        isCompact
                            ? Icons.chevron_right_rounded
                            : Icons.chevron_left_rounded,
                        size: 18,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.fromLTRB(
                    isCompact ? 8 : 10,
                    4,
                    isCompact ? 8 : 10,
                    10,
                  ),
                  children: [
                    if (!isCompact)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(10, 4, 10, 5),
                        child: Text(
                          s.isEn ? 'STORAGE' : '存储',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.7,
                            color: colorScheme.onSurfaceVariant
                                .withValues(alpha: 0.8),
                          ),
                        ),
                      ),
                    for (final item in storageItems)
                      _buildRailItem(item, s, colorScheme, isCompact: isCompact),
                    if (isCompact)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        child: Divider(
                          height: 1,
                          color:
                              colorScheme.outlineVariant.withValues(alpha: 0.7),
                        ),
                      )
                    else ...[
                      const SizedBox(height: 10),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(10, 0, 10, 5),
                        child: Text(
                          s.isEn ? 'DEVELOPER' : '开发调试',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.7,
                            color: colorScheme.onSurfaceVariant
                                .withValues(alpha: 0.8),
                          ),
                        ),
                      ),
                    ],
                    for (final item in devItems)
                      _buildRailItem(item, s, colorScheme, isCompact: isCompact),
                  ],
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  isCompact ? 8 : 10,
                  0,
                  isCompact ? 8 : 10,
                  10,
                ),
                child: isCompact
                    ? Tooltip(
                        message: s.isEn
                            ? 'Active (${_leftActive ? "Left" : "Right"}): $activeFolders folders · $activeFiles files'
                            : '当前激活（${_leftActive ? "左栏" : "右栏"}）：$activeFolders 个文件夹 · $activeFiles 个文件',
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            color: colorScheme.surfaceContainer,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _leftActive ? 'L' : 'R',
                                style: AppTypography.mono(
                                  context,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: colorScheme.primary,
                                ),
                              ),
                              Text(
                                '${activeFolders + activeFiles}',
                                style: AppTypography.mono(
                                  context,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: colorScheme.onSurface,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: colorScheme.surfaceContainer,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _leftActive
                                  ? (s.isEn ? 'Active · Left' : '当前激活 · 左栏')
                                  : (s.isEn ? 'Active · Right' : '当前激活 · 右栏'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: colorScheme.primary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              s.isEn
                                  ? '$activeFolders folders · $activeFiles files'
                                  : '$activeFolders 文件夹 · $activeFiles 文件',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: colorScheme.onSurface,
                              ),
                            ),
                          ],
                        ),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildRailItem(
    _BookmarkItem item,
    AppStrings s,
    ColorScheme colorScheme, {
    required bool isCompact,
  }) {
    final selected = _activeDir == item.path;
    final label = s.isEn ? item.labelEn : item.labelZh;

    if (isCompact) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Tooltip(
          message: '$label · ${item.path}',
          waitDuration: const Duration(milliseconds: 250),
          child: Material(
            color:
                selected ? colorScheme.secondaryContainer : Colors.transparent,
            borderRadius: BorderRadius.circular(16),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => unawaited(_activeCtrl.navigateTo(item.path)),
              child: SizedBox(
                height: 38,
                width: double.infinity,
                child: Icon(
                  item.icon,
                  size: 19,
                  color: selected
                      ? colorScheme.onSecondaryContainer
                      : colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Tooltip(
        message: item.path,
        waitDuration: const Duration(milliseconds: 500),
        child: Material(
          color: selected ? colorScheme.secondaryContainer : Colors.transparent,
          borderRadius: BorderRadius.circular(24),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => unawaited(_activeCtrl.navigateTo(item.path)),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              child: Row(
                children: [
                  Icon(
                    item.icon,
                    size: 18,
                    color: selected
                        ? colorScheme.onSecondaryContainer
                        : colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight:
                            selected ? FontWeight.w600 : FontWeight.w500,
                        color: selected
                            ? colorScheme.onSecondaryContainer
                            : colorScheme.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
