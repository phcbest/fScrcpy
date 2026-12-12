import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fscrcpy/core/binary/binary_info.dart';
import 'package:fscrcpy/core/binary/runtime_manager.dart';
import 'package:fscrcpy/core/binary/runtime_models.dart';
import 'package:path/path.dart' as p;

/// Builds an in-memory platform-appropriate scrcpy release zip archive
/// containing `scrcpy(.exe)`, `scrcpy-server`, and `adb(.exe)` under a top folder.
Uint8List _buildMockScrcpyZip({
  required String version,
  bool includeServer = true,
  int paddingBytes = 0,
}) {
  final archive = Archive();
  final scrcpyName = Platform.isWindows ? 'scrcpy.exe' : 'scrcpy';
  final adbName = Platform.isWindows ? 'adb.exe' : 'adb';
  final rootFolder = 'scrcpy-win64-v$version';

  void addText(String relativePath, String content) {
    final bytes = utf8.encode(content);
    archive.addFile(ArchiveFile('$rootFolder/$relativePath', bytes.length, bytes));
  }

  addText(scrcpyName, 'MOCK_SCRCPY_BINARY_$version');
  addText(adbName, 'MOCK_ADB_BINARY_$version');
  if (includeServer) {
    addText('scrcpy-server', 'MOCK_SCRCPY_SERVER_$version');
  }
  if (paddingBytes > 0) {
    final pad = Uint8List(paddingBytes);
    archive.addFile(ArchiveFile('$rootFolder/payload.bin', pad.length, pad));
  }

  final encoded = ZipEncoder().encode(archive);
  return Uint8List.fromList(encoded);
}

String _sha256Hex(Uint8List bytes) => sha256.convert(bytes).toString();

String _platformAssetName(String version) {
  if (Platform.isWindows) return 'scrcpy-win64-v$version.zip';
  if (Platform.isMacOS) {
    final arch = Platform.version.toLowerCase().contains('arm64')
        ? 'aarch64'
        : 'x86_64';
    return 'scrcpy-macos-$arch-v$version.tar.gz';
  }
  return 'scrcpy-linux-x86_64-v$version.tar.gz';
}

String _platformManifestKey() {
  if (Platform.isWindows) return 'windows_x64';
  if (Platform.isMacOS) {
    return Platform.version.toLowerCase().contains('arm64')
        ? 'macos_arm64'
        : 'macos_x64';
  }
  return 'linux_x64';
}

