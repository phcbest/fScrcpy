import 'dart:convert';
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fscrcpy/core/storage/app_settings_store.dart';
import 'package:fscrcpy/core/update/app_update_manager.dart';
import 'package:fscrcpy/core/update/app_update_models.dart';
import 'package:path/path.dart' as p;

void main() {
  group('AppUpdateManager.compareSemVer', () {
    test('orders prereleases and stable releases per SemVer 2.0', () {
      expect(AppUpdateManager.compareSemVer('1.0.0-alpha.1', '1.0.0-beta.1'), lessThan(0));
      expect(AppUpdateManager.compareSemVer('1.0.0-beta.2', '1.0.0-beta.10'), lessThan(0));
      expect(AppUpdateManager.compareSemVer('1.0.0-beta.9', '1.0.0-rc.1'), lessThan(0));
      expect(AppUpdateManager.compareSemVer('1.0.0-rc.1', '1.0.0'), lessThan(0));
      expect(AppUpdateManager.compareSemVer('1.0.0', '1.0.0-beta.2'), greaterThan(0));
      expect(AppUpdateManager.compareSemVer('v1.0.1', '1.0.0'), greaterThan(0));
      expect(AppUpdateManager.compareSemVer('1.0.0-beta.2+3', '1.0.0-beta.2+9'), 0);
    });
  });

  group('AppSettings update preferences persistence', () {
    test('round-trips autoCheckAppUpdates and includePrereleaseUpdates', () {
      const original = AppSettings(
        autoCheckAppUpdates: false,
        includePrereleaseUpdates: true,
      );
      final restored = AppSettings.fromJson(original.toJson());
      expect(restored.autoCheckAppUpdates, isFalse);
      expect(restored.includePrereleaseUpdates, isTrue);
    });
  });

  group('AppUpdateManager loopback E2E', () {
    late Directory tempRoot;
    late HttpServer server;
    late List<int> zipBytes;
    late String zipSha256;
    var serveTamperedChecksum = false;

    setUp(() async {
      tempRoot = await Directory.systemTemp.createTemp('fscrcpy_update_test_');
      serveTamperedChecksum = false;

      // Build a synthetic valid portable update archive containing fscrcpy.exe,
      // data/flutter_assets, and portable.flag (which MUST be stripped on stage).
      final exeName = Platform.isWindows ? 'fscrcpy.exe' : 'fscrcpy';
      final archive = Archive();
      void addText(String path, String content) {
        final bytes = utf8.encode(content);
        archive.addFile(ArchiveFile(path, bytes.length, bytes));
      }

      addText('fScrcpy-v1.1.0-portable/$exeName', 'dummy-binary-payload');
      addText('fScrcpy-v1.1.0-portable/data/flutter_assets/version.txt', '1.1.0');
      addText(
        'fScrcpy-v1.1.0-portable/portable.flag',
        'marker-that-must-be-stripped',
      );
      zipBytes = ZipEncoder().encode(archive);
      zipSha256 = sha256.convert(zipBytes).toString().toLowerCase();

      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      final baseUrl = 'http://127.0.0.1:${server.port}';

      server.listen((req) async {
        final path = req.uri.path;
        if (path == '/releases') {
          final payload = [
            {
              'tag_name': 'v1.2.0-beta.1',
              'draft': false,
              'prerelease': true,
              'body': 'Beta preview notes',
              'html_url': '$baseUrl/tag/v1.2.0-beta.1',
              'assets': [
                {
                  'name': 'fScrcpy-v1.2.0-beta.1-windows-x64-portable.zip',
                  'browser_download_url': '$baseUrl/assets/beta.zip',
                  'size': zipBytes.length,
                },
                {
                  'name': 'SHA256SUMS.txt',
                  'browser_download_url': '$baseUrl/assets/SHA256SUMS.txt',
                },
              ],
            },
            {
              'tag_name': 'v1.1.0',
              'draft': false,
              'prerelease': false,
              'body': 'Stable release notes',
              'html_url': '$baseUrl/tag/v1.1.0',
              'assets': [
                {
                  'name': 'fScrcpy-v1.1.0-windows-x64-portable.zip',
                  'browser_download_url': '$baseUrl/assets/stable.zip',
                  'size': zipBytes.length,
                },
                {
                  'name': 'fScrcpy-v1.1.0-windows-x64-setup.exe',
                  'browser_download_url': '$baseUrl/assets/stable-setup.exe',
                  'size': 1024,
                },
                {
                  'name': 'SHA256SUMS.txt',
                  'browser_download_url': '$baseUrl/assets/SHA256SUMS.txt',
                },
              ],
            },
          ];
          req.response
            ..statusCode = HttpStatus.ok
            ..headers.contentType = ContentType.json
            ..write(jsonEncode(payload));
          await req.response.close();
          return;
        }
        if (path == '/assets/stable.zip' || path == '/assets/beta.zip') {
          req.response
            ..statusCode = HttpStatus.ok
            ..headers.contentLength = zipBytes.length
            ..add(zipBytes);
          await req.response.close();
          return;
        }
        if (path == '/assets/SHA256SUMS.txt') {
          final hash = serveTamperedChecksum ? ('0' * 64) : zipSha256;
          req.response
            ..statusCode = HttpStatus.ok
            ..write(
              '$hash  fScrcpy-v1.1.0-windows-x64-portable.zip\n'
              '$hash  fScrcpy-v1.2.0-beta.1-windows-x64-portable.zip\n',
            );
          await req.response.close();
          return;
        }
        req.response.statusCode = HttpStatus.notFound;
        await req.response.close();
      });
    });

    tearDown(() async {
      await server.close(force: true);
      if (await tempRoot.exists()) {
        await tempRoot.delete(recursive: true);
      }
    });

    test('respects prerelease toggle when selecting latest release', () async {
      final installDir = Directory(p.join(tempRoot.path, 'app'))..createSync();
      final exeName = Platform.isWindows ? 'fscrcpy.exe' : 'fscrcpy';
      final manager = AppUpdateManager(
        releasesApiUrl: 'http://127.0.0.1:${server.port}/releases',
        currentVersion: '1.0.0-beta.2',
        platformKeyOverride: 'windows_x64',
        executablePathOverride: p.join(installDir.path, exeName),
        tempRootProvider: () async => tempRoot,
      );

      final stable = await manager.checkLatestRelease(includePrerelease: false);
      expect(stable?.version, '1.1.0');
      expect(stable?.isPrerelease, isFalse);

      final beta = await manager.checkLatestRelease(includePrerelease: true);
      expect(beta?.version, '1.2.0-beta.1');
      expect(beta?.isPrerelease, isTrue);
    });

    test('downloads, verifies SHA-256, extracts, and strips portable.flag',
        () async {
      final installDir = Directory(p.join(tempRoot.path, 'app'))..createSync();
      final exeName = Platform.isWindows ? 'fscrcpy.exe' : 'fscrcpy';
      final manager = AppUpdateManager(
        releasesApiUrl: 'http://127.0.0.1:${server.port}/releases',
        currentVersion: '1.0.0',
        platformKeyOverride: 'windows_x64',
        executablePathOverride: p.join(installDir.path, exeName),
        tempRootProvider: () async => tempRoot,
      );

      final release = await manager.checkLatestRelease(includePrerelease: false);
      expect(release, isNotNull);

      // Regression guard: pass an onProgress closure capturing an unsendable
      // Timer to ensure Isolate.run never drags the enclosing method context.
      final dummyTimer = Stream<void>.empty().listen((_) {});
      addTearDown(dummyTimer.cancel);
      final stages = <AppUpdateStage>[];
      final staged = await manager.downloadAndStageUpdate(
        release!,
        onProgress: (p) {
          dummyTimer.isPaused;
          stages.add(p.stage);
        },
      );
      expect(stages, contains(AppUpdateStage.staging));
      expect(staged.applyMode, AppUpdateApplyMode.inPlaceReplace);
      expect(staged.sha256Hash, zipSha256);
      expect(staged.stagedPayloadDir, isNotNull);
      expect(
        await File(p.join(staged.stagedPayloadDir!, exeName)).exists(),
        isTrue,
      );
      expect(
        await File(p.join(staged.stagedPayloadDir!, 'portable.flag')).exists(),
        isFalse,
      );
    });

    test('rejects tampered archives with SHA-256 mismatch', () async {
      serveTamperedChecksum = true;
      final installDir = Directory(p.join(tempRoot.path, 'app'))..createSync();
      final exeName = Platform.isWindows ? 'fscrcpy.exe' : 'fscrcpy';
      final manager = AppUpdateManager(
        releasesApiUrl: 'http://127.0.0.1:${server.port}/releases',
        currentVersion: '1.0.0',
        platformKeyOverride: 'windows_x64',
        executablePathOverride: p.join(installDir.path, exeName),
        tempRootProvider: () async => tempRoot,
      );

      final release = await manager.checkLatestRelease(includePrerelease: false);
      expect(release, isNotNull);

      await expectLater(
        manager.downloadAndStageUpdate(release!),
        throwsA(
          isA<AppUpdateException>().having(
            (e) => e.message,
            'message',
            contains('SHA-256 mismatch'),
          ),
        ),
      );
    });
  });
}
