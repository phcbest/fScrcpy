import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:re_highlight/languages/all.dart';
import 'package:re_highlight/re_highlight.dart';
import 'package:re_highlight/styles/atom-one-dark.dart';
import 'package:re_highlight/styles/atom-one-light.dart';

/// Supported language option shown in the editor syntax dropdown.
class SyntaxLanguageOption {
  const SyntaxLanguageOption({
    required this.id,
    required this.label,
  });

  final String id;
  final String label;
}

/// Curated list of popular languages for manual override in the editor toolbar.
const List<SyntaxLanguageOption> kSelectableSyntaxLanguages =
    <SyntaxLanguageOption>[
  SyntaxLanguageOption(id: 'plaintext', label: 'Plain Text'),
  SyntaxLanguageOption(id: 'json', label: 'JSON'),
  SyntaxLanguageOption(id: 'xml', label: 'XML / HTML'),
  SyntaxLanguageOption(id: 'yaml', label: 'YAML'),
  SyntaxLanguageOption(id: 'kotlin', label: 'Kotlin'),
  SyntaxLanguageOption(id: 'java', label: 'Java'),
  SyntaxLanguageOption(id: 'dart', label: 'Dart'),
  SyntaxLanguageOption(id: 'python', label: 'Python'),
  SyntaxLanguageOption(id: 'javascript', label: 'JavaScript'),
  SyntaxLanguageOption(id: 'typescript', label: 'TypeScript'),
  SyntaxLanguageOption(id: 'cpp', label: 'C / C++'),
  SyntaxLanguageOption(id: 'go', label: 'Go'),
  SyntaxLanguageOption(id: 'rust', label: 'Rust'),
  SyntaxLanguageOption(id: 'swift', label: 'Swift'),
  SyntaxLanguageOption(id: 'csharp', label: 'C#'),
  SyntaxLanguageOption(id: 'sql', label: 'SQL'),
  SyntaxLanguageOption(id: 'bash', label: 'Shell / Bash'),
  SyntaxLanguageOption(id: 'powershell', label: 'PowerShell'),
  SyntaxLanguageOption(id: 'gradle', label: 'Gradle / Groovy'),
  SyntaxLanguageOption(id: 'properties', label: 'Properties / .prop'),
  SyntaxLanguageOption(id: 'ini', label: 'INI / TOML / Env'),
  SyntaxLanguageOption(id: 'markdown', label: 'Markdown'),
  SyntaxLanguageOption(id: 'css', label: 'CSS / SCSS'),
  SyntaxLanguageOption(id: 'protobuf', label: 'Protobuf'),
  SyntaxLanguageOption(id: 'cmake', label: 'CMake'),
  SyntaxLanguageOption(id: 'diff', label: 'Diff / Patch'),
  SyntaxLanguageOption(id: 'accesslog', label: 'Log'),
];

/// Pure-Dart multi-language syntax highlighter backed by `re_highlight`
/// (highlight.js 190+ languages) with light/dark Atom One themes.
class CodeSyntaxHighlighter {
  CodeSyntaxHighlighter._();

  static final CodeSyntaxHighlighter instance = CodeSyntaxHighlighter._();

  /// Maximum text length to syntax-highlight in real time to guarantee 60fps.
  static const int maxRealtimeHighlightChars = 260000;

  Highlight? _engine;
  Map<String, TextStyle>? _darkTheme;
  Map<String, TextStyle>? _lightTheme;

  Highlight get _highlight {
    final existing = _engine;
    if (existing != null) return existing;
    final h = Highlight()..registerLanguages(builtinAllLanguages);
    _engine = h;
    return h;
  }

  /// Strips `'root'` backgroundColor so highlighted spans blend seamlessly into
  /// M3 surfaces and Flutter's `TextField` selection layer.
  static Map<String, TextStyle> _sanitizeTheme(Map<String, TextStyle> raw) {
    final copy = Map<String, TextStyle>.of(raw);
    final root = copy['root'];
    if (root != null) {
      copy['root'] = TextStyle(color: root.color);
    }
    return Map<String, TextStyle>.unmodifiable(copy);
  }