void main() {
  late Directory tempWorkspace;
  late Directory runtimeRoot;
  late Directory bundledDir;
  late HttpServer mockServer;

  // Dynamic mock server routes mutated per test case
  late Map<String, Future<void> Function(HttpRequest request)> routes;

  setUp(() async {
    tempWorkspace =
        await Directory.systemTemp.createTemp('fscrcpy_runtime_test_');
    runtimeRoot = Directory(p.join(tempWorkspace.path, 'managed_runtime'));
    bundledDir = Directory(p.join(tempWorkspace.path, 'bundled_runtime'));
    await runtimeRoot.create(recursive: true);
    await bundledDir.create(recursive: true);

    // Seed a standard bundled baseline runtime (scrcpy + adb + server)
    final scrcpyName = Platform.isWindows ? 'scrcpy.exe' : 'scrcpy';
    final adbName = Platform.isWindows ? 'adb.exe' : 'adb';
    await File(p.join(bundledDir.path, scrcpyName))
        .writeAsString('BUNDLED_SCRCPY_5.1');
    await File(p.join(bundledDir.path, adbName)).writeAsString('BUNDLED_ADB');
    await File(p.join(bundledDir.path, 'scrcpy-server'))
        .writeAsString('BUNDLED_SERVER');

    routes = <String, Future<void> Function(HttpRequest)>{};
    mockServer = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    mockServer.listen((request) async {
      final handler = routes[request.uri.path];
      if (handler != null) {
        await handler(request);
      } else {
        request.response
          ..statusCode = HttpStatus.notFound
          ..write('Not Found: ${request.uri.path}');
        await request.response.close();
      }
    });
  });

  tearDown(() async {
    await mockServer.close(force: true);
    if (await tempWorkspace.exists()) {
      await tempWorkspace.delete(recursive: true);
    }
  });

  String serverUrl(String path) =>
      'http://${mockServer.address.address}:${mockServer.port}$path';

  RuntimeManager createManager({
    Future<({int exitCode, String output})> Function(String exePath)?
        smokeTester,
  }) {
    return RuntimeManager(
      rootDirProvider: () async => runtimeRoot,
      bundledDirProvider: () async => bundledDir.path,
      githubLatestApiUrl: serverUrl('/repos/Genymobile/scrcpy/releases/latest'),
      smokeTester: smokeTester ??
          (exePath) async {
            final content = await File(exePath).readAsString();
            final version = content.split('_').last.trim();
            return (
              exitCode: 0,
              output: 'scrcpy $version <https://github.com/Genymobile/scrcpy>',
            );
          },
    );
  }

  group('RuntimeManager download & install lifecycle', () {
    test('falls back to bundled standard runtime before any hot-update',
        () async {
      final manager = createManager();

      final scrcpy = await manager.resolveManagedOrBundled('scrcpy');
      final adb = await manager.resolveManagedOrBundled('adb');

      expect(scrcpy, isNotNull);
      expect(scrcpy!.source, BinarySource.bundled);
      expect(adb, isNotNull);
      expect(adb!.source, BinarySource.bundled);
    });

    test(
        'completes full online update via mock GitHub Releases API with SHA-256 verification',
        () async {
      const targetVersion = '5.2';
      final assetName = _platformAssetName(targetVersion);
      final zipBytes = _buildMockScrcpyZip(version: targetVersion);
      final hash = _sha256Hex(zipBytes);

      routes['/repos/Genymobile/scrcpy/releases/latest'] = (req) async {
        req.response
          ..headers.contentType = ContentType.json
          ..write(
            jsonEncode({
              'tag_name': 'v$targetVersion',
              'published_at': '2026-12-12T00:00:00Z',
              'body': 'Mock release v$targetVersion',
              'assets': [
                {
                  'name': assetName,
                  'size': zipBytes.length,
                  'browser_download_url': serverUrl('/downloads/$assetName'),
                },
                {
                  'name': 'SHA256SUMS.txt',
                  'size': 128,
                  'browser_download_url':
                      serverUrl('/downloads/SHA256SUMS.txt'),
                },
              ],
            }),
          );
        await req.response.close();
      };

      routes['/downloads/$assetName'] = (req) async {
        req.response
          ..headers.contentLength = zipBytes.length
          ..add(zipBytes);
        await req.response.close();
      };

      routes['/downloads/SHA256SUMS.txt'] = (req) async {
        req.response.write('$hash  $assetName\n');
        await req.response.close();
      };

      final manager = createManager();
      final release = await manager.checkLatestRelease();

      expect(release.version, targetVersion);
      expect(release.assetName, assetName);

      final observedStages = <RuntimeUpdateStage>[];
      final installed = await manager.installOnlineRelease(
        release,
        onProgress: (p) => observedStages.add(p.stage),
      );

      expect(installed.version, '5.2.0');
      expect(installed.sha256, hash);
      expect(installed.origin, 'online');
      expect(
        observedStages,
        containsAll([
          RuntimeUpdateStage.downloading,
          RuntimeUpdateStage.verifying,
          RuntimeUpdateStage.extracting,
          RuntimeUpdateStage.validating,
          RuntimeUpdateStage.switching,
          RuntimeUpdateStage.completed,
        ]),
      );

      // Verify 4-tier lookup now resolves to L2 managed hot-updated runtime
      final resolvedScrcpy = await manager.resolveManagedOrBundled('scrcpy');
      final resolvedAdb = await manager.resolveManagedOrBundled('adb');
      expect(resolvedScrcpy?.source, BinarySource.managed);
      expect(resolvedAdb?.source, BinarySource.managed);
      expect(resolvedScrcpy!.path, contains(installed.directoryName));

      // Temporary archive & .part files must be cleaned up
      final downloadsDir = Directory(p.join(runtimeRoot.path, 'downloads'));
      expect(await downloadsDir.list().isEmpty, isTrue);
    });

    test(
        'supports custom manifest upgrade, multi-version rollback, and reset to bundled',
        () async {
      final zip52 = _buildMockScrcpyZip(version: '5.2');
      final zip53 = _buildMockScrcpyZip(version: '5.3');

      routes['/manifest-5.2.json'] = (req) async {
        req.response.write(
          jsonEncode({
            'version': '5.2',
            _platformManifestKey(): {
              'url': serverUrl('/bins/scrcpy-5.2.zip'),
              'assetName': 'scrcpy-5.2.zip',
              'sha256': _sha256Hex(zip52),
              'size': zip52.length,
            },
          }),
        );
        await req.response.close();
      };
      routes['/bins/scrcpy-5.2.zip'] = (req) async {
        req.response
          ..headers.contentLength = zip52.length
          ..add(zip52);
        await req.response.close();
      };

      routes['/manifest-5.3.json'] = (req) async {
        req.response.write(
          jsonEncode({
            'version': '5.3',
            _platformManifestKey(): {
              'url': serverUrl('/bins/scrcpy-5.3.zip'),
              'assetName': 'scrcpy-5.3.zip',
              'sha256': _sha256Hex(zip53),
              'size': zip53.length,
            },
          }),
        );
        await req.response.close();
      };
      routes['/bins/scrcpy-5.3.zip'] = (req) async {
        req.response
          ..headers.contentLength = zip53.length
          ..add(zip53);
        await req.response.close();
      };

      final manager = createManager();

      final rel52 = await manager.checkLatestRelease(
        customManifestUrl: serverUrl('/manifest-5.2.json'),
      );
      await manager.installOnlineRelease(rel52);

      final rel53 = await manager.checkLatestRelease(
        customManifestUrl: serverUrl('/manifest-5.3.json'),
      );
      await manager.installOnlineRelease(rel53);

      var inventory = await manager.getInventory();
      expect(inventory.activeVersion, '5.3.0');
      expect(inventory.installedVersions.map((v) => v.version),
          containsAll(['5.3.0', '5.2.0']));

      // Roll back to v5.2.0
      await manager.switchToVersion('5.2.0');
      inventory = await manager.getInventory();
      expect(inventory.activeVersion, '5.2.0');
      expect(
        (await manager.resolveManagedOrBundled('scrcpy'))?.source,
        BinarySource.managed,
      );

      // Reset to bundled baseline
      await manager.resetToBundledOrSystem();
      inventory = await manager.getInventory();
      expect(inventory.activeVersion, isNull);
      expect(
        (await manager.resolveManagedOrBundled('scrcpy'))?.source,
        BinarySource.bundled,
      );
    });

    test('blocks installation on SHA-256 mismatch without corrupting active runtime',
        () async {
      final goodZip = _buildMockScrcpyZip(version: '5.2');
      final badZip = _buildMockScrcpyZip(version: '5.3');
      final localGoodFile = File(p.join(tempWorkspace.path, 'good-5.2.zip'));
      await localGoodFile.writeAsBytes(goodZip);

      final manager = createManager();
      await manager.installFromLocalArchive(localGoodFile.path);
      expect((await manager.getInventory()).activeVersion, '5.2.0');

      routes['/bad/scrcpy-5.3.zip'] = (req) async {
        req.response
          ..headers.contentLength = badZip.length
          ..add(badZip);
        await req.response.close();
      };

      final tamperedRelease = RuntimeReleaseInfo(
        version: '5.3',
        tagName: 'v5.3',
        assetName: 'scrcpy-5.3.zip',
        downloadUrl: serverUrl('/bad/scrcpy-5.3.zip'),
        expectedSha256: '0' * 64,
      );

      await expectLater(
        () => manager.installOnlineRelease(tamperedRelease),
        throwsA(
          isA<RuntimeUpdateException>().having(
            (e) => e.message,
            'message',
            contains('SHA-256'),
          ),
        ),
      );

      // Previous active version remains intact
      expect((await manager.getInventory()).activeVersion, '5.2.0');
    });

    test('blocks activation when smoke-test fails and preserves previous version',
        () async {
      final zip52 = _buildMockScrcpyZip(version: '5.2');
      final zipBroken = _buildMockScrcpyZip(version: '5.9');
      final file52 = File(p.join(tempWorkspace.path, 'scrcpy-5.2.zip'));
      final fileBroken = File(p.join(tempWorkspace.path, 'scrcpy-5.9.zip'));
      await file52.writeAsBytes(zip52);
      await fileBroken.writeAsBytes(zipBroken);

      final manager = createManager(
        smokeTester: (exePath) async {
          final text = await File(exePath).readAsString();
          if (text.contains('5.9')) {
            return (exitCode: -1073741515, output: 'Missing SDL3.dll');
          }
          return (exitCode: 0, output: 'scrcpy 5.2');
        },
      );

      await manager.installFromLocalArchive(file52.path);
      expect((await manager.getInventory()).activeVersion, '5.2.0');

      await expectLater(
        () => manager.installFromLocalArchive(fileBroken.path),
        throwsA(
          isA<RuntimeUpdateException>().having(
            (e) => e.message,
            'message',
            contains('冒烟自检失败'),
          ),
        ),
      );

      expect((await manager.getInventory()).activeVersion, '5.2.0');
    });

    test('supports cooperative download cancellation and cleans up partial files',
        () async {
      final largeZip =
          _buildMockScrcpyZip(version: '5.4', paddingBytes: 256 * 1024);

      routes['/slow/scrcpy-5.4.zip'] = (req) async {
        req.response.headers.contentLength = largeZip.length;
        const chunkSize = 16 * 1024;
        for (var offset = 0; offset < largeZip.length; offset += chunkSize) {
          final end = (offset + chunkSize > largeZip.length)
              ? largeZip.length
              : offset + chunkSize;
          req.response.add(largeZip.sublist(offset, end));
          await req.response.flush();
          await Future<void>.delayed(const Duration(milliseconds: 40));
        }
        await req.response.close();
      };

      final manager = createManager();
      final cancelToken = RuntimeCancelToken();
      final release = RuntimeReleaseInfo(
        version: '5.4',
        tagName: 'v5.4',
        assetName: 'scrcpy-5.4.zip',
        downloadUrl: serverUrl('/slow/scrcpy-5.4.zip'),
      );

      await expectLater(
        () => manager.installOnlineRelease(
          release,
          cancelToken: cancelToken,
          onProgress: (p) {
            if (p.stage == RuntimeUpdateStage.downloading &&
                p.receivedBytes > 0) {
              cancelToken.cancel();
            }
          },
        ),
        throwsA(isA<RuntimeUpdateException>()),
      );

      final downloadsDir = Directory(p.join(runtimeRoot.path, 'downloads'));
      if (await downloadsDir.exists()) {
        expect(await downloadsDir.list().isEmpty, isTrue);
      }
      expect((await manager.getInventory()).activeVersion, isNull);
    });

    test('installs offline local archive and marks origin as offline',
        () async {
      final zipBytes = _buildMockScrcpyZip(version: '5.1');
      final localArchive =
          File(p.join(tempWorkspace.path, 'scrcpy-win64-v5.1.zip'));
      await localArchive.writeAsBytes(zipBytes);

      final manager = createManager();
      final installed = await manager.installFromLocalArchive(localArchive.path);

      expect(installed.version, '5.1.0');
      expect(installed.origin, 'offline');
      expect(installed.sha256, _sha256Hex(zipBytes));

      final resolved = await manager.resolveManagedOrBundled('scrcpy');
      expect(resolved?.source, BinarySource.managed);
    });
  });
}
