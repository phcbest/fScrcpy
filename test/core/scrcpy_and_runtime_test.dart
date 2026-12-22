import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:fscrcpy/core/adb/adb_cli_runner.dart';
import 'package:fscrcpy/core/binary/binary_info.dart';
import 'package:fscrcpy/core/binary/binary_manager.dart';
import 'package:fscrcpy/core/binary/runtime_manager.dart';
import 'package:fscrcpy/core/scrcpy/mirror_driver.dart';
import 'package:fscrcpy/core/scrcpy/scrcpy_error_diagnoser.dart';
import 'package:fscrcpy/core/scrcpy/scrcpy_launch_config.dart';
import 'package:fscrcpy/core/storage/app_data_paths.dart';
import 'package:fscrcpy/core/storage/app_settings_store.dart';
import 'package:fscrcpy/features/mirroring/mirror_session_notifier.dart';
import 'package:path/path.dart' as p;

void main() {
  group('ScrcpyArgsBuilder', () {
    test('includes scrcpy 3.x virtual display and start-app flags when supported',
        () {
      const cap3 = ScrcpyCapability(
        major: 3,
        minor: 1,
        patch: 0,
        rawVersion: 'scrcpy 3.1',
      );
      final config = ScrcpyLaunchConfig.dailyDev().copyWith(
        videoCodec: ScrcpyVideoCodec.h265,
        turnScreenOff: true,
        useNewDisplay: true,
        newDisplaySpec: '1080x2400/420',
        startApp: '+com.android.settings',
      );

      final args = ScrcpyArgsBuilder.build(
        config: config,
        serial: 'R3CN10ABCDE',
        windowTitle: 'Pixel 8',
        capability: cap3,
      );

      expect(args, containsAllInOrder(['-s', 'R3CN10ABCDE']));
      expect(args, containsAllInOrder(['--video-codec', 'h265']));
      expect(args, contains('--turn-screen-off'));
      expect(args, contains('--new-display=1080x2400/420'));
      expect(args, contains('--start-app=+com.android.settings'));
    });

    test('strips 3.x-only flags when running against scrcpy 2.x', () {
      const cap2 = ScrcpyCapability(
        major: 2,
        minor: 4,
        patch: 0,
        rawVersion: 'scrcpy 2.4',
      );
      final config = ScrcpyLaunchConfig.dailyDev().copyWith(
        enableAudio: false,
        useNewDisplay: true,
        startApp: '+com.android.settings',
      );

      final args = ScrcpyArgsBuilder.build(
        config: config,
        serial: '192.168.1.25:5555',
        windowTitle: 'Test',
        capability: cap2,
      );

      expect(args, contains('--no-audio'));
      expect(args.any((a) => a.startsWith('--new-display')), isFalse);
      expect(args.any((a) => a.startsWith('--start-app')), isFalse);
    });

    test('applies auto initial window height and prefers remembered window bounds',
        () {
      const cap = ScrcpyCapability(
        major: 5,
        minor: 1,
        patch: 0,
        rawVersion: 'scrcpy 5.1',
      );

      final autoArgs = ScrcpyArgsBuilder.build(
        config: ScrcpyLaunchConfig.dailyDev(),
        serial: '9defb867',
        windowTitle: 'MI 9',
        capability: cap,
        suggestedAutoWindowHeight: 820,
      );
      expect(autoArgs, containsAllInOrder(['--window-height', '820']));

      final rememberedArgs = ScrcpyArgsBuilder.build(
        config: ScrcpyLaunchConfig.dailyDev().copyWith(
          rememberWindowBounds: true,
          savedWindowX: 420,
          savedWindowY: 110,
          savedWindowWidth: 390,
          savedWindowHeight: 844,
        ),
        serial: '9defb867',
        windowTitle: 'MI 9',
        capability: cap,
        suggestedAutoWindowHeight: 820,
      );
      expect(rememberedArgs, containsAllInOrder(['--window-height', '844']));
      expect(rememberedArgs, containsAllInOrder(['--window-x', '420']));
      expect(rememberedArgs, containsAllInOrder(['--window-y', '110']));
      expect(rememberedArgs, contains('--keyboard=uhid'));
    });

    test('emits version-safe --keyboard and --prefer-text flags', () {
      const cap5 = ScrcpyCapability(
        major: 5,
        minor: 1,
        patch: 0,
        rawVersion: 'scrcpy 5.1',
      );
      const cap23 = ScrcpyCapability(
        major: 2,
        minor: 3,
        patch: 0,
        rawVersion: 'scrcpy 2.3',
      );

      final uhidArgs = ScrcpyArgsBuilder.build(
        config: ScrcpyLaunchConfig.dailyDev(),
        serial: 'dev1',
        windowTitle: 'Dev1',
        capability: cap5,
      );
      expect(uhidArgs, contains('--keyboard=uhid'));
      expect(uhidArgs, isNot(contains('--prefer-text')));

      final sdkPreferArgs = ScrcpyArgsBuilder.build(
        config: ScrcpyLaunchConfig.dailyDev().copyWith(
          keyboardMode: ScrcpyKeyboardMode.sdk,
          preferText: true,
        ),
        serial: 'dev1',
        windowTitle: 'Dev1',
        capability: cap5,
      );
      expect(sdkPreferArgs, contains('--keyboard=sdk'));
      expect(sdkPreferArgs, contains('--prefer-text'));

      final legacyArgs = ScrcpyArgsBuilder.build(
        config: ScrcpyLaunchConfig.dailyDev(),
        serial: 'dev1',
        windowTitle: 'Dev1',
        capability: cap23,
      );
      expect(legacyArgs.any((a) => a.startsWith('--keyboard=')), isFalse);

      final noControlArgs = ScrcpyArgsBuilder.build(
        config: ScrcpyLaunchConfig.dailyDev().copyWith(noControl: true),
        serial: 'dev1',
        windowTitle: 'Dev1',
        capability: cap5,
      );
      expect(noControlArgs.any((a) => a.startsWith('--keyboard=')), isFalse);

      // Default config keeps full on-screen virtual keyboard height for QA testing.
      final defaultCfg = ScrcpyLaunchConfig.dailyDev();
      expect(defaultCfg.keepSoftKeyboard, isTrue);
      final roundTrip = ScrcpyLaunchConfig.fromJson(
        defaultCfg.copyWith(keepSoftKeyboard: false).toJson(),
      );
      expect(roundTrip.keepSoftKeyboard, isFalse);
      final legacyJson = Map<String, dynamic>.from(defaultCfg.toJson())
        ..remove('keepSoftKeyboard');
      expect(ScrcpyLaunchConfig.fromJson(legacyJson).keepSoftKeyboard, isTrue);
    });
  });

  group('ScrcpyErrorDiagnoser', () {
    test('diagnoses MediaCodec failures with H.264 quick fix', () {
      final diagnosis = ScrcpyErrorDiagnoser.diagnose(const [
        '[stderr] ERROR: MediaCodec configure failed',
      ]);
      expect(diagnosis, isNotNull);
      expect(diagnosis!.quickFix, ScrcpyQuickFixAction.fallbackToH264);
    });

    test('diagnoses adb reverse failures with force-adb-forward quick fix', () {
      final diagnosis = ScrcpyErrorDiagnoser.diagnose(const [
        '[stderr] WARN: adb reverse failed, server connection failed',
      ]);
      expect(diagnosis, isNotNull);
      expect(diagnosis!.quickFix, ScrcpyQuickFixAction.enableAdbForward);
    });

    test('diagnoses UHID keyboard failures with SDK fallback quick fix', () {
      final diagnosis = ScrcpyErrorDiagnoser.diagnose(const [
        '[stderr] ERROR: Could not open /dev/uhid: Permission denied',
      ]);
      expect(diagnosis, isNotNull);
      expect(diagnosis!.quickFix, ScrcpyQuickFixAction.fallbackKeyboardToSdk);
    });
  });

  group('RuntimeManager helpers', () {
    test('parses SHA256SUMS.txt accurately', () {
      const sample = '''
0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef  scrcpy-win64-v3.1.zip
fedcba9876543210fedcba9876543210fedcba9876543210fedcba9876543210  scrcpy-macos-aarch64-v3.1.tar.gz
''';
      expect(
        RuntimeManager.parseSha256ForAsset(sample, 'scrcpy-win64-v3.1.zip'),
        '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef',
      );
      expect(
        RuntimeManager.parseSha256ForAsset(sample, 'missing.zip'),
        isNull,
      );
    });

    test('compares semantic versions cleanly', () {
      expect(RuntimeManager.compareVersions('3.2', '3.1.9'), greaterThan(0));
      expect(RuntimeManager.compareVersions('v3.1.0', '3.1'), equals(0));
      expect(
        RuntimeManager.compareVersions('2.7', '3.0'),
        lessThan(0),
      );
    });
  });

  group('BinaryManager Android Studio ADB alignment', () {
    test('parses ADB protocol version and platform-tools revision cleanly', () {
      const output = '''
Android Debug Bridge version 1.0.41
Version 37.0.1-15733141
Installed as C:\\Users\\Dev\\AppData\\Local\\Android\\Sdk\\platform-tools\\adb.exe
Running on Windows 10.0.26100
''';
      expect(BinaryManager.parseAdbVersion(output), '1.0.41');
      expect(BinaryManager.parseAdbProtocolVersion(output), 41);
      expect(BinaryManager.parseAdbPackageVersion(output), '37.0.1-15733141');
    });

    test('extracts Android SDK homePath from Android Studio jdk.table.xml', () {
      const xml = r'''
<application>
  <component name="ProjectJdkTable">
    <jdk version="2">
      <name value="jbr-21" />
      <type value="JavaSDK" />
      <homePath value="$USER_HOME$/jbr" />
    </jdk>
    <jdk version="2">
      <name value="Android API 36, extension level 17 Platform" />
      <type value="Android SDK" />
      <homePath value="$USER_HOME$/AppData/Local/Android/Sdk" />
    </jdk>
    <jdk version="2">
      <name value="Custom D SDK" />
      <type value="Android SDK" />
      <homePath value="D:/Android/Sdk" />
    </jdk>
  </component>
</application>
''';
      final paths = BinaryManager.parseAndroidStudioSdkPathsFromJdkTable(
        xml,
        userHome: r'C:\Users\Dev',
      );
      expect(paths, hasLength(2));
      expect(paths[0], p.normalize('C:/Users/Dev/AppData/Local/Android/Sdk'));
      expect(paths[1], p.normalize('D:/Android/Sdk'));
    });

    test('classifies aligned, protocol conflict, revision mismatch, and match',
        () {
      const studioAdb = BinaryInfo(
        name: 'adb',
        path: r'C:\Android\Sdk\platform-tools\adb.exe',
        version: '1.0.41',
        rawOutput: '',
        source: BinarySource.custom,
        protocolVersion: 41,
        packageVersion: '37.0.1-15733141',
      );

      // Exact same path -> aligned
      final aligned = BinaryManager.compareAdbAlignment(
        activeAdb: studioAdb,
        studioAdb: studioAdb,
        discoverySource: 'Android Studio',
      );
      expect(aligned.status, AdbAlignmentStatus.aligned);
      expect(aligned.canOneClickAlign, isFalse);
      expect(aligned.hasConflictOrMismatch, isFalse);

      // Different protocol version -> severe conflict
      const oldProtoAdb = BinaryInfo(
        name: 'adb',
        path: r'D:\fScrcpy\runtime\adb.exe',
        version: '1.0.40',
        rawOutput: '',
        source: BinarySource.bundled,
        protocolVersion: 40,
        packageVersion: '28.0.2-5303910',
      );
      final conflict = BinaryManager.compareAdbAlignment(
        activeAdb: oldProtoAdb,
        studioAdb: studioAdb,
      );
      expect(conflict.status, AdbAlignmentStatus.protocolConflict);
      expect(conflict.isProtocolConflict, isTrue);
      expect(conflict.canOneClickAlign, isTrue);

      // Same protocol, different platform-tools revision -> revision mismatch
      const olderRevAdb = BinaryInfo(
        name: 'adb',
        path: r'D:\fScrcpy\runtime\adb.exe',
        version: '1.0.41',
        rawOutput: '',
        source: BinarySource.bundled,
        protocolVersion: 41,
        packageVersion: '35.0.2-12147458',
      );
      final revDiff = BinaryManager.compareAdbAlignment(
        activeAdb: olderRevAdb,
        studioAdb: studioAdb,
      );
      expect(revDiff.status, AdbAlignmentStatus.revisionMismatch);
      expect(revDiff.hasConflictOrMismatch, isTrue);
      expect(revDiff.canOneClickAlign, isTrue);

      // Same protocol & revision, different path -> sameVersionDifferentPath
      const matchingBundled = BinaryInfo(
        name: 'adb',
        path: r'D:\fScrcpy\runtime\adb.exe',
        version: '1.0.41',
        rawOutput: '',
        source: BinarySource.bundled,
        protocolVersion: 41,
        packageVersion: '37.0.1-99999999',
      );
      final sameVer = BinaryManager.compareAdbAlignment(
        activeAdb: matchingBundled,
        studioAdb: studioAdb,
      );
      expect(sameVer.status, AdbAlignmentStatus.sameVersionDifferentPath);
      expect(sameVer.hasConflictOrMismatch, isFalse);
      expect(sameVer.canOneClickAlign, isTrue);

      // No SDK found
      final missing = BinaryManager.compareAdbAlignment(
        activeAdb: matchingBundled,
        studioAdb: null,
      );
      expect(missing.status, AdbAlignmentStatus.sdkNotFound);
      expect(missing.canOneClickAlign, isFalse);
    });
  });

  group('AdbCliRunner.parseMdnsServices', () {
    test('parses pairing and connect services', () {
      const out = '''
List of discovered mdns services
fscrcpy-abc123\t_adb-tls-pairing._tcp\t192.168.1.25:38911
adb-R3CN10ABCDE-xyz\t_adb-tls-connect._tcp\t192.168.1.25:42105
''';
      final services = AdbCliRunner.parseMdnsServices(out);
      expect(services, hasLength(2));
      expect(services[0].isPairing, isTrue);
      expect(services[0].serviceName, 'fscrcpy-abc123');
      expect(services[0].address, '192.168.1.25:38911');
      expect(services[1].isConnect, isTrue);
    });
  });

  group('MirrorSessionRecord.hasConfigDrift & AppSettings', () {
    test('detects launch-affecting config drift but ignores window geometry',
        () {
      final base = ScrcpyLaunchConfig.dailyDev();
      final record = MirrorSessionRecord(
        sessionId: 's1',
        deviceUid: 'uid1',
        deviceSerial: 'ser1',
        deviceName: 'Pixel',
        config: base,
        state: MirrorSessionState.running,
        startedAt: DateTime(2026),
        mouseBindPreset: ScrcpyMouseBindPreset.standard,
      );

      // Geometry / auto-hide / rememberWindowBounds changes should NOT trigger restart.
      final geometryOnly = base.copyWith(
        savedWindowX: 120,
        savedWindowY: 80,
        savedWindowWidth: 400,
        savedWindowHeight: 820,
        autoHideOnTopEdge: false,
        rememberWindowBounds: false,
      );
      expect(
        record.hasConfigDrift(geometryOnly, ScrcpyMouseBindPreset.standard),
        isFalse,
      );

      // Bitrate / FPS / codec / mouse-bind changes SHOULD trigger hot-restart prompt.
      expect(
        record.hasConfigDrift(
          base.copyWith(videoBitRateMbps: 16),
          ScrcpyMouseBindPreset.standard,
        ),
        isTrue,
      );
      expect(
        record.hasConfigDrift(base, ScrcpyMouseBindPreset.recentsOnMiddle),
        isTrue,
      );
    });

    test('persists autoReconnectMirror in AppSettings JSON round-trip', () {
      const enabled = AppSettings(autoReconnectMirror: true);
      final restored = AppSettings.fromJson(enabled.toJson());
      expect(restored.autoReconnectMirror, isTrue);

      final defaulted = AppSettings.fromJson(const <String, dynamic>{});
      expect(defaulted.autoReconnectMirror, isFalse);
    });

    test('uses crisp 1920px 12Mbps global default and isolates window bounds',
        () {
      const defaults = AppSettings();
      final cfgA = defaults.mirrorConfigFor('uid_a');
      expect(cfgA.maxSize, 1920);
      expect(cfgA.videoBitRateMbps, 12);
      expect(cfgA.maxFps, 60);
      expect(cfgA.videoCodec, ScrcpyVideoCodec.h264);

      final updated = defaults.copyWith(
        globalMirrorConfig: ScrcpyLaunchConfig.highQuality(),
        deviceWindowBounds: const {
          'uid_a': DeviceWindowBounds(x: 100, y: 80, width: 420, height: 900),
          'uid_b': DeviceWindowBounds(x: 560, y: 80, width: 410, height: 880),
        },
      );

      final restored = AppSettings.fromJson(updated.toJson());
      final resolvedA = restored.mirrorConfigFor('uid_a');
      final resolvedB = restored.mirrorConfigFor('uid_b');
      final resolvedC = restored.mirrorConfigFor('uid_c');

      expect(resolvedA.maxSize, 0);
      expect(resolvedA.videoBitRateMbps, 16);
      expect(resolvedA.savedWindowX, 100);
      expect(resolvedA.savedWindowWidth, 420);

      expect(resolvedB.maxSize, 0);
      expect(resolvedB.videoBitRateMbps, 16);
      expect(resolvedB.savedWindowX, 560);
      expect(resolvedB.savedWindowWidth, 410);

      expect(resolvedC.maxSize, 0);
      expect(resolvedC.videoBitRateMbps, 16);
      expect(resolvedC.hasSavedWindowBounds, isFalse);
    });

    test('migrates legacy v1 untouched 1280/8M configs to global 1920/12M', () {
      final legacyJson = <String, dynamic>{
        'deviceMirrorConfigs': <String, dynamic>{
          'uid_1': <String, dynamic>{
            'presetName': '日常开发',
            'maxSize': 1280,
            'videoBitRateMbps': 8,
            'maxFps': 60,
            'videoCodec': 'h264',
            'enableAudio': true,
            'stayAwake': true,
            'savedWindowX': 220,
            'savedWindowY': 90,
            'savedWindowWidth': 400,
            'savedWindowHeight': 860,
          },
        },
      };

      final migrated = AppSettings.fromJson(legacyJson);
      final cfg = migrated.mirrorConfigFor('uid_1');
      expect(cfg.maxSize, 1920);
      expect(cfg.videoBitRateMbps, 12);
      expect(cfg.savedWindowX, 220);
      expect(cfg.savedWindowWidth, 400);
    });

    test('migrates legacy v1 customized config to global while keeping bounds',
        () {
      final legacyCustomJson = <String, dynamic>{
        'deviceMirrorConfigs': <String, dynamic>{
          'uid_main': <String, dynamic>{
            'presetName': '自定义',
            'maxSize': 1600,
            'videoBitRateMbps': 16,
            'maxFps': 90,
            'videoCodec': 'h264',
            'turnScreenOff': true,
            'savedWindowX': 120,
            'savedWindowY': 60,
            'savedWindowWidth': 380,
            'savedWindowHeight': 820,
          },
          'uid_old': <String, dynamic>{
            'presetName': '日常开发',
            'maxSize': 1280,
            'videoBitRateMbps': 8,
            'maxFps': 60,
            'videoCodec': 'h264',
          },
        },
      };

      final migrated = AppSettings.fromJson(legacyCustomJson);
      expect(migrated.mirrorConfigFor('uid_new').maxSize, 1600);
      expect(migrated.mirrorConfigFor('uid_new').maxFps, 90);
      expect(migrated.mirrorConfigFor('uid_new').turnScreenOff, isTrue);
      expect(migrated.mirrorConfigFor('uid_main').savedWindowWidth, 380);
      expect(migrated.mirrorConfigFor('uid_new').hasSavedWindowBounds, isFalse);
    });
  });

  group('AppDataPaths portable mode', () {
    test('uses portable_data when portable.flag exists beside executable',
        () async {
      final tmp = await Directory.systemTemp.createTemp('fscrcpy_portable_');
      final fallback = await Directory.systemTemp.createTemp('fscrcpy_fb_');
      try {
        // Without marker, uses fallback OS app-support dir.
        final standard = await AppDataPaths.resolveAppDataDir(
          executableDir: tmp.path,
          fallbackProvider: () async => fallback,
        );
        expect(standard.path, fallback.path);

        // Creating portable.flag switches cleanly into <exeDir>/portable_data.
        await File(p.join(tmp.path, AppDataPaths.portableMarkerFileName))
            .writeAsString('portable');
        final portable = await AppDataPaths.resolveAppDataDir(
          executableDir: tmp.path,
          fallbackProvider: () async => fallback,
        );
        expect(
          portable.path,
          p.join(tmp.path, AppDataPaths.portableDataDirName),
        );
        expect(await portable.exists(), isTrue);
      } finally {
        await tmp.delete(recursive: true);
        await fallback.delete(recursive: true);
      }
    });
  });
}
