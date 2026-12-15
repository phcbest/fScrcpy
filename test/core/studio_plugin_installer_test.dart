import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fscrcpy/core/bridge/studio_plugin_installer.dart';
import 'package:path/path.dart' as p;

void main() {
  group('StudioPluginInstaller', () {
    late Directory tempRoot;
    late StudioPluginInstaller installer;

    setUp(() async {
      tempRoot = await Directory.systemTemp.createTemp('fscrcpy_as_installer_');
      installer = StudioPluginInstaller();
    });

    tearDown(() async {
      if (await tempRoot.exists()) {
        await tempRoot.delete(recursive: true);
      }
    });

    test('discovers multi-version Android Studio targets sorted newest first',
        () async {
      final appData = Directory(p.join(tempRoot.path, 'Roaming'));
      final oldStudio = Directory(
        p.join(appData.path, 'Google', 'AndroidStudio2025.3.1'),
      );
      final newStudio = Directory(
        p.join(appData.path, 'Google', 'AndroidStudio2026.2.1'),
      );
      await oldStudio.create(recursive: true);
      await newStudio.create(recursive: true);

      // Mark newer Studio as running (.lock) and disabled plugin entry.
      await File(p.join(newStudio.path, '.lock')).writeAsString('1234');
      await File(p.join(newStudio.path, 'disabled_plugins.txt'))
          .writeAsString('some.other.plugin\ncom.fscrcpy.companion\n');

      // Seed old version JAR inside oldStudio.
      final oldLib = Directory(
        p.join(
          oldStudio.path,
          'plugins',
          StudioPluginInstaller.pluginFolderName,
          'lib',
        ),
      );
      await oldLib.create(recursive: true);
      await File(
        p.join(oldLib.path, 'fscrcpy-android-studio-companion-0.9.0.jar'),
      ).writeAsBytes(<int>[1, 2, 3]);

      final targets = await installer.discoverTargets(
        environment: <String, String>{'APPDATA': appData.path},
        platformOverride: 'windows',
      );

      expect(targets, hasLength(2));
      expect(targets[0].displayName, 'Android Studio 2026.2.1');
      expect(targets[0].isInstalled, isFalse);
      expect(targets[0].isStudioRunning, isTrue);
      expect(targets[0].isDisabledInConfig, isTrue);

      expect(targets[1].displayName, 'Android Studio 2025.3.1');
      expect(targets[1].isInstalled, isTrue);
      expect(targets[1].installedVersion, '0.9.0');
      expect(targets[1].isUpToDate('1.0.0'), isFalse);
    });

    test('bundled ZIP version matches plugins/android-studio/gradle.properties',
        () async {
      final propsFile = File(
        p.join(
          Directory.current.path,
          'plugins',
          'android-studio',
          'gradle.properties',
        ),
      );
      expect(await propsFile.exists(), isTrue);
      final propsLines = await propsFile.readAsLines();
      final declaredVersion = propsLines
          .map((l) => l.trim())
          .firstWhere((l) => l.startsWith('pluginVersion='))
          .substring('pluginVersion='.length)
          .trim();

      final assetFile = File(
        p.join(
          Directory.current.path,
          'assets',
          'plugins',
          'fscrcpy-android-studio-companion.zip',
        ),
      );
      expect(await assetFile.exists(), isTrue);
      final bundledVersion = await installer.resolveBundledPluginVersion(
        zipBytesOverride: await assetFile.readAsBytes(),
      );

      expect(
        bundledVersion,
        declaredVersion,
        reason:
            'Run ./scripts/sync_studio_plugin.ps1 (or .sh) so assets/plugins/fscrcpy-android-studio-companion.zip matches gradle.properties.',
      );
    });

    test('installs real bundled ZIP, upgrades old JAR, re-enables, and uninstalls',
        () async {
      final assetFile = File(
        p.join(
          Directory.current.path,
          'assets',
          'plugins',
          'fscrcpy-android-studio-companion.zip',
        ),
      );
      expect(await assetFile.exists(), isTrue,
          reason: 'Bundled plugin ZIP asset must exist in repo');
      final realZipBytes = await assetFile.readAsBytes();
      final bundledVersion = await installer.resolveBundledPluginVersion(
        zipBytesOverride: realZipBytes,
      );
      expect(bundledVersion, isNotEmpty);
      expect(bundledVersion, isNot('unknown'));

      final appData = Directory(p.join(tempRoot.path, 'Roaming'));
      final studioDir = Directory(
        p.join(appData.path, 'Google', 'AndroidStudio2026.2.1'),
      );
      await studioDir.create(recursive: true);
      final disabledFile = File(p.join(studioDir.path, 'disabled_plugins.txt'));
      await disabledFile.writeAsString(
        'other.plugin\ncom.fscrcpy.companion\nthird.plugin\n',
      );

      // Seed an outdated 0.8.0 jar to verify clean replacement on install.
      final staleJar = File(
        p.join(
          studioDir.path,
          'plugins',
          StudioPluginInstaller.pluginFolderName,
          'lib',
          'fscrcpy-android-studio-companion-0.8.0.jar',
        ),
      );
      await staleJar.parent.create(recursive: true);
      await staleJar.writeAsBytes(<int>[9, 9, 9]);

      final discovered = await installer.discoverTargets(
        environment: <String, String>{'APPDATA': appData.path},
        platformOverride: 'windows',
      );
      expect(discovered, hasLength(1));

      final outcomes = await installer.installToTargets(
        discovered,
        zipBytesOverride: realZipBytes,
      );
      expect(outcomes, hasLength(1));
      expect(outcomes.first.ok, isTrue);
      expect(outcomes.first.reEnabledFromDisabledList, isTrue);

      // Old jar must be gone; new jar must be present.
      expect(await staleJar.exists(), isFalse);
      final newJar = File(
        p.join(
          studioDir.path,
          'plugins',
          StudioPluginInstaller.pluginFolderName,
          'lib',
          'fscrcpy-android-studio-companion-$bundledVersion.jar',
        ),
      );
      expect(await newJar.exists(), isTrue);

      // disabled_plugins.txt must keep unrelated lines and remove only our plugin ID.
      final disabledLines = await disabledFile.readAsLines();
      expect(disabledLines, <String>['other.plugin', 'third.plugin']);

      // Re-scan confirms installed & up-to-date.
      final rescanned = await installer.discoverTargets(
        environment: <String, String>{'APPDATA': appData.path},
        platformOverride: 'windows',
      );
      expect(rescanned.first.isInstalled, isTrue);
      expect(rescanned.first.installedVersion, bundledVersion);
      expect(rescanned.first.isUpToDate(bundledVersion), isTrue);
      expect(rescanned.first.isDisabledInConfig, isFalse);

      // Uninstall removes the plugin folder completely.
      final uninstallRes = await installer.uninstallFromTarget(rescanned.first);
      expect(uninstallRes.ok, isTrue);
      expect(await Directory(rescanned.first.installedPluginDir).exists(), isFalse);
    });

    test('rejects malicious Zip-Slip archive entries', () async {
      final badArchive = Archive()
        ..addFile(
          ArchiveFile(
            '${StudioPluginInstaller.pluginFolderName}/../../evil.txt',
            4,
            <int>[1, 2, 3, 4],
          ),
        );
      final badBytes = Uint8List.fromList(ZipEncoder().encode(badArchive));

      final target = StudioPluginTarget(
        id: p.join(tempRoot.path, 'plugins'),
        displayName: 'Android Studio Test',
        pluginsDir: p.join(tempRoot.path, 'plugins'),
        configDir: tempRoot.path,
        isInstalled: false,
      );

      await expectLater(
        () => installer.installToTargets(
          <StudioPluginTarget>[target],
          zipBytesOverride: badBytes,
        ),
        throwsA(isA<FormatException>()),
      );
    });
  });
}