  Map<String, TextStyle> themeFor({required bool isDark}) {
    if (isDark) {
      return _darkTheme ??= _sanitizeTheme(atomOneDarkTheme);
    }
    return _lightTheme ??= _sanitizeTheme(atomOneLightTheme);
  }

  Color editorBackground({required bool isDark, required ColorScheme cs}) {
    return isDark ? const Color(0xFF1E222A) : const Color(0xFFFAFAFA);
  }

  Color gutterBackground({required bool isDark, required ColorScheme cs}) {
    return isDark ? const Color(0xFF181B22) : const Color(0xFFF1F3F6);
  }

  /// Resolves the best `re_highlight` language ID from [fileName] and optionally
  /// sniffs [contentSample] (e.g. JSON or XML inside `.txt` / `.log` / raw files).
  String detectLanguage(String fileName, {String? contentSample}) {
    final lowerName = p.basename(fileName).toLowerCase();
    final ext = p.extension(lowerName);

    // Special extensionless or well-known developer filenames
    switch (lowerName) {
      case 'dockerfile':
        return 'dockerfile';
      case 'makefile':
      case 'gnumakefile':
        return 'makefile';
      case 'cmakelists.txt':
        return 'cmake';
      case 'gradlew':
      case '.bashrc':
      case '.zshrc':
      case '.profile':
        return 'bash';
      case 'hosts':
      case '.gitignore':
      case '.gitattributes':
      case '.editorconfig':
      case '.npmrc':
        return 'ini';
    }

    final byExt = switch (ext) {
      '.json' || '.jsonc' || '.har' || '.arb' => 'json',
      '.xml' || '.xhtml' || '.html' || '.htm' || '.plist' || '.iml' || '.prefs' || '.svg' =>
        'xml',
      '.yaml' || '.yml' => 'yaml',
      '.kt' || '.kts' => 'kotlin',
      '.java' || '.aidl' => 'java',
      '.dart' => 'dart',
      '.py' => 'python',
      '.js' || '.mjs' || '.cjs' || '.jsx' => 'javascript',
      '.ts' || '.tsx' => 'typescript',
      '.css' => 'css',
      '.scss' => 'scss',
      '.less' => 'less',
      '.c' || '.h' => 'c',
      '.cpp' || '.cc' || '.cxx' || '.hpp' || '.hh' => 'cpp',
      '.m' || '.mm' => 'objectivec',
      '.go' => 'go',
      '.rs' => 'rust',
      '.swift' => 'swift',
      '.cs' => 'csharp',
      '.php' => 'php',
      '.rb' => 'ruby',
      '.lua' => 'lua',
      '.pl' => 'perl',
      '.r' => 'r',
      '.sql' => 'sql',
      '.sh' || '.bash' || '.zsh' || '.rc' => 'bash',
      '.bat' || '.cmd' => 'dos',
      '.ps1' => 'powershell',
      '.gradle' => 'gradle',
      '.groovy' => 'groovy',
      '.properties' || '.prop' => 'properties',
      '.ini' || '.cfg' || '.conf' || '.toml' || '.env' || '.pro' => 'ini',
      '.md' || '.markdown' => 'markdown',
      '.proto' => 'protobuf',
      '.cmake' => 'cmake',
      '.mk' => 'makefile',
      '.dockerfile' => 'dockerfile',
      '.diff' || '.patch' => 'diff',
      '.smali' => 'smali',
      '.vue' || '.svelte' => 'xml',
      _ => null,
    };

    if (byExt != null) {
      return _ensureRegistered(byExt);
    }

    // Content sniffing for .txt / .log / extensionless files
    if (contentSample != null && contentSample.isNotEmpty) {
      final probe = contentSample.length > 512
          ? contentSample.substring(0, 512).trimLeft()
          : contentSample.trimLeft();
      if (probe.startsWith('{') || probe.startsWith('[')) {
        if (probe.contains('"') && (probe.contains(':') || probe.startsWith('['))) {
          return 'json';
        }
      }
      if (probe.startsWith('<?xml') ||
          probe.startsWith('<!DOCTYPE') ||
          (probe.startsWith('<') && probe.contains('</'))) {
        return 'xml';
      }
      if (probe.startsWith('#!/')) {
        return 'bash';
      }
    }

    if (ext == '.log' || ext == '.trace' || ext == '.anr') {
      return _ensureRegistered('accesslog');
    }

    return 'plaintext';
  }

