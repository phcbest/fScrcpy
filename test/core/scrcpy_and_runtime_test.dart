import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:fscrcpy/core/adb/adb_cli_runner.dart';
import 'package:fscrcpy/core/binary/binary_info.dart';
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
      expect(RuntimeManager.compareVersions('2.7', '3.0'), lessThan(0));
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
