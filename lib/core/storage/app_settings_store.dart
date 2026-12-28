import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;

import '../adb/device_shortcuts_service.dart';
import '../ios/ios_mirror_config.dart';
import '../scrcpy/scrcpy_launch_config.dart';
import 'app_data_paths.dart';

/// Behavior when the user clicks the main window close button.
enum WindowCloseBehavior {
  ask,
  minimize,
  exit;

  static WindowCloseBehavior parse(String? raw) {
    return values.where((v) => v.name == raw).firstOrNull ??
        WindowCloseBehavior.ask;
  }
}

/// Preferred UI language (`system` follows OS locale with English fallback).
enum AppLanguage {
  system,
  en,
  zh,
  zhHant,
  ja,
  ko,
  es;

  Locale? toLocale() => switch (this) {
        AppLanguage.system => null,
        AppLanguage.en => const Locale('en'),
        AppLanguage.zh => const Locale('zh'),
        AppLanguage.zhHant => const Locale.fromSubtags(
            languageCode: 'zh',
            scriptCode: 'Hant',
          ),
        AppLanguage.ja => const Locale('ja'),
        AppLanguage.ko => const Locale('ko'),
        AppLanguage.es => const Locale('es'),
      };

  /// Native endonym label shown in the language selector so any user can
  /// recognize their language immediately regardless of current UI locale.
  String get nativeLabel => switch (this) {
        AppLanguage.system => 'System',
        AppLanguage.en => 'English',
        AppLanguage.zh => '简体中文',
        AppLanguage.zhHant => '繁體中文',
        AppLanguage.ja => '日本語',
        AppLanguage.ko => '한국어',
        AppLanguage.es => 'Español',
      };

  static AppLanguage parse(String? raw) {
    if (raw == 'zh_Hant' || raw == 'zh-Hant' || raw == 'zh_TW' || raw == 'zh_HK') {
      return AppLanguage.zhHant;
    }
    return values.where((v) => v.name == raw).firstOrNull ?? AppLanguage.system;
  }
}

/// Curated desktop accent color schemes for real-time theming.
enum AppAccentColor {
  cobalt(Color(0xFF2563EB), '钴蓝', 'Cobalt Blue'),
  emerald(Color(0xFF10B981), '翡翠绿', 'Emerald'),
  indigo(Color(0xFF6366F1), '靛青紫', 'Indigo'),
  cyan(Color(0xFF0891B2), '极光青', 'Cyan'),
  amber(Color(0xFFD97706), '琥珀橙', 'Amber'),
  rose(Color(0xFFE11D48), '玫瑰红', 'Rose'),
  slate(Color(0xFF475569), '石墨灰', 'Slate');

  const AppAccentColor(this.color, this.zhName, this.enName);

  final Color color;
  final String zhName;
  final String enName;

  static AppAccentColor parse(String? raw) {
    return values.where((v) => v.name == raw).firstOrNull ??
        AppAccentColor.cobalt;
  }
}

/// Remembered mirroring window geometry stored independently per device UID so
/// sharing a global mirroring profile never causes multi-device windows to clash.
class DeviceWindowBounds {
  const DeviceWindowBounds({
    this.x,
    this.y,
    required this.width,
    required this.height,
  });

  final int? x;
  final int? y;
  final int width;
  final int height;

  bool get isValid => width >= 180 && height >= 180;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'x': x,
        'y': y,
        'width': width,
        'height': height,
      };

  static DeviceWindowBounds? fromJson(Map<String, dynamic> json) {
    int? asInt(Object? raw) => raw is int ? raw : null;
    final w = asInt(json['width']);
    final h = asInt(json['height']);
    if (w == null || h == null || w < 180 || h < 180) {
      return null;
    }
    return DeviceWindowBounds(
      x: asInt(json['x']),
      y: asInt(json['y']),
      width: w,
      height: h,
    );
  }
}

/// Persisted application configuration, runtime update preferences,
/// appearance settings, device aliases, global scrcpy launch profile,
/// and per-device window geometry.
class AppSettings {
  static const int currentMirrorConfigSchemaVersion = 2;

