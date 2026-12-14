import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../app/app_localizations.dart';
import '../../app/app_typography.dart';
import '../../app/providers.dart';
import '../../core/adb/adb_sync_client.dart';
import '../../core/adb/device_shortcuts_service.dart';
import '../../core/adb/dropped_transfer_classifier.dart';
import '../../core/adb/models/adb_device.dart';
import 'remote_file_preview_dialogs.dart';
import 'remote_thumbnail_service.dart';

/// Payload carried when dragging one or more files/folders directly between
/// the left and right Android device panes.
class PaneDragTransferPayload {
  const PaneDragTransferPayload({
    required this.fromLeftPane,
    required this.sourceDir,
    required this.sourceRunAsPackage,
    required this.entries,
  });

  final bool fromLeftPane;
  final String sourceDir;
  final String? sourceRunAsPackage;
  final List<AdbSyncEntry> entries;
}

enum DeviceFileSortMode { name, size, modified }

enum DeviceFileKind {
  folder,
  symlink,
  apk,
  image,
  video,
  audio,
  textCode,
  database,
  archive,
  pdf,
  other,
}

({String packageName, String relativePath})? parseInternalAppDataPath(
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

DeviceFileKind classifyDeviceEntry(AdbSyncEntry entry) {
  if (entry.isDirectory) return DeviceFileKind.folder;
  if (entry.isSymlink) return DeviceFileKind.symlink;
  final lowerName = entry.name.toLowerCase();
  if (lowerName == 'makefile' ||
      lowerName == 'dockerfile' ||
      lowerName == 'cmakelists.txt' ||
      lowerName == 'hosts' ||
      lowerName == 'gradlew' ||
      lowerName == 'readme' ||
      lowerName == 'license' ||
      lowerName == 'changelog' ||
      lowerName == 'notice' ||
      lowerName == '.gitignore' ||
      lowerName == '.gitattributes' ||
      lowerName == '.editorconfig' ||
      lowerName == '.npmrc' ||
      lowerName == '.bashrc' ||
      lowerName == '.zshrc' ||
      lowerName == '.profile') {
    return DeviceFileKind.textCode;
  }
  final ext = p.extension(lowerName);
  return switch (ext) {
    '.apk' || '.apks' || '.xapk' || '.aab' => DeviceFileKind.apk,
    '.png' ||
    '.jpg' ||
    '.jpeg' ||
    '.webp' ||
    '.gif' ||
    '.bmp' ||
    '.heic' ||
    '.heif' ||
    '.avif' ||
    '.tif' ||
    '.tiff' ||
    '.ico' ||
    '.svg' =>
      DeviceFileKind.image,
    '.mp4' ||
    '.mkv' ||
    '.mov' ||
    '.webm' ||
    '.avi' ||
    '.3gp' ||
    '.m4v' ||
    '.mts' ||
    '.flv' ||
    '.ts' =>
      DeviceFileKind.video,
    '.mp3' || '.wav' || '.flac' || '.m4a' || '.ogg' || '.aac' =>
      DeviceFileKind.audio,
    '.txt' ||
    '.log' ||
    '.out' ||
    '.err' ||
    '.trace' ||
    '.stacktrace' ||
    '.anr' ||
    '.json' ||
    '.jsonc' ||
    '.har' ||
    '.arb' ||
    '.xml' ||
    '.xhtml' ||
    '.plist' ||
    '.iml' ||
    '.prefs' ||
    '.yaml' ||
    '.yml' ||
    '.md' ||
    '.markdown' ||
    '.csv' ||
    '.tsv' ||
    '.ini' ||
    '.cfg' ||
    '.conf' ||
    '.properties' ||
    '.prop' ||
    '.rc' ||
    '.env' ||
    '.toml' ||
    '.gradle' ||
    '.groovy' ||
    '.pro' ||
    '.sh' ||
    '.bash' ||
    '.zsh' ||
    '.bat' ||
    '.cmd' ||
    '.ps1' ||
    '.kt' ||
    '.kts' ||
    '.java' ||
    '.aidl' ||
    '.smali' ||
    '.dart' ||
    '.py' ||
    '.c' ||
    '.cpp' ||
    '.cc' ||
    '.cxx' ||
    '.h' ||
    '.hpp' ||
    '.hh' ||
    '.m' ||
    '.mm' ||
    '.go' ||
    '.rs' ||
    '.swift' ||
    '.cs' ||
    '.php' ||
    '.rb' ||
    '.lua' ||
    '.pl' ||
    '.r' ||
    '.sql' ||
    '.proto' ||
    '.cmake' ||
    '.mk' ||
    '.dockerfile' ||
    '.diff' ||
    '.patch' ||
    '.html' ||
    '.htm' ||
    '.css' ||
    '.scss' ||
    '.less' ||
    '.js' ||
    '.mjs' ||
    '.cjs' ||
    '.jsx' ||
    '.tsx' ||
    '.vue' ||
    '.svelte' ||
    '.srt' ||
    '.vtt' ||
    '.lrc' =>
      DeviceFileKind.textCode,
    '.db' || '.sqlite' || '.sqlite3' || '.realm' => DeviceFileKind.database,
    '.zip' || '.tar' || '.gz' || '.tgz' || '.7z' || '.rar' || '.bz2' =>
      DeviceFileKind.archive,
    '.pdf' => DeviceFileKind.pdf,
    _ => DeviceFileKind.other,
  };
}

bool isPreviewableDeviceEntry(AdbSyncEntry entry) {
  if (entry.isDirectory || entry.isSymlink) return false;
  final kind = classifyDeviceEntry(entry);
  return switch (kind) {
    DeviceFileKind.textCode => entry.size <= 2 * 1024 * 1024,
    DeviceFileKind.image => entry.size <= 25 * 1024 * 1024,
    DeviceFileKind.video => entry.size <= 512 * 1024 * 1024,
    _ => false,
  };
}

String formatFileSize(int bytes) {
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
  if (bytes < 1024 * 1024 * 1024) {
    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }
  return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
}

String formatFileTime(DateTime dt) {
  if (dt.millisecondsSinceEpoch <= 0) return '-';
  String two(int n) => n.toString().padLeft(2, '0');
  return '${dt.year}-${two(dt.month)}-${two(dt.day)} ${two(dt.hour)}:${two(dt.minute)}';
}

/// Controller exposing imperative navigation, refresh, and highlight/reveal
/// for each MT device pane.
class DeviceDirectoryPaneController {
  String _currentDir = '/sdcard';
  String? _runAsPackage;
  int _folderCount = 0;
  int _fileCount = 0;
  Future<void> Function(String dir, {bool recordHistory})? _navigateCb;
  Future<void> Function(Iterable<String> newlyAddedPaths)? _highlightCb;

  String get currentDir => _currentDir;
  String? get runAsPackage => _runAsPackage;
  int get folderCount => _folderCount;
  int get fileCount => _fileCount;

  void _attach(
    Future<void> Function(String dir, {bool recordHistory}) navigateCb,
    Future<void> Function(Iterable<String> newlyAddedPaths) highlightCb,
  ) {
    _navigateCb = navigateCb;
    _highlightCb = highlightCb;
  }

  void _detach(
    Future<void> Function(String dir, {bool recordHistory}) navigateCb,
  ) {
    if (_navigateCb == navigateCb) {
      _navigateCb = null;
      _highlightCb = null;
    }
  }

  void _syncState({
    required String dir,
    required String? runAsPackage,
    required int folderCount,
    required int fileCount,
  }) {
    _currentDir = dir;
    _runAsPackage = runAsPackage;
    _folderCount = folderCount;
    _fileCount = fileCount;
  }

  Future<void> navigateTo(String dir, {bool recordHistory = true}) async {
    await _navigateCb?.call(dir, recordHistory: recordHistory);
  }

  Future<void> refresh() async {
    await _navigateCb?.call(_currentDir, recordHistory: false);
  }

  /// Refreshes the directory, applies a prominent "newly added" accent to
  /// [newlyAddedPaths], and scrolls the list/grid so the new item is visible.
  Future<void> refreshAndHighlight(Iterable<String> newlyAddedPaths) async {
    await _highlightCb?.call(newlyAddedPaths);
  }
}

/// One independent Android device folder pane inside the MT-Manager dual-pane
/// file explorer. Both left and right panes instantiate this widget.
class DeviceDirectoryPane extends ConsumerStatefulWidget {
  const DeviceDirectoryPane({
    super.key,
    required this.isLeftPane,
    required this.isActive,
    required this.device,
    required this.initialDir,
    required this.otherPaneDir,
    required this.isGridView,
    required this.isBusy,
    required this.controller,
    required this.thumbService,
    required this.onActivated,
    required this.onStateChanged,
    required this.onCopyToOtherPane,
    required this.onMoveToOtherPane,
    required this.onReceivePaneDrop,
    required this.onSyncOtherPaneToHere,
    required this.onUploadHere,
    required this.onDownloadEntry,
    required this.onBatchDownload,
    required this.onStorageChanged,
    this.externalDragHovering = false,
    this.externalHoverSummary,
    this.onClipboardStage,
    this.onClipboardPaste,
  });

  final bool isLeftPane;
  final bool isActive;
  final ManagedDevice device;
  final String initialDir;
  final String otherPaneDir;
  final bool isGridView;
  final bool isBusy;
  final DeviceDirectoryPaneController controller;
  final RemoteThumbnailService thumbService;
  final VoidCallback onActivated;
  final VoidCallback onStateChanged;
  final Future<void> Function(List<AdbSyncEntry> entries, String? srcRunAsPkg)
      onCopyToOtherPane;
  final Future<void> Function(List<AdbSyncEntry> entries, String? srcRunAsPkg)
      onMoveToOtherPane;
  final Future<void> Function(PaneDragTransferPayload payload, bool isMove)
      onReceivePaneDrop;
  final VoidCallback onSyncOtherPaneToHere;
  final VoidCallback onUploadHere;
  final Future<void> Function(AdbSyncEntry entry, String? runAsPkg)
      onDownloadEntry;
  final Future<void> Function(List<AdbSyncEntry> entries, String? runAsPkg)
      onBatchDownload;
  final VoidCallback onStorageChanged;
  final bool externalDragHovering;
  final TransferHoverSummary? externalHoverSummary;
  final void Function(
    List<AdbSyncEntry> entries,
    String? srcRunAsPkg,
    bool isCut,
  )? onClipboardStage;
  final VoidCallback? onClipboardPaste;

  @override
  ConsumerState<DeviceDirectoryPane> createState() =>
      _DeviceDirectoryPaneState();
}

class _DeviceDirectoryPaneState extends ConsumerState<DeviceDirectoryPane> {
  final TextEditingController _pathCtrl = TextEditingController();
  final TextEditingController _searchCtrl = TextEditingController();
  final FocusNode _pathFocusNode = FocusNode();
  final FocusNode _searchFocusNode = FocusNode();
  final FocusNode _paneFocusNode = FocusNode();
  final ScrollController _scrollCtrl = ScrollController();

  late String _currentDir;
  final List<String> _backHistory = <String>[];
  final List<String> _forwardHistory = <String>[];
  bool _editingPath = false;

  List<AdbSyncEntry> _entries = const <AdbSyncEntry>[];
  bool _loading = false;
  // Directory-switch loading feedback: stale list is frozen immediately and
  // dimmed + progress card shown only if listing exceeds a short threshold
  // (avoids flashing spinners on fast folders).
  bool _switchingDir = false;
  bool _slowLoading = false;
  String? _listedDir;
  // Breadcrumb chevron dropdown: directory whose subfolders are being fetched.
  String? _crumbMenuLoadingDir;
  int _loadedCount = 0;
  int _lastProgressUiMs = 0;
  Timer? _slowLoadingTimer;
  static const Duration _slowLoadingDelay = Duration(milliseconds: 140);
  final Map<String, double> _dirScrollOffsets = <String, double>{};
  // Memoized filter/sort result (avoid O(n log n) re-sort on every rebuild).
  List<AdbSyncEntry>? _filteredCache;
  List<AdbSyncEntry>? _filteredCacheSource;
  String? _filteredCacheKey;
  bool _showHidden = false;
  DeviceFileSortMode _sortMode = DeviceFileSortMode.name;
  bool _sortAscending = true;
  String? _error;
  String? _runAsPackage;
  String? _fallbackExternalPkg;

  // OS-standard multi-selection + rubber-band marquee box selector state
  final Set<String> _selectedPaths = <String>{};
  int? _anchorIndex;
  String? _lastTapPath;
  int _lastTapMs = 0;

  final GlobalKey _viewportKey = GlobalKey();
  final Map<String, GlobalKey> _itemKeys = <String, GlobalKey>{};
  final Map<String, Rect> _marqueeContentRects = <String, Rect>{};
  Offset? _marqueeOriginContent;
  Offset? _marqueeCurrentLocal;
  bool _marqueeActive = false;
  bool _marqueeAdditive = false;
  Set<String> _marqueeBaseSelection = <String>{};
  bool _suppressNextTap = false;
  Timer? _autoScrollTimer;
  double _autoScrollVelocity = 0;

  // Newly added file highlight + auto-scroll visibility state
  final Set<String> _highlightedPaths = <String>{};
  Timer? _highlightTimer;

  // Opposite-pane in-app drag hover state (single DragTarget + Y-zone hit test)
  final GlobalKey _dropZoneKey = GlobalKey();
  bool _hoveringPaneDropMove = false;
  bool _hoveringShiftForMove = false;
  static const double _cutDropStripHeight = 76.0;
  static const double _cutDropZoneThreshold = _cutDropStripHeight + 14.0;

  @override
  void initState() {
    super.initState();
    _currentDir = _normalizeRemoteDir(widget.initialDir);
    _pathCtrl.text = _currentDir;
    _pathFocusNode.addListener(_onPathFocusChanged);
    widget.controller._attach(_navigateTo, _refreshAndHighlight);
    widget.controller._syncState(
      dir: _currentDir,
      runAsPackage: null,
      folderCount: 0,
      fileCount: 0,
    );
    unawaited(_navigateTo(_currentDir, recordHistory: false));
  }

  @override
  void didUpdateWidget(covariant DeviceDirectoryPane oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller._detach(_navigateTo);
      widget.controller._attach(_navigateTo, _refreshAndHighlight);
    }
    if (oldWidget.device.serial != widget.device.serial) {
      _backHistory.clear();
      _forwardHistory.clear();
      _selectedPaths.clear();
      _highlightedPaths.clear();
      _highlightTimer?.cancel();
      _anchorIndex = null;
      _cancelMarquee();
      final resetDir = _normalizeRemoteDir(widget.initialDir);
      unawaited(_navigateTo(resetDir, recordHistory: false));
    }
  }

  @override
  void dispose() {
    _cancelMarquee();
    _highlightTimer?.cancel();
    _slowLoadingTimer?.cancel();
    widget.controller._detach(_navigateTo);
    _pathFocusNode.removeListener(_onPathFocusChanged);
    _pathFocusNode.dispose();
    _searchFocusNode.dispose();
    _paneFocusNode.dispose();
    _scrollCtrl.dispose();
    _pathCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onPathFocusChanged() {
    if (!_pathFocusNode.hasFocus && _editingPath && mounted) {
      setState(() {
        _editingPath = false;
        _pathCtrl.text = _currentDir;
      });
    }
  }

  static String _normalizeRemoteDir(String raw) {
    var trimmed = raw.trim();
    if (trimmed.isEmpty) return '/';
    trimmed = trimmed.replaceAll(RegExp(r'/+'), '/');
    if (trimmed.length > 1 && trimmed.endsWith('/')) {
      trimmed = trimmed.substring(0, trimmed.length - 1);
    }
    return trimmed.startsWith('/') ? trimmed : '/$trimmed';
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
        'd' => 0x41ED,
        'l' => 0xA1FF,
        _ => 0x81A4,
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

  Future<void> _navigateTo(
    String remoteDir, {
    bool recordHistory = true,
    Iterable<String> preserveHighlights = const <String>[],
  }) async {
    if (!widget.device.state.isReady) return;
    final clean = _normalizeRemoteDir(remoteDir);
    final isDirSwitch = clean != _currentDir;
    if (recordHistory && isDirSwitch) {
      _backHistory.add(_currentDir);
      if (_backHistory.length > 40) {
        _backHistory.removeAt(0);
      }
      _forwardHistory.clear();
    }

    final internalInfo = parseInternalAppDataPath(clean);
    _cancelMarquee();
    if (isDirSwitch || preserveHighlights.isEmpty) {
      _highlightTimer?.cancel();
      _highlightedPaths.clear();
    }
    if (isDirSwitch && _scrollCtrl.hasClients) {
      _dirScrollOffsets[_currentDir] = _scrollCtrl.offset;
      if (_dirScrollOffsets.length > 64) {
        _dirScrollOffsets.remove(_dirScrollOffsets.keys.first);
      }
    }
    _slowLoadingTimer?.cancel();
    _slowLoadingTimer = Timer(_slowLoadingDelay, () {
      if (mounted && _loading && _currentDir == clean && !_slowLoading) {
        setState(() => _slowLoading = true);
      }
    });
    final wasSwitchingDir = _loading && _switchingDir;
    setState(() {
      _loading = true;
      _switchingDir = isDirSwitch || wasSwitchingDir;
      _slowLoading = false;
      _loadedCount = 0;
      _error = null;
      _runAsPackage = null;
      _fallbackExternalPkg = null;
      _editingPath = false;
      _selectedPaths.clear();
      _anchorIndex = null;
      _itemKeys.clear();
      if (preserveHighlights.isNotEmpty) {
        _highlightedPaths
          ..clear()
          ..addAll(preserveHighlights);
      }
      _currentDir = clean;
      _pathCtrl.text = clean;
    });
    _pushControllerSnapshot();

    try {
      final list = await ref.read(adbSyncClientProvider).listDirectory(
        widget.device.serial,
        clean,
        onProgress: (count) => _onListProgress(clean, count),
      );
      if (!mounted || _currentDir != clean) return;
      if (list.isEmpty && internalInfo != null) {
        await _tryRunAsFallback(internalInfo, clean, isDirSwitch: isDirSwitch);
        return;
      }
      if (isDirSwitch) _prepareScrollForNewDir(clean);
      setState(() => _entries = list);
      _pushControllerSnapshot();
    } catch (e) {
      if (internalInfo != null) {
        await _tryRunAsFallback(internalInfo, clean, isDirSwitch: isDirSwitch);
        return;
      }
      if (!mounted || _currentDir != clean) return;
      if (isDirSwitch) _prepareScrollForNewDir(clean);
      setState(() {
        _entries = const <AdbSyncEntry>[];
        _error = e.toString();
      });
      _pushControllerSnapshot();
    } finally {
      if (mounted && _currentDir == clean) {
        _slowLoadingTimer?.cancel();
        setState(() {
          _loading = false;
          _listedDir = clean;
          _switchingDir = false;
          _slowLoading = false;
        });
      }
    }
  }

  void _onListProgress(String dir, int count) {
    if (!mounted || _currentDir != dir || !_loading) return;
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    if (nowMs - _lastProgressUiMs < 100) return;
    _lastProgressUiMs = nowMs;
    if (!_slowLoading) {
      // Keep count fresh without triggering rebuilds before the card shows.
      _loadedCount = count;
      return;
    }
    setState(() => _loadedCount = count);
  }

  /// Resets the list to the top (or restores the last remembered offset when
  /// returning to a previously visited folder) right before new entries render,
  /// so the new folder never inherits the old folder's scroll position.
  void _prepareScrollForNewDir(String dir) {
    if (!_scrollCtrl.hasClients) return;
    final saved = _dirScrollOffsets[dir] ?? 0.0;
    if (_scrollCtrl.offset != 0.0) _scrollCtrl.jumpTo(0.0);
    if (saved <= 0.0) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _currentDir != dir || !_scrollCtrl.hasClients) return;
      final pos = _scrollCtrl.position;
      _scrollCtrl.jumpTo(saved.clamp(pos.minScrollExtent, pos.maxScrollExtent));
    });
  }

  /// Returns the filtered + sorted view of [_entries]. Memoized by source list
  /// identity and filter/sort parameters, so hover/selection/progress rebuilds
  /// of very large folders don't re-sort thousands of entries each frame.
  List<AdbSyncEntry> _computeFilteredSorted() {
    final query = _searchCtrl.text.trim().toLowerCase();
    final key = '$_showHidden|${_sortMode.index}|$_sortAscending|$query';
    final cached = _filteredCache;
    if (cached != null &&
        identical(_filteredCacheSource, _entries) &&
        _filteredCacheKey == key) {
      return cached;
    }

    final rows = <({AdbSyncEntry entry, String lower, bool isDir})>[];
    for (final e in _entries) {
      if (!_showHidden && e.isHidden) continue;
      final lower = e.name.toLowerCase();
      if (query.isNotEmpty && !lower.contains(query)) continue;
      rows.add((entry: e, lower: lower, isDir: e.isDirectory || e.isSymlink));
    }

    rows.sort((a, b) {
      if (a.isDir != b.isDir) return a.isDir ? -1 : 1;
      final cmp = switch (_sortMode) {
        DeviceFileSortMode.name => a.lower.compareTo(b.lower),
        DeviceFileSortMode.size => a.entry.size.compareTo(b.entry.size),
        DeviceFileSortMode.modified =>
          a.entry.modifiedAt.compareTo(b.entry.modifiedAt),
      };
      return _sortAscending ? cmp : -cmp;
    });

    final result = List<AdbSyncEntry>.unmodifiable(
      rows.map((r) => r.entry),
    );
    _filteredCache = result;
    _filteredCacheSource = _entries;
    _filteredCacheKey = key;
    return result;
  }

  Future<void> _refreshAndHighlight(Iterable<String> newlyAddedPaths) async {
    final addedList = newlyAddedPaths
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList(growable: false);
    if (addedList.isEmpty) {
      await _navigateTo(_currentDir, recordHistory: false);
      return;
    }

    // Ensure hidden dotfiles or active search filters never conceal the new items.
    final needsHidden = addedList.any((fp) => p.basename(fp).startsWith('.'));
    final query = _searchCtrl.text.trim().toLowerCase();
    final queryHidesAll = query.isNotEmpty &&
        !addedList.any((fp) => p.basename(fp).toLowerCase().contains(query));
    if (needsHidden || queryHidesAll) {
      setState(() {
        if (needsHidden) _showHidden = true;
        if (queryHidesAll) _searchCtrl.clear();
      });
    }

    await _navigateTo(
      _currentDir,
      recordHistory: false,
      preserveHighlights: addedList,
    );
    if (!mounted) return;

    _highlightTimer?.cancel();
    _highlightTimer = Timer(const Duration(seconds: 12), () {
      if (mounted && _highlightedPaths.isNotEmpty) {
        setState(() => _highlightedPaths.clear());
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(_scrollToRevealPath(addedList.first));
    });
  }

  /// Scrolls ONLY this pane's own vertical [_scrollCtrl] so [targetPath] is
  /// visible. Avoids [Scrollable.ensureVisible], which walks up all ancestor
  /// Scrollables (including ShellPage's horizontal TabBarView) and causes the
  /// entire file manager tab to slide horizontally when revealing a right-pane
  /// item.
  Future<void> _scrollToRevealPath(String targetPath) async {
    if (!mounted || !_scrollCtrl.hasClients) return;
    final filtered = _computeFilteredSorted();
    final idx = filtered.indexWhere((e) => e.fullPath == targetPath);
    if (idx < 0) return;

    // Fast path: item is already mounted in this pane's viewport.
    if (await _alignMountedItemVertically(
      targetPath,
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
    )) {
      return;
    }

    // Off-screen path: scroll to estimated vertical offset for lazy
    // ListView/GridView, then refine vertically once the item mounts.
    if (!mounted || !_scrollCtrl.hasClients) return;
    final pos = _scrollCtrl.position;
    final viewportBox =
        _viewportKey.currentContext?.findRenderObject() as RenderBox?;
    final viewportH = viewportBox?.size.height ?? pos.viewportDimension;
    final viewportW = viewportBox?.size.width ?? 400.0;

    final double estimatedTop;
    if (widget.isGridView) {
      final cols = ((viewportW - 20) / 192.0).ceil().clamp(1, 12);
      final row = idx ~/ cols;
      estimatedTop = row * 164.0;
    } else {
      estimatedTop = idx * 50.0;
    }

    final targetOffset = (estimatedTop - viewportH * 0.35)
        .clamp(pos.minScrollExtent, pos.maxScrollExtent);
    if ((targetOffset - pos.pixels).abs() > 1.0) {
      await _scrollCtrl.animateTo(
        targetOffset,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    }

    if (!mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(
        _alignMountedItemVertically(
          targetPath,
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOut,
        ),
      );
    });
  }

  /// Aligns a mounted item vertically using only [_scrollCtrl].
  /// Returns `true` if the item is currently mounted (whether or not scrolling
  /// was needed), or `false` if it is not yet mounted in the viewport.
  Future<bool> _alignMountedItemVertically(
    String targetPath, {
    required Duration duration,
    required Curve curve,
  }) async {
    if (!mounted || !_scrollCtrl.hasClients) return false;
    final itemCtx = _itemKeys[targetPath]?.currentContext;
    if (itemCtx == null || !itemCtx.mounted) return false;

    final itemBox = itemCtx.findRenderObject() as RenderBox?;
    final viewportBox =
        _viewportKey.currentContext?.findRenderObject() as RenderBox?;
    if (itemBox == null ||
        !itemBox.hasSize ||
        viewportBox == null ||
        !viewportBox.hasSize) {
      return false;
    }

    final top = itemBox.localToGlobal(Offset.zero, ancestor: viewportBox).dy;
    final bottom = top + itemBox.size.height;
    final viewportH = viewportBox.size.height;

    // Already fully visible inside this pane — avoid unnecessary scroll motion.
    if (top >= 4 && bottom <= viewportH - 4) {
      return true;
    }

    final pos = _scrollCtrl.position;
    final desiredTop =
        (viewportH - itemBox.size.height).clamp(0.0, viewportH) * 0.35;
    final targetOffset = (pos.pixels + (top - desiredTop))
        .clamp(pos.minScrollExtent, pos.maxScrollExtent);

    if ((targetOffset - pos.pixels).abs() > 1.0) {
      await _scrollCtrl.animateTo(
        targetOffset,
        duration: duration,
        curve: curve,
      );
    }
    return true;
  }

  static String _formatCount(int n) {
    final raw = n.toString();
    final buf = StringBuffer();
    for (var i = 0; i < raw.length; i++) {
      if (i > 0 && (raw.length - i) % 3 == 0) buf.write(',');
      buf.write(raw[i]);
    }
    return buf.toString();
  }

  Widget _buildDirLoadingCard({
    required AppStrings s,
    required ColorScheme cs,
  }) {
    final name = _currentDir == '/' ? '/' : p.posix.basename(_currentDir);
    final countText = _loadedCount > 0
        ? (s.isEn
            ? 'Read ${_formatCount(_loadedCount)} items...'
            : '已读取 ${_formatCount(_loadedCount)} 项...')
        : (s.isEn ? 'Reading folder contents...' : '正在读取目录内容...');
    final showLargeHint = _loadedCount >= 1000;

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.scale(scale: 0.96 + 0.04 * t, child: child),
      ),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 300),
        margin: const EdgeInsets.symmetric(horizontal: 16),
        padding: const EdgeInsets.fromLTRB(16, 14, 18, 14),
        decoration: BoxDecoration(
          color: cs.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: cs.outlineVariant.withValues(alpha: 0.5),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.14),
              blurRadius: 18,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2.4),
            ),
            const SizedBox(width: 14),
            Flexible(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.isEn ? 'Opening "$name"' : '正在打开「$name」',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: cs.onSurface,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    countText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: cs.onSurfaceVariant,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  if (showLargeHint) ...[
                    const SizedBox(height: 3),
                    Text(
                      s.isEn
                          ? 'Large folder. You can go back or switch anytime.'
                          : '文件较多，可随时返回或切换其它目录',
                      style: TextStyle(
                        fontSize: 10.5,
                        color: cs.onSurfaceVariant.withValues(alpha: 0.75),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _tryRunAsFallback(
    ({String packageName, String relativePath}) internalInfo,
    String clean, {
    bool isDirSwitch = false,
  }) async {
    try {
      final runAsList = await _listViaRunAs(
        internalInfo.packageName,
        internalInfo.relativePath,
        clean,
      );
      if (!mounted || _currentDir != clean) return;
      if (isDirSwitch) _prepareScrollForNewDir(clean);
      setState(() {
        _entries = runAsList;
        _runAsPackage = internalInfo.packageName;
      });
      _pushControllerSnapshot();
    } catch (runAsErr) {
      if (!mounted || _currentDir != clean) return;
      if (isDirSwitch) _prepareScrollForNewDir(clean);
      final s = AppStrings.of(context);
      final errText = runAsErr.toString();
      setState(() {
        _entries = const <AdbSyncEntry>[];
        _fallbackExternalPkg = internalInfo.packageName;
        _error = errText.contains('is not debuggable')
            ? (s.isEn
                ? 'Android blocks internal storage ($clean) for release apps on non-rooted devices.'
                : '非 Root 设备的正式版应用受沙盒保护，无法直接访问内部目录 $clean（仅 Debug 包支持 run-as）。')
            : errText;
      });
      _pushControllerSnapshot();
    }
  }

  void _pushControllerSnapshot() {
    final folders =
        _entries.where((e) => e.isDirectory || e.isSymlink).length;
    widget.controller._syncState(
      dir: _currentDir,
      runAsPackage: _runAsPackage,
      folderCount: folders,
      fileCount: _entries.length - folders,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onStateChanged();
    });
  }

  void _goBack() {
    if (_backHistory.isEmpty) return;
    final prev = _backHistory.removeLast();
    _forwardHistory.add(_currentDir);
    unawaited(_navigateTo(prev, recordHistory: false));
  }

  void _goForward() {
    if (_forwardHistory.isEmpty) return;
    final next = _forwardHistory.removeLast();
    _backHistory.add(_currentDir);
    unawaited(_navigateTo(next, recordHistory: false));
  }

  void _goBackOrUp() {
    if (_backHistory.isNotEmpty) {
      _goBack();
    } else if (_currentDir != '/') {
      unawaited(_navigateTo(AdbSyncClient.parentRemotePath(_currentDir)));
    }
  }

  void _requestDeleteEntries(List<AdbSyncEntry> selectedEntries) {
    if (selectedEntries.isEmpty || widget.isBusy) return;
    if (selectedEntries.length == 1) {
      unawaited(_confirmDelete(selectedEntries.first));
    } else {
      unawaited(_batchDeleteSelected(selectedEntries));
    }
  }

  List<({String label, String path})> _buildBreadcrumbs() {
    final result = <({String label, String path})>[
      (label: '/', path: '/'),
    ];
    if (_currentDir == '/') return result;
    final parts = _currentDir.split('/').where((seg) => seg.isNotEmpty).toList();
    var acc = '';
    for (final part in parts) {
      acc = '$acc/$part';
      result.add((label: part, path: acc));
    }
    return result;
  }

  /// Explorer-style breadcrumb separator: clicking it drops down the
  /// subfolders of [parentDir] for quick sibling / child switching.
  Widget _buildCrumbChevron({
    required ColorScheme cs,
    required String parentDir,
    required String? activeChildPath,
  }) {
    final loading = _crumbMenuLoadingDir == parentDir;
    return Builder(
      builder: (anchorCtx) => InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: loading
            ? null
            : () => unawaited(
                  _showCrumbFolderMenu(
                    anchorCtx,
                    parentDir: parentDir,
                    activeChildPath: activeChildPath,
                  ),
                ),
        child: SizedBox(
          width: 18,
          height: 24,
          child: Center(
            child: loading
                ? const SizedBox(
                    width: 10,
                    height: 10,
                    child: CircularProgressIndicator(strokeWidth: 1.5),
                  )
                : Icon(
                    Icons.chevron_right_rounded,
                    size: 15,
                    color: cs.onSurfaceVariant.withValues(alpha: 0.75),
                  ),
          ),
        ),
      ),
    );
  }

  Future<void> _showCrumbFolderMenu(
    BuildContext anchorCtx, {
    required String parentDir,
    required String? activeChildPath,
  }) async {
    if (_crumbMenuLoadingDir != null) return;
    final s = AppStrings.of(context);
    final cs = Theme.of(context).colorScheme;

    List<AdbSyncEntry> source;
    if (parentDir == _currentDir && !_loading) {
      // Current folder already listed: no extra ADB round-trip needed.
      source = _entries;
    } else {
      setState(() => _crumbMenuLoadingDir = parentDir);
      try {
        source = await ref
            .read(adbSyncClientProvider)
            .listDirectory(widget.device.serial, parentDir);
      } catch (e) {
        if (mounted) {
          _showSnack(
            s.isEn
                ? 'Cannot list $parentDir: $e'
                : '无法读取 $parentDir：$e',
          );
        }
        return;
      } finally {
        if (mounted) setState(() => _crumbMenuLoadingDir = null);
      }
    }
    if (!mounted || !anchorCtx.mounted) return;

    final overlayBox =
        Overlay.of(context).context.findRenderObject() as RenderBox?;
    final anchorBox = anchorCtx.findRenderObject() as RenderBox?;
    if (overlayBox == null || anchorBox == null || !anchorBox.hasSize) return;

    final folders = source
        .where(
          (e) => (e.isDirectory || e.isSymlink) && (_showHidden || !e.isHidden),
        )
        .toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    const maxItems = 400;
    final shown = folders.length > maxItems
        ? folders.sublist(0, maxItems)
        : folders;

    final anchorTopLeft = anchorBox.localToGlobal(
      Offset(0, anchorBox.size.height + 4),
      ancestor: overlayBox,
    );
    final position = RelativeRect.fromRect(
      Rect.fromLTWH(anchorTopLeft.dx, anchorTopLeft.dy, anchorBox.size.width, 0),
      Offset.zero & overlayBox.size,
    );
    final hasActive =
        activeChildPath != null && shown.any((e) => e.fullPath == activeChildPath);

    final picked = await showMenu<String>(
      context: context,
      position: position,
      initialValue: hasActive ? activeChildPath : null,
      constraints: const BoxConstraints(
        minWidth: 200,
        maxWidth: 320,
        maxHeight: 420,
      ),
      items: <PopupMenuEntry<String>>[
        if (shown.isEmpty)
          PopupMenuItem<String>(
            enabled: false,
            height: 34,
            child: Text(
              s.isEn ? 'No subfolders' : '没有子文件夹',
              style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
            ),
          ),
        for (final folder in shown)
          PopupMenuItem<String>(
            value: folder.fullPath,
            height: 34,
            child: Row(
              children: [
                Icon(
                  folder.isSymlink
                      ? Icons.shortcut_rounded
                      : (folder.fullPath == activeChildPath
                          ? Icons.folder_open_rounded
                          : Icons.folder_rounded),
                  size: 16,
                  color: folder.fullPath == activeChildPath
                      ? cs.primary
                      : cs.onSurfaceVariant,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    folder.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: folder.fullPath == activeChildPath
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: folder.fullPath == activeChildPath
                          ? cs.primary
                          : null,
                    ),
                  ),
                ),
                if (folder.fullPath == activeChildPath)
                  Icon(Icons.check_rounded, size: 15, color: cs.primary),
              ],
            ),
          ),
        if (folders.length > maxItems)
          PopupMenuItem<String>(
            enabled: false,
            height: 30,
            child: Text(
              s.isEn
                  ? '+${folders.length - maxItems} more (open folder to browse)'
                  : '还有 ${folders.length - maxItems} 个（请进入目录浏览）',
              style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant),
            ),
          ),
      ],
    );
    if (picked == null || !mounted || picked == _currentDir) return;
    widget.onActivated();
    unawaited(_navigateTo(picked));
  }

  bool get _isToggleModifierPressed {
    final pressed = HardwareKeyboard.instance.logicalKeysPressed;
    if (Platform.isMacOS) {
      return pressed.contains(LogicalKeyboardKey.metaLeft) ||
          pressed.contains(LogicalKeyboardKey.metaRight);
    }
    return pressed.contains(LogicalKeyboardKey.controlLeft) ||
        pressed.contains(LogicalKeyboardKey.controlRight);
  }

  bool get _isShiftPressed {
    final pressed = HardwareKeyboard.instance.logicalKeysPressed;
    return pressed.contains(LogicalKeyboardKey.shiftLeft) ||
        pressed.contains(LogicalKeyboardKey.shiftRight);
  }

  bool get _isTextInputFocused =>
      _pathFocusNode.hasFocus ||
      _searchFocusNode.hasFocus ||
      FocusManager.instance.primaryFocus?.context?.widget is EditableText;

  KeyEventResult _handlePaneKeyEvent(
    KeyEvent event,
    List<AdbSyncEntry> filtered,
    List<AdbSyncEntry> selectedEntries,
  ) {
    // Let text inputs (path bar, search box, etc.) receive native OS editing
    // shortcuts (Ctrl+A / Ctrl+C / Ctrl+X / Ctrl+V / Backspace / Delete) by
    // returning KeyEventResult.ignored instead of swallowing them.
    if (_isTextInputFocused) {
      if (event is KeyDownEvent &&
          event.logicalKey == LogicalKeyboardKey.escape &&
          _editingPath) {
        setState(() {
          _editingPath = false;
          _pathCtrl.text = _currentDir;
        });
        _paneFocusNode.requestFocus();
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }

    if (event is! KeyDownEvent) return KeyEventResult.ignored;

    final hw = HardwareKeyboard.instance;
    final ctrl = hw.isControlPressed;
    final meta = hw.isMetaPressed;
    final alt = hw.isAltPressed;
    final shift = hw.isShiftPressed;
    final primaryMod = Platform.isMacOS ? meta : ctrl;
    final otherPrimaryMod = Platform.isMacOS ? ctrl : meta;
    final key = event.logicalKey;

    if (primaryMod && !otherPrimaryMod && !alt && !shift) {
      if (key == LogicalKeyboardKey.keyA) {
        if (filtered.isEmpty) return KeyEventResult.ignored;
        setState(() {
          _selectedPaths
            ..clear()
            ..addAll(filtered.map((e) => e.fullPath));
        });
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.keyC) {
        if (selectedEntries.isEmpty) return KeyEventResult.ignored;
        widget.onClipboardStage?.call(
          List<AdbSyncEntry>.of(selectedEntries),
          _runAsPackage,
          false,
        );
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.keyX) {
        if (selectedEntries.isEmpty) return KeyEventResult.ignored;
        widget.onClipboardStage?.call(
          List<AdbSyncEntry>.of(selectedEntries),
          _runAsPackage,
          true,
        );
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.keyV) {
        if (widget.isBusy) return KeyEventResult.ignored;
        widget.onClipboardPaste?.call();
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.keyR) {
        if (_loading) return KeyEventResult.ignored;
        unawaited(_navigateTo(_currentDir, recordHistory: false));
        return KeyEventResult.handled;
      }
      if (Platform.isMacOS && key == LogicalKeyboardKey.backspace) {
        if (selectedEntries.isEmpty) return KeyEventResult.ignored;
        _requestDeleteEntries(selectedEntries);
        return KeyEventResult.handled;
      }
    }

    final navMod = Platform.isMacOS
        ? (meta && !ctrl && !alt && !shift)
        : (alt && !ctrl && !meta && !shift);
    if (navMod) {
      if (key == LogicalKeyboardKey.arrowLeft) {
        _goBack();
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.arrowRight) {
        _goForward();
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.arrowUp) {
        if (_currentDir == '/') return KeyEventResult.ignored;
        unawaited(_navigateTo(AdbSyncClient.parentRemotePath(_currentDir)));
        return KeyEventResult.handled;
      }
    }

    if (!ctrl && !meta && !alt && !shift) {
      if (key == LogicalKeyboardKey.escape) {
        if (_selectedPaths.isEmpty) return KeyEventResult.ignored;
        setState(() {
          _selectedPaths.clear();
          _anchorIndex = null;
        });
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.enter ||
          key == LogicalKeyboardKey.numpadEnter) {
        if (selectedEntries.length != 1) return KeyEventResult.ignored;
        _openEntry(selectedEntries.first, filtered);
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.backspace) {
        _goBackOrUp();
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.delete) {
        if (selectedEntries.isEmpty) return KeyEventResult.ignored;
        _requestDeleteEntries(selectedEntries);
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.f2) {
        if (selectedEntries.length != 1) return KeyEventResult.ignored;
        unawaited(_promptRename(selectedEntries.first));
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.f5) {
        if (_loading) return KeyEventResult.ignored;
        unawaited(_navigateTo(_currentDir, recordHistory: false));
        return KeyEventResult.handled;
      }
    }

    return KeyEventResult.ignored;
  }

  void _toggleCheckboxEntry(AdbSyncEntry entry, int index) {
    widget.onActivated();
    _paneFocusNode.requestFocus();
    setState(() {
      if (_selectedPaths.contains(entry.fullPath)) {
        _selectedPaths.remove(entry.fullPath);
      } else {
        _selectedPaths.add(entry.fullPath);
      }
      _anchorIndex = index;
    });
  }

  void _handleItemTap(
    AdbSyncEntry entry,
    int index,
    List<AdbSyncEntry> filtered,
  ) {
    if (_suppressNextTap) {
      _suppressNextTap = false;
      return;
    }
    widget.onActivated();
    _paneFocusNode.requestFocus();

    final shift = _isShiftPressed;
    final toggleMod = _isToggleModifierPressed;

    if (shift) {
      final anchor = (_anchorIndex ?? index).clamp(0, filtered.length - 1);
      final start = anchor < index ? anchor : index;
      final end = anchor < index ? index : anchor;
      setState(() {
        if (!toggleMod) _selectedPaths.clear();
        for (var i = start; i <= end; i++) {
          _selectedPaths.add(filtered[i].fullPath);
        }
      });
      _lastTapPath = null;
      return;
    }

    if (toggleMod) {
      setState(() {
        if (_selectedPaths.contains(entry.fullPath)) {
          _selectedPaths.remove(entry.fullPath);
        } else {
          _selectedPaths.add(entry.fullPath);
        }
        _anchorIndex = index;
      });
      _lastTapPath = null;
      return;
    }

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final isDoubleTap =
        _lastTapPath == entry.fullPath && (nowMs - _lastTapMs) <= 500;

    setState(() {
      _selectedPaths
        ..clear()
        ..add(entry.fullPath);
      _anchorIndex = index;
    });

    if (isDoubleTap) {
      _lastTapPath = null;
      _lastTapMs = 0;
      _openEntry(entry, filtered);
    } else {
      _lastTapPath = entry.fullPath;
      _lastTapMs = nowMs;
    }
  }

  void _openEntry(AdbSyncEntry entry, List<AdbSyncEntry> filtered) {
    if (entry.isDirectory || entry.isSymlink) {
      unawaited(_navigateTo(entry.fullPath));
    } else if (isPreviewableDeviceEntry(entry)) {
      unawaited(_previewEntry(entry, filtered));
    }
  }

  void _handleMarqueePointerDown(PointerDownEvent event) {
    _suppressNextTap = false;
    if (event.kind != PointerDeviceKind.mouse ||
        (event.buttons & kPrimaryMouseButton) == 0) {
      return;
    }
    final scrollOffset = _scrollCtrl.hasClients ? _scrollCtrl.offset : 0.0;
    _marqueeOriginContent = Offset(
      event.localPosition.dx,
      event.localPosition.dy + scrollOffset,
    );
    _marqueeCurrentLocal = event.localPosition;
    _marqueeActive = false;
    _marqueeAdditive = _isToggleModifierPressed || _isShiftPressed;
    _marqueeBaseSelection = Set<String>.of(_selectedPaths);
    _marqueeContentRects.clear();
  }

  void _handleMarqueePointerMove(
    PointerMoveEvent event,
    List<AdbSyncEntry> filtered,
  ) {
    if (_marqueeOriginContent == null) return;
    if (event.kind != PointerDeviceKind.mouse ||
        (event.buttons & kPrimaryMouseButton) == 0) {
      _finishMarquee();
      return;
    }

    final scrollOffset = _scrollCtrl.hasClients ? _scrollCtrl.offset : 0.0;
    final originInViewport = Offset(
      _marqueeOriginContent!.dx,
      _marqueeOriginContent!.dy - scrollOffset,
    );
    if (!_marqueeActive &&
        (event.localPosition - originInViewport).distance < 8.0) {
      return;
    }

    if (!_marqueeActive) {
      widget.onActivated();
      _paneFocusNode.requestFocus();
    }

    _marqueeActive = true;
    _marqueeCurrentLocal = event.localPosition;
    _updateAutoScroll(event.localPosition, filtered);
    _recomputeMarqueeSelection(filtered);
  }

  void _updateAutoScroll(Offset localPos, List<AdbSyncEntry> filtered) {
    final viewportBox =
        _viewportKey.currentContext?.findRenderObject() as RenderBox?;
    if (viewportBox == null || !viewportBox.hasSize) return;
    const edgeZone = 30.0;
    final h = viewportBox.size.height;
    double velocity = 0;
    if (localPos.dy < edgeZone) {
      velocity = -((edgeZone - localPos.dy) / edgeZone).clamp(0.15, 1.0) * 14;
    } else if (localPos.dy > h - edgeZone) {
      velocity =
          ((localPos.dy - (h - edgeZone)) / edgeZone).clamp(0.15, 1.0) * 14;
    }
    _autoScrollVelocity = velocity;
    if (velocity == 0) {
      _autoScrollTimer?.cancel();
      _autoScrollTimer = null;
      return;
    }
    _autoScrollTimer ??= Timer.periodic(
      const Duration(milliseconds: 16),
      (_) {
        if (!_marqueeActive ||
            !_scrollCtrl.hasClients ||
            _autoScrollVelocity == 0) {
          _autoScrollTimer?.cancel();
          _autoScrollTimer = null;
          return;
        }
        final pos = _scrollCtrl.position;
        final next = (pos.pixels + _autoScrollVelocity)
            .clamp(pos.minScrollExtent, pos.maxScrollExtent);
        if ((next - pos.pixels).abs() > 0.5) {
          _scrollCtrl.jumpTo(next);
          _recomputeMarqueeSelection(filtered);
        }
      },
    );
  }

  void _recomputeMarqueeSelection(List<AdbSyncEntry> filtered) {
    final viewportBox =
        _viewportKey.currentContext?.findRenderObject() as RenderBox?;
    if (viewportBox == null ||
        !viewportBox.hasSize ||
        _marqueeOriginContent == null ||
        _marqueeCurrentLocal == null) {
      return;
    }

    final scrollOffset = _scrollCtrl.hasClients ? _scrollCtrl.offset : 0.0;
    final currentContent = Offset(
      _marqueeCurrentLocal!.dx,
      _marqueeCurrentLocal!.dy + scrollOffset,
    );
    final contentRect = Rect.fromPoints(_marqueeOriginContent!, currentContent);

    // Record live content-space bounds of all currently mounted visible items.
    for (final entry in filtered) {
      final key = _itemKeys[entry.fullPath];
      final itemBox = key?.currentContext?.findRenderObject() as RenderBox?;
      if (itemBox != null && itemBox.hasSize) {
        final topLeft =
            itemBox.localToGlobal(Offset.zero, ancestor: viewportBox);
        _marqueeContentRects[entry.fullPath] =
            Offset(topLeft.dx, topLeft.dy + scrollOffset) & itemBox.size;
      }
    }

    final nextSelected = _marqueeAdditive
        ? Set<String>.of(_marqueeBaseSelection)
        : <String>{};
    for (final entry in filtered) {
      final bounds = _marqueeContentRects[entry.fullPath];
      if (bounds != null && bounds.overlaps(contentRect)) {
        nextSelected.add(entry.fullPath);
      }
    }

    setState(() {
      _selectedPaths
        ..clear()
        ..addAll(nextSelected);
    });
  }

  void _finishMarquee() {
    final wasActive = _marqueeActive;
    _cancelMarquee();
    if (wasActive) {
      _suppressNextTap = true;
      Future<void>.microtask(() => _suppressNextTap = false);
      if (mounted) setState(() {});
    }
  }

  void _cancelMarquee() {
    _autoScrollTimer?.cancel();
    _autoScrollTimer = null;
    _autoScrollVelocity = 0;
    _marqueeOriginContent = null;
    _marqueeCurrentLocal = null;
    _marqueeActive = false;
    _marqueeContentRects.clear();
  }

  Rect? _currentMarqueeViewportRect() {
    if (!_marqueeActive ||
        _marqueeOriginContent == null ||
        _marqueeCurrentLocal == null) {
      return null;
    }
    final scrollOffset = _scrollCtrl.hasClients ? _scrollCtrl.offset : 0.0;
    final originViewport = Offset(
      _marqueeOriginContent!.dx,
      _marqueeOriginContent!.dy - scrollOffset,
    );
    return Rect.fromPoints(originViewport, _marqueeCurrentLocal!);
  }

  Future<Uint8List> _readRemoteBytesForPreview(AdbSyncEntry entry) async {
    final adb = ref.read(adbSocketClientProvider);
    final internalInfo =
        _runAsPackage != null ? parseInternalAppDataPath(entry.fullPath) : null;
    if (internalInfo != null) {
      final qPkg =
          DeviceShortcutsService.shellSingleQuote(internalInfo.packageName);
      final qRel =
          DeviceShortcutsService.shellSingleQuote(internalInfo.relativePath);
      return adb.execRaw(
        widget.device.serial,
        'run-as $qPkg cat $qRel',
        timeout: const Duration(seconds: 20),
      );
    }
    final qPath = DeviceShortcutsService.shellSingleQuote(entry.fullPath);
    return adb.execRaw(
      widget.device.serial,
      'cat $qPath 2>/dev/null',
      timeout: const Duration(seconds: 20),
    );
  }

  Future<String> _fetchEntryToPreviewCache(
    AdbSyncEntry entry,
    void Function(int sent, int total) onProgress,
    AdbSyncCancelToken cancelToken,
  ) async {
    final tempRoot = await getTemporaryDirectory();
    final cacheDir = Directory(p.join(tempRoot.path, 'fscrcpy_preview'));
    if (!await cacheDir.exists()) {
      await cacheDir.create(recursive: true);
    }

    final fingerprint = sha1
        .convert(
          utf8.encode(
            '${widget.device.serial}|${entry.fullPath}|${entry.size}|${entry.modifiedAt.millisecondsSinceEpoch}',
          ),
        )
        .toString()
        .substring(0, 12);
    final safeName = entry.name.replaceAll(RegExp(r'[<>:"/\\|?*]'), '_');
    final cachePath = p.join(cacheDir.path, '${fingerprint}_$safeName');
    final cacheFile = File(cachePath);

    if (entry.size > 0 &&
        await cacheFile.exists() &&
        await cacheFile.length() == entry.size) {
      onProgress(entry.size, entry.size);
      return cachePath;
    }

    final partPath = '$cachePath.part';
    final partFile = File(partPath);
    try {
      final internalInfo = _runAsPackage != null
          ? parseInternalAppDataPath(entry.fullPath)
          : null;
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
        if (cancelToken.isCancelled) {
          throw const AdbSyncCancelledException();
        }
        await partFile.writeAsBytes(raw, flush: true);
        onProgress(raw.length, raw.length);
      } else {
        await ref.read(adbSyncClientProvider).pullFile(
              serial: widget.device.serial,
              remotePath: entry.fullPath,
              localPath: partPath,
              cancelToken: cancelToken,
              onProgress: onProgress,
            );
      }

      if (await cacheFile.exists()) {
        await cacheFile.delete();
      }
      await partFile.rename(cachePath);
      return cachePath;
    } catch (_) {
      if (await partFile.exists()) {
        try {
          await partFile.delete();
        } catch (_) {}
      }
      rethrow;
    }
  }

  Future<void> _saveEditedTextToRemote(
    AdbSyncEntry entry,
    String updatedText,
  ) async {
    final tempFile = File(
      p.join(
        Directory.systemTemp.path,
        'fscrcpy_edit_${DateTime.now().microsecondsSinceEpoch}.tmp',
      ),
    );
    await tempFile.writeAsBytes(utf8.encode(updatedText), flush: true);

    try {
      final internalInfo = _runAsPackage != null
          ? parseInternalAppDataPath(entry.fullPath)
          : null;
      if (internalInfo != null) {
        final tmpRemote =
            '/data/local/tmp/.fscrcpy_edit_${DateTime.now().microsecondsSinceEpoch}.tmp';
        await ref.read(adbSyncClientProvider).pushFile(
              serial: widget.device.serial,
              localPath: tempFile.path,
              remotePath: tmpRemote,
            );
        try {
          final qPkg =
              DeviceShortcutsService.shellSingleQuote(internalInfo.packageName);
          final qRel = DeviceShortcutsService.shellSingleQuote(
            internalInfo.relativePath,
          );
          final qTmp = DeviceShortcutsService.shellSingleQuote(tmpRemote);
          final out = await ref.read(adbSocketClientProvider).shell(
                widget.device.serial,
                'cat $qTmp | run-as $qPkg sh -c \'cat > "\$1"\' _ $qRel 2>&1; echo "__RC:\$?"',
                timeout: const Duration(seconds: 20),
              );
          if (!out.contains('__RC:0')) {
            final cleaned = out.replaceAll(RegExp(r'__RC:\d+'), '').trim();
            throw StateError(
              cleaned.isEmpty ? 'run-as write failed' : cleaned,
            );
          }
        } finally {
          unawaited(
            ref
                .read(adbSocketClientProvider)
                .shell(
                  widget.device.serial,
                  'rm -f ${DeviceShortcutsService.shellSingleQuote(tmpRemote)}',
                  timeout: const Duration(seconds: 5),
                )
                .catchError((_) => ''),
          );
        }
      } else {
        await ref.read(adbSyncClientProvider).pushFile(
              serial: widget.device.serial,
              localPath: tempFile.path,
              remotePath: entry.fullPath,
            );
      }

      if (mounted) {
        unawaited(_navigateTo(_currentDir, recordHistory: false));
      }
    } finally {
      if (await tempFile.exists()) {
        try {
          await tempFile.delete();
        } catch (_) {}
      }
    }
  }

  Future<void> _previewEntry(
    AdbSyncEntry entry,
    List<AdbSyncEntry> visibleEntries,
  ) async {
    final kind = classifyDeviceEntry(entry);
    if (kind == DeviceFileKind.image) {
      final gallery = visibleEntries
          .where(
            (e) =>
                classifyDeviceEntry(e) == DeviceFileKind.image &&
                isPreviewableDeviceEntry(e),
          )
          .toList(growable: false);
      final idx = gallery.indexWhere((e) => e.fullPath == entry.fullPath);
      await showDialog<void>(
        context: context,
        builder: (_) => RemoteImagePreviewDialog(
          galleryEntries: idx >= 0 ? gallery : <AdbSyncEntry>[entry],
          initialIndex: idx >= 0 ? idx : 0,
          fetchToLocalCache: _fetchEntryToPreviewCache,
          onDownload: (target) =>
              unawaited(widget.onDownloadEntry(target, _runAsPackage)),
        ),
      );
      return;
    }

    if (kind == DeviceFileKind.video) {
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => RemoteVideoPreviewDialog(
          entry: entry,
          fetchToLocalCache: _fetchEntryToPreviewCache,
          onDownload: () =>
              unawaited(widget.onDownloadEntry(entry, _runAsPackage)),
        ),
      );
      return;
    }

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => RemoteTextEditorDialog(
        entry: entry,
        isRunAs: _runAsPackage != null,
        loadBytes: () => _readRemoteBytesForPreview(entry),
        saveText: (text) => _saveEditedTextToRemote(entry, text),
        onDownload: () =>
            unawaited(widget.onDownloadEntry(entry, _runAsPackage)),
      ),
    );
  }

  Future<void> _promptNewFolder() async {
    final s = AppStrings.of(context);
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.create_new_folder_outlined),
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
      await _refreshAndHighlight(<String>[path]);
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
        icon: const Icon(Icons.drive_file_rename_outline_rounded),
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
      await _navigateTo(_currentDir, recordHistory: false);
    } catch (e) {
      _showSnack(e.toString());
    }
  }

  Future<void> _confirmDelete(AdbSyncEntry entry) async {
    final s = AppStrings.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: Icon(
          Icons.delete_outline_rounded,
          color: Theme.of(ctx).colorScheme.error,
        ),
        title: Text(s.isEn ? 'Delete Item' : '删除确认'),
        content: Text(
          s.isEn
              ? 'Permanently delete "${entry.fullPath}"?'
              : '确定永久删除 "${entry.fullPath}" 吗？此操作不可撤销。',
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
      await _navigateTo(_currentDir, recordHistory: false);
      widget.onStorageChanged();
    } catch (e) {
      _showSnack(e.toString());
    }
  }

  Future<void> _batchDeleteSelected(List<AdbSyncEntry> selectedEntries) async {
    if (selectedEntries.isEmpty) return;
    final s = AppStrings.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: Icon(
          Icons.delete_sweep_outlined,
          color: Theme.of(ctx).colorScheme.error,
        ),
        title: Text(s.isEn ? 'Batch Delete' : '批量删除确认'),
        content: Text(
          s.isEn
              ? 'Permanently delete ${selectedEntries.length} selected item(s)?'
              : '确定永久删除选中的 ${selectedEntries.length} 个项目吗？此操作不可撤销。',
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
            child: Text(s.isEn ? 'Delete All' : '确认全部删除'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    var deleted = 0;
    String? lastErr;
    final sync = ref.read(adbSyncClientProvider);
    for (final entry in selectedEntries) {
      try {
        await sync.deletePath(widget.device.serial, entry.fullPath);
        deleted++;
      } catch (e) {
        lastErr = e.toString();
      }
    }
    if (!mounted) return;
    setState(() {
      _selectedPaths.clear();
      _anchorIndex = null;
    });
    if (lastErr != null) {
      _showSnack(
        s.isEn
            ? 'Deleted $deleted/${selectedEntries.length}. Error: $lastErr'
            : '已删除 $deleted/${selectedEntries.length} 项，部分失败：$lastErr',
      );
    } else {
      _showSnack(
        s.isEn ? 'Deleted $deleted item(s)' : '已批量删除 $deleted 项',
      );
    }
    await _navigateTo(_currentDir, recordHistory: false);
    widget.onStorageChanged();
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), duration: const Duration(seconds: 3)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final cs = Theme.of(context).colorScheme;
    final query = _searchCtrl.text.trim().toLowerCase();
    final filtered = _computeFilteredSorted();

    final selectedEntries = filtered
        .where((e) => _selectedPaths.contains(e.fullPath))
        .toList(growable: false);
    final allSelected =
        filtered.isNotEmpty && selectedEntries.length == filtered.length;
    final crumbs = _buildBreadcrumbs();
    final transferIcon = widget.isLeftPane
        ? Icons.arrow_forward_rounded
        : Icons.arrow_back_rounded;
    final moveLabel = widget.isLeftPane
        ? (s.isEn ? 'Move to Right' : '移动到右栏')
        : (s.isEn ? 'Move to Left' : '移动到左栏');
    final copyLabel = widget.isLeftPane
        ? (s.isEn ? 'Copy to Right' : '复制到右栏')
        : (s.isEn ? 'Copy to Left' : '复制到左栏');

    final marqueeRect = _currentMarqueeViewportRect();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Focus(
      focusNode: _paneFocusNode,
      onKeyEvent: (_, event) =>
          _handlePaneKeyEvent(event, filtered, selectedEntries),
      child: Listener(
          behavior: HitTestBehavior.translucent,
          onPointerDown: (_) {
            if (!widget.isActive) widget.onActivated();
            if (!_isTextInputFocused && !_paneFocusNode.hasFocus) {
              _paneFocusNode.requestFocus();
            }
          },
          child: Container(
        decoration: BoxDecoration(
          color: cs.surface,
          borderRadius: BorderRadius.circular(16),
        ),
        foregroundDecoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: widget.isActive
                ? cs.primary.withValues(alpha: 0.85)
                : cs.outlineVariant.withValues(alpha: 0.5),
            width: 1.5,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            // Pane Header
            Container(
              padding: const EdgeInsets.fromLTRB(10, 8, 8, 7),
              decoration: BoxDecoration(
                color: widget.isActive
                    ? cs.primaryContainer.withValues(alpha: 0.22)
                    : cs.surfaceContainerLow,
                border: Border(
                  bottom: BorderSide(
                    color: cs.outlineVariant.withValues(alpha: 0.45),
                  ),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Row 1: Pane Pill + Nav + Breadcrumb + Sync/New/Upload/Refresh
                  Row(
                    children: [
                      InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: widget.onActivated,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: widget.isActive
                                ? cs.primaryContainer
                                : cs.surfaceContainerHigh,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                widget.isLeftPane
                                    ? Icons.looks_one_outlined
                                    : Icons.looks_two_outlined,
                                size: 13,
                                color: widget.isActive
                                    ? cs.onPrimaryContainer
                                    : cs.onSurfaceVariant,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                widget.isLeftPane
                                    ? (s.isEn ? 'Left' : '左栏')
                                    : (s.isEn ? 'Right' : '右栏'),
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: widget.isActive
                                      ? cs.onPrimaryContainer
                                      : cs.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        constraints: const BoxConstraints(
                          minWidth: 28,
                          minHeight: 28,
                        ),
                        padding: EdgeInsets.zero,
                        tooltip: s.isEn ? 'Back' : '后退',
                        onPressed: _backHistory.isEmpty ? null : _goBack,
                        icon: const Icon(Icons.arrow_back_rounded, size: 16),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        constraints: const BoxConstraints(
                          minWidth: 28,
                          minHeight: 28,
                        ),
                        padding: EdgeInsets.zero,
                        tooltip: s.isEn ? 'Parent folder' : '上级目录',
                        onPressed: _currentDir == '/'
                            ? null
                            : () => unawaited(
                                  _navigateTo(
                                    AdbSyncClient.parentRemotePath(_currentDir),
                                  ),
                                ),
                        icon: const Icon(Icons.arrow_upward_rounded, size: 16),
                      ),
                      const SizedBox(width: 4),
                      // Interactive Breadcrumb / Editable Path Pill
                      Expanded(
                        child: Container(
                          height: 32,
                          decoration: BoxDecoration(
                            color: cs.surfaceContainerHigh,
                            borderRadius: BorderRadius.circular(18),
                            border: _editingPath
                                ? Border.all(color: cs.primary, width: 1.4)
                                : null,
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: _editingPath
                              ? Row(
                                  children: [
                                    Expanded(
                                      child: TextField(
                                        controller: _pathCtrl,
                                        focusNode: _pathFocusNode,
                                        autofocus: true,
                                        style: AppTypography.mono(
                                          context,
                                          fontSize: 11.5,
                                        ),
                                        decoration: const InputDecoration(
                                          border: InputBorder.none,
                                          isDense: true,
                                          contentPadding: EdgeInsets.zero,
                                        ),
                                        onSubmitted: (v) {
                                          setState(() => _editingPath = false);
                                          unawaited(_navigateTo(v));
                                        },
                                      ),
                                    ),
                                    IconButton(
                                      visualDensity: VisualDensity.compact,
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(
                                        minWidth: 24,
                                        minHeight: 24,
                                      ),
                                      onPressed: () {
                                        setState(() => _editingPath = false);
                                        unawaited(_navigateTo(_pathCtrl.text));
                                      },
                                      icon: const Icon(
                                        Icons.check_rounded,
                                        size: 15,
                                      ),
                                    ),
                                  ],
                                )
                              : Row(
                                  children: [
                                    Expanded(
                                      child: Tooltip(
                                        message: _currentDir,
                                        waitDuration: const Duration(
                                          milliseconds: 350,
                                        ),
                                        preferBelow: true,
                                        textStyle: AppTypography.mono(
                                          context,
                                          fontSize: 11.5,
                                          color: cs.onInverseSurface,
                                        ),
                                        child: LayoutBuilder(
                                          builder: (context, crumbBox) =>
                                              SingleChildScrollView(
                                            scrollDirection: Axis.horizontal,
                                            // reverse keeps the current folder
                                            // visible when the path overflows;
                                            // the minWidth box keeps short paths
                                            // left-aligned (natural reading order).
                                            reverse: true,
                                            child: ConstrainedBox(
                                              constraints: BoxConstraints(
                                                minWidth: crumbBox.maxWidth,
                                              ),
                                              child: Row(
                                                children: [
                                                  for (var i = 0;
                                                      i < crumbs.length;
                                                      i++) ...[
                                                    if (i > 0)
                                                      _buildCrumbChevron(
                                                        cs: cs,
                                                        parentDir:
                                                            crumbs[i - 1].path,
                                                        activeChildPath:
                                                            crumbs[i].path,
                                                      ),
                                                    InkWell(
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                        12,
                                                      ),
                                                      onTap: i ==
                                                              crumbs.length - 1
                                                          ? null
                                                          : () => unawaited(
                                                                _navigateTo(
                                                                  crumbs[i]
                                                                      .path,
                                                                ),
                                                              ),
                                                      child: Padding(
                                                        padding:
                                                            const EdgeInsets
                                                                .symmetric(
                                                          horizontal: 4,
                                                          vertical: 3,
                                                        ),
                                                        child: Text(
                                                          crumbs[i].label,
                                                          style:
                                                              AppTypography.mono(
                                                            context,
                                                            fontSize: 11.5,
                                                            fontWeight: i ==
                                                                    crumbs.length -
                                                                        1
                                                                ? FontWeight
                                                                    .w700
                                                                : FontWeight
                                                                    .w500,
                                                            color: i ==
                                                                    crumbs.length -
                                                                        1
                                                                ? cs.onSurface
                                                                : cs.onSurfaceVariant,
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                  // Trailing chevron: drill down
                                                  // into current folder's children.
                                                  _buildCrumbChevron(
                                                    cs: cs,
                                                    parentDir: crumbs.last.path,
                                                    activeChildPath: null,
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    IconButton(
                                      visualDensity: VisualDensity.compact,
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(
                                        minWidth: 24,
                                        minHeight: 24,
                                      ),
                                      tooltip:
                                          s.isEn ? 'Edit Path' : '手动输入路径',
                                      onPressed: () {
                                        setState(() {
                                          _editingPath = true;
                                          _pathCtrl.text = _currentDir;
                                          _pathCtrl.selection = TextSelection(
                                            baseOffset: 0,
                                            extentOffset: _pathCtrl.text.length,
                                          );
                                        });
                                      },
                                      icon: Icon(
                                        Icons.edit_outlined,
                                        size: 13.5,
                                        color: cs.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        constraints: const BoxConstraints(
                          minWidth: 28,
                          minHeight: 28,
                        ),
                        padding: EdgeInsets.zero,
                        tooltip: widget.isLeftPane
                            ? (s.isEn
                                ? 'Sync right pane to this folder'
                                : '同步右栏到此目录')
                            : (s.isEn
                                ? 'Sync left pane to this folder'
                                : '同步左栏到此目录'),
                        onPressed: widget.onSyncOtherPaneToHere,
                        icon: const Icon(Icons.sync_alt_rounded, size: 16),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        constraints: const BoxConstraints(
                          minWidth: 28,
                          minHeight: 28,
                        ),
                        padding: EdgeInsets.zero,
                        tooltip: s.isEn ? 'New Folder' : '新建文件夹',
                        onPressed: _promptNewFolder,
                        icon: const Icon(
                          Icons.create_new_folder_outlined,
                          size: 16,
                        ),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        constraints: const BoxConstraints(
                          minWidth: 28,
                          minHeight: 28,
                        ),
                        padding: EdgeInsets.zero,
                        tooltip: s.isEn
                            ? 'Upload PC files here'
                            : '上传电脑文件到此目录',
                        onPressed: widget.isBusy
                            ? null
                            : () {
                                widget.onActivated();
                                widget.onUploadHere();
                              },
                        icon: const Icon(Icons.upload_file_rounded, size: 16),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        constraints: const BoxConstraints(
                          minWidth: 28,
                          minHeight: 28,
                        ),
                        padding: EdgeInsets.zero,
                        tooltip: s.isEn ? 'Refresh' : '刷新',
                        onPressed: _loading
                            ? null
                            : () => unawaited(
                                  _navigateTo(_currentDir,
                                      recordHistory: false),
                                ),
                        icon: _loading
                            ? const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.refresh_rounded, size: 16),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  // Row 2: Search + Multi-Select + Hidden + run-as + Sort
                  Row(
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            Flexible(
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  minWidth: 72,
                                  maxWidth: 220,
                                ),
                                child: SizedBox(
                                  height: 30,
                                  child: TextField(
                                    controller: _searchCtrl,
                                    focusNode: _searchFocusNode,
                                    style: const TextStyle(fontSize: 12),
                                    decoration: InputDecoration(
                                      filled: true,
                                      fillColor: cs.surfaceContainerHigh,
                                      prefixIcon: const Icon(
                                        Icons.search_rounded,
                                        size: 15,
                                      ),
                                      suffixIcon: _searchCtrl.text.isEmpty
                                          ? null
                                          : IconButton(
                                              visualDensity:
                                                  VisualDensity.compact,
                                              padding: EdgeInsets.zero,
                                              icon: const Icon(
                                                Icons.close_rounded,
                                                size: 14,
                                              ),
                                              onPressed: () {
                                                _searchCtrl.clear();
                                                setState(() {});
                                              },
                                            ),
                                      hintText: s.isEn
                                          ? 'Filter (${filtered.length})...'
                                          : '筛选（${filtered.length}）...',
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(16),
                                        borderSide: BorderSide.none,
                                      ),
                                      isDense: true,
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 5,
                                      ),
                                    ),
                                    onChanged: (_) => setState(() {}),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            Tooltip(
                              message: allSelected
                                  ? (s.isEn
                                      ? 'Clear selection (Esc)'
                                      : '取消全选 (Esc)')
                                  : (s.isEn
                                      ? 'Select all (${Platform.isMacOS ? "Cmd" : "Ctrl"}+A)'
                                      : '全选当前栏 (${Platform.isMacOS ? "Cmd" : "Ctrl"}+A)'),
                              child: SizedBox(
                                width: 28,
                                height: 28,
                                child: Checkbox(
                                  tristate: true,
                                  visualDensity: VisualDensity.compact,
                                  value: selectedEntries.isEmpty
                                      ? false
                                      : (allSelected ? true : null),
                                  onChanged: filtered.isEmpty
                                      ? null
                                      : (_) {
                                          widget.onActivated();
                                          setState(() {
                                            if (allSelected ||
                                                selectedEntries.isNotEmpty) {
                                              _selectedPaths.clear();
                                              _anchorIndex = null;
                                            } else {
                                              _selectedPaths
                                                ..clear()
                                                ..addAll(
                                                  filtered
                                                      .map((e) => e.fullPath),
                                                );
                                            }
                                          });
                                        },
                                ),
                              ),
                            ),
                            Tooltip(
                              message: s.isEn ? 'Toggle hidden' : '显示/隐藏隐藏文件',
                              child: IconButton(
                                visualDensity: VisualDensity.compact,
                                constraints: const BoxConstraints(
                                  minWidth: 28,
                                  minHeight: 28,
                                ),
                                padding: EdgeInsets.zero,
                                onPressed: () =>
                                    setState(() => _showHidden = !_showHidden),
                                icon: Icon(
                                  _showHidden
                                      ? Icons.visibility_rounded
                                      : Icons.visibility_off_outlined,
                                  size: 15.5,
                                  color: _showHidden ? cs.primary : null,
                                ),
                              ),
                            ),
                            if (_runAsPackage != null) ...[
                              const SizedBox(width: 4),
                              Flexible(
                                child: Tooltip(
                                  message: 'run-as $_runAsPackage',
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: cs.tertiaryContainer,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      'run-as',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTypography.mono(
                                        context,
                                        fontSize: 10.5,
                                        color: cs.onTertiaryContainer,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      PopupMenuButton<DeviceFileSortMode>(
                        tooltip: s.isEn ? 'Sort by' : '排序方式',
                        initialValue: _sortMode,
                        padding: EdgeInsets.zero,
                        onSelected: (next) {
                          setState(() {
                            if (_sortMode == next) {
                              _sortAscending = !_sortAscending;
                            } else {
                              _sortMode = next;
                              _sortAscending = next == DeviceFileSortMode.name;
                            }
                          });
                        },
                        icon: const Icon(Icons.sort_rounded, size: 16),
                        itemBuilder: (_) => [
                          PopupMenuItem(
                            value: DeviceFileSortMode.name,
                            child: Text(s.isEn ? 'Name' : '按名称排序'),
                          ),
                          PopupMenuItem(
                            value: DeviceFileSortMode.size,
                            child: Text(s.isEn ? 'Size' : '按大小排序'),
                          ),
                          PopupMenuItem(
                            value: DeviceFileSortMode.modified,
                            child: Text(s.isEn ? 'Modified Time' : '按修改时间排序'),
                          ),
                        ],
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        constraints: const BoxConstraints(
                          minWidth: 26,
                          minHeight: 26,
                        ),
                        padding: EdgeInsets.zero,
                        tooltip: _sortAscending
                            ? (s.isEn ? 'Ascending' : '当前升序')
                            : (s.isEn ? 'Descending' : '当前降序'),
                        onPressed: () =>
                            setState(() => _sortAscending = !_sortAscending),
                        icon: Icon(
                          _sortAscending
                              ? Icons.arrow_upward_rounded
                              : Icons.arrow_downward_rounded,
                          size: 15,
                        ),
                      ),
                    ],
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: cs.errorContainer.withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.error_outline_rounded,
                            size: 15,
                            color: cs.onErrorContainer,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              _error!,
                              style: TextStyle(
                                fontSize: 11.5,
                                color: cs.onErrorContainer,
                              ),
                            ),
                          ),
                          if (_fallbackExternalPkg != null) ...[
                            const SizedBox(width: 6),
                            FilledButton.tonal(
                              style: FilledButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                ),
                              ),
                              onPressed: () => unawaited(
                                _navigateTo(
                                  '/sdcard/Android/data/$_fallbackExternalPkg',
                                ),
                              ),
                              child: Text(
                                s.isEn ? 'External' : '外部目录',
                                style: const TextStyle(fontSize: 11),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            // Pane Content with Marquee Box Selector + Single Cross-Pane DragTarget + External Drop
            Expanded(
              child: DragTarget<PaneDragTransferPayload>(
                key: _dropZoneKey,
                onWillAcceptWithDetails: (details) =>
                    details.data.fromLeftPane != widget.isLeftPane &&
                    !widget.isBusy,
                onMove: (details) {
                  final inCutZone = _isInCutDropZone(details.offset);
                  final shiftHeld = _isShiftPressed;
                  if (inCutZone != _hoveringPaneDropMove ||
                      shiftHeld != _hoveringShiftForMove) {
                    setState(() {
                      _hoveringPaneDropMove = inCutZone;
                      _hoveringShiftForMove = shiftHeld;
                    });
                  }
                },
                onLeave: (_) {
                  if (_hoveringPaneDropMove || _hoveringShiftForMove) {
                    setState(() {
                      _hoveringPaneDropMove = false;
                      _hoveringShiftForMove = false;
                    });
                  }
                },
                onAcceptWithDetails: (details) {
                  final isMove =
                      _isInCutDropZone(details.offset) || _isShiftPressed;
                  if (_hoveringPaneDropMove || _hoveringShiftForMove) {
                    setState(() {
                      _hoveringPaneDropMove = false;
                      _hoveringShiftForMove = false;
                    });
                  }
                  widget.onActivated();
                  unawaited(widget.onReceivePaneDrop(details.data, isMove));
                },
                builder: (context, candidateData, _) {
                  final incomingPayload = candidateData.isNotEmpty
                      ? candidateData.first
                      : null;
                  // Stale list of the previous folder is frozen immediately
                  // (no clicks into outdated items) and dimmed only once the
                  // listing turns out to be slow, so fast folders never flash.
                  final firstListingOfDir = _listedDir != _currentDir;
                  final freezeStale = _loading && _switchingDir;
                  final dimStale = freezeStale && _slowLoading;
                  final showLoadingCard = _loading &&
                      _slowLoading &&
                      (_switchingDir || firstListingOfDir);
                  return Stack(
                    children: [
                      IgnorePointer(
                        ignoring: freezeStale,
                        child: AnimatedOpacity(
                          opacity: dimStale ? 0.3 : 1.0,
                          duration: const Duration(milliseconds: 160),
                          curve: Curves.easeOut,
                          child: _loading &&
                                  _entries.isEmpty &&
                                  firstListingOfDir
                              ? const SizedBox.expand()
                              : filtered.isEmpty
                              ? Center(
                                  child: Padding(
                                    padding: const EdgeInsets.all(20),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          query.isNotEmpty
                                              ? Icons.search_off_rounded
                                              : Icons.folder_open_rounded,
                                          size: 30,
                                          color: cs.onSurfaceVariant
                                              .withValues(alpha: 0.7),
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          query.isNotEmpty
                                              ? (s.isEn
                                                  ? 'No matching items'
                                                  : '没有匹配的项目')
                                              : (s.isEn
                                                  ? 'Empty folder'
                                                  : '当前目录为空'),
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            color: cs.onSurfaceVariant,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                )
                              : Listener(
                                  key: _viewportKey,
                                  behavior: HitTestBehavior.translucent,
                                  onPointerDown: _handleMarqueePointerDown,
                                  onPointerMove: (e) =>
                                      _handleMarqueePointerMove(e, filtered),
                                  onPointerUp: (_) => _finishMarquee(),
                                  onPointerCancel: (_) => _finishMarquee(),
                                  child: GestureDetector(
                                    behavior: HitTestBehavior.translucent,
                                    onTap: () {
                                      if (_suppressNextTap) {
                                        _suppressNextTap = false;
                                        return;
                                      }
                                      widget.onActivated();
                                      _paneFocusNode.requestFocus();
                                      if (_selectedPaths.isNotEmpty) {
                                        setState(() {
                                          _selectedPaths.clear();
                                          _anchorIndex = null;
                                        });
                                      }
                                    },
                                    child: Stack(
                                      children: [
                                        widget.isGridView
                                            ? _buildGridView(
                                                filtered: filtered,
                                                selectedEntries:
                                                    selectedEntries,
                                                s: s,
                                                cs: cs,
                                                isDark: isDark,
                                                transferIcon: transferIcon,
                                                copyLabel: copyLabel,
                                                moveLabel: moveLabel,
                                              )
                                            : _buildListView(
                                                filtered: filtered,
                                                selectedEntries:
                                                    selectedEntries,
                                                s: s,
                                                cs: cs,
                                                isDark: isDark,
                                                transferIcon: transferIcon,
                                                copyLabel: copyLabel,
                                                moveLabel: moveLabel,
                                              ),
                                        if (marqueeRect != null)
                                          Positioned.fromRect(
                                            rect: marqueeRect,
                                            child: IgnorePointer(
                                              child: Container(
                                                decoration: BoxDecoration(
                                                  color: cs.primary
                                                      .withValues(alpha: 0.14),
                                                  borderRadius:
                                                      BorderRadius.circular(4),
                                                  border: Border.all(
                                                    color: cs.primary
                                                        .withValues(
                                                            alpha: 0.85),
                                                    width: 1.2,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                        ),
                      ),
                      // Indeterminate top progress strip (refresh or switch)
                      if (_loading && _slowLoading)
                        const Positioned(
                          top: 0,
                          left: 0,
                          right: 0,
                          child: IgnorePointer(
                            child: LinearProgressIndicator(
                              minHeight: 2,
                              backgroundColor: Colors.transparent,
                            ),
                          ),
                        ),
                      // Folder-opening progress card with live item counter
                      if (showLoadingCard)
                        Positioned.fill(
                          child: IgnorePointer(
                            child: Center(
                              child: _buildDirLoadingCard(s: s, cs: cs),
                            ),
                          ),
                        ),
                      // Dual-Zone Visual Overlay (IgnorePointer so single DragTarget never flickers)
                      if (incomingPayload != null)
                        Positioned.fill(
                          child: IgnorePointer(
                            child: _buildIncomingPaneDropOverlay(
                              s: s,
                              cs: cs,
                              payload: incomingPayload,
                            ),
                          ),
                        ),
                      // Per-Pane External PC File Drop Overlay
                      if (widget.externalDragHovering)
                        Positioned.fill(
                          child: IgnorePointer(
                            child: _buildExternalDropOverlay(s: s, cs: cs),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
            // Fixed-height (42px) MT Status / Batch Action Footer Bar:
            // viewport height NEVER changes on selection, so even the very
            // bottom row can never be covered or shifted during double-click.
            Container(
              height: 42,
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: selectedEntries.isNotEmpty
                    ? cs.secondaryContainer.withValues(alpha: 0.85)
                    : cs.surfaceContainerLow,
                border: Border(
                  top: BorderSide(
                    color: cs.outlineVariant.withValues(alpha: 0.5),
                  ),
                ),
              ),
              alignment: Alignment.centerLeft,
              child: selectedEntries.isNotEmpty
                  ? SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            s.isEn
                                ? '${selectedEntries.length} selected'
                                : '已选 ${selectedEntries.length} 项',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: cs.onSecondaryContainer,
                            ),
                          ),
                          const SizedBox(width: 4),
                          TextButton(
                            style: TextButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 8),
                              minimumSize: Size.zero,
                            ),
                            onPressed: filtered.isEmpty
                                ? null
                                : () {
                                    setState(() {
                                      if (allSelected) {
                                        _selectedPaths.clear();
                                        _anchorIndex = null;
                                      } else {
                                        _selectedPaths
                                          ..clear()
                                          ..addAll(
                                            filtered.map((e) => e.fullPath),
                                          );
                                      }
                                    });
                                  },
                            child: Text(
                              allSelected
                                  ? (s.isEn ? 'Clear' : '取消全选')
                                  : (s.isEn ? 'All' : '全选'),
                              style: const TextStyle(fontSize: 11.5),
                            ),
                          ),
                          const SizedBox(width: 4),
                          FilledButton.icon(
                            style: FilledButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 4,
                              ),
                            ),
                            onPressed:
                                (selectedEntries.isEmpty || widget.isBusy)
                                    ? null
                                    : () async {
                                        final batch =
                                            List<AdbSyncEntry>.of(
                                          selectedEntries,
                                        );
                                        setState(() {
                                          _selectedPaths.clear();
                                          _anchorIndex = null;
                                        });
                                        await widget.onCopyToOtherPane(
                                          batch,
                                          _runAsPackage,
                                        );
                                      },
                            icon: Icon(transferIcon, size: 14),
                            label: Text(
                              s.isEn ? 'Copy' : '复制',
                              style: const TextStyle(fontSize: 11.5),
                            ),
                          ),
                          const SizedBox(width: 6),
                          FilledButton.tonalIcon(
                            style: FilledButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 4,
                              ),
                            ),
                            onPressed:
                                (selectedEntries.isEmpty || widget.isBusy)
                                    ? null
                                    : () async {
                                        final batch =
                                            List<AdbSyncEntry>.of(
                                          selectedEntries,
                                        );
                                        setState(() {
                                          _selectedPaths.clear();
                                          _anchorIndex = null;
                                        });
                                        await widget.onMoveToOtherPane(
                                          batch,
                                          _runAsPackage,
                                        );
                                      },
                            icon: const Icon(
                              Icons.drive_file_move_outlined,
                              size: 14,
                            ),
                            label: Text(
                              s.isEn ? 'Move' : '移动',
                              style: const TextStyle(fontSize: 11.5),
                            ),
                          ),
                          const SizedBox(width: 4),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            constraints: const BoxConstraints(
                              minWidth: 28,
                              minHeight: 28,
                            ),
                            padding: EdgeInsets.zero,
                            tooltip: s.isEn ? 'Download to PC' : '批量下载到电脑',
                            onPressed:
                                (selectedEntries.isEmpty || widget.isBusy)
                                    ? null
                                    : () async {
                                        final batch =
                                            List<AdbSyncEntry>.of(
                                          selectedEntries,
                                        );
                                        setState(() {
                                          _selectedPaths.clear();
                                          _anchorIndex = null;
                                        });
                                        await widget.onBatchDownload(
                                          batch,
                                          _runAsPackage,
                                        );
                                      },
                            icon: const Icon(Icons.download_rounded, size: 16),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            constraints: const BoxConstraints(
                              minWidth: 28,
                              minHeight: 28,
                            ),
                            padding: EdgeInsets.zero,
                            tooltip: s.isEn ? 'Delete Selected' : '批量删除',
                            onPressed: selectedEntries.isEmpty
                                ? null
                                : () => unawaited(
                                      _batchDeleteSelected(selectedEntries),
                                    ),
                            icon: Icon(
                              Icons.delete_outline_rounded,
                              size: 16,
                              color: cs.error,
                            ),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            constraints: const BoxConstraints(
                              minWidth: 26,
                              minHeight: 26,
                            ),
                            padding: EdgeInsets.zero,
                            tooltip: s.isEn
                                ? 'Clear selection (Esc)'
                                : '取消选择 (Esc)',
                            onPressed: () {
                              setState(() {
                                _selectedPaths.clear();
                                _anchorIndex = null;
                              });
                            },
                            icon: const Icon(Icons.close_rounded, size: 15),
                          ),
                        ],
                      ),
                    )
                  : Row(
                      children: [
                        Flexible(
                          child: Text(
                            () {
                              final dirs = filtered
                                  .where((e) => e.isDirectory || e.isSymlink)
                                  .length;
                              final files = filtered.length - dirs;
                              return s.isEn
                                  ? '$dirs folders · $files files'
                                  : '$dirs 个文件夹 · $files 个文件';
                            }(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.5,
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            s.isEn
                                ? 'Double-click open · Drag to select'
                                : '双击打开 · 拖动框选 / 跨栏互传',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.end,
                            style: TextStyle(
                              fontSize: 11,
                              color: cs.onSurfaceVariant.withValues(alpha: 0.72),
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
    );
  }

  bool _isInCutDropZone(Offset globalOffset) {
    final box = _dropZoneKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return false;
    final localY = box.globalToLocal(globalOffset).dy;
    return localY >= (box.size.height - _cutDropZoneThreshold);
  }

  Widget _buildIncomingPaneDropOverlay({
    required AppStrings s,
    required ColorScheme cs,
    required PaneDragTransferPayload payload,
  }) {
    final paneName = widget.isLeftPane
        ? (s.isEn ? 'Left Pane' : '左栏')
        : (s.isEn ? 'Right Pane' : '右栏');
    final count = payload.entries.length;
    final upperIsMove = _hoveringShiftForMove || _isShiftPressed;
    final upperActive = !_hoveringPaneDropMove;
    final lowerActive = _hoveringPaneDropMove;
    final upperAccent = upperIsMove ? cs.tertiary : cs.primary;
    final lowerAccent = cs.tertiary;

    return Container(
      padding: const EdgeInsets.all(10),
      color: cs.surface.withValues(alpha: 0.84),
      child: Column(
        children: [
          // Upper Zone: Copy (or Move if Shift is held)
          Expanded(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 120),
              width: double.infinity,
              decoration: BoxDecoration(
                color: upperAccent.withValues(alpha: upperActive ? 0.18 : 0.07),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color:
                      upperAccent.withValues(alpha: upperActive ? 0.95 : 0.45),
                  width: upperActive ? 2 : 1.3,
                ),
              ),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        upperIsMove
                            ? Icons.content_cut_rounded
                            : Icons.copy_all_rounded,
                        size: 28,
                        color: upperAccent,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        upperIsMove
                            ? (s.isEn
                                ? 'Drop to CUT & MOVE $count item(s) to $paneName'
                                : '松手剪切移动 $count 项到$paneName')
                            : (s.isEn
                                ? 'Drop to COPY $count item(s) to $paneName'
                                : '松手复制 $count 项到$paneName'),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: cs.onSurface,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '$_currentDir${upperIsMove ? "" : (s.isEn ? "  ·  Hold Shift to Move" : "  ·  按住 Shift 可直接剪切移动")}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: AppTypography.mono(
                          context,
                          fontSize: 11,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          // Bottom Strip Zone: Dedicated One-Handed Cut / Move Target
          SizedBox(
            height: _cutDropStripHeight,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 120),
              width: double.infinity,
              decoration: BoxDecoration(
                color: lowerAccent.withValues(alpha: lowerActive ? 0.24 : 0.08),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color:
                      lowerAccent.withValues(alpha: lowerActive ? 0.95 : 0.45),
                  width: lowerActive ? 2 : 1.3,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.content_cut_rounded,
                    size: 20,
                    color: lowerAccent,
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      s.isEn
                          ? 'Drop here to CUT & MOVE $count item(s)'
                          : '拖到这里剪切移动 $count 项到$paneName',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: cs.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExternalDropOverlay({
    required AppStrings s,
    required ColorScheme cs,
  }) {
    final paneName = widget.isLeftPane
        ? (s.isEn ? 'Left Pane' : '左栏')
        : (s.isEn ? 'Right Pane' : '右栏');
    final sum = widget.externalHoverSummary;
    final canAccept = !widget.isBusy && (sum?.canAcceptForFilesTab ?? true);
    final accent = widget.isBusy
        ? cs.tertiary
        : (!canAccept ? cs.error : cs.primary);
    final title = widget.isBusy
        ? (s.isEn ? 'Transfer in progress' : '正在传输中，请稍候')
        : !canAccept
            ? (s.isEn ? 'Drop files (not folders)' : '请拖入文件（暂不支持文件夹）')
            : (sum != null && sum.totalFiles > 0)
                ? (s.isEn
                    ? 'Drop to upload ${sum.totalFiles} file(s) → $paneName'
                    : '松手上传 ${sum.totalFiles} 个文件 → $paneName')
                : (s.isEn
                    ? 'Drop PC files → $paneName'
                    : '松手上传外部文件 → $paneName');

    return Container(
      margin: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: cs.surface.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accent, width: 2),
      ),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  canAccept
                      ? Icons.cloud_upload_outlined
                      : Icons.folder_off_outlined,
                  size: 24,
                  color: accent,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: cs.onSurface,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _currentDir,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: AppTypography.mono(
                  context,
                  fontSize: 11,
                  color: cs.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDragFeedback({
    required AppStrings s,
    required ColorScheme cs,
    required PaneDragTransferPayload payload,
    required DeviceFileKind primaryKind,
  }) {
    final count = payload.entries.length;
    final label = count == 1
        ? payload.entries.first.name
        : (s.isEn ? '$count items' : '$count 个项目');
    return Material(
      elevation: 8,
      borderRadius: BorderRadius.circular(14),
      color: cs.surfaceContainerHigh,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 260),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: cs.primary, width: 1.5),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            DeviceFileIconBadge(kind: primaryKind, size: 26),
            const SizedBox(width: 8),
            Flexible(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    s.isEn
                        ? 'Drop on opposite pane (Copy / Cut)'
                        : '拖到对侧栏可复制或剪切移动',
                    style: TextStyle(
                      fontSize: 10.5,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildListView({
    required List<AdbSyncEntry> filtered,
    required List<AdbSyncEntry> selectedEntries,
    required AppStrings s,
    required ColorScheme cs,
    required bool isDark,
    required IconData transferIcon,
    required String copyLabel,
    required String moveLabel,
  }) {
    final highlightBg =
        const Color(0xFF10B981).withValues(alpha: isDark ? 0.24 : 0.16);
    final highlightBorder =
        isDark ? const Color(0xFF34D399) : const Color(0xFF059669);

    return ListView.separated(
      controller: _scrollCtrl,
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 12),
      itemCount: filtered.length,
      separatorBuilder: (_, _) => const SizedBox(height: 4),
      itemBuilder: (context, index) {
        final entry = filtered[index];
        final kind = classifyDeviceEntry(entry);
        final canPreview = isPreviewableDeviceEntry(entry);
        final isSelected = _selectedPaths.contains(entry.fullPath);
        final isHighlighted = _highlightedPaths.contains(entry.fullPath);
        final itemKey = _itemKeys.putIfAbsent(entry.fullPath, GlobalKey.new);

        final dragItems = (isSelected && selectedEntries.length > 1)
            ? selectedEntries
            : <AdbSyncEntry>[entry];
        final dragPayload = PaneDragTransferPayload(
          fromLeftPane: widget.isLeftPane,
          sourceDir: _currentDir,
          sourceRunAsPackage: _runAsPackage,
          entries: dragItems,
        );

        final rowTile = Material(
          color: isHighlighted
              ? highlightBg
              : isSelected
                  ? cs.primaryContainer.withValues(alpha: 0.56)
                  : cs.surfaceContainerLow,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(11),
            side: isHighlighted
                ? BorderSide(color: highlightBorder, width: 1.5)
                : isSelected
                    ? BorderSide(color: cs.primary.withValues(alpha: 0.65))
                    : BorderSide.none,
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => _handleItemTap(entry, index, filtered),
            onLongPress: () => _toggleCheckboxEntry(entry, index),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: Row(
                children: [
                  RemoteImageThumbnail(
                    serial: widget.device.serial,
                    entry: entry,
                    service: widget.thumbService,
                    isRunAs: _runAsPackage != null,
                    width: 34,
                    height: 34,
                    borderRadius: 9,
                    fallback: DeviceFileIconBadge(kind: kind, size: 34),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                entry.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: isHighlighted
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                ),
                              ),
                            ),
                            if (isHighlighted) ...[
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 1,
                                ),
                                decoration: BoxDecoration(
                                  color: highlightBorder,
                                  borderRadius: BorderRadius.circular(99),
                                ),
                                child: Text(
                                  s.isEn ? 'NEW' : '新增',
                                  style: const TextStyle(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        Text(
                          entry.isDirectory
                              ? formatFileTime(entry.modifiedAt)
                              : '${formatFileSize(entry.size)} · ${formatFileTime(entry.modifiedAt)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.mono(
                            context,
                            fontSize: 10.5,
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 4),
                  if (isSelected)
                    Tooltip(
                      message: s.isEn
                          ? 'Drag selected item(s) to opposite pane'
                          : '按住拖动已选项目到对侧栏复制/剪切',
                      child: MouseRegion(
                        cursor: SystemMouseCursors.grab,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 2),
                          child: Icon(
                            Icons.drag_indicator_rounded,
                            size: 16,
                            color: cs.primary.withValues(alpha: 0.8),
                          ),
                        ),
                      ),
                    ),
                  if (canPreview)
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      constraints: const BoxConstraints(
                        minWidth: 28,
                        minHeight: 28,
                      ),
                      padding: EdgeInsets.zero,
                      tooltip: switch (kind) {
                        DeviceFileKind.video =>
                          s.isEn ? 'Play Video' : '播放视频',
                        DeviceFileKind.textCode =>
                          s.isEn ? 'View / Edit' : '查看 / 编辑',
                        _ => s.isEn ? 'Quick Preview' : '快速预览',
                      },
                      onPressed: () =>
                          unawaited(_previewEntry(entry, filtered)),
                      icon: Icon(
                        switch (kind) {
                          DeviceFileKind.video =>
                            Icons.play_circle_outline_rounded,
                          DeviceFileKind.textCode => Icons.edit_note_rounded,
                          _ => Icons.visibility_outlined,
                        },
                        size: 16.5,
                      ),
                    ),
                  PopupMenuButton<String>(
                    tooltip: s.isEn ? 'Actions' : '更多操作',
                    icon: const Icon(Icons.more_vert_rounded, size: 16),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 26,
                      minHeight: 26,
                    ),
                    onSelected: (action) {
                      switch (action) {
                        case 'copy_other':
                          unawaited(
                            widget.onCopyToOtherPane(
                              <AdbSyncEntry>[entry],
                              _runAsPackage,
                            ),
                          );
                        case 'move_other':
                          unawaited(
                            widget.onMoveToOtherPane(
                              <AdbSyncEntry>[entry],
                              _runAsPackage,
                            ),
                          );
                        case 'select':
                          _toggleCheckboxEntry(entry, index);
                        case 'download':
                          unawaited(
                            widget.onDownloadEntry(entry, _runAsPackage),
                          );
                        case 'copy_path':
                          Clipboard.setData(
                            ClipboardData(text: entry.fullPath),
                          );
                          _showSnack(s.isEn ? 'Path copied' : '路径已复制');
                        case 'rename':
                          unawaited(_promptRename(entry));
                        case 'delete':
                          unawaited(_confirmDelete(entry));
                      }
                    },
                    itemBuilder: (ctx) => [
                      PopupMenuItem<String>(
                        value: 'copy_other',
                        child: Row(
                          children: [
                            Icon(transferIcon, size: 16, color: cs.primary),
                            const SizedBox(width: 8),
                            Text(copyLabel),
                          ],
                        ),
                      ),
                      PopupMenuItem<String>(
                        value: 'move_other',
                        child: Row(
                          children: [
                            const Icon(
                              Icons.drive_file_move_outlined,
                              size: 16,
                            ),
                            const SizedBox(width: 8),
                            Text(moveLabel),
                          ],
                        ),
                      ),
                      PopupMenuItem<String>(
                        value: 'select',
                        child: Row(
                          children: [
                            const Icon(Icons.checklist_rounded, size: 16),
                            const SizedBox(width: 8),
                            Text(
                              isSelected
                                  ? (s.isEn ? 'Deselect' : '取消选中')
                                  : (s.isEn ? 'Select' : '多选'),
                            ),
                          ],
                        ),
                      ),
                      if (!entry.isDirectory)
                        PopupMenuItem<String>(
                          value: 'download',
                          child: Row(
                            children: [
                              const Icon(Icons.download_rounded, size: 16),
                              const SizedBox(width: 8),
                              Text(s.isEn ? 'Download to PC' : '下载到电脑'),
                            ],
                          ),
                        ),
                      PopupMenuItem<String>(
                        value: 'copy_path',
                        child: Row(
                          children: [
                            const Icon(Icons.copy_rounded, size: 16),
                            const SizedBox(width: 8),
                            Text(s.isEn ? 'Copy Path' : '复制路径'),
                          ],
                        ),
                      ),
                      PopupMenuItem<String>(
                        value: 'rename',
                        child: Row(
                          children: [
                            const Icon(
                              Icons.drive_file_rename_outline_rounded,
                              size: 16,
                            ),
                            const SizedBox(width: 8),
                            Text(s.isEn ? 'Rename' : '重命名'),
                          ],
                        ),
                      ),
                      PopupMenuItem<String>(
                        value: 'delete',
                        child: Row(
                          children: [
                            Icon(
                              Icons.delete_outline_rounded,
                              size: 16,
                              color: Theme.of(ctx).colorScheme.error,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              s.isEn ? 'Delete' : '删除',
                              style: TextStyle(
                                color: Theme.of(ctx).colorScheme.error,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );

        return Draggable<PaneDragTransferPayload>(
          key: itemKey,
          data: dragPayload,
          affinity: Axis.horizontal,
          dragAnchorStrategy: pointerDragAnchorStrategy,
          // Only already-selected items drag; unselected area is 100% dedicated
          // to smooth marquee box selection with zero accidental drag hijacking.
          maxSimultaneousDrags: (!widget.isBusy && isSelected) ? 1 : 0,
          onDragStarted: () {
            _cancelMarquee();
            widget.onActivated();
          },
          feedback: _buildDragFeedback(
            s: s,
            cs: cs,
            payload: dragPayload,
            primaryKind: kind,
          ),
          childWhenDragging: Opacity(opacity: 0.45, child: rowTile),
          child: rowTile,
        );
      },
    );
  }

  Widget _buildGridView({
    required List<AdbSyncEntry> filtered,
    required List<AdbSyncEntry> selectedEntries,
    required AppStrings s,
    required ColorScheme cs,
    required bool isDark,
    required IconData transferIcon,
    required String copyLabel,
    required String moveLabel,
  }) {
    final highlightBg =
        const Color(0xFF10B981).withValues(alpha: isDark ? 0.24 : 0.16);
    final highlightBorder =
        isDark ? const Color(0xFF34D399) : const Color(0xFF059669);

    return GridView.builder(
      controller: _scrollCtrl,
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 12),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 184,
        mainAxisExtent: 156,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
      ),
      itemCount: filtered.length,
      itemBuilder: (context, index) {
        final entry = filtered[index];
        final kind = classifyDeviceEntry(entry);
        final canPreview = isPreviewableDeviceEntry(entry);
        final isSelected = _selectedPaths.contains(entry.fullPath);
        final isHighlighted = _highlightedPaths.contains(entry.fullPath);
        final itemKey = _itemKeys.putIfAbsent(entry.fullPath, GlobalKey.new);

        final dragItems = (isSelected && selectedEntries.length > 1)
            ? selectedEntries
            : <AdbSyncEntry>[entry];
        final dragPayload = PaneDragTransferPayload(
          fromLeftPane: widget.isLeftPane,
          sourceDir: _currentDir,
          sourceRunAsPackage: _runAsPackage,
          entries: dragItems,
        );

        final card = Material(
          color: isHighlighted
              ? highlightBg
              : isSelected
                  ? cs.primaryContainer.withValues(alpha: 0.56)
                  : cs.surfaceContainerLow,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(
              color: isHighlighted
                  ? highlightBorder
                  : isSelected
                      ? cs.primary
                      : cs.outlineVariant.withValues(alpha: 0.45),
              width: (isHighlighted || isSelected) ? 1.5 : 1,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => _handleItemTap(entry, index, filtered),
            onLongPress: () => _toggleCheckboxEntry(entry, index),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 10, 6, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      RemoteImageThumbnail(
                        serial: widget.device.serial,
                        entry: entry,
                        service: widget.thumbService,
                        isRunAs: _runAsPackage != null,
                        width: 60,
                        height: 48,
                        borderRadius: 11,
                        fallback: DeviceFileIconBadge(kind: kind, size: 42),
                      ),
                      const Spacer(),
                      PopupMenuButton<String>(
                        tooltip: s.isEn ? 'Actions' : '更多操作',
                        icon: const Icon(Icons.more_vert_rounded, size: 17),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minWidth: 26,
                          minHeight: 26,
                        ),
                        onSelected: (action) {
                          switch (action) {
                            case 'copy_other':
                              unawaited(
                                widget.onCopyToOtherPane(
                                  <AdbSyncEntry>[entry],
                                  _runAsPackage,
                                ),
                              );
                            case 'move_other':
                              unawaited(
                                widget.onMoveToOtherPane(
                                  <AdbSyncEntry>[entry],
                                  _runAsPackage,
                                ),
                              );
                            case 'preview':
                              unawaited(_previewEntry(entry, filtered));
                            case 'select':
                              _toggleCheckboxEntry(entry, index);
                            case 'download':
                              unawaited(
                                widget.onDownloadEntry(entry, _runAsPackage),
                              );
                            case 'copy_path':
                              Clipboard.setData(
                                ClipboardData(text: entry.fullPath),
                              );
                              _showSnack(s.isEn ? 'Path copied' : '路径已复制');
                            case 'rename':
                              unawaited(_promptRename(entry));
                            case 'delete':
                              unawaited(_confirmDelete(entry));
                          }
                        },
                        itemBuilder: (ctx) => [
                          PopupMenuItem<String>(
                            value: 'copy_other',
                            child: Row(
                              children: [
                                Icon(
                                  transferIcon,
                                  size: 16,
                                  color: cs.primary,
                                ),
                                const SizedBox(width: 8),
                                Text(copyLabel),
                              ],
                            ),
                          ),
                          PopupMenuItem<String>(
                            value: 'move_other',
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.drive_file_move_outlined,
                                  size: 16,
                                ),
                                const SizedBox(width: 8),
                                Text(moveLabel),
                              ],
                            ),
                          ),
                          if (canPreview)
                            PopupMenuItem<String>(
                              value: 'preview',
                              child: Row(
                                children: [
                                  Icon(
                                    switch (kind) {
                                      DeviceFileKind.video =>
                                        Icons.play_circle_outline_rounded,
                                      DeviceFileKind.textCode =>
                                        Icons.edit_note_rounded,
                                      _ => Icons.visibility_outlined,
                                    },
                                    size: 16,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    switch (kind) {
                                      DeviceFileKind.video =>
                                        s.isEn ? 'Play Video' : '播放视频',
                                      DeviceFileKind.textCode =>
                                        s.isEn ? 'View / Edit' : '查看 / 编辑',
                                      _ => s.isEn ? 'Quick Preview' : '快速预览',
                                    },
                                  ),
                                ],
                              ),
                            ),
                          PopupMenuItem<String>(
                            value: 'select',
                            child: Row(
                              children: [
                                const Icon(Icons.checklist_rounded, size: 16),
                                const SizedBox(width: 8),
                                Text(
                                  isSelected
                                      ? (s.isEn ? 'Deselect' : '取消选中')
                                      : (s.isEn ? 'Select' : '多选'),
                                ),
                              ],
                            ),
                          ),
                          if (!entry.isDirectory)
                            PopupMenuItem<String>(
                              value: 'download',
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.download_rounded,
                                    size: 16,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(s.isEn ? 'Download to PC' : '下载到电脑'),
                                ],
                              ),
                            ),
                          PopupMenuItem<String>(
                            value: 'copy_path',
                            child: Row(
                              children: [
                                const Icon(Icons.copy_rounded, size: 16),
                                const SizedBox(width: 8),
                                Text(s.isEn ? 'Copy Path' : '复制路径'),
                              ],
                            ),
                          ),
                          PopupMenuItem<String>(
                            value: 'rename',
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.drive_file_rename_outline_rounded,
                                  size: 16,
                                ),
                                const SizedBox(width: 8),
                                Text(s.isEn ? 'Rename' : '重命名'),
                              ],
                            ),
                          ),
                          PopupMenuItem<String>(
                            value: 'delete',
                            child: Row(
                              children: [
                                Icon(
                                  Icons.delete_outline_rounded,
                                  size: 16,
                                  color: Theme.of(ctx).colorScheme.error,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  s.isEn ? 'Delete' : '删除',
                                  style: TextStyle(
                                    color: Theme.of(ctx).colorScheme.error,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Tooltip(
                    message: entry.name,
                    waitDuration: const Duration(milliseconds: 450),
                    child: Text(
                      entry.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        height: 1.25,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          entry.isDirectory
                              ? formatFileTime(entry.modifiedAt)
                              : formatFileSize(entry.size),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.mono(
                            context,
                            fontSize: 10.5,
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                      ),
                      if (isHighlighted)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: highlightBorder,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            s.isEn ? 'NEW' : '新增',
                            style: const TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );

        return Draggable<PaneDragTransferPayload>(
          key: itemKey,
          data: dragPayload,
          affinity: Axis.horizontal,
          dragAnchorStrategy: pointerDragAnchorStrategy,
          maxSimultaneousDrags: (!widget.isBusy && isSelected) ? 1 : 0,
          onDragStarted: () {
            _cancelMarquee();
            widget.onActivated();
          },
          feedback: _buildDragFeedback(
            s: s,
            cs: cs,
            payload: dragPayload,
            primaryKind: kind,
          ),
          childWhenDragging: Opacity(opacity: 0.45, child: card),
          child: card,
        );
      },
    );
  }
}

/// Semantic Material 3 tonal file icon badge used across both MT device panes.
class DeviceFileIconBadge extends StatelessWidget {
  const DeviceFileIconBadge({
    super.key,
    required this.kind,
    this.size = 36,
  });

  final DeviceFileKind kind;
  final double size;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    Color tint(Color base) => base.withValues(alpha: isDark ? 0.22 : 0.14);

    final (IconData icon, Color bg, Color fg) = switch (kind) {
      DeviceFileKind.folder => (
          Icons.folder_rounded,
          cs.primaryContainer,
          cs.onPrimaryContainer,
        ),
      DeviceFileKind.symlink => (
          Icons.shortcut_rounded,
          cs.tertiaryContainer,
          cs.onTertiaryContainer,
        ),
      DeviceFileKind.apk => (
          Icons.android_rounded,
          tint(const Color(0xFF10B981)),
          isDark ? const Color(0xFF34D399) : const Color(0xFF059669),
        ),
      DeviceFileKind.image => (
          Icons.image_outlined,
          tint(const Color(0xFFF43F5E)),
          isDark ? const Color(0xFFFB7185) : const Color(0xFFE11D48),
        ),
      DeviceFileKind.video => (
          Icons.movie_outlined,
          tint(const Color(0xFF8B5CF6)),
          isDark ? const Color(0xFFA78BFA) : const Color(0xFF7C3AED),
        ),
      DeviceFileKind.audio => (
          Icons.audio_file_outlined,
          tint(const Color(0xFFEC4899)),
          isDark ? const Color(0xFFF472B6) : const Color(0xFFDB2777),
        ),
      DeviceFileKind.textCode => (
          Icons.description_outlined,
          tint(const Color(0xFF0EA5E9)),
          isDark ? const Color(0xFF38BDF8) : const Color(0xFF0284C7),
        ),
      DeviceFileKind.database => (
          Icons.storage_rounded,
          tint(const Color(0xFF6366F1)),
          isDark ? const Color(0xFF818CF8) : const Color(0xFF4F46E5),
        ),
      DeviceFileKind.archive => (
          Icons.folder_zip_outlined,
          tint(const Color(0xFFF59E0B)),
          isDark ? const Color(0xFFFBBF24) : const Color(0xFFD97706),
        ),
      DeviceFileKind.pdf => (
          Icons.picture_as_pdf_outlined,
          tint(const Color(0xFFEF4444)),
          isDark ? const Color(0xFFF87171) : const Color(0xFFDC2626),
        ),
      DeviceFileKind.other => (
          Icons.insert_drive_file_outlined,
          cs.surfaceContainerHighest,
          cs.onSurfaceVariant,
        ),
    };

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(size * 0.28),
      ),
      alignment: Alignment.center,
      child: Icon(icon, size: size * 0.54, color: fg),
    );
  }
}
