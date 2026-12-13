import 'dart:async';

import 'adb_cli_runner.dart';
import 'adb_socket_client.dart';
import 'device_shortcuts_service.dart';

/// Filter category for installed Android packages.
enum AppPackageFilter {
  thirdParty,
  system,
  all,
}

/// Summary record returned by `pm list packages -f`.
class InstalledAppInfo {
  const InstalledAppInfo({
    required this.packageName,
    required this.apkPath,
    required this.isSystem,
  });

  final String packageName;
  final String apkPath;
  final bool isSystem;
}

/// Detailed metadata parsed from `dumpsys package <pkg>`.
class AppPackageDetails {
  const AppPackageDetails({
    required this.packageName,
    this.apkPath,
    this.versionName,
    this.versionCode,
    this.minSdk,
    this.targetSdk,
    this.uid,
    this.firstInstallTime,
    this.lastUpdateTime,
    this.grantedPermissions = const <String>[],
  });

  final String packageName;
  final String? apkPath;
  final String? versionName;
  final String? versionCode;
  final String? minSdk;
  final String? targetSdk;
  final String? uid;
  final String? firstInstallTime;
  final String? lastUpdateTime;
  final List<String> grantedPermissions;
}

/// Pure ADB 5037 + CLI service for managing installed Android applications.
class DeviceAppsService {
  DeviceAppsService(this._adbClient, this._cliRunner);

  final AdbSocketClient _adbClient;
  final AdbCliRunner _cliRunner;

  /// Lists installed packages on [serial] with their base APK path.
  Future<List<InstalledAppInfo>> listPackages(
    String serial, {
    AppPackageFilter filter = AppPackageFilter.thirdParty,
  }) async {
    if (filter == AppPackageFilter.all) {
      final raw = await _adbClient.shell(
        serial,
        'echo "__THIRD__"; pm list packages -f -3; '
        'echo "__SYS__"; pm list packages -f -s',
        timeout: const Duration(seconds: 15),
      );
      return parseCombinedPackageList(raw);
    }

    final flag = filter == AppPackageFilter.thirdParty ? '-3' : '-s';
    final raw = await _adbClient.shell(
      serial,
      'pm list packages -f $flag',
      timeout: const Duration(seconds: 15),
    );
    return parsePackageList(raw, isSystem: filter == AppPackageFilter.system);
  }

  /// Parses lines formatted as `package:/data/app/.../base.apk=com.example.app`.
  static List<InstalledAppInfo> parsePackageList(
    String output, {
    required bool isSystem,
  }) {
    final result = <InstalledAppInfo>[];
    for (final rawLine in output.split(RegExp(r'\r?\n'))) {
      final line = rawLine.trim();
      if (!line.startsWith('package:')) continue;
      final body = line.substring('package:'.length);
      final eqIdx = body.lastIndexOf('=');
      if (eqIdx <= 0 || eqIdx >= body.length - 1) continue;
      final apkPath = body.substring(0, eqIdx).trim();
      final pkg = body.substring(eqIdx + 1).trim();
      if (pkg.isEmpty) continue;
      result.add(
        InstalledAppInfo(
          packageName: pkg,
          apkPath: apkPath,
          isSystem: isSystem,
        ),
      );
    }
    result.sort((a, b) => a.packageName.compareTo(b.packageName));
    return result;
  }

  /// Parses batched `__THIRD__` + `__SYS__` package listing output.
  static List<InstalledAppInfo> parseCombinedPackageList(String output) {
    final thirdBuf = StringBuffer();
    final sysBuf = StringBuffer();
    String? section;
    for (final line in output.split(RegExp(r'\r?\n'))) {
      final trimmed = line.trim();
      if (trimmed == '__THIRD__') {
        section = 'third';
        continue;
      }
      if (trimmed == '__SYS__') {
        section = 'sys';
        continue;
      }
      if (section == 'third') {
        thirdBuf.writeln(trimmed);
      } else if (section == 'sys') {
        sysBuf.writeln(trimmed);
      }
    }
    final merged = <InstalledAppInfo>[
      ...parsePackageList(thirdBuf.toString(), isSystem: false),
      ...parsePackageList(sysBuf.toString(), isSystem: true),
    ];
    merged.sort((a, b) {
      if (a.isSystem != b.isSystem) return a.isSystem ? 1 : -1;
      return a.packageName.compareTo(b.packageName);
    });
    return merged;
  }