  const AppSettings({
    this.customAdbPath,
    this.customScrcpyPath,
    this.adbServerHost,
    this.adbServerPort,
    this.autoFallbackAdbPort = true,
    this.autoCheckAppUpdates = true,
    this.includePrereleaseUpdates = false,
    this.runtimeMirrorPrefix,
    this.runtimeCustomManifestUrl,
    this.captureSaveDir,
    this.copyScreenshotToClipboard = true,
    this.recordWithAudio = true,
    this.recordFormat = 'mp4',
    this.crashTimeMachineEnabled = true,
    this.crashTimeMachineForegroundOnly = true,
    this.mouseBindPreset = ScrcpyMouseBindPreset.standard,
    this.hasSeenMirrorGuide = false,
    this.hasSeenFilesGuide = false,
    this.autoReconnectMirror = false,
    this.autoClearProxyOnExit = true,
    this.appsGridView = false,
    this.filesGridView = false,
    this.filesRailWidth = 64.0,
    this.logcatMaxLines = 50000,
    this.logcatSoftWrap = true,
    this.shellSnippets = const [],
    this.quickTextSnippets = const [],
    this.recentDeepLinks = const [],
    this.deviceAliases = const {},
    this.globalMirrorConfig = const ScrcpyLaunchConfig(),
    this.iosMirrorConfig = const IosAirPlayConfig(),
    this.deviceWindowBounds = const {},
    this.themeMode = ThemeMode.system,
    this.accentColor = AppAccentColor.cobalt,
    this.language = AppLanguage.system,
    this.closeBehavior = WindowCloseBehavior.ask,
  });

  final String? customAdbPath;
  final String? customScrcpyPath;
  final String? adbServerHost;
  final int? adbServerPort;
  final bool autoFallbackAdbPort;
  final bool autoCheckAppUpdates;
  final bool includePrereleaseUpdates;
  final String? runtimeMirrorPrefix;
  final String? runtimeCustomManifestUrl;
  final String? captureSaveDir;
  final bool copyScreenshotToClipboard;
  final bool recordWithAudio;
  final String recordFormat;
  final bool crashTimeMachineEnabled;
  final bool crashTimeMachineForegroundOnly;
  final ScrcpyMouseBindPreset mouseBindPreset;
  final bool hasSeenMirrorGuide;
  final bool hasSeenFilesGuide;
  final bool autoReconnectMirror;
  final bool autoClearProxyOnExit;
  final bool appsGridView;
  final bool filesGridView;
  final double filesRailWidth;
  final int logcatMaxLines;
  final bool logcatSoftWrap;
  final List<ShellSnippet> shellSnippets;
  final List<QuickTextSnippet> quickTextSnippets;
  final List<String> recentDeepLinks;
  final Map<String, String> deviceAliases;
  final ScrcpyLaunchConfig globalMirrorConfig;
  final IosAirPlayConfig iosMirrorConfig;
  final Map<String, DeviceWindowBounds> deviceWindowBounds;
  final ThemeMode themeMode;
  final AppAccentColor accentColor;
  final AppLanguage language;
  final WindowCloseBehavior closeBehavior;

  /// Resolves the effective mirroring config for [deviceUid]:
  /// the shared [globalMirrorConfig] merged with that device's independently
  /// remembered window geometry.
  ScrcpyLaunchConfig mirrorConfigFor(String deviceUid) {
    final base = globalMirrorConfig.withoutWindowBounds();
    final bounds = deviceWindowBounds[deviceUid];
    if (bounds != null && bounds.isValid) {
      return base.copyWith(
        savedWindowX: bounds.x,
        savedWindowY: bounds.y,
        savedWindowWidth: bounds.width,
        savedWindowHeight: bounds.height,
      );
    }
    return base;
  }

