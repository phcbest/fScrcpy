import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'adb_socket_client.dart';

/// Low-latency device quick actions backed directly by the ADB 5037 TCP socket.
///
/// Shared by both the Windows companion right toolbar and the in-app remote bar.
class DeviceQuickActionsService {
  const DeviceQuickActionsService(this._adbClient);

  final AdbSocketClient _adbClient;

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

  /// Captures a lossless PNG screenshot via `exec:screencap -p` and saves it locally.
  Future<String> captureScreenshot(String serial, String deviceName) async {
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

    final saveDir = await _resolveScreenshotDir();
    final safeName = deviceName
        .replaceAll(RegExp(r'[^0-9a-zA-Z\u4e00-\u9fa5._-]'), '_')
        .trim();
    final now = DateTime.now();
    String two(int n) => n.toString().padLeft(2, '0');
    final stamp =
        '${now.year}${two(now.month)}${two(now.day)}_${two(now.hour)}${two(now.minute)}${two(now.second)}';
    final fileName =
        'screenshot_${safeName.isEmpty ? "device" : safeName}_$stamp.png';
    final file = File(p.join(saveDir.path, fileName));
    await file.writeAsBytes(pngBytes, flush: true);
    return file.path;
  }

  Future<Directory> _resolveScreenshotDir() async {
    final env = Platform.environment;
    String? picturesBase;
    if (Platform.isWindows) {
      final profile = env['USERPROFILE'];
      if (profile != null && profile.isNotEmpty) {
        picturesBase = p.join(profile, 'Pictures');
      }
    } else {
      final home = env['HOME'];
      if (home != null && home.isNotEmpty) {
        picturesBase = p.join(home, 'Pictures');
      }
    }

    final dir = picturesBase != null
        ? Directory(p.join(picturesBase, 'fScrcpy'))
        : Directory(
            p.join((await getApplicationSupportDirectory()).path, 'screenshots'),
          );
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }
}
