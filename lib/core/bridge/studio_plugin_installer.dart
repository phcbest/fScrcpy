import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;

/// Metadata for a detected local Android Studio installation's plugins directory.
class StudioPluginTarget {
  const StudioPluginTarget({
    required this.id,
    required this.displayName,
    required this.pluginsDir,
    required this.configDir,
    required this.isInstalled,
    this.installedVersion,
    this.isDisabledInConfig = false,
    this.isStudioRunning = false,
  });

  /// Stable unique key (canonical plugins directory path).
  final String id;

  /// Human-friendly label, e.g. `Android Studio 2026.2.1`.
  final String displayName;

  /// Directory where extracted plugin folders live.
  final String pluginsDir;

  /// Config directory holding `disabled_plugins.txt` and `.lock` (when present).
  final String configDir;

  /// Whether `fscrcpy-android-studio-companion` is currently present.
  final bool isInstalled;

  /// Installed plugin version parsed from JAR filename, e.g. `1.0.0`.
  final String? installedVersion;

  /// Whether `com.fscrcpy.companion` appears in `disabled_plugins.txt`.
  final bool isDisabledInConfig;

  /// Best-effort detection of whether this Android Studio instance is running.
  final bool isStudioRunning;

  /// Full path to the installed plugin directory inside [pluginsDir].
  String get installedPluginDir =>
      p.join(pluginsDir, StudioPluginInstaller.pluginFolderName);

  bool isUpToDate(String bundledVersion) =>
      isInstalled &&
      !isDisabledInConfig &&
      installedVersion != null &&
      StudioPluginInstaller.compareVersionStrings(
            installedVersion!,
            bundledVersion,
          ) >=
          0;
}

class StudioPluginInstallOutcome {
  const StudioPluginInstallOutcome({
    required this.target,
    required this.ok,
    required this.message,
    this.requiresRestart = true,
    this.reEnabledFromDisabledList = false,
    this.lockedByRunningIde = false,
  });

  final StudioPluginTarget target;
  final bool ok;
  final String message;
  final bool requiresRestart;
  final bool reEnabledFromDisabledList;
  final bool lockedByRunningIde;
}

/// Discovers local Android Studio plugin directories and performs safe,
/// offline one-click installation, upgrade, uninstallation, and ZIP export of
/// the bundled fScrcpy Companion Plugin.
class StudioPluginInstaller {
  static const String pluginAssetPath =
      'assets/plugins/fscrcpy-android-studio-companion.zip';
  static const String pluginId = 'com.fscrcpy.companion';
  static const String pluginFolderName = 'fscrcpy-android-studio-companion';

  static final RegExp _jarVersionRegex = RegExp(
    r'^fscrcpy-android-studio-companion-(.+)\.jar$',
    caseSensitive: false,
  );

  String? _cachedBundledVersion;

  static String defaultExportFileNameFor(String? version) =>
      version != null && version.isNotEmpty
          ? 'fscrcpy-android-studio-companion-$version.zip'
          : 'fscrcpy-android-studio-companion.zip';

  /// Extracts the plugin version directly from the ZIP archive's embedded JAR
  /// filename (`fscrcpy-android-studio-companion-<ver>.jar`) so `gradle.properties`
  /// stays the single source of truth with zero hardcoded Dart constants.
  static String? extractVersionFromZipBytes(Uint8List zipBytes) {
    final archive = ZipDecoder().decodeBytes(zipBytes);
    return _extractVersionFromArchive(archive);
  }

  static String? _extractVersionFromArchive(Archive archive) {
    for (final entry in archive) {
      if (!entry.isFile) continue;
      final normalized = entry.name.replaceAll('\\', '/');
      final fileName = p.basename(normalized);
      final match = _jarVersionRegex.firstMatch(fileName);
      if (match != null) {
        return match.group(1);
      }
    }
    return null;
  }