  AppSettings copyWith({
    String? customAdbPath,
    bool clearCustomAdbPath = false,
    String? customScrcpyPath,
    bool clearCustomScrcpyPath = false,
    String? adbServerHost,
    bool clearAdbServerHost = false,
    int? adbServerPort,
    bool clearAdbServerPort = false,
    bool? autoFallbackAdbPort,
    bool? autoCheckAppUpdates,
    bool? includePrereleaseUpdates,
    String? runtimeMirrorPrefix,
    bool clearRuntimeMirrorPrefix = false,
    String? runtimeCustomManifestUrl,
    bool clearRuntimeCustomManifestUrl = false,
    String? captureSaveDir,
    bool clearCaptureSaveDir = false,
    bool? copyScreenshotToClipboard,
    bool? recordWithAudio,
    String? recordFormat,
    bool? crashTimeMachineEnabled,
    bool? crashTimeMachineForegroundOnly,
    ScrcpyMouseBindPreset? mouseBindPreset,
    bool? hasSeenMirrorGuide,
    bool? hasSeenFilesGuide,
    bool? autoReconnectMirror,
    bool? autoClearProxyOnExit,
    bool? appsGridView,
    bool? filesGridView,
    double? filesRailWidth,
    int? logcatMaxLines,
    bool? logcatSoftWrap,
    List<ShellSnippet>? shellSnippets,
    List<QuickTextSnippet>? quickTextSnippets,
    List<String>? recentDeepLinks,
    Map<String, String>? deviceAliases,
    ScrcpyLaunchConfig? globalMirrorConfig,
    IosAirPlayConfig? iosMirrorConfig,
    Map<String, DeviceWindowBounds>? deviceWindowBounds,
    ThemeMode? themeMode,
    AppAccentColor? accentColor,
    AppLanguage? language,
    WindowCloseBehavior? closeBehavior,
  }) {
    return AppSettings(
      customAdbPath:
          clearCustomAdbPath ? null : (customAdbPath ?? this.customAdbPath),
      customScrcpyPath: clearCustomScrcpyPath
          ? null
          : (customScrcpyPath ?? this.customScrcpyPath),
      adbServerHost:
          clearAdbServerHost ? null : (adbServerHost ?? this.adbServerHost),
      adbServerPort:
          clearAdbServerPort ? null : (adbServerPort ?? this.adbServerPort),
      autoFallbackAdbPort: autoFallbackAdbPort ?? this.autoFallbackAdbPort,
      autoCheckAppUpdates: autoCheckAppUpdates ?? this.autoCheckAppUpdates,
      includePrereleaseUpdates:
          includePrereleaseUpdates ?? this.includePrereleaseUpdates,
      runtimeMirrorPrefix: clearRuntimeMirrorPrefix
          ? null
          : (runtimeMirrorPrefix ?? this.runtimeMirrorPrefix),
      runtimeCustomManifestUrl: clearRuntimeCustomManifestUrl
          ? null
          : (runtimeCustomManifestUrl ?? this.runtimeCustomManifestUrl),
      captureSaveDir:
          clearCaptureSaveDir ? null : (captureSaveDir ?? this.captureSaveDir),
      copyScreenshotToClipboard:
          copyScreenshotToClipboard ?? this.copyScreenshotToClipboard,
      recordWithAudio: recordWithAudio ?? this.recordWithAudio,
      recordFormat: recordFormat ?? this.recordFormat,
      crashTimeMachineEnabled:
          crashTimeMachineEnabled ?? this.crashTimeMachineEnabled,
      crashTimeMachineForegroundOnly:
          crashTimeMachineForegroundOnly ?? this.crashTimeMachineForegroundOnly,
      mouseBindPreset: mouseBindPreset ?? this.mouseBindPreset,
      hasSeenMirrorGuide: hasSeenMirrorGuide ?? this.hasSeenMirrorGuide,
      hasSeenFilesGuide: hasSeenFilesGuide ?? this.hasSeenFilesGuide,
      autoReconnectMirror: autoReconnectMirror ?? this.autoReconnectMirror,
      autoClearProxyOnExit: autoClearProxyOnExit ?? this.autoClearProxyOnExit,
      appsGridView: appsGridView ?? this.appsGridView,
      filesGridView: filesGridView ?? this.filesGridView,
      filesRailWidth: filesRailWidth ?? this.filesRailWidth,
      logcatMaxLines: logcatMaxLines ?? this.logcatMaxLines,
      logcatSoftWrap: logcatSoftWrap ?? this.logcatSoftWrap,
      shellSnippets: shellSnippets ?? this.shellSnippets,
      quickTextSnippets: quickTextSnippets ?? this.quickTextSnippets,
      recentDeepLinks: recentDeepLinks ?? this.recentDeepLinks,
      deviceAliases: deviceAliases ?? this.deviceAliases,
      globalMirrorConfig: globalMirrorConfig ?? this.globalMirrorConfig,
      iosMirrorConfig: iosMirrorConfig ?? this.iosMirrorConfig,
      deviceWindowBounds: deviceWindowBounds ?? this.deviceWindowBounds,
      themeMode: themeMode ?? this.themeMode,
      accentColor: accentColor ?? this.accentColor,
      language: language ?? this.language,
      closeBehavior: closeBehavior ?? this.closeBehavior,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'customAdbPath': customAdbPath,
      'customScrcpyPath': customScrcpyPath,
      'adbServerHost': adbServerHost,
      'adbServerPort': adbServerPort,
      'autoFallbackAdbPort': autoFallbackAdbPort,
      'autoCheckAppUpdates': autoCheckAppUpdates,
      'includePrereleaseUpdates': includePrereleaseUpdates,
      'runtimeMirrorPrefix': runtimeMirrorPrefix,
      'runtimeCustomManifestUrl': runtimeCustomManifestUrl,
      'captureSaveDir': captureSaveDir,
      'copyScreenshotToClipboard': copyScreenshotToClipboard,
      'recordWithAudio': recordWithAudio,
      'recordFormat': recordFormat,
      'crashTimeMachineEnabled': crashTimeMachineEnabled,
      'crashTimeMachineForegroundOnly': crashTimeMachineForegroundOnly,
      'mouseBindPreset': mouseBindPreset.id,
      'hasSeenMirrorGuide': hasSeenMirrorGuide,
      'hasSeenFilesGuide': hasSeenFilesGuide,
      'autoReconnectMirror': autoReconnectMirror,
      'autoClearProxyOnExit': autoClearProxyOnExit,
      'appsGridView': appsGridView,
      'filesGridView': filesGridView,
      'filesRailWidth': filesRailWidth,
      'logcatMaxLines': logcatMaxLines,
      'logcatSoftWrap': logcatSoftWrap,
      'shellSnippets': shellSnippets.map((e) => e.toJson()).toList(),
      'quickTextSnippets': quickTextSnippets.map((e) => e.toJson()).toList(),
      'recentDeepLinks': recentDeepLinks,
      'deviceAliases': deviceAliases,
      'mirrorConfigSchemaVersion': currentMirrorConfigSchemaVersion,
      'globalMirrorConfig': globalMirrorConfig.withoutWindowBounds().toJson(),
      'iosMirrorConfig': iosMirrorConfig.toJson(),
      'deviceWindowBounds': deviceWindowBounds.map(
        (key, value) => MapEntry(key, value.toJson()),
      ),
      'themeMode': themeMode.name,
      'accentColor': accentColor.name,
      'language': language.name,
      'closeBehavior': closeBehavior.name,
    };
  }

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    final rawAliases = json['deviceAliases'];
    final aliases = <String, String>{};
    if (rawAliases is Map) {
      for (final entry in rawAliases.entries) {
        final key = entry.key?.toString().trim();
        final value = entry.value?.toString().trim();
        if (key != null &&
            key.isNotEmpty &&
            value != null &&
            value.isNotEmpty) {
          aliases[key] = value;
        }
      }
    }

