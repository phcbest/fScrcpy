import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'adb_socket_client.dart';

/// Result returned after capturing a device screenshot.
class ScreenshotResult {
  const ScreenshotResult({
    required this.filePath,
    required this.copiedToClipboard,
  });

  final String filePath;
  final bool copiedToClipboard;
}

/// Low-latency device quick actions backed directly by the ADB 5037 TCP socket.
///
/// Shared by both the Windows companion right toolbar and the in-app remote bar.
class DeviceQuickActionsService {
  const DeviceQuickActionsService(
    this._adbClient, {
    this.nativeCopyImageToClipboard,
  });

  final AdbSocketClient _adbClient;
  final Future<bool> Function(String imagePath)? nativeCopyImageToClipboard;

  Future<void> sendKeyEvent(String serial, int keyCode) async {
    await _adbClient.shell(
      serial,
      'input keyevent $keyCode',
      timeout: const Duration(seconds: 5),
    );
  }

  Future<void> pressBack(String serial) => sendKeyEvent(serial, 4);
  Future<void> pressHome(String serial) => sendKeyEvent(serial, 3);
  Future<void> pressRecent(String serial) => sendKeyEvent(serial, 187);
  Future<void> volumeUp(String serial) => sendKeyEvent(serial, 24);
  Future<void> volumeDown(String serial) => sendKeyEvent(serial, 25);
  Future<void> pressPower(String serial) => sendKeyEvent(serial, 26);

  /// Expands the Android notification shade via `cmd statusbar`.
  Future<void> expandNotifications(String serial) async {
    await _adbClient.shell(
      serial,
      'cmd statusbar expand-notifications || service call statusbar 1',
      timeout: const Duration(seconds: 5),
    );
  }

  /// Toggles orientation between portrait (0) and landscape (1).
  Future<void> toggleRotation(String serial) async {
    final currentRaw = await _adbClient.shell(
      serial,
      'settings get system user_rotation',
      timeout: const Duration(seconds: 5),
    );
    final current = int.tryParse(currentRaw.trim()) ?? 0;
    final next = (current == 0 || current == 2) ? 1 : 0;
    await _adbClient.shell(
      serial,
      'settings put system accelerometer_rotation 0; '
      'settings put system user_rotation $next',
      timeout: const Duration(seconds: 5),
    );
  }

  /// Default capture directory located inside a dedicated `fScrcpy` folder on
  /// the user's Desktop (`Desktop/fScrcpy`).
  static String defaultCaptureDirPath() {
    final env = Platform.environment;
    if (Platform.isWindows) {
      final profile = env['USERPROFILE'];
      if (profile != null && profile.isNotEmpty) {
        final stdDesktop = Directory(p.join(profile, 'Desktop'));
        if (stdDesktop.existsSync()) {
          return p.join(stdDesktop.path, 'fScrcpy');
        }
      }
      final oneDrive = env['OneDrive'];
      if (oneDrive != null && oneDrive.isNotEmpty) {
        final odDesktop = Directory(p.join(oneDrive, 'Desktop'));
        if (odDesktop.existsSync()) {
          return p.join(odDesktop.path, 'fScrcpy');
        }
      }
      if (profile != null && profile.isNotEmpty) {
        return p.join(profile, 'Desktop', 'fScrcpy');
      }
    } else {
      final home = env['HOME'];
      if (home != null && home.isNotEmpty) {
        return p.join(home, 'Desktop', 'fScrcpy');
      }
    }
    final exeDir = File(Platform.resolvedExecutable).parent.path;
    return p.join(exeDir, 'captures');
  }

  /// Resolves and ensures the target capture directory exists.
  ///
  /// Uses [customDir] when specified; otherwise uses [defaultCaptureDirPath],
  /// transparently falling back to the platform app-support directory if the
  /// installation directory is read-only (e.g. `Program Files`).
  Future<Directory> resolveCaptureDir({String? customDir}) async {
    final trimmed = customDir?.trim();
    if (trimmed != null && trimmed.isNotEmpty) {
      final dir = Directory(trimmed);
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }
      return dir;
    }