  /// Resolves and caches the version embedded inside the bundled plugin ZIP.
  Future<String> resolveBundledPluginVersion({
    Uint8List? zipBytesOverride,
  }) async {
    if (zipBytesOverride == null && _cachedBundledVersion != null) {
      return _cachedBundledVersion!;
    }
    final bytes = zipBytesOverride ?? await loadBundledZipBytes();
    final extracted = extractVersionFromZipBytes(bytes) ?? 'unknown';
    if (zipBytesOverride == null) {
      _cachedBundledVersion = extracted;
    }
    return extracted;
  }

  /// Loads the bundled companion plugin ZIP bytes from Flutter assets.
  Future<Uint8List> loadBundledZipBytes() async {
    final data = await rootBundle.load(pluginAssetPath);
    return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  }

  /// Discovers all Android Studio plugin targets on the current machine,
  /// sorted newest version first.
  Future<List<StudioPluginTarget>> discoverTargets({
    Map<String, String>? environment,
    String? platformOverride,
  }) async {
    final env = environment ?? Platform.environment;
    final os = platformOverride ?? Platform.operatingSystem;
    final targets = <StudioPluginTarget>[];
    final seenIds = <String>{};

    Future<void> addCandidate({
      required String displayName,
      required String pluginsDir,
      required String configDir,
    }) async {
      final normalized = p.normalize(pluginsDir);
      final key = os == 'windows' ? normalized.toLowerCase() : normalized;
      if (!seenIds.add(key)) return;
      targets.add(
        await _inspectTarget(
          id: normalized,
          displayName: displayName,
          pluginsDir: normalized,
          configDir: p.normalize(configDir),
        ),
      );
    }

    if (os == 'windows') {
      final appData = env['APPDATA'];
      if (appData != null && appData.isNotEmpty) {
        final googleDir = Directory(p.join(appData, 'Google'));
        await _scanGoogleStudioDirs(
          googleDir,
          onFound: (dir) => addCandidate(
            displayName: _formatStudioFolderName(p.basename(dir.path)),
            pluginsDir: p.join(dir.path, 'plugins'),
            configDir: dir.path,
          ),
        );
      }

      // JetBrains Toolbox on Windows may place custom plugins in sibling `*.plugins` directories.
      final localAppData = env['LOCALAPPDATA'];
      if (localAppData != null && localAppData.isNotEmpty) {
        final toolboxAsRoot = Directory(
          p.join(localAppData, 'JetBrains', 'Toolbox', 'apps', 'AndroidStudio'),
        );
        if (await toolboxAsRoot.exists()) {
          await for (final entity in toolboxAsRoot.list(
            recursive: true,
            followLinks: false,
          )) {
            if (entity is Directory &&
                p.basename(entity.path).toLowerCase().endsWith('.plugins')) {
              final parentName = p.basename(p.dirname(entity.path));
              await addCandidate(
                displayName: 'Android Studio Toolbox ($parentName)',
                pluginsDir: entity.path,
                configDir: entity.path,
              );
            }
          }
        }
      }
    } else if (os == 'macos') {
      final home = env['HOME'];
      if (home != null && home.isNotEmpty) {
        final googleDir = Directory(
          p.join(home, 'Library', 'Application Support', 'Google'),
        );
        await _scanGoogleStudioDirs(
          googleDir,
          onFound: (dir) => addCandidate(
            displayName: _formatStudioFolderName(p.basename(dir.path)),
            pluginsDir: p.join(dir.path, 'plugins'),
            configDir: dir.path,
          ),
        );
      }
    } else {
      // Linux: plugins live in $XDG_DATA_HOME/Google/AndroidStudio<ver>,
      // while config (`disabled_plugins.txt`, `.lock`) lives in $XDG_CONFIG_HOME/Google/AndroidStudio<ver>.
      final home = env['HOME'] ?? '';
      final dataHome = (env['XDG_DATA_HOME']?.isNotEmpty == true)
          ? env['XDG_DATA_HOME']!
          : (home.isNotEmpty ? p.join(home, '.local', 'share') : '');
      final configHome = (env['XDG_CONFIG_HOME']?.isNotEmpty == true)
          ? env['XDG_CONFIG_HOME']!
          : (home.isNotEmpty ? p.join(home, '.config') : '');

      final discoveredNames = <String>{};
      if (configHome.isNotEmpty) {
        final cfgGoogle = Directory(p.join(configHome, 'Google'));
        await _scanGoogleStudioDirs(
          cfgGoogle,
          onFound: (dir) async {
            final name = p.basename(dir.path);
            discoveredNames.add(name);
            final pluginsPath = dataHome.isNotEmpty
                ? p.join(dataHome, 'Google', name)
                : p.join(dir.path, 'plugins');
            await addCandidate(
              displayName: _formatStudioFolderName(name),
              pluginsDir: pluginsPath,
              configDir: dir.path,
            );
          },
        );
      }
      if (dataHome.isNotEmpty) {
        final dataGoogle = Directory(p.join(dataHome, 'Google'));
        await _scanGoogleStudioDirs(
          dataGoogle,
          onFound: (dir) async {
            final name = p.basename(dir.path);
            if (discoveredNames.contains(name)) return;
            final cfgPath = configHome.isNotEmpty
                ? p.join(configHome, 'Google', name)
                : dir.path;
            await addCandidate(
              displayName: _formatStudioFolderName(name),
              pluginsDir: dir.path,
              configDir: cfgPath,
            );
          },
        );
      }
    }

    targets.sort(
      (a, b) => compareVersionStrings(b.displayName, a.displayName),
    );
    return targets;
  }