    final rawWindowBounds = json['deviceWindowBounds'];
    final windowBounds = <String, DeviceWindowBounds>{};
    if (rawWindowBounds is Map) {
      for (final entry in rawWindowBounds.entries) {
        final key = entry.key?.toString().trim();
        final value = entry.value;
        if (key != null &&
            key.isNotEmpty &&
            value is Map<String, dynamic>) {
          final parsed = DeviceWindowBounds.fromJson(value);
          if (parsed != null) {
            windowBounds[key] = parsed;
          }
        }
      }
    }

    final rawConfigs = json['deviceMirrorConfigs'];
    final parsedDeviceConfigs = <String, ScrcpyLaunchConfig>{};
    if (rawConfigs is Map) {
      for (final entry in rawConfigs.entries) {
        final key = entry.key?.toString().trim();
        final value = entry.value;
        if (key != null &&
            key.isNotEmpty &&
            value is Map<String, dynamic>) {
          final cfg = ScrcpyLaunchConfig.fromJson(value);
          // Preserve any legacy per-device window geometry embedded inside config.
          if (!windowBounds.containsKey(key) && cfg.hasSavedWindowBounds) {
            windowBounds[key] = DeviceWindowBounds(
              x: cfg.savedWindowX,
              y: cfg.savedWindowY,
              width: cfg.savedWindowWidth!,
              height: cfg.savedWindowHeight!,
            );
          }
          parsedDeviceConfigs[key] = cfg.withoutWindowBounds();
        }
      }
    }