    final installCaptureDir = Directory(defaultCaptureDirPath());
    try {
      if (!await installCaptureDir.exists()) {
        await installCaptureDir.create(recursive: true);
      }
      // Verify write access on read-only install locations (e.g. Program Files).
      final probe = File(
        p.join(
          installCaptureDir.path,
          '.write_probe_${DateTime.now().microsecondsSinceEpoch}',
        ),
      );
      await probe.writeAsString('', flush: true);
      await probe.delete();
      return installCaptureDir;
    } catch (_) {
      final fallback = Directory(
        p.join((await getApplicationSupportDirectory()).path, 'captures'),
      );
      if (!await fallback.exists()) {
        await fallback.create(recursive: true);
      }
      return fallback;
    }
  }

  /// Opens the resolved capture directory in the OS file manager.
  Future<void> openCaptureDir({String? customDir}) async {
    final dir = await resolveCaptureDir(customDir: customDir);
    if (Platform.isWindows) {
      await Process.start('explorer.exe', [dir.path], runInShell: false);
    } else if (Platform.isMacOS) {
      await Process.start('open', [dir.path], runInShell: false);
    } else if (Platform.isLinux) {
      await Process.start('xdg-open', [dir.path], runInShell: false);
    }
  }

  static String _buildFileStamp() {
    final now = DateTime.now();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${now.year}-${two(now.month)}-${two(now.day)}_'
        '${two(now.hour)}-${two(now.minute)}-${two(now.second)}';
  }

  static String _sanitizeDeviceName(String deviceName) {
    final safe = deviceName
        .replaceAll(RegExp(r'[^0-9a-zA-Z\u4e00-\u9fa5._-]'), '_')
        .trim();
    return safe.isEmpty ? 'device' : safe;
  }

  /// Builds an output path for a new screen recording inside the capture dir.
  Future<String> buildRecordingOutputPath(
    String deviceName, {
    String? customDir,
    String format = 'mp4',
  }) async {
    final saveDir = await resolveCaptureDir(customDir: customDir);
    final ext = format.toLowerCase() == 'mkv' ? 'mkv' : 'mp4';
    final fileName =
        'record_${_sanitizeDeviceName(deviceName)}_${_buildFileStamp()}.$ext';
    return p.join(saveDir.path, fileName);
  }

  /// Captures a lossless PNG screenshot via `exec:screencap -p`, saves it locally,
  /// and optionally copies the PNG image to the system clipboard.
  Future<ScreenshotResult> captureScreenshot(
    String serial,
    String deviceName, {
    String? customDir,
    bool copyToClipboard = false,
  }) async {
    final pngBytes = await _adbClient.execRaw(
      serial,
      'screencap -p',
      timeout: const Duration(seconds: 15),
    );
    if (pngBytes.length < 8 ||
        pngBytes[0] != 0x89 ||
        pngBytes[1] != 0x50 ||
        pngBytes[2] != 0x4E ||
        pngBytes[3] != 0x47) {
      throw const FormatException('设备返回的截图数据不是有效的 PNG 图像');
    }

    final saveDir = await resolveCaptureDir(customDir: customDir);
    final fileName =
        'screenshot_${_sanitizeDeviceName(deviceName)}_${_buildFileStamp()}.png';
    final file = File(p.join(saveDir.path, fileName));
    await file.writeAsBytes(pngBytes, flush: true);

    var copied = false;
    if (copyToClipboard) {
      copied = await copyImageFileToClipboard(file.path);
    }

    return ScreenshotResult(filePath: file.path, copiedToClipboard: copied);
  }

  /// Copies a saved PNG file to the OS system clipboard.
  Future<bool> copyImageFileToClipboard(String imagePath) async {
    try {
      if (Platform.isWindows && nativeCopyImageToClipboard != null) {
        return await nativeCopyImageToClipboard!(imagePath);
      }
      if (Platform.isMacOS) {
        final escaped = imagePath.replaceAll('\\', '\\\\').replaceAll('"', '\\"');
        final res = await Process.run('osascript', [
          '-e',
          'set the clipboard to (read (POSIX file "$escaped") as «class PNGf»)',
        ]);
        return res.exitCode == 0;
      }
      if (Platform.isLinux) {
        final xclipRes = await Process.run('xclip', [
          '-selection',
          'clipboard',
          '-t',
          'image/png',
          '-i',
          imagePath,
        ]);
        if (xclipRes.exitCode == 0) return true;
      }
    } catch (_) {
      return false;
    }
    return false;
  }
}