  /// Probes the active foreground package and Activity.
  Future<({String? packageName, String? activity})> detectForegroundComponent(
    String serial,
  ) async {
    final raw = await _adbClient.shell(
      serial,
      'dumpsys activity activities 2>/dev/null | grep -E "topResumedActivity=|mResumedActivity:" | head -n 1',
      timeout: const Duration(seconds: 6),
    );
    final match = RegExp(
      r'([a-zA-Z0-9_]+(?:\.[a-zA-Z0-9_]+)+)/([a-zA-Z0-9_.$]+)',
    ).firstMatch(raw);
    if (match == null) return (packageName: null, activity: null);
    final pkg = match.group(1)!;
    final rawAct = match.group(2)!;
    final act = rawAct.startsWith('.') ? '$pkg$rawAct' : rawAct;
    return (packageName: pkg, activity: act);
  }

  /// Inspects detailed package metadata via `dumpsys package <pkg>`.
  Future<AppPackageDetails> inspectPackageDetails(
    String serial,
    String packageName, {
    String? knownApkPath,
  }) async {
    final quoted = DeviceShortcutsService.shellSingleQuote(packageName);
    final raw = await _adbClient.shell(
      serial,
      'dumpsys package $quoted',
      timeout: const Duration(seconds: 10),
    );
    return parsePackageDetails(
      packageName,
      raw,
      fallbackApkPath: knownApkPath,
    );
  }

  /// Parses key fields from `dumpsys package <pkg>` output.
  static AppPackageDetails parsePackageDetails(
    String packageName,
    String output, {
    String? fallbackApkPath,
  }) {
    String? matchOne(RegExp re) => re.firstMatch(output)?.group(1)?.trim();

    final versionName = matchOne(RegExp(r'versionName=([^\s\r\n]+)'));
    final versionCode = matchOne(RegExp(r'versionCode=(\d+)'));
    final minSdk = matchOne(RegExp(r'minSdk=(\d+)'));
    final targetSdk = matchOne(RegExp(r'targetSdk=(\d+)'));
    final uid = matchOne(RegExp(r'userId=(\d+)')) ??
        matchOne(RegExp(r'appId=(\d+)'));
    final firstInstall =
        matchOne(RegExp(r'firstInstallTime=([^\r\n]+)'));
    final lastUpdate =
        matchOne(RegExp(r'lastUpdateTime=([^\r\n]+)'));
    final codePath = matchOne(RegExp(r'codePath=([^\s\r\n]+)'));

    final perms = <String>[];
    final permRe = RegExp(r'([a-zA-Z0-9_.]+\.permission\.[A-Z0-9_]+):\s*granted=true');
    for (final m in permRe.allMatches(output)) {
      final p = m.group(1);
      if (p != null && !perms.contains(p)) {
        perms.add(p);
      }
    }

    return AppPackageDetails(
      packageName: packageName,
      apkPath: fallbackApkPath ?? codePath,
      versionName: versionName,
      versionCode: versionCode,
      minSdk: minSdk,
      targetSdk: targetSdk,
      uid: uid,
      firstInstallTime: firstInstall,
      lastUpdateTime: lastUpdate,
      grantedPermissions: List<String>.unmodifiable(perms),
    );
  }

  /// Launches an installed app's launcher activity.
  Future<String> launchApp(String serial, String packageName) async {
    final q = DeviceShortcutsService.shellSingleQuote(packageName);
    return _adbClient.shell(
      serial,
      'monkey -p $q -c android.intent.category.LAUNCHER 1',
      timeout: const Duration(seconds: 10),
    );
  }

  Future<void> forceStopApp(String serial, String packageName) async {
    final q = DeviceShortcutsService.shellSingleQuote(packageName);
    await _adbClient.shell(serial, 'am force-stop $q');
  }

  Future<String> clearAppData(String serial, String packageName) async {
    final q = DeviceShortcutsService.shellSingleQuote(packageName);
    return _adbClient.shell(serial, 'pm clear $q');
  }

  Future<String> uninstallApp(String serial, String packageName) async {
    final q = DeviceShortcutsService.shellSingleQuote(packageName);
    final out = await _adbClient.shell(
      serial,
      'pm uninstall $q',
      timeout: const Duration(seconds: 20),
    );
    if (out.contains('Failure')) {
      throw StateError(out.trim());
    }
    return out.trim();
  }

  /// Installs one APK or multiple Split APKs using `adb install[-multiple]`.
  Future<String> installApks(String serial, List<String> apkPaths) {
    return _cliRunner.installApks(serial, apkPaths);
  }
}
