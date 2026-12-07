import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../scrcpy/scrcpy_launch_config.dart';

/// Persisted application configuration, runtime update preferences,
/// device aliases, and per-device scrcpy launch profiles.
class AppSettings {
  const AppSettings({
    this.customAdbPath,
    this.customScrcpyPath,
    this.runtimeMirrorPrefix,
    this.runtimeCustomManifestUrl,
    this.deviceAliases = const {},
    this.deviceMirrorConfigs = const {},
    this.themeMode = ThemeMode.system,
  });

  final String? customAdbPath;
  final String? customScrcpyPath;
  final String? runtimeMirrorPrefix;
  final String? runtimeCustomManifestUrl;
  final Map<String, String> deviceAliases;
  final Map<String, ScrcpyLaunchConfig> deviceMirrorConfigs;
  final ThemeMode themeMode;

  ScrcpyLaunchConfig mirrorConfigFor(String deviceUid) {
    return deviceMirrorConfigs[deviceUid] ?? ScrcpyLaunchConfig.dailyDev();
  }

  AppSettings copyWith({
    String? customAdbPath,
    bool clearCustomAdbPath = false,
    String? customScrcpyPath,
    bool clearCustomScrcpyPath = false,
    String? runtimeMirrorPrefix,
    bool clearRuntimeMirrorPrefix = false,
    String? runtimeCustomManifestUrl,
    bool clearRuntimeCustomManifestUrl = false,
    Map<String, String>? deviceAliases,
    Map<String, ScrcpyLaunchConfig>? deviceMirrorConfigs,
    ThemeMode? themeMode,
  }) {
    return AppSettings(
      customAdbPath:
          clearCustomAdbPath ? null : (customAdbPath ?? this.customAdbPath),
      customScrcpyPath: clearCustomScrcpyPath
          ? null
          : (customScrcpyPath ?? this.customScrcpyPath),
      runtimeMirrorPrefix: clearRuntimeMirrorPrefix
          ? null
          : (runtimeMirrorPrefix ?? this.runtimeMirrorPrefix),
      runtimeCustomManifestUrl: clearRuntimeCustomManifestUrl
          ? null
          : (runtimeCustomManifestUrl ?? this.runtimeCustomManifestUrl),
      deviceAliases: deviceAliases ?? this.deviceAliases,
      deviceMirrorConfigs: deviceMirrorConfigs ?? this.deviceMirrorConfigs,
      themeMode: themeMode ?? this.themeMode,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'customAdbPath': customAdbPath,
      'customScrcpyPath': customScrcpyPath,
      'runtimeMirrorPrefix': runtimeMirrorPrefix,
      'runtimeCustomManifestUrl': runtimeCustomManifestUrl,
      'deviceAliases': deviceAliases,
      'deviceMirrorConfigs': deviceMirrorConfigs.map(
        (key, value) => MapEntry(key, value.toJson()),
      ),
      'themeMode': themeMode.name,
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

    final rawConfigs = json['deviceMirrorConfigs'];
    final mirrorConfigs = <String, ScrcpyLaunchConfig>{};
    if (rawConfigs is Map) {
      for (final entry in rawConfigs.entries) {
        final key = entry.key?.toString().trim();
        final value = entry.value;
        if (key != null &&
            key.isNotEmpty &&
            value is Map<String, dynamic>) {
          mirrorConfigs[key] = ScrcpyLaunchConfig.fromJson(value);
        }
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

    return AppSettings(
      customAdbPath: cleanStr(json['customAdbPath']),
      customScrcpyPath: cleanStr(json['customScrcpyPath']),
      runtimeMirrorPrefix: cleanStr(json['runtimeMirrorPrefix']),
      runtimeCustomManifestUrl: cleanStr(json['runtimeCustomManifestUrl']),
      deviceAliases: Map<String, String>.unmodifiable(aliases),
      deviceMirrorConfigs:
          Map<String, ScrcpyLaunchConfig>.unmodifiable(mirrorConfigs),
      themeMode: themeMode,
    );
  }
}

/// Lightweight JSON persistence store saved in the platform support directory.
class AppSettingsStore {
  static const String _fileName = 'fscrcpy_config.json';

  Future<File> _configFile() async {
    final dir = await getApplicationSupportDirectory();
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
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
