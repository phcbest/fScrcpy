import 'dart:async';
import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../../app/app_localizations.dart';
import '../../app/app_typography.dart';
import '../../app/providers.dart';
import '../../core/adb/adb_sync_client.dart';
import '../../core/adb/device_shortcuts_service.dart';
import '../../core/adb/dropped_transfer_classifier.dart';
import '../../core/adb/models/adb_device.dart';
import '../../core/platform/desktop_file_drop_service.dart';

enum _FileSortMode { name, size, modified }

/// Visual Android file explorer powered directly by the pure-Dart ADB `sync:`
/// binary protocol (`LIST`, `STAT`, `SEND`, `RECV`) with real byte progress
/// and cooperative transfer cancellation.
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
  final TextEditingController _pathCtrl =
      TextEditingController(text: '/sdcard');
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  bool get wantKeepAlive => true;

  String _currentDir = '/sdcard';
  List<AdbSyncEntry> _entries = const <AdbSyncEntry>[];
  bool _loading = false;
  bool _showHidden = false;
  bool _isDragHovering = false;
  TransferHoverSummary? _hoverSummary;
  _FileSortMode _sortMode = _FileSortMode.name;
  String? _error;
  String? _runAsPackage;
  String? _fallbackExternalPkg;

  // Active transfer state
  String? _transferLabel;
  int _transferredBytes = 0;
  int _totalBytes = 0;
  AdbSyncCancelToken? _cancelToken;

  static const List<({String label, String path})> _bookmarks = [
    (label: '/sdcard', path: '/sdcard'),
    (label: 'Download', path: '/sdcard/Download'),
    (label: 'DCIM', path: '/sdcard/DCIM'),
    (label: 'Pictures', path: '/sdcard/Pictures'),
    (label: 'Documents', path: '/sdcard/Documents'),
    (label: 'tmp', path: '/data/local/tmp'),
  ];

  @override
  void initState() {
    super.initState();
    final initialDir = (widget.requestedDirectory?.trim().isNotEmpty ?? false)
        ? widget.requestedDirectory!.trim()
        : '/sdcard';
    unawaited(_navigateTo(initialDir));
  }

  @override
  void didUpdateWidget(covariant DeviceFilesTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.device.serial != widget.device.serial) {
      _cancelToken?.cancel();
      final target = (widget.requestedDirectory?.trim().isNotEmpty ?? false)
          ? widget.requestedDirectory!.trim()
          : '/sdcard';
      unawaited(_navigateTo(target));
    } else if (widget.navigationRequestId != oldWidget.navigationRequestId &&
        (widget.requestedDirectory?.trim().isNotEmpty ?? false)) {
      unawaited(_navigateTo(widget.requestedDirectory!.trim()));
    }
  }

  @override
  void dispose() {
    _cancelToken?.cancel();
    _pathCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  static ({String packageName, String relativePath})? _parseInternalAppDataPath(
    String remotePath,
  ) {
    final normalized = remotePath.replaceAll(RegExp(r'/+'), '/');
    final match = RegExp(r'^/data/(?:data|user/0)/([^/]+)(?:/(.*))?$')
        .firstMatch(normalized);
    if (match == null) return null;
    final pkg = match.group(1)!.trim();
    if (pkg.isEmpty) return null;
    final rel = (match.group(2) ?? '').trim();
    return (packageName: pkg, relativePath: rel.isEmpty ? '.' : rel);
  }

  Future<List<AdbSyncEntry>> _listViaRunAs(
    String packageName,
    String relativePath,
    String fullDir,
  ) async {
    final adb = ref.read(adbSocketClientProvider);
    final qPkg = DeviceShortcutsService.shellSingleQuote(packageName);
    final qRel = DeviceShortcutsService.shellSingleQuote(relativePath);
    final raw = await adb.shell(
      widget.device.serial,
      'run-as $qPkg ls -la $qRel 2>&1',
      timeout: const Duration(seconds: 10),
    );
    final trimmed = raw.trim();
    if (trimmed.contains('is not debuggable') ||
        trimmed.contains('unknown package') ||
        trimmed.contains('Permission denied') ||
        trimmed.contains('No such file or directory')) {
      throw StateError(trimmed);
    }

    final entries = <AdbSyncEntry>[];
    final lineRe = RegExp(
      r'^([dl\-cbps])([rwxstST\-]{9})\+?\s+\d+\s+\S+\s+\S+\s+(\d+)\s+(\d{4}-\d{2}-\d{2})\s+(\d{2}:\d{2})\s+(.+)$',
    );
    for (final rawLine in raw.split(RegExp(r'\r?\n'))) {
      final line = rawLine.trim();
      if (line.isEmpty || line.startsWith('total ')) continue;
      final m = lineRe.firstMatch(line);
      if (m == null) continue;
      final typeChar = m.group(1)!;
      final size = int.tryParse(m.group(3)!) ?? 0;
      final dateStr = '${m.group(4)!} ${m.group(5)!}';
      var name = m.group(6)!.trim();
      if (typeChar == 'l' && name.contains(' -> ')) {
        name = name.split(' -> ').first.trim();
      }
      if (name == '.' || name == '..' || name.isEmpty) continue;
      final mode = switch (typeChar) {
        'd' => 0x41ED, // S_IFDIR | 0755
        'l' => 0xA1FF, // S_IFLNK | 0777
        _ => 0x81A4, // S_IFREG | 0644
      };
      final dt = DateTime.tryParse(dateStr) ??
          DateTime.fromMillisecondsSinceEpoch(0);
      entries.add(
        AdbSyncEntry(
          name: name,
          fullPath: AdbSyncClient.joinRemotePath(fullDir, name),
          mode: mode,
          size: size,
          modifiedAt: dt,
        ),
      );
    }
    return entries;
  }

  Future<void> _navigateTo(String remoteDir) async {
    if (!widget.device.state.isReady) return;
    final clean = remoteDir.trim().isEmpty ? '/' : remoteDir.trim();
    final internalInfo = _parseInternalAppDataPath(clean);
    setState(() {
      _loading = true;
      _error = null;
      _runAsPackage = null;
      _fallbackExternalPkg = null;
      _currentDir = clean;
      _pathCtrl.text = clean;
    });
    try {
      final list = await ref
          .read(adbSyncClientProvider)
          .listDirectory(widget.device.serial, clean);
      if (!mounted) return;
      if (list.isEmpty && internalInfo != null) {
        // Non-root devices often return an empty sync LIST on /data/data/<pkg>;
        // try `run-as` transparently for debuggable builds.
        try {
          final runAsList = await _listViaRunAs(
            internalInfo.packageName,
            internalInfo.relativePath,
            clean,
          );
          if (!mounted) return;
          setState(() {
            _entries = runAsList;
            _runAsPackage = internalInfo.packageName;
          });
          return;
        } catch (runAsErr) {
          if (!mounted) return;
          final s = AppStrings.of(context);
          final errText = runAsErr.toString();
          setState(() {
            _entries = const <AdbSyncEntry>[];
            _fallbackExternalPkg = internalInfo.packageName;
            _error = errText.contains('is not debuggable')
                ? (s.isEn
                    ? 'Android blocks internal storage ($clean) for release apps on non-rooted devices. Only Debug builds (run-as) or rooted devices can inspect /data/data.'
                    : '非 Root 设备的正式版应用受 Android 沙盒保护，无法直接访问内部目录 $clean（仅 Debug 包支持 run-as 或需 Root 设备）。')
                : errText;
          });
          return;
        }
      }
      setState(() {
        _entries = list;
      });
    } catch (e) {
      if (internalInfo != null) {
        try {
          final runAsList = await _listViaRunAs(
            internalInfo.packageName,
            internalInfo.relativePath,
            clean,
          );
          if (!mounted) return;
          setState(() {
            _entries = runAsList;
            _runAsPackage = internalInfo.packageName;
          });
          return;
        } catch (runAsErr) {
          if (!mounted) return;
          final s = AppStrings.of(context);
          final errText = runAsErr.toString();
          setState(() {
            _entries = const <AdbSyncEntry>[];
            _fallbackExternalPkg = internalInfo.packageName;
            _error = errText.contains('is not debuggable')
                ? (s.isEn
                    ? 'Android blocks internal storage ($clean) for release apps on non-rooted devices. Only Debug builds (run-as) or rooted devices can inspect /data/data.'
                    : '非 Root 设备的正式版应用受 Android 沙盒保护，无法直接访问内部目录 $clean（仅 Debug 包支持 run-as 或需 Root 设备）。')
                : errText;
          });
          return;
        }
      }
      if (!mounted) return;
      setState(() {
        _entries = const <AdbSyncEntry>[];
        _error = e.toString();
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _uploadFiles() async {
    if (_cancelToken != null) return;
    final files = await openFiles();
    if (files.isEmpty || !mounted) return;
    await _uploadLocalPaths(files.map((f) => f.path).toList(growable: false));
  }

  void _onDragStateChanged(bool hovering, List<String> previewPaths) {
    if (!mounted) return;
    setState(() {
      _isDragHovering = hovering;
      _hoverSummary = hovering
          ? DroppedTransferClassifier.inspectHoverPaths(previewPaths)
          : null;
    });
  }

  Future<void> _handleDroppedPaths(List<String> rawPaths) async {
    final s = AppStrings.of(context);
    if (!widget.device.state.isReady) return;
    if (_cancelToken != null) {
      _showSnack(
        s.isEn
            ? 'A file transfer is already in progress. Please wait.'
            : '当前正在传输文件，请等待当前传输完成后再拖入。',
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

    await _uploadLocalPaths(
      resolved.filePaths,
      skippedDirs: resolved.skippedDirectories.length,
    );
  }

  Future<void> _uploadLocalPaths(
    List<String> localPaths, {
    int skippedDirs = 0,
  }) async {
    final s = AppStrings.of(context);
    if (_cancelToken != null || localPaths.isEmpty) return;

    final token = AdbSyncCancelToken();
    _cancelToken = token;
    var uploadedCount = 0;

    try {
      for (var i = 0; i < localPaths.length; i++) {
        if (token.isCancelled) break;
        final localPath = localPaths[i];
        final name = p.basename(localPath);
        final remotePath = AdbSyncClient.joinRemotePath(_currentDir, name);
        setState(() {
          _transferLabel = localPaths.length > 1
              ? (s.isEn
                  ? 'Uploading (${i + 1}/${localPaths.length}) $name...'
                  : '正在上传 (${i + 1}/${localPaths.length}) $name...')
              : (s.isEn ? 'Uploading $name...' : '正在上传 $name...');
          _transferredBytes = 0;
          _totalBytes = 0;
        });
        await ref.read(adbSyncClientProvider).pushFile(
              serial: widget.device.serial,
              localPath: localPath,
              remotePath: remotePath,
              cancelToken: token,
              onProgress: (rx, total) {
                if (!mounted) return;
                setState(() {
                  _transferredBytes = rx;
                  _totalBytes = total;
                });
              },
            );
        uploadedCount++;
      }
      if (!mounted) return;
      if (uploadedCount > 0) {
        final skippedNote = skippedDirs > 0
            ? (s.isEn
                ? ' (skipped $skippedDirs folder(s))'
                : '（已跳过 $skippedDirs 个文件夹）')
            : '';
        _showSnack(
          s.isEn
              ? 'Uploaded $uploadedCount file(s) to $_currentDir$skippedNote'
              : '已上传 $uploadedCount 个文件到 $_currentDir$skippedNote',
        );
        await _navigateTo(_currentDir);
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
        });
      }
    }
  }

  Future<void> _downloadEntry(AdbSyncEntry entry) async {
    final s = AppStrings.of(context);
    if (_cancelToken != null) return;
    final loc = await getSaveLocation(suggestedName: entry.name);
    if (loc == null || !mounted) return;

    final token = AdbSyncCancelToken();
    _cancelToken = token;
    setState(() {
      _transferLabel =
          s.isEn ? 'Downloading ${entry.name}...' : '正在下载 ${entry.name}...';
      _transferredBytes = 0;
      _totalBytes = entry.size;
    });

    try {
      final int bytes;
      final internalInfo =
          _runAsPackage != null ? _parseInternalAppDataPath(entry.fullPath) : null;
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
                setState(() {
                  _transferredBytes = rx;
                  _totalBytes = total > 0 ? total : entry.size;
                });
              },
            );
      }
      if (!mounted) return;
      _showSnack(
        s.isEn
            ? 'Downloaded ${entry.name} (${_formatSize(bytes)})'
            : '下载完成：${entry.name}（${_formatSize(bytes)}）',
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
        });
      }
    }
  }

  Future<void> _promptNewFolder() async {
    final s = AppStrings.of(context);
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.isEn ? 'New Folder' : '新建文件夹'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: InputDecoration(
            labelText: s.isEn ? 'Folder Name' : '文件夹名称',
            border: const OutlineInputBorder(),
            isDense: true,
          ),
          onSubmitted: (_) => Navigator.of(ctx).pop(true),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(s.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(s.save),
          ),
        ],
      ),
    );
    final name = ctrl.text.trim();
    ctrl.dispose();
    if (ok != true || name.isEmpty || !mounted) return;

    try {
      final path = AdbSyncClient.joinRemotePath(_currentDir, name);
      await ref
          .read(adbSyncClientProvider)
          .createDirectory(widget.device.serial, path);
      await _navigateTo(_currentDir);
    } catch (e) {
      _showSnack(e.toString());
    }
  }

  Future<void> _promptRename(AdbSyncEntry entry) async {
    final s = AppStrings.of(context);
    final ctrl = TextEditingController(text: entry.name);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.isEn ? 'Rename' : '重命名'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: InputDecoration(
            labelText: s.isEn ? 'New Name' : '新名称',
            border: const OutlineInputBorder(),
            isDense: true,
          ),
          onSubmitted: (_) => Navigator.of(ctx).pop(true),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(s.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(s.save),
          ),
        ],
      ),
    );
    final newName = ctrl.text.trim();
    ctrl.dispose();
    if (ok != true || newName.isEmpty || newName == entry.name || !mounted) {
      return;
    }

    try {
      final newPath = AdbSyncClient.joinRemotePath(_currentDir, newName);
      await ref
          .read(adbSyncClientProvider)
          .renamePath(widget.device.serial, entry.fullPath, newPath);
      await _navigateTo(_currentDir);
    } catch (e) {
      _showSnack(e.toString());
    }
  }

  Future<void> _confirmDelete(AdbSyncEntry entry) async {
    final s = AppStrings.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.isEn ? 'Delete Item' : '删除确认'),
        content: Text(
          s.isEn
              ? 'Permanently delete "${entry.fullPath}" on device?'
              : '确定永久删除设备上的 "${entry.fullPath}" 吗？',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(s.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
              foregroundColor: Theme.of(ctx).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(s.isEn ? 'Delete' : '确认删除'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await ref
          .read(adbSyncClientProvider)
          .deletePath(widget.device.serial, entry.fullPath);
      _showSnack(s.isEn ? 'Deleted ${entry.name}' : '已删除 ${entry.name}');
      await _navigateTo(_currentDir);
    } catch (e) {
      _showSnack(e.toString());
    }
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), duration: const Duration(seconds: 3)),
    );
  }

  static String _formatSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
    }
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  }

  static String _formatTime(DateTime dt) {
    if (dt.millisecondsSinceEpoch <= 0) return '-';
    String two(int n) => n.toString().padLeft(2, '0');
    return '${dt.year}-${two(dt.month)}-${two(dt.day)} ${two(dt.hour)}:${two(dt.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final s = AppStrings.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    if (!widget.device.state.isReady) {
      return Center(
        child: Text(
          s.isEn
              ? 'Device is not ready (${widget.device.state.label}).'
              : '设备当前未就绪（${widget.device.state.label}），连接恢复后可浏览文件。',
          style: TextStyle(color: colorScheme.onSurfaceVariant),
        ),
      );
    }

    final query = _searchCtrl.text.trim().toLowerCase();
    final filtered = _entries.where((e) {
      if (!_showHidden && e.isHidden) return false;
      if (query.isNotEmpty && !e.name.toLowerCase().contains(query)) {
        return false;
      }
      return true;
    }).toList();

    filtered.sort((a, b) {
      final aDir = a.isDirectory || a.isSymlink;
      final bDir = b.isDirectory || b.isSymlink;
      if (aDir != bDir) return aDir ? -1 : 1;
      return switch (_sortMode) {
        _FileSortMode.name =>
          a.name.toLowerCase().compareTo(b.name.toLowerCase()),
        _FileSortMode.size => b.size.compareTo(a.size),
        _FileSortMode.modified => b.modifiedAt.compareTo(a.modifiedAt),
      };
    });

    final transferFraction = _totalBytes > 0
        ? (_transferredBytes / _totalBytes).clamp(0.0, 1.0)
        : null;

    return DesktopFileDropZone(
      service: widget.fileDropService,
      enabled: widget.device.state.isReady && widget.isActiveTab,
      onDragStateChanged: _onDragStateChanged,
      onFilesDropped: (paths) => unawaited(_handleDroppedPaths(paths)),
      child: Stack(
        children: [
          Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Quick bookmarks
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final bm in _bookmarks)
                          ChoiceChip(
                            visualDensity: VisualDensity.compact,
                            label: Text(
                              bm.label,
                              style: AppTypography.mono(context, fontSize: 11.5),
                            ),
                            selected: _currentDir == bm.path,
                            onSelected: (_) => _navigateTo(bm.path),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    // Path & main actions row
                    Row(
                      children: [
                        IconButton(
                          tooltip: s.isEn ? 'Parent Directory' : '上级目录',
                          onPressed: _currentDir == '/'
                              ? null
                              : () => _navigateTo(
                                    AdbSyncClient.parentRemotePath(_currentDir),
                                  ),
                          icon: const Icon(Icons.arrow_upward_rounded, size: 19),
                        ),
                        Expanded(
                          child: TextField(
                            controller: _pathCtrl,
                            style: AppTypography.mono(context, fontSize: 12.5),
                            decoration: InputDecoration(
                              prefixIcon: const Icon(
                                Icons.folder_open_rounded,
                                size: 17,
                              ),
                              border: const OutlineInputBorder(),
                              isDense: true,
                            ),
                            onSubmitted: _navigateTo,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Tooltip(
                          message: s.isEn
                              ? 'Pick or drag & drop files here to upload to $_currentDir'
                              : '点击选择或直接拖拽文件到此页面上传至 $_currentDir',
                          child: FilledButton.icon(
                            onPressed:
                                _cancelToken != null ? null : _uploadFiles,
                            icon:
                                const Icon(Icons.upload_file_rounded, size: 17),
                            label: Text(s.isEn ? 'Upload' : '上传文件'),
                          ),
                        ),
                  const SizedBox(width: 6),
                  OutlinedButton.icon(
                    onPressed: _promptNewFolder,
                    icon: const Icon(Icons.create_new_folder_outlined, size: 17),
                    label: Text(s.isEn ? 'New Folder' : '新建文件夹'),
                  ),
                  const SizedBox(width: 6),
                  IconButton(
                    tooltip: s.isEn ? 'Refresh' : '刷新',
                    onPressed: _loading ? null : () => _navigateTo(_currentDir),
                    icon: const Icon(Icons.refresh_rounded, size: 20),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              // Filter & sort row
              Row(
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Flexible(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              minWidth: 120,
                              maxWidth: 240,
                            ),
                            child: TextField(
                              controller: _searchCtrl,
                              decoration: InputDecoration(
                                prefixIcon:
                                    const Icon(Icons.search_rounded, size: 16),
                                hintText: s.isEn
                                    ? 'Filter (${filtered.length})...'
                                    : '过滤当前目录（${filtered.length}）...',
                                border: const OutlineInputBorder(),
                                isDense: true,
                              ),
                              onChanged: (_) => setState(() {}),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        FilterChip(
                          visualDensity: VisualDensity.compact,
                          label: Text(
                            s.isEn ? 'Hidden files' : '显示隐藏文件',
                            style: const TextStyle(fontSize: 11.5),
                          ),
                          selected: _showHidden,
                          onSelected: (v) => setState(() => _showHidden = v),
                        ),
                        if (_runAsPackage != null) ...[
                          const SizedBox(width: 8),
                          Flexible(
                            child: Tooltip(
                              message: 'run-as $_runAsPackage',
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: colorScheme.secondaryContainer,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.bug_report_outlined,
                                      size: 13,
                                      color: colorScheme.onSecondaryContainer,
                                    ),
                                    const SizedBox(width: 4),
                                    Flexible(
                                      child: Text(
                                        'run-as $_runAsPackage',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTypography.mono(
                                          context,
                                          fontSize: 11,
                                          color:
                                              colorScheme.onSecondaryContainer,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  SegmentedButton<_FileSortMode>(
                    style: const ButtonStyle(
                      visualDensity: VisualDensity.compact,
                    ),
                    segments: [
                      ButtonSegment(
                        value: _FileSortMode.name,
                        label: Text(s.isEn ? 'Name' : '名称'),
                      ),
                      ButtonSegment(
                        value: _FileSortMode.size,
                        label: Text(s.isEn ? 'Size' : '大小'),
                      ),
                      ButtonSegment(
                        value: _FileSortMode.modified,
                        label: Text(s.isEn ? 'Time' : '时间'),
                      ),
                    ],
                    selected: <_FileSortMode>{_sortMode},
                    onSelectionChanged: (sel) {
                      if (sel.isNotEmpty) {
                        setState(() => _sortMode = sel.first);
                      }
                    },
                  ),
                ],
              ),
              if (_transferLabel != null) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.primaryContainer.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: colorScheme.primary.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '$_transferLabel  ${_formatSize(_transferredBytes)}'
                              '${_totalBytes > 0 ? " / ${_formatSize(_totalBytes)} (${((transferFraction ?? 0) * 100).toStringAsFixed(0)}%)" : ""}',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 4),
                            LinearProgressIndicator(value: transferFraction),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      TextButton.icon(
                        onPressed: () => _cancelToken?.cancel(),
                        icon: const Icon(Icons.cancel_outlined, size: 16),
                        label: Text(s.cancel),
                      ),
                    ],
                  ),
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        _error!,
                        style: TextStyle(fontSize: 12, color: colorScheme.error),
                      ),
                    ),
                    if (_fallbackExternalPkg != null) ...[
                      const SizedBox(width: 10),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                        ),
                        onPressed: () => _navigateTo(
                          '/sdcard/Android/data/$_fallbackExternalPkg',
                        ),
                        icon: const Icon(Icons.sd_storage_outlined, size: 15),
                        label: Text(
                          s.isEn ? 'Open External Dir' : '查看外部目录',
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: _loading && _entries.isEmpty
              ? const Center(child: CircularProgressIndicator())
              : filtered.isEmpty
                  ? Center(
                      child: Text(
                        s.isEn ? 'Directory is empty' : '当前目录为空',
                        style: TextStyle(color: colorScheme.onSurfaceVariant),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 8,
                      ),
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final entry = filtered[index];
                        final isNavigable = entry.isDirectory || entry.isSymlink;
                        return InkWell(
                          borderRadius: BorderRadius.circular(6),
                          onTap: isNavigable
                              ? () => _navigateTo(entry.fullPath)
                              : null,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 7,
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  entry.isDirectory
                                      ? Icons.folder_rounded
                                      : (entry.isSymlink
                                          ? Icons.shortcut_rounded
                                          : Icons.insert_drive_file_outlined),
                                  size: 19,
                                  color: entry.isDirectory
                                      ? colorScheme.primary
                                      : colorScheme.onSurfaceVariant,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    entry.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTypography.mono(
                                      context,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ),
                                SizedBox(
                                  width: 84,
                                  child: Text(
                                    entry.isDirectory
                                        ? '-'
                                        : _formatSize(entry.size),
                                    textAlign: TextAlign.right,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 16),
                                SizedBox(
                                  width: 124,
                                  child: Text(
                                    _formatTime(entry.modifiedAt),
                                    style: AppTypography.mono(
                                      context,
                                      fontSize: 11,
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                if (!entry.isDirectory)
                                  IconButton(
                                    visualDensity: VisualDensity.compact,
                                    tooltip: s.isEn ? 'Download' : '下载到电脑',
                                    icon: const Icon(
                                      Icons.download_rounded,
                                      size: 18,
                                    ),
                                    onPressed: _cancelToken != null
                                        ? null
                                        : () => _downloadEntry(entry),
                                  )
                                else
                                  const SizedBox(width: 34),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  tooltip: s.isEn ? 'Copy Path' : '复制路径',
                                  icon: const Icon(Icons.copy_rounded, size: 16),
                                  onPressed: () {
                                    Clipboard.setData(
                                      ClipboardData(text: entry.fullPath),
                                    );
                                    _showSnack(s.isEn ? 'Path copied' : '路径已复制');
                                  },
                                ),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  tooltip: s.isEn ? 'Rename' : '重命名',
                                  icon: const Icon(
                                    Icons.drive_file_rename_outline_rounded,
                                    size: 17,
                                  ),
                                  onPressed: () => _promptRename(entry),
                                ),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  tooltip: s.isEn ? 'Delete' : '删除',
                                  icon: Icon(
                                    Icons.delete_outline_rounded,
                                    size: 18,
                                    color: colorScheme.error,
                                  ),
                                  onPressed: () => _confirmDelete(entry),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
              ),
            ],
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 140),
                switchInCurve: Curves.easeOut,
                switchOutCurve: Curves.easeIn,
                child: _isDragHovering
                    ? _FilesDragOverlay(
                        key: const ValueKey('files-drag-overlay'),
                        targetDir: _currentDir,
                        summary: _hoverSummary,
                        isTransferring: _cancelToken != null,
                      )
                    : const SizedBox.shrink(
                        key: ValueKey('files-drag-empty'),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilesDragOverlay extends StatelessWidget {
  const _FilesDragOverlay({
    super.key,
    required this.targetDir,
    required this.summary,
    required this.isTransferring,
  });

  final String targetDir;
  final TransferHoverSummary? summary;
  final bool isTransferring;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final cs = Theme.of(context).colorScheme;
    final canAccept = !isTransferring && (summary?.canAcceptForFilesTab ?? true);

    final Color accent;
    final IconData icon;
    final String title;
    final String subtitle;

    if (isTransferring) {
      accent = cs.tertiary;
      icon = Icons.hourglass_top_rounded;
      title = s.isEn ? 'Transfer in progress' : '正在传输文件，请稍候';
      subtitle = s.isEn
          ? 'Please wait until the current upload or download finishes.'
          : '请等待当前传输完成后再拖入新的文件。';
    } else if (!canAccept) {
      accent = cs.error;
      icon = Icons.folder_off_outlined;
      title = s.isEn ? 'Folders are not supported directly' : '暂不支持直接拖入文件夹';
      subtitle = s.isEn
          ? 'Please drop one or more files to upload into $targetDir.'
          : '请拖入单个或多个文件，将高速上传到 $targetDir。';
    } else {
      accent = cs.primary;
      icon = Icons.cloud_upload_outlined;
      final sum = summary;
      if (sum == null || sum.isUnknownBeforeDrop) {
        title = s.isEn ? 'Drop files to upload' : '松手上传文件到当前目录';
        subtitle = s.isEn
            ? 'Destination: $targetDir (via pure ADB sync)'
            : '目标目录：$targetDir（纯 ADB sync 高速通道）';
      } else if (sum.totalFiles == 1) {
        final name = sum.firstRegularFileName ?? sum.firstApkName ?? '';
        title = s.isEn ? 'Drop to upload $name' : '松手上传 $name';
        subtitle = s.isEn
            ? 'Destination: $targetDir'
            : '目标目录：$targetDir';
      } else {
        title = s.isEn
            ? 'Drop to upload ${sum.totalFiles} files'
            : '松手上传 ${sum.totalFiles} 个文件';
        subtitle = sum.directoryCount > 0
            ? (s.isEn
                ? 'Destination: $targetDir (${sum.directoryCount} folder(s) will be skipped)'
                : '目标目录：$targetDir（将自动跳过 ${sum.directoryCount} 个文件夹）')
            : (s.isEn
                ? 'Destination: $targetDir'
                : '目标目录：$targetDir');
      }
    }

    return Container(
      margin: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cs.surface.withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accent, width: 2),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 22),
            decoration: BoxDecoration(
              color: cs.surfaceContainerHigh.withValues(alpha: 0.96),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: accent.withValues(alpha: 0.45)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.14),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.14),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, size: 28, color: accent),
                ),
                const SizedBox(height: 12),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: cs.onSurface,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  subtitle,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: cs.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
