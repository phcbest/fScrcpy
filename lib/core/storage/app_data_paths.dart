import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Resolves application data storage paths with seamless Portable Mode support.
///
/// When `portable.flag` (or an existing `portable_data/` directory) is present
/// next to the executable and the folder is writable, all persisted config and
/// hot-updated scrcpy runtimes stay inside `<exeDir>/portable_data/` so the
/// portable bundle leaves zero files in `%APPDATA%`.
class AppDataPaths {
  const AppDataPaths._();

  static const String portableMarkerFileName = 'portable.flag';
  static const String portableDataDirName = 'portable_data';

  /// Returns the writable portable data directory if portable mode is enabled
  /// next to [executableDir], or `null` to use standard OS app-support storage.
  static Future<Directory?> resolvePortableDataDir({
    String? executableDir,
  }) async {
    final exeDir =
        executableDir ?? File(Platform.resolvedExecutable).parent.path;
    final markerFile = File(p.join(exeDir, portableMarkerFileName));
    final dataDir = Directory(p.join(exeDir, portableDataDirName));

    final wantsPortable =
        await markerFile.exists() || await dataDir.exists();
    if (!wantsPortable) {
      return null;
    }

    try {
      if (!await dataDir.exists()) {
        await dataDir.create(recursive: true);
      }
      final probe = File(
        p.join(
          dataDir.path,
          '.write_probe_${DateTime.now().microsecondsSinceEpoch}',
        ),
      );
      await probe.writeAsString('', flush: true);
      await probe.delete();
      return dataDir;
    } catch (_) {
      // Read-only install location (e.g. Program Files): safely fall back.
      return null;
    }
  }

  /// Resolves the active root directory for app configuration and managed data.
  static Future<Directory> resolveAppDataDir({
    String? executableDir,
    Future<Directory> Function()? fallbackProvider,
  }) async {
    final portableDir = await resolvePortableDataDir(
      executableDir: executableDir,
    );
    if (portableDir != null) {
      return portableDir;
    }

    final dir = fallbackProvider != null
        ? await fallbackProvider()
        : await getApplicationSupportDirectory();
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }
}
