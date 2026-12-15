import 'dart:async';
import 'dart:io';

import 'adb_cli_runner.dart';
import 'adb_socket_client.dart';
import 'device_shortcuts_service.dart';

/// Phase of a streaming APK installation.
enum ApkInstallStage {
  streaming,
  installing,
}

/// Real-time progress snapshot emitted during streaming APK installation.
class ApkInstallProgress {
  const ApkInstallProgress({
    required this.stage,
    required this.sentBytes,
    required this.totalBytes,
    this.bytesPerSecond = 0,
  });

  final ApkInstallStage stage;
  final int sentBytes;
  final int totalBytes;
  final double bytesPerSecond;

  double get fraction =>
      totalBytes > 0 ? (sentBytes / totalBytes).clamp(0.0, 1.0) : 0.0;
}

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

/// Runtime permission entry parsed from `dumpsys package <pkg>` that can be
/// toggled live via `pm grant` / `pm revoke`.
class AppRuntimePermission {
  const AppRuntimePermission({
    required this.name,
    required this.granted,
    this.isSystemFixed = false,
  });

  final String name;
  final bool granted;
  final bool isSystemFixed;

  String get shortName {
    final idx = name.lastIndexOf('.');
    return idx >= 0 && idx < name.length - 1 ? name.substring(idx + 1) : name;
  }

  AppRuntimePermission copyWith({bool? granted, bool? isSystemFixed}) {
    return AppRuntimePermission(
      name: name,
      granted: granted ?? this.granted,
      isSystemFixed: isSystemFixed ?? this.isSystemFixed,
    );
  }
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
    this.runtimePermissions = const <AppRuntimePermission>[],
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
  final List<AppRuntimePermission> runtimePermissions;

  AppPackageDetails copyWith({
    List<String>? grantedPermissions,
    List<AppRuntimePermission>? runtimePermissions,
  }) {
    return AppPackageDetails(
      packageName: packageName,
      apkPath: apkPath,
      versionName: versionName,
      versionCode: versionCode,
      minSdk: minSdk,
      targetSdk: targetSdk,
      uid: uid,
      firstInstallTime: firstInstallTime,
      lastUpdateTime: lastUpdateTime,
      grantedPermissions: grantedPermissions ?? this.grantedPermissions,
      runtimePermissions: runtimePermissions ?? this.runtimePermissions,
    );
  }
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
    final permRe =
        RegExp(r'([a-zA-Z0-9_.]+\.permission\.[A-Z0-9_]+):\s*granted=true');
    for (final m in permRe.allMatches(output)) {
      final p = m.group(1);
      if (p != null && !perms.contains(p)) {
        perms.add(p);
      }
    }

