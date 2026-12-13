import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;

import '../../app/app_localizations.dart';
import '../../app/app_typography.dart';
import '../../core/adb/adb_sync_client.dart';
import 'code_syntax_highlighter.dart';

/// Opens [localFilePath] with the host operating system's default viewer/player.
Future<void> openLocalFileWithSystemApp(String localFilePath) async {
  if (Platform.isWindows) {
    await Process.start(
      'cmd',
      ['/c', 'start', '', localFilePath],
      runInShell: false,
      mode: ProcessStartMode.detached,
    );
  } else if (Platform.isMacOS) {
    await Process.start(
      'open',
      [localFilePath],
      mode: ProcessStartMode.detached,
    );
  } else {
    await Process.start(
      'xdg-open',
      [localFilePath],
      mode: ProcessStartMode.detached,
    );
  }
}

/// Reveals [localFilePath] in the host operating system's file manager.
Future<void> revealLocalFileInExplorer(String localFilePath) async {
  if (Platform.isWindows) {
    await Process.start(
      'explorer',
      ['/select,', localFilePath],
      mode: ProcessStartMode.detached,
    );
  } else if (Platform.isMacOS) {
    await Process.start(
      'open',
      ['-R', localFilePath],
      mode: ProcessStartMode.detached,
    );
  } else {
    await Process.start(
      'xdg-open',
      [File(localFilePath).parent.path],
      mode: ProcessStartMode.detached,
    );
  }
}

String _fmtBytes(int bytes) {
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
  if (bytes < 1024 * 1024 * 1024) {
    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }
  return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
}

String _fmtSpeed(double bytesPerSec) {
  if (bytesPerSec < 1024) return '';
  if (bytesPerSec < 1024 * 1024) {
    return '${(bytesPerSec / 1024).toStringAsFixed(0)} KB/s';
  }
  return '${(bytesPerSec / (1024 * 1024)).toStringAsFixed(1)} MB/s';
}

/// Material Design 3 remote text / JSON / XML / log viewer and live editor.
///
/// Supports editing and saving directly back to the Android device (including
/// `run-as` private sandbox files), `Ctrl+S` save shortcut, JSON formatting,
/// and binary-content safety guard.
class RemoteTextEditorDialog extends StatefulWidget {
  const RemoteTextEditorDialog({
    super.key,
    required this.entry,
    required this.loadBytes,
    required this.saveText,
    required this.onDownload,
    this.isRunAs = false,
  });

  final AdbSyncEntry entry;
  final Future<Uint8List> Function() loadBytes;
  final Future<void> Function(String updatedText) saveText;
  final VoidCallback onDownload;
  final bool isRunAs;

  @override
  State<RemoteTextEditorDialog> createState() => _RemoteTextEditorDialogState();
}

class _RemoteTextEditorDialogState extends State<RemoteTextEditorDialog> {
  final SyntaxHighlightEditingController _editorCtrl =
      SyntaxHighlightEditingController();

  bool _loading = true;
  bool _editing = false;
  bool _saving = false;
  bool _looksBinary = false;
  bool _wordWrap = false;
  String _languageId = 'plaintext';
  String _originalText = '';
  String? _error;

  bool get _isDirty => _editorCtrl.text != _originalText;
  bool get _isJsonLike =>
      _languageId == 'json' ||
      p.extension(widget.entry.name).toLowerCase() == '.json';
  bool get _exceedsHighlightLimit =>
      _editorCtrl.text.length > CodeSyntaxHighlighter.maxRealtimeHighlightChars;

  @override
  void initState() {
    super.initState();
    _languageId = CodeSyntaxHighlighter.instance.detectLanguage(
      widget.entry.name,
    );
    _editorCtrl.updateConfig(languageId: _languageId);
    unawaited(_load());
  }