  String _ensureRegistered(String langId) {
    if (langId == 'plaintext') return 'plaintext';
    if (builtinAllLanguages.containsKey(langId)) return langId;
    return 'plaintext';
  }

  String displayNameFor(String langId) {
    for (final opt in kSelectableSyntaxLanguages) {
      if (opt.id == langId) return opt.label;
    }
    if (langId == 'plaintext') return 'Plain Text';
    return langId.toUpperCase();
  }

  /// Builds a highlighted [TextSpan] for [code]. Safely falls back to plain
  /// styled text when [languageId] is `'plaintext'`, code exceeds the realtime
  /// threshold, or an unexpected lexer error occurs.
  TextSpan buildHighlightedSpan({
    required String code,
    required String languageId,
    required TextStyle baseStyle,
    required bool isDark,
  }) {
    final theme = themeFor(isDark: isDark);
    final rootColor = theme['root']?.color;
    final effectiveBase = rootColor != null
        ? baseStyle.copyWith(color: rootColor)
        : baseStyle;

    if (code.isEmpty ||
        languageId == 'plaintext' ||
        code.length > maxRealtimeHighlightChars ||
        !builtinAllLanguages.containsKey(languageId)) {
      return TextSpan(text: code, style: effectiveBase);
    }

    try {
      final result = _highlight.highlight(
        code: code,
        language: languageId,
        ignoreIllegals: true,
      );
      final renderer = TextSpanRenderer(effectiveBase, theme);
      result.render(renderer);
      final span = renderer.span;
      if (span == null) {
        return TextSpan(text: code, style: effectiveBase);
      }
      // Guarantee exact character length preservation for TextField cursors.
      if (span.toPlainText().length != code.length) {
        return TextSpan(text: code, style: effectiveBase);
      }
      return TextSpan(style: effectiveBase, children: <InlineSpan>[span]);
    } catch (_) {
      return TextSpan(text: code, style: effectiveBase);
    }
  }
}

/// Drop-in [TextEditingController] that renders real-time syntax-highlighted
/// code inside Flutter's [TextField] with memoization and safe IME composing.
class SyntaxHighlightEditingController extends TextEditingController {
  SyntaxHighlightEditingController({
    super.text,
    String languageId = 'plaintext',
    bool isDark = true,
  })  : _languageId = languageId,
        _isDark = isDark;

  String _languageId;
  bool _isDark;

  String? _cachedText;
  String? _cachedLang;
  bool? _cachedDark;
  TextStyle? _cachedStyle;
  TextSpan? _cachedSpan;

  String get languageId => _languageId;
  bool get isDark => _isDark;

  void updateConfig({
    String? languageId,
    bool? isDark,
    bool notify = true,
  }) {
    final nextLang = languageId ?? _languageId;
    final nextDark = isDark ?? _isDark;
    if (nextLang == _languageId && nextDark == _isDark) return;
    _languageId = nextLang;
    _isDark = nextDark;
    _invalidateCache();
    if (notify) {
      notifyListeners();
    }
  }

  void _invalidateCache() {
    _cachedText = null;
    _cachedSpan = null;
  }

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    // Preserve native IME composition underline while user is typing CJK text.
    if (withComposing &&
        value.composing.isValid &&
        !value.composing.isCollapsed) {
      return super.buildTextSpan(
        context: context,
        style: style,
        withComposing: withComposing,
      );
    }

    final base = style ?? const TextStyle();
    if (_cachedSpan != null &&
        _cachedText == text &&
        _cachedLang == _languageId &&
        _cachedDark == _isDark &&
        _cachedStyle == base) {
      return _cachedSpan!;
    }

    final span = CodeSyntaxHighlighter.instance.buildHighlightedSpan(
      code: text,
      languageId: _languageId,
      baseStyle: base,
      isDark: _isDark,
    );
    _cachedText = text;
    _cachedLang = _languageId;
    _cachedDark = _isDark;
    _cachedStyle = base;
    _cachedSpan = span;
    return span;
  }
}