  /// Extracts the companion plugin ZIP into each selected target's plugins directory.
  Future<List<StudioPluginInstallOutcome>> installToTargets(
    List<StudioPluginTarget> targets, {
    Uint8List? zipBytesOverride,
  }) async {
    if (targets.isEmpty) return const <StudioPluginInstallOutcome>[];
    final zipBytes = zipBytesOverride ?? await loadBundledZipBytes();
    final archive = ZipDecoder().decodeBytes(zipBytes);
    _validateArchiveStructure(archive);
    final archiveVersion = _extractVersionFromArchive(archive) ?? 'latest';

    final outcomes = <StudioPluginInstallOutcome>[];
    for (final target in targets) {
      outcomes.add(await _installSingleTarget(target, archive, archiveVersion));
    }
    return outcomes;
  }

  /// Removes the installed companion plugin folder from a target.
  Future<StudioPluginInstallOutcome> uninstallFromTarget(
    StudioPluginTarget target,
  ) async {
    final pluginDir = Directory(target.installedPluginDir);
    try {
      if (await pluginDir.exists()) {
        await pluginDir.delete(recursive: true);
      }
      return StudioPluginInstallOutcome(
        target: target,
        ok: true,
        message: 'Uninstalled from ${target.displayName}',
        requiresRestart: target.isStudioRunning,
      );
    } on FileSystemException catch (e) {
      return StudioPluginInstallOutcome(
        target: target,
        ok: false,
        lockedByRunningIde: true,
        message:
            'Could not remove files in ${target.displayName} (Android Studio may be locking the JAR): ${e.message}',
      );
    } catch (e) {
      return StudioPluginInstallOutcome(
        target: target,
        ok: false,
        message: 'Uninstall failed for ${target.displayName}: $e',
      );
    }
  }

  /// Writes the bundled plugin ZIP to [destinationPath] so users can install
  /// manually via Android Studio's "Install Plugin from Disk...".
  Future<File> exportPluginZip(
    String destinationPath, {
    Uint8List? zipBytesOverride,
  }) async {
    final bytes = zipBytesOverride ?? await loadBundledZipBytes();
    final file = File(destinationPath);
    await file.parent.create(recursive: true);
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }

  /// Opens a folder (or reveals a file) in the native OS file manager.
  Future<void> openPathInFileManager(String targetPath) async {
    final entityType = await FileSystemEntity.type(targetPath);
    if (Platform.isWindows) {
      if (entityType == FileSystemEntityType.file) {
        await Process.start('explorer.exe', <String>['/select,$targetPath']);
      } else {
        await Directory(targetPath).create(recursive: true);
        await Process.start('explorer.exe', <String>[targetPath]);
      }
    } else if (Platform.isMacOS) {
      if (entityType == FileSystemEntityType.file) {
        await Process.start('open', <String>['-R', targetPath]);
      } else {
        await Directory(targetPath).create(recursive: true);
        await Process.start('open', <String>[targetPath]);
      }
    } else {
      final dirPath = entityType == FileSystemEntityType.file
          ? p.dirname(targetPath)
          : targetPath;
      await Directory(dirPath).create(recursive: true);
      await Process.start('xdg-open', <String>[dirPath]);
    }
  }

  Future<void> _scanGoogleStudioDirs(
    Directory googleDir, {
    required Future<void> Function(Directory dir) onFound,
  }) async {
    if (!await googleDir.exists()) return;
    await for (final entity in googleDir.list(followLinks: false)) {
      if (entity is! Directory) continue;
      final name = p.basename(entity.path);
      if (name.startsWith('AndroidStudio')) {
        await onFound(entity);
      }
    }
  }

  Future<StudioPluginTarget> _inspectTarget({
    required String id,
    required String displayName,
    required String pluginsDir,
    required String configDir,
  }) async {
    final pluginDir = Directory(p.join(pluginsDir, pluginFolderName));
    var installed = false;
    String? installedVersion;

    if (await pluginDir.exists()) {
      final libDir = Directory(p.join(pluginDir.path, 'lib'));
      if (await libDir.exists()) {
        await for (final entity in libDir.list(followLinks: false)) {
          if (entity is! File) continue;
          final name = p.basename(entity.path);
          if (name.toLowerCase().endsWith('.jar')) {
            installed = true;
            final match = _jarVersionRegex.firstMatch(name);
            if (match != null) {
              installedVersion = match.group(1);
            }
          }
        }
      }
    }

    var isDisabled = false;
    final disabledFile = File(p.join(configDir, 'disabled_plugins.txt'));
    if (await disabledFile.exists()) {
      try {
        final lines = await disabledFile.readAsLines();
        isDisabled = lines.any((line) => line.trim() == pluginId);
      } catch (_) {}
    }

    final lockFile = File(p.join(configDir, '.lock'));
    final isRunning = await lockFile.exists();

    return StudioPluginTarget(
      id: id,
      displayName: displayName,
      pluginsDir: pluginsDir,
      configDir: configDir,
      isInstalled: installed,
      installedVersion: installedVersion,
      isDisabledInConfig: isDisabled,
      isStudioRunning: isRunning,
    );
  }

  void _validateArchiveStructure(Archive archive) {
    if (archive.isEmpty) {
      throw const FormatException('Companion plugin ZIP archive is empty.');
    }
    var hasPluginEntry = false;
    for (final entry in archive) {
      final raw = entry.name.replaceAll('\\', '/');
      if (raw.startsWith('/') || raw.contains(':')) {
        throw FormatException('Unsafe absolute path in plugin archive: $raw');
      }
      final parts = raw.split('/').where((seg) => seg.isNotEmpty).toList();
      if (parts.isEmpty) continue;
      if (parts.any((seg) => seg == '..')) {
        throw FormatException('Path traversal detected in plugin archive: $raw');
      }
      if (parts.first == pluginFolderName) {
        hasPluginEntry = true;
      }
    }
    if (!hasPluginEntry) {
      throw const FormatException(
        'Unexpected plugin ZIP layout (missing $pluginFolderName/ root folder).',
      );
    }
  }