    // Parse the `runtime permissions:` block (captures both granted=true and granted=false).
    final runtimePerms = <AppRuntimePermission>[];
    final seenRuntime = <String>{};
    final runtimeEntryRe = RegExp(
      r'([a-zA-Z0-9_.]+\.permission\.[A-Z0-9_]+):\s*granted=(true|false)(.*)',
    );
    var inRuntimeSection = false;
    int? runtimeIndent;
    for (final rawLine in output.split(RegExp(r'\r?\n'))) {
      final trimmed = rawLine.trim();
      if (trimmed.isEmpty) continue;
      final indent = rawLine.length - rawLine.trimLeft().length;
      if (trimmed == 'runtime permissions:') {
        inRuntimeSection = true;
        runtimeIndent = indent;
        continue;
      }
      if (inRuntimeSection) {
        if (runtimeIndent != null && indent <= runtimeIndent) {
          inRuntimeSection = false;
          continue;
        }
        final m = runtimeEntryRe.firstMatch(trimmed);
        if (m != null) {
          final name = m.group(1)!;
          final granted = m.group(2) == 'true';
          final tail = (m.group(3) ?? '').toUpperCase();
          final isSystemFixed = tail.contains('SYSTEM_FIXED') ||
              tail.contains('POLICY_FIXED');
          if (seenRuntime.add(name)) {
            runtimePerms.add(
              AppRuntimePermission(
                name: name,
                granted: granted,
                isSystemFixed: isSystemFixed,
              ),
            );
          }
        }
      }
    }
    runtimePerms.sort((a, b) => a.shortName.compareTo(b.shortName));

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
      runtimePermissions: List<AppRuntimePermission>.unmodifiable(runtimePerms),
    );
  }

  /// Grants or revokes a single runtime permission live via `pm grant` / `pm revoke`.
  Future<void> setRuntimePermission(
    String serial, {
    required String packageName,
    required String permission,
    required bool granted,
  }) async {
    final pkg = DeviceShortcutsService.shellSingleQuote(packageName.trim());
    final perm = DeviceShortcutsService.shellSingleQuote(permission.trim());
    final action = granted ? 'grant' : 'revoke';
    final out = await _adbClient.shell(
      serial,
      'pm $action $pkg $perm 2>&1',
      timeout: const Duration(seconds: 8),
    );
    final trimmed = out.trim();
    if (trimmed.isNotEmpty) {
      final lower = trimmed.toLowerCase();
      if (lower.contains('exception') ||
          lower.contains('error') ||
          lower.contains('not a changeable') ||
          lower.contains('unknown permission') ||
          lower.contains('operation not allowed')) {
        throw StateError(trimmed);
      }
    }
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

  /// Installs one APK or multiple Split APKs using zero-subprocess ADB 5037
  /// streaming (`cmd package install -r -d -S` / `install-create` + `install-write`
  /// + `install-commit`) with real-time byte progress and throughput reporting.
  ///
  /// Falls back transparently to `adb install[-multiple]` on legacy Android 6
  /// devices that lack `cmd package`.
  Future<String> installApks(
    String serial,
    List<String> apkPaths, {
    void Function(ApkInstallProgress progress)? onProgress,
  }) async {
    final paths =
        apkPaths.map((p) => p.trim()).where((p) => p.isNotEmpty).toList();
    if (paths.isEmpty) {
      throw ArgumentError('At least one APK file path is required.');
    }

    try {
      if (paths.length == 1) {
        return await _streamInstallSingleApk(
          serial,
          paths.first,
          onProgress: onProgress,
        );
      }
      return await _streamInstallSplitApks(
        serial,
        paths,
        onProgress: onProgress,
      );
    } on _CmdPackageUnsupportedException {
      onProgress?.call(
        const ApkInstallProgress(
          stage: ApkInstallStage.installing,
          sentBytes: 0,
          totalBytes: 0,
        ),
      );
      return _cliRunner.installApks(serial, paths);
    }
  }

  Future<String> _streamInstallSingleApk(
    String serial,
    String apkPath, {
    void Function(ApkInstallProgress progress)? onProgress,
  }) async {
    final file = File(apkPath);
    if (!await file.exists()) {
      throw StateError('APK file does not exist: $apkPath');
    }
    final totalBytes = await file.length();
    final sw = Stopwatch()..start();

    final output = await _adbClient.execWithFileInput(
      serial: serial,
      command: 'cmd package install -r -d -S $totalBytes',
      localFilePath: apkPath,
      onProgress: (sent, total) {
        final elapsedSec = sw.elapsedMilliseconds / 1000.0;
        final speed = elapsedSec > 0.05 ? sent / elapsedSec : 0.0;
        onProgress?.call(
          ApkInstallProgress(
            stage: ApkInstallStage.streaming,
            sentBytes: sent,
            totalBytes: total,
            bytesPerSecond: speed,
          ),
        );
      },
      onUploadComplete: () {
        onProgress?.call(
          ApkInstallProgress(
            stage: ApkInstallStage.installing,
            sentBytes: totalBytes,
            totalBytes: totalBytes,
          ),
        );
      },
    );

    if (_looksLikeUnsupportedCmdPackage(output)) {
      throw const _CmdPackageUnsupportedException();
    }
    if (!output.contains('Success')) {
      throw StateError(
        output.isNotEmpty ? output : 'APK install failed on device.',
      );
    }
    return output;
  }

  Future<String> _streamInstallSplitApks(
    String serial,
    List<String> apkPaths, {
    void Function(ApkInstallProgress progress)? onProgress,
  }) async {
    final sizes = <int>[];
    var grandTotal = 0;
    for (final path in apkPaths) {
      final file = File(path);
      if (!await file.exists()) {
        throw StateError('APK file does not exist: $path');
      }
      final len = await file.length();
      sizes.add(len);
      grandTotal += len;
    }

    final createOut = await _adbClient.shell(
      serial,
      'cmd package install-create -r -d -S $grandTotal',
      timeout: const Duration(seconds: 15),
    );
    if (_looksLikeUnsupportedCmdPackage(createOut)) {
      throw const _CmdPackageUnsupportedException();
    }
    final match = RegExp(r'\[(\d+)\]').firstMatch(createOut);
    if (match == null) {
      throw StateError(
        createOut.trim().isNotEmpty
            ? createOut.trim()
            : 'Failed to create install session.',
      );
    }
    final sessionId = match.group(1)!;

    final sw = Stopwatch()..start();
    var cumulativeSent = 0;
    try {
      for (var i = 0; i < apkPaths.length; i++) {
        final size = sizes[i];
        final baseSent = cumulativeSent;
        final writeOut = await _adbClient.execWithFileInput(
          serial: serial,
          command: 'cmd package install-write -S $size $sessionId split_$i.apk -',
          localFilePath: apkPaths[i],
          onProgress: (sent, _) {
            final totalSent = baseSent + sent;
            final elapsedSec = sw.elapsedMilliseconds / 1000.0;
            final speed = elapsedSec > 0.05 ? totalSent / elapsedSec : 0.0;
            onProgress?.call(
              ApkInstallProgress(
                stage: ApkInstallStage.streaming,
                sentBytes: totalSent,
                totalBytes: grandTotal,
                bytesPerSecond: speed,
              ),
            );
          },
        );
        if (!writeOut.contains('Success')) {
          throw StateError(
            writeOut.isNotEmpty
                ? writeOut
                : 'Failed to stream split_$i.apk into session $sessionId.',
          );
        }
        cumulativeSent += size;
      }

      onProgress?.call(
        ApkInstallProgress(
          stage: ApkInstallStage.installing,
          sentBytes: grandTotal,
          totalBytes: grandTotal,
        ),
      );

      final commitOut = await _adbClient.shell(
        serial,
        'cmd package install-commit $sessionId',
        timeout: const Duration(minutes: 3),
      );
      if (!commitOut.contains('Success')) {
        throw StateError(
          commitOut.trim().isNotEmpty
              ? commitOut.trim()
              : 'Failed to commit Split APK install session.',
        );
      }
      return commitOut.trim();
    } catch (_) {
      unawaited(
        _adbClient
            .shell(
              serial,
              'cmd package install-abandon $sessionId',
              timeout: const Duration(seconds: 5),
            )
            .catchError((_) => ''),
      );
      rethrow;
    }
  }

  static bool _looksLikeUnsupportedCmdPackage(String output) {
    final lower = output.toLowerCase();
    return lower.contains('cmd: not found') ||
        lower.contains('cmd: inaccessible') ||
        lower.contains("can't find service: package") ||
        lower.contains('unknown command');
  }
}

class _CmdPackageUnsupportedException implements Exception {
  const _CmdPackageUnsupportedException();
}