    final rawGlobalConfig = json['globalMirrorConfig'];
    late final ScrcpyLaunchConfig globalMirrorConfig;
    if (rawGlobalConfig is Map<String, dynamic>) {
      globalMirrorConfig =
          ScrcpyLaunchConfig.fromJson(rawGlobalConfig).withoutWindowBounds();
    } else {
      // Smooth one-time migration from legacy per-device configs:
      // - Preserve any user-customized profile as the global config.
      // - Upgrade untouched legacy 1280/8M defaults to the crisp 1920/12M default.
      final customizedEntries = parsedDeviceConfigs.entries
          .where((e) => !e.value.isLegacyUntouchedDefault)
          .toList();
      if (customizedEntries.isEmpty) {
        globalMirrorConfig = const ScrcpyLaunchConfig();
      } else {
        globalMirrorConfig = customizedEntries.last.value.withoutWindowBounds();
      }
    }

    final rawTheme = json['themeMode']?.toString();
    final themeMode = switch (rawTheme) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };

    String? cleanStr(Object? value) {
      final s = value?.toString().trim();
      return (s == null || s.isEmpty) ? null : s;
    }

    final rawRecordFormat = json['recordFormat']?.toString().toLowerCase();
    final recordFormat = rawRecordFormat == 'mkv' ? 'mkv' : 'mp4';

    final rawAdbPort = json['adbServerPort'];
    final parsedAdbPort = rawAdbPort is int
        ? rawAdbPort
        : int.tryParse(rawAdbPort?.toString().trim() ?? '');
    final validAdbPort =
        parsedAdbPort != null && parsedAdbPort >= 1 && parsedAdbPort <= 65535
            ? parsedAdbPort
            : null;

    final rawSnippets = json['shellSnippets'];
    final snippets = <ShellSnippet>[];
    if (rawSnippets is List) {
      for (final item in rawSnippets) {
        if (item is Map<String, dynamic>) {
          final parsed = ShellSnippet.fromJson(item);
          if (parsed.id.isNotEmpty &&
              parsed.name.isNotEmpty &&
              parsed.command.isNotEmpty) {
            snippets.add(parsed);
          }
        }
      }
    }

    final rawQuickTexts = json['quickTextSnippets'];
    final quickTexts = <QuickTextSnippet>[];
    if (rawQuickTexts is List) {
      for (final item in rawQuickTexts) {
        if (item is Map<String, dynamic>) {
          final parsed = QuickTextSnippet.fromJson(item);
          if (parsed.id.isNotEmpty &&
              parsed.name.isNotEmpty &&
              parsed.value.isNotEmpty) {
            quickTexts.add(parsed);
          }
        }
      }
    }

    final rawLinks = json['recentDeepLinks'];
    final links = <String>[];
    if (rawLinks is List) {
      for (final item in rawLinks) {
        final s = item?.toString().trim();
        if (s != null && s.isNotEmpty && !links.contains(s)) {
          links.add(s);
        }
      }
    }

    return AppSettings(
      customAdbPath: cleanStr(json['customAdbPath']),
      customScrcpyPath: cleanStr(json['customScrcpyPath']),
      adbServerHost: cleanStr(json['adbServerHost']),
      adbServerPort: validAdbPort,
      autoFallbackAdbPort: json['autoFallbackAdbPort'] is bool
          ? json['autoFallbackAdbPort'] as bool
          : true,
      autoCheckAppUpdates: json['autoCheckAppUpdates'] is bool
          ? json['autoCheckAppUpdates'] as bool
          : true,
      includePrereleaseUpdates: json['includePrereleaseUpdates'] is bool
          ? json['includePrereleaseUpdates'] as bool
          : false,
      runtimeMirrorPrefix: cleanStr(json['runtimeMirrorPrefix']),
      runtimeCustomManifestUrl: cleanStr(json['runtimeCustomManifestUrl']),
      captureSaveDir: cleanStr(json['captureSaveDir']),
      copyScreenshotToClipboard: json['copyScreenshotToClipboard'] is bool
          ? json['copyScreenshotToClipboard'] as bool
          : true,
      recordWithAudio: json['recordWithAudio'] is bool
          ? json['recordWithAudio'] as bool
          : true,
      recordFormat: recordFormat,
      crashTimeMachineEnabled: json['crashTimeMachineEnabled'] is bool
          ? json['crashTimeMachineEnabled'] as bool
          : true,
      crashTimeMachineForegroundOnly:
          json['crashTimeMachineForegroundOnly'] is bool
              ? json['crashTimeMachineForegroundOnly'] as bool
              : true,
      mouseBindPreset:
          ScrcpyMouseBindPreset.parse(json['mouseBindPreset']?.toString()),
      hasSeenMirrorGuide: json['hasSeenMirrorGuide'] == true,
      hasSeenFilesGuide: json['hasSeenFilesGuide'] == true,
      autoReconnectMirror: json['autoReconnectMirror'] == true,
      autoClearProxyOnExit: json['autoClearProxyOnExit'] is bool
          ? json['autoClearProxyOnExit'] as bool
          : true,
      appsGridView: json['appsGridView'] == true,
      filesGridView: json['filesGridView'] == true,
      filesRailWidth: json['filesRailWidth'] is num
          ? (json['filesRailWidth'] as num).toDouble().clamp(64.0, 240.0)
          : 64.0,
      logcatMaxLines: json['logcatMaxLines'] is num
          ? (json['logcatMaxLines'] as num).toInt().clamp(5000, 500000)
          : 50000,
      logcatSoftWrap: json['logcatSoftWrap'] is bool
          ? json['logcatSoftWrap'] as bool
          : true,
      shellSnippets: List<ShellSnippet>.unmodifiable(snippets),
      quickTextSnippets: List<QuickTextSnippet>.unmodifiable(quickTexts),
      recentDeepLinks: List<String>.unmodifiable(links),
      deviceAliases: Map<String, String>.unmodifiable(aliases),
      globalMirrorConfig: globalMirrorConfig,
      iosMirrorConfig: json['iosMirrorConfig'] is Map<String, dynamic>
          ? IosAirPlayConfig.fromJson(
              json['iosMirrorConfig'] as Map<String, dynamic>,
            )
          : const IosAirPlayConfig(),
      deviceWindowBounds:
          Map<String, DeviceWindowBounds>.unmodifiable(windowBounds),
      themeMode: themeMode,
      accentColor: AppAccentColor.parse(json['accentColor']?.toString()),
      language: AppLanguage.parse(json['language']?.toString()),
      closeBehavior:
          WindowCloseBehavior.parse(json['closeBehavior']?.toString()),
    );
  }
}

/// Lightweight JSON persistence store saved in the platform support directory.
class AppSettingsStore {
  static const String _fileName = 'fscrcpy_config.json';

  Future<File> _configFile() async {
    final dir = await AppDataPaths.resolveAppDataDir();
    return File(p.join(dir.path, _fileName));
  }

  Future<AppSettings> load() async {
    try {
      final file = await _configFile();
      if (!await file.exists()) {
        return const AppSettings();
      }
      final raw = await file.readAsString();
      if (raw.trim().isEmpty) {
        return const AppSettings();
      }
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return AppSettings.fromJson(decoded);
      }
      return const AppSettings();
    } catch (_) {
      return const AppSettings();
    }
  }

  Future<void> save(AppSettings settings) async {
    final file = await _configFile();
    const encoder = JsonEncoder.withIndent('  ');
    await file.writeAsString(encoder.convert(settings.toJson()), flush: true);
  }
}