  Future<StudioPluginInstallOutcome> _installSingleTarget(
    StudioPluginTarget target,
    Archive archive,
    String archiveVersion,
  ) async {
    final pluginsRoot = Directory(target.pluginsDir);
    final installedDir = Directory(target.installedPluginDir);
    try {
      await pluginsRoot.create(recursive: true);

      // Remove previous installation cleanly before extracting new version.
      if (await installedDir.exists()) {
        await installedDir.delete(recursive: true);
      }

      final canonicalRoot = p.normalize(pluginsRoot.absolute.path);
      for (final entry in archive) {
        final sanitizedRelative = p.normalize(
          entry.name.replaceAll('\\', '/'),
        );
        if (sanitizedRelative.isEmpty || sanitizedRelative == '.') continue;
        final outPath = p.normalize(p.join(canonicalRoot, sanitizedRelative));
        if (!p.isWithin(canonicalRoot, outPath) && outPath != canonicalRoot) {
          throw FormatException('Zip-Slip path rejected: ${entry.name}');
        }

        if (entry.isFile) {
          final outFile = File(outPath);
          await outFile.parent.create(recursive: true);
          final data = entry.content as List<int>;
          await outFile.writeAsBytes(data, flush: true);
        } else {
          await Directory(outPath).create(recursive: true);
        }
      }

      final reEnabled = await _removeFromDisabledPluginsIfPresent(
        target.configDir,
      );

      return StudioPluginInstallOutcome(
        target: target,
        ok: true,
        requiresRestart: true,
        reEnabledFromDisabledList: reEnabled,
        message: 'Installed v$archiveVersion to ${target.displayName}',
      );
    } on FileSystemException catch (e) {
      return StudioPluginInstallOutcome(
        target: target,
        ok: false,
        lockedByRunningIde: true,
        message:
            'Files in ${target.displayName} are currently locked (close Android Studio and retry, or export ZIP): ${e.message}',
      );
    } catch (e) {
      return StudioPluginInstallOutcome(
        target: target,
        ok: false,
        message: 'Failed to install into ${target.displayName}: $e',
      );
    }
  }

  Future<bool> _removeFromDisabledPluginsIfPresent(String configDir) async {
    final disabledFile = File(p.join(configDir, 'disabled_plugins.txt'));
    if (!await disabledFile.exists()) return false;
    try {
      final lines = await disabledFile.readAsLines();
      final filtered =
          lines.where((line) => line.trim() != pluginId).toList(growable: false);
      if (filtered.length == lines.length) return false;
      final content = filtered.isEmpty ? '' : '${filtered.join('\n')}\n';
      await disabledFile.writeAsString(content, flush: true);
      return true;
    } catch (_) {
      return false;
    }
  }

  static String _formatStudioFolderName(String folderName) {
    if (folderName.startsWith('AndroidStudioPreview')) {
      final ver = folderName.substring('AndroidStudioPreview'.length);
      return ver.isEmpty
          ? 'Android Studio Preview'
          : 'Android Studio Preview $ver';
    }
    if (folderName.startsWith('AndroidStudio')) {
      final ver = folderName.substring('AndroidStudio'.length);
      return ver.isEmpty ? 'Android Studio' : 'Android Studio $ver';
    }
    return folderName;
  }

  /// Natural version-aware comparison so `2026.10.1` > `2026.2.1`.
  static int compareVersionStrings(String a, String b) {
    final tokenRegex = RegExp(r'\d+|[^\d]+');
    final aTokens = tokenRegex.allMatches(a).map((m) => m.group(0)!).toList();
    final bTokens = tokenRegex.allMatches(b).map((m) => m.group(0)!).toList();
    final len = aTokens.length < bTokens.length ? aTokens.length : bTokens.length;
    for (var i = 0; i < len; i++) {
      final ta = aTokens[i];
      final tb = bTokens[i];
      final na = int.tryParse(ta);
      final nb = int.tryParse(tb);
      if (na != null && nb != null) {
        final cmp = na.compareTo(nb);
        if (cmp != 0) return cmp;
      } else {
        final cmp = ta.compareTo(tb);
        if (cmp != 0) return cmp;
      }
    }
    return aTokens.length.compareTo(bTokens.length);
  }
}