  @override
  void dispose() {
    _editorCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final bytes = await widget.loadBytes();
      if (!mounted) return;

      // Guard against accidentally editing binary blobs (e.g. binary AXML / DB).
      final probeLen = bytes.length < 4096 ? bytes.length : 4096;
      var nulCount = 0;
      for (var i = 0; i < probeLen; i++) {
        if (bytes[i] == 0) nulCount++;
      }
      final looksBin = probeLen > 0 && nulCount > 2;
      final decoded = utf8.decode(bytes, allowMalformed: true);
      final detectedLang = looksBin
          ? 'plaintext'
          : CodeSyntaxHighlighter.instance.detectLanguage(
              widget.entry.name,
              contentSample: decoded,
            );
      setState(() {
        _loading = false;
        _looksBinary = looksBin;
        _languageId = detectedLang;
        _originalText = decoded;
        _editorCtrl.updateConfig(languageId: detectedLang);
        _editorCtrl.text = decoded;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.toString();
      });
    }
  }

  Future<void> _save() async {
    if (_saving || !_isDirty || _looksBinary) return;
    final s = AppStrings.of(context);
    setState(() => _saving = true);
    try {
      final nextText = _editorCtrl.text;
      await widget.saveText(nextText);
      if (!mounted) return;
      setState(() {
        _originalText = nextText;
        _saving = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            s.isEn
                ? 'Saved ${widget.entry.name} to device'
                : '已保存 ${widget.entry.name} 到手机',
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(s.isEn ? 'Save failed: $e' : '保存失败：$e'),
          duration: const Duration(seconds: 4),
        ),
      );
    }
  }

  void _formatJson() {
    final s = AppStrings.of(context);
    try {
      final parsed = jsonDecode(_editorCtrl.text);
      final pretty = const JsonEncoder.withIndent('  ').convert(parsed);
      setState(() {
        _languageId = 'json';
        _editorCtrl.updateConfig(languageId: 'json');
        _editorCtrl.text = pretty;
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(s.isEn ? 'Invalid JSON: $e' : 'JSON 格式无效：$e'),
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  Future<void> _requestClose() async {
    if (!_isDirty) {
      if (mounted) Navigator.of(context).pop();
      return;
    }
    final s = AppStrings.of(context);
    final discard = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.isEn ? 'Unsaved Changes' : '有未保存的修改'),
        content: Text(
          s.isEn
              ? 'Discard your edits to "${widget.entry.name}"?'
              : '确定放弃对 "${widget.entry.name}" 的修改吗？',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(s.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(s.isEn ? 'Discard' : '放弃修改'),
          ),
        ],
      ),
    );
    if (discard == true && mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final highlighter = CodeSyntaxHighlighter.instance;
    _editorCtrl.updateConfig(
      languageId: _languageId,
      isDark: isDark,
      notify: false,
    );

    final text = _editorCtrl.text;
    final lineCount = text.isEmpty ? 1 : '\n'.allMatches(text).length + 1;
    final byteCount = utf8.encode(text).length;
    final codeStyle = AppTypography.mono(
      context,
      fontSize: 12.5,
      height: 1.5,
    );
    final editorBg = highlighter.editorBackground(isDark: isDark, cs: cs);
    final gutterBg = highlighter.gutterBackground(isDark: isDark, cs: cs);
    final gutterDigits = lineCount.toString().length.clamp(2, 6);

    return PopScope(
      canPop: !_isDirty && !_saving,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_saving) {
          unawaited(_requestClose());
        }
      },
      child: CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.keyS, control: true): () =>
            unawaited(_save()),
        const SingleActivator(LogicalKeyboardKey.keyS, meta: true): () =>
            unawaited(_save()),
      },
      child: Focus(
        autofocus: true,
        child: AlertDialog(
          titlePadding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
          contentPadding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
          title: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: const Color(0xFF0EA5E9).withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  _editing
                      ? Icons.edit_note_rounded
                      : Icons.description_outlined,
                  size: 20,
                  color: const Color(0xFF0284C7),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            widget.entry.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        if (widget.isRunAs) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: cs.secondaryContainer,
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Text(
                              'run-as',
                              style: AppTypography.mono(
                                context,
                                fontSize: 10.5,
                                color: cs.onSecondaryContainer,
                              ),
                            ),
                          ),
                        ],
                        if (_isDirty) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: cs.tertiaryContainer,
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Text(
                              s.isEn ? 'Modified' : '未保存',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: cs.onTertiaryContainer,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${widget.entry.fullPath}  ·  $lineCount ${s.isEn ? "lines" : "行"} · ${_fmtBytes(byteCount)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.mono(
                        context,
                        fontSize: 11,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (!_loading && _error == null && !_looksBinary) ...[
                const SizedBox(width: 8),
                // Syntax language selector pill
                PopupMenuButton<String>(
                  tooltip: s.isEn ? 'Syntax highlighting' : '切换语法高亮语言',
                  initialValue: _languageId,
                  onSelected: (lang) {
                    setState(() {
                      _languageId = lang;
                      _editorCtrl.updateConfig(languageId: lang);
                    });
                  },
                  itemBuilder: (_) => [
                    for (final opt in kSelectableSyntaxLanguages)
                      PopupMenuItem<String>(
                        value: opt.id,
                        child: Row(
                          children: [
                            SizedBox(
                              width: 18,
                              child: _languageId == opt.id
                                  ? Icon(
                                      Icons.check_rounded,
                                      size: 15,
                                      color: cs.primary,
                                    )
                                  : null,
                            ),
                            const SizedBox(width: 4),
                            Text(opt.label),
                          ],
                        ),
                      ),
                  ],
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: cs.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: cs.outlineVariant.withValues(alpha: 0.6),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.code_rounded,
                          size: 14,
                          color: cs.primary,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          highlighter.displayNameFor(_languageId),
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: cs.onSurface,
                          ),
                        ),
                        const SizedBox(width: 2),
                        Icon(
                          Icons.arrow_drop_down_rounded,
                          size: 16,
                          color: cs.onSurfaceVariant,
                        ),
                      ],
                    ),
                  ),
                ),
                if (!_editing) ...[
                  const SizedBox(width: 4),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: _wordWrap
                        ? (s.isEn ? 'Disable word wrap' : '关闭自动换行（显示行号）')
                        : (s.isEn ? 'Enable word wrap' : '开启自动换行'),
                    onPressed: () => setState(() => _wordWrap = !_wordWrap),
                    icon: Icon(
                      Icons.wrap_text_rounded,
                      size: 17,
                      color: _wordWrap ? cs.primary : cs.onSurfaceVariant,
                    ),
                  ),
                ],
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
                      icon: const Icon(Icons.visibility_outlined, size: 15),
                      label: Text(s.isEn ? 'View' : '预览'),
                    ),
                    ButtonSegment<bool>(
                      value: true,
                      icon: const Icon(Icons.edit_outlined, size: 15),
                      label: Text(s.isEn ? 'Edit' : '编辑'),
                    ),
                  ],
                  selected: <bool>{_editing},
                  onSelectionChanged: (sel) {
                    if (sel.isEmpty) return;
                    setState(() => _editing = sel.first);
                  },
                ),
              ],
            ],
          ),
          content: SizedBox(
            width: 820,
            height: 520,
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(
                        child: Text(
                          _error!,
                          style: TextStyle(color: cs.error),
                        ),
                      )
                    : Column(
                        children: [
                          if (_looksBinary)
                            Container(
                              width: double.infinity,
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: cs.secondaryContainer,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                s.isEn
                                    ? 'Binary bytes detected — editing is disabled to prevent file corruption.'
                                    : '检测到二进制字节内容，已自动锁定为只读预览以防损坏文件。',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: cs.onSecondaryContainer,
                                ),
                              ),
                            ),
                          if (!_looksBinary &&
                              _exceedsHighlightLimit &&
                              _languageId != 'plaintext')
                            Container(
                              width: double.infinity,
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: cs.surfaceContainerHigh,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                s.isEn
                                    ? 'Large file (>260 KB): syntax coloring paused to keep scrolling & editing at 60fps.'
                                    : '文件较大（>260 KB），已自动切换极速纯文本渲染以保持流畅滚动与编辑。',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: cs.onSurfaceVariant,
                                ),
                              ),
                            ),
                          Expanded(
                            child: Container(
                              width: double.infinity,
                              decoration: BoxDecoration(
                                color: editorBg,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: _editing
                                      ? cs.primary.withValues(alpha: 0.7)
                                      : cs.outlineVariant
                                          .withValues(alpha: 0.6),
                                  width: _editing ? 1.4 : 1,
                                ),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: _editing
                                  ? TextField(
                                      controller: _editorCtrl,
                                      maxLines: null,
                                      expands: true,
                                      keyboardType: TextInputType.multiline,
                                      textAlignVertical: TextAlignVertical.top,
                                      style: codeStyle,
                                      decoration: const InputDecoration(
                                        border: InputBorder.none,
                                        contentPadding: EdgeInsets.all(14),
                                      ),
                                      onChanged: (_) => setState(() {}),
                                    )
                                  : _buildSyntaxReadOnlyView(
                                      code: text,
                                      lineCount: lineCount,
                                      gutterDigits: gutterDigits,
                                      codeStyle: codeStyle,
                                      gutterBg: gutterBg,
                                      cs: cs,
                                      isDark: isDark,
                                    ),
                            ),
                          ),
                        ],
                      ),
          ),
          actions: [
            if (!_loading && _error == null && !_looksBinary && _isJsonLike)
              TextButton.icon(
                onPressed: _formatJson,
                icon: const Icon(Icons.auto_fix_high_rounded, size: 16),
                label: Text(s.isEn ? 'Format JSON' : '格式化 JSON'),
              ),
            if (_isDirty)
              TextButton.icon(
                onPressed: _saving
                    ? null
                    : () => setState(() => _editorCtrl.text = _originalText),
                icon: const Icon(Icons.undo_rounded, size: 16),
                label: Text(s.isEn ? 'Revert' : '还原'),
              ),
            if (!_loading && _error == null)
              FilledButton.tonalIcon(
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: _editorCtrl.text));
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(s.isEn ? 'Content copied' : '内容已复制'),
                      duration: const Duration(seconds: 2),
                    ),
                  );
                },
                icon: const Icon(Icons.copy_rounded, size: 16),
                label: Text(s.isEn ? 'Copy' : '复制'),
              ),
            FilledButton.tonalIcon(
              onPressed: widget.onDownload,
              icon: const Icon(Icons.download_rounded, size: 16),
              label: Text(s.isEn ? 'Download' : '下载'),
            ),
            if (_editing && !_looksBinary)
              FilledButton.icon(
                onPressed: (_saving || !_isDirty) ? null : _save,
                icon: _saving
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save_rounded, size: 16),
                label: Text(
                  s.isEn ? 'Save (Ctrl+S)' : '保存到手机 (Ctrl+S)',
                ),
              ),
            TextButton(
              onPressed: _saving ? null : _requestClose,
              child: Text(s.close),
            ),
          ],
        ),
      ),
      ),
    );
  }

  Widget _buildSyntaxReadOnlyView({
    required String code,
    required int lineCount,
    required int gutterDigits,
    required TextStyle codeStyle,
    required Color gutterBg,
    required ColorScheme cs,
    required bool isDark,
  }) {
    final span = CodeSyntaxHighlighter.instance.buildHighlightedSpan(
      code: code,
      languageId: _languageId,
      baseStyle: codeStyle,
      isDark: isDark,
    );

    if (_wordWrap) {
      return SingleChildScrollView(
        padding: const EdgeInsets.all(14),
        child: SelectableText.rich(span),
      );
    }

    final gutterText = List<String>.generate(
      lineCount,
      (i) => (i + 1).toString(),
      growable: false,
    ).join('\n');
    final gutterWidth = (gutterDigits * 8.5 + 22).clamp(38.0, 76.0);

    return LayoutBuilder(
      builder: (context, viewport) {
        return SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: viewport.maxHeight),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: gutterWidth,
                  constraints: BoxConstraints(minHeight: viewport.maxHeight),
                  padding: const EdgeInsets.fromLTRB(8, 14, 10, 14),
                  decoration: BoxDecoration(
                    color: gutterBg,
                    border: Border(
                      right: BorderSide(
                        color: cs.outlineVariant.withValues(alpha: 0.4),
                      ),
                    ),
                  ),
                  child: Text(
                    gutterText,
                    textAlign: TextAlign.right,
                    style: codeStyle.copyWith(
                      color: cs.onSurfaceVariant.withValues(alpha: 0.65),
                      fontFeatures: const <FontFeature>[
                        FontFeature.tabularFigures(),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.all(14),
                    child: SelectableText.rich(span),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Material Design 3 remote image previewer with gallery prev/next navigation,
/// InteractiveViewer zoom, local cache, and one-click system viewer fallback
/// (handles HEIC/HEIF/AVIF/SVG/large photos seamlessly).
class RemoteImagePreviewDialog extends StatefulWidget {
  const RemoteImagePreviewDialog({
    super.key,
    required this.galleryEntries,
    required this.initialIndex,
    required this.fetchToLocalCache,
    required this.onDownload,
  });

  final List<AdbSyncEntry> galleryEntries;
  final int initialIndex;
  final Future<String> Function(
    AdbSyncEntry entry,
    void Function(int sent, int total) onProgress,
    AdbSyncCancelToken cancelToken,
  ) fetchToLocalCache;
  final ValueChanged<AdbSyncEntry> onDownload;

  @override
  State<RemoteImagePreviewDialog> createState() =>
      _RemoteImagePreviewDialogState();
}

class _RemoteImagePreviewDialogState extends State<RemoteImagePreviewDialog> {
  late int _index;
  String? _localPath;
  bool _loading = true;
  int _rxBytes = 0;
  int _totalBytes = 0;
  String? _error;
  bool _decodeFailed = false;
  AdbSyncCancelToken? _cancelToken;

  AdbSyncEntry get _entry => widget.galleryEntries[_index];

  bool get _isNativelyDecodableExt {
    final ext = p.extension(_entry.name).toLowerCase();
    return ext == '.png' ||
        ext == '.jpg' ||
        ext == '.jpeg' ||
        ext == '.webp' ||
        ext == '.gif' ||
        ext == '.bmp';
  }

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex.clamp(0, widget.galleryEntries.length - 1);
    unawaited(_loadCurrent());
  }

  @override
  void dispose() {
    _cancelToken?.cancel();
    super.dispose();
  }

  Future<void> _loadCurrent() async {
    _cancelToken?.cancel();
    final token = AdbSyncCancelToken();
    _cancelToken = token;
    final target = _entry;
    setState(() {
      _loading = true;
      _localPath = null;
      _error = null;
      _decodeFailed = false;
      _rxBytes = 0;
      _totalBytes = target.size;
    });

    try {
      final path = await widget.fetchToLocalCache(
        target,
        (rx, total) {
          if (!mounted || token.isCancelled) return;
          setState(() {
            _rxBytes = rx;
            _totalBytes = total > 0 ? total : target.size;
          });
        },
        token,
      );
      if (!mounted || token.isCancelled) return;
      setState(() {
        _localPath = path;
        _loading = false;
      });
    } on AdbSyncCancelledException {
      // Switching to another photo or closing dialog.
    } catch (e) {
      if (!mounted || token.isCancelled) return;
      setState(() {
        _loading = false;
        _error = e.toString();
      });
    }
  }

  void _step(int delta) {
    final next = _index + delta;
    if (next < 0 || next >= widget.galleryEntries.length) return;
    setState(() => _index = next);
    unawaited(_loadCurrent());
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final cs = Theme.of(context).colorScheme;
    final hasMultiple = widget.galleryEntries.length > 1;
    final fraction =
        _totalBytes > 0 ? (_rxBytes / _totalBytes).clamp(0.0, 1.0) : null;

    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.arrowLeft): () => _step(-1),
        const SingleActivator(LogicalKeyboardKey.arrowRight): () => _step(1),
      },
      child: Focus(
        autofocus: true,
        child: AlertDialog(
          titlePadding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
          contentPadding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
          title: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: const Color(0xFFF43F5E).withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.image_outlined,
                  size: 20,
                  color: Color(0xFFE11D48),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _entry.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      '${_fmtBytes(_entry.size)}  ·  ${_entry.fullPath}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.mono(
                        context,
                        fontSize: 11,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (hasMultiple) ...[
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: cs.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${_index + 1} / ${widget.galleryEntries.length}',
                    style: AppTypography.mono(context, fontSize: 11.5),
                  ),
                ),
              ],
            ],
          ),
          content: SizedBox(
            width: 740,
            height: 480,
            child: Stack(
              children: [
                Positioned.fill(
                  child: Container(
                    decoration: BoxDecoration(
                      color: cs.surfaceContainerLowest,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: _error != null
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(20),
                              child: Text(
                                _error!,
                                style: TextStyle(color: cs.error),
                              ),
                            ),
                          )
                        : _loading || _localPath == null
                            ? Center(
                                child: SizedBox(
                                  width: 280,
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const CircularProgressIndicator(),
                                      const SizedBox(height: 14),
                                      Text(
                                        s.isEn
                                            ? 'Loading image (${_fmtBytes(_rxBytes)} / ${_fmtBytes(_totalBytes)})...'
                                            : '正在拉取原图（${_fmtBytes(_rxBytes)} / ${_fmtBytes(_totalBytes)}）...',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: cs.onSurfaceVariant,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(99),
                                        child: LinearProgressIndicator(
                                          value: fraction,
                                          minHeight: 4,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              )
                            : (!_isNativelyDecodableExt || _decodeFailed)
                                ? _buildSystemFallback(s, cs)
                                : InteractiveViewer(
                                    minScale: 0.35,
                                    maxScale: 6.0,
                                    child: Center(
                                      child: Image.file(
                                        File(_localPath!),
                                        key: ValueKey(_localPath),
                                        fit: BoxFit.contain,
                                        errorBuilder: (_, _, _) {
                                          WidgetsBinding.instance
                                              .addPostFrameCallback((_) {
                                            if (mounted && !_decodeFailed) {
                                              setState(
                                                () => _decodeFailed = true,
                                              );
                                            }
                                          });
                                          return _buildSystemFallback(s, cs);
                                        },
                                      ),
                                    ),
                                  ),
                  ),
                ),
                if (hasMultiple && _index > 0)
                  Positioned(
                    left: 10,
                    top: 0,
                    bottom: 0,
                    child: Center(
                      child: IconButton.filledTonal(
                        tooltip: s.isEn ? 'Previous (←)' : '上一张 (←)',
                        onPressed: () => _step(-1),
                        icon: const Icon(Icons.chevron_left_rounded),
                      ),
                    ),
                  ),
                if (hasMultiple && _index < widget.galleryEntries.length - 1)
                  Positioned(
                    right: 10,
                    top: 0,
                    bottom: 0,
                    child: Center(
                      child: IconButton.filledTonal(
                        tooltip: s.isEn ? 'Next (→)' : '下一张 (→)',
                        onPressed: () => _step(1),
                        icon: const Icon(Icons.chevron_right_rounded),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          actions: [
            if (_localPath != null)
              FilledButton.tonalIcon(
                onPressed: () =>
                    unawaited(openLocalFileWithSystemApp(_localPath!)),
                icon: const Icon(Icons.open_in_new_rounded, size: 16),
                label: Text(s.isEn ? 'Open in System App' : '用系统应用打开'),
              ),
            FilledButton.tonalIcon(
              onPressed: () {
                Navigator.of(context).pop();
                widget.onDownload(_entry);
              },
              icon: const Icon(Icons.download_rounded, size: 16),
              label: Text(s.isEn ? 'Download' : '下载'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(s.close),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSystemFallback(AppStrings s, ColorScheme cs) {
    final ext = p.extension(_entry.name).toUpperCase();
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: cs.secondaryContainer,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Icon(
                Icons.photo_filter_outlined,
                size: 30,
                color: cs.onSecondaryContainer,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              s.isEn
                  ? '$ext image cached locally'
                  : '$ext 格式图片已缓存到本地',
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              s.isEn
                  ? 'Built-in renderer does not decode $ext directly. Open it cleanly with your system image viewer.'
                  : '内置渲染器暂不直接解码 $ext，可直接调用系统默认看图器无损查看。',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12.5, color: cs.onSurfaceVariant),
            ),
            const SizedBox(height: 16),
            if (_localPath != null)
              FilledButton.icon(
                onPressed: () =>
                    unawaited(openLocalFileWithSystemApp(_localPath!)),
                icon: const Icon(Icons.open_in_new_rounded, size: 17),
                label: Text(s.isEn ? 'Open with System Viewer' : '用系统看图器打开'),
              ),
          ],
        ),
      ),
    );
  }
}

/// Material Design 3 remote video previewer that streams the video via high-speed
/// ADB `sync:` into a reusable local cache and launches the OS default player
/// (full hardware-accelerated 4K / H.265 / AV1 playback with zero extra DLLs).
class RemoteVideoPreviewDialog extends StatefulWidget {
  const RemoteVideoPreviewDialog({
    super.key,
    required this.entry,
    required this.fetchToLocalCache,
    required this.onDownload,
  });

  final AdbSyncEntry entry;
  final Future<String> Function(
    AdbSyncEntry entry,
    void Function(int sent, int total) onProgress,
    AdbSyncCancelToken cancelToken,
  ) fetchToLocalCache;
  final VoidCallback onDownload;

  @override
  State<RemoteVideoPreviewDialog> createState() =>
      _RemoteVideoPreviewDialogState();
}

class _RemoteVideoPreviewDialogState extends State<RemoteVideoPreviewDialog> {
  final AdbSyncCancelToken _cancelToken = AdbSyncCancelToken();
  final Stopwatch _sw = Stopwatch();

  String? _localPath;
  bool _loading = true;
  int _rxBytes = 0;
  int _totalBytes = 0;
  double _bytesPerSec = 0;
  String? _error;

  @override
  void initState() {
    super.initState();
    _totalBytes = widget.entry.size;
    unawaited(_loadAndPlay());
  }

  @override
  void dispose() {
    _cancelToken.cancel();
    super.dispose();
  }

  Future<void> _loadAndPlay() async {
    _sw.start();
    var lastUiMs = 0;
    try {
      final path = await widget.fetchToLocalCache(
        widget.entry,
        (rx, total) {
          if (!mounted || _cancelToken.isCancelled) return;
          final now = DateTime.now().millisecondsSinceEpoch;
          if (now - lastUiMs < 80 && rx < total) return;
          lastUiMs = now;
          final sec = _sw.elapsedMilliseconds / 1000.0;
          setState(() {
            _rxBytes = rx;
            _totalBytes = total > 0 ? total : widget.entry.size;
            _bytesPerSec = sec > 0.1 ? rx / sec : 0;
          });
        },
        _cancelToken,
      );
      if (!mounted || _cancelToken.isCancelled) return;
      setState(() {
        _localPath = path;
        _loading = false;
      });
      await openLocalFileWithSystemApp(path);
    } on AdbSyncCancelledException {
      // Closed by user.
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final cs = Theme.of(context).colorScheme;
    final fraction =
        _totalBytes > 0 ? (_rxBytes / _totalBytes).clamp(0.0, 1.0) : null;

    return AlertDialog(
      title: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: const Color(0xFF8B5CF6).withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.movie_outlined,
              size: 20,
              color: Color(0xFF7C3AED),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  widget.entry.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  '${_fmtBytes(widget.entry.size)}  ·  ${widget.entry.fullPath}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.mono(
                    context,
                    fontSize: 11,
                    color: cs.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 460,
        child: _error != null
            ? Text(_error!, style: TextStyle(color: cs.error))
            : _loading
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.isEn
                            ? 'Caching video for playback...'
                            : '正在高速缓冲视频以调用系统播放器...',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(99),
                        child: LinearProgressIndicator(
                          value: fraction,
                          minHeight: 6,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${_fmtBytes(_rxBytes)} / ${_fmtBytes(_totalBytes)}'
                        '${fraction != null ? " · ${(fraction * 100).round()}%" : ""}'
                        '${_bytesPerSec >= 1024 ? " · ${_fmtSpeed(_bytesPerSec)}" : ""}',
                        style: AppTypography.mono(
                          context,
                          fontSize: 11.5,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ],
                  )
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          color: cs.primaryContainer,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.play_arrow_rounded,
                          size: 32,
                          color: cs.onPrimaryContainer,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        s.isEn
                            ? 'Opened in your system video player'
                            : '已调用系统默认播放器打开视频',
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        s.isEn
                            ? 'Cached locally so reopening this video is instant.'
                            : '已缓存到本地临时目录，再次点击可 0 秒直接播放。',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
      ),
      actions: [
        if (_localPath != null) ...[
          FilledButton.icon(
            onPressed: () =>
                unawaited(openLocalFileWithSystemApp(_localPath!)),
            icon: const Icon(Icons.play_arrow_rounded, size: 17),
            label: Text(s.isEn ? 'Play Again' : '再次播放'),
          ),
          FilledButton.tonalIcon(
            onPressed: () =>
                unawaited(revealLocalFileInExplorer(_localPath!)),
            icon: const Icon(Icons.folder_open_rounded, size: 16),
            label: Text(s.isEn ? 'Show Cache' : '定位缓存'),
          ),
        ],
        FilledButton.tonalIcon(
          onPressed: () {
            Navigator.of(context).pop();
            widget.onDownload();
          },
          icon: const Icon(Icons.download_rounded, size: 16),
          label: Text(s.isEn ? 'Save As...' : '另存为'),
        ),
        TextButton(
          onPressed: () {
            _cancelToken.cancel();
            Navigator.of(context).pop();
          },
          child: Text(_loading ? s.cancel : s.close),
        ),
      ],
    );
  }
}
