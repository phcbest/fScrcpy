import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fscrcpy/core/adb/apk_drop_resolver.dart';
import 'package:fscrcpy/core/adb/dropped_transfer_classifier.dart';
import 'package:fscrcpy/core/platform/desktop_file_drop_service.dart';
import 'package:path/path.dart' as p;

void main() {
  group('ApkDropResolver.inspectHoverPaths', () {
    test('treats empty hover paths (Linux GTK3) as acceptable unknown', () {
      final summary = ApkDropResolver.inspectHoverPaths(const <String>[]);
      expect(summary.isUnknownBeforeDrop, isTrue);
      expect(summary.canAccept, isTrue);
    });

    test('distinguishes apk, directory, and unsupported files', () {
      final summary = ApkDropResolver.inspectHoverPaths(
        const [
          r'C:\apks\demo.APK',
          r'C:\apks\split_folder',
          r'C:\apks\readme.txt',
        ],
        isDirectoryCheck: (path) => path.endsWith('split_folder'),
      );
      expect(summary.isUnknownBeforeDrop, isFalse);
      expect(summary.apkCount, 1);
      expect(summary.directoryCount, 1);
      expect(summary.otherCount, 1);
      expect(summary.firstApkName, 'demo.APK');
      expect(summary.canAccept, isTrue);
    });

    test('rejects hover containing only unsupported files', () {
      final summary = ApkDropResolver.inspectHoverPaths(
        const [r'C:\docs\notes.md', r'C:\docs\image.png'],
        isDirectoryCheck: (_) => false,
      );
      expect(summary.canAccept, isFalse);
      expect(summary.otherCount, 2);
    });
  });

  group('ApkDropResolver.looksLikeSplitApks', () {
    test('detects base + split config APK sets', () {
      expect(
        ApkDropResolver.looksLikeSplitApks(const [
          '/tmp/base.apk',
          '/tmp/split_config.arm64_v8a.apk',
          '/tmp/split_config.xxhdpi.apk',
        ]),
        isTrue,
      );
      expect(
        ApkDropResolver.looksLikeSplitApks(const [
          '/tmp/app.apk',
          '/tmp/config.zh.apk',
        ]),
        isTrue,
      );
    });

    test('treats multiple unrelated APKs as batch sequential installs', () {
      expect(
        ApkDropResolver.looksLikeSplitApks(const [
          '/tmp/app-alpha.apk',
          '/tmp/app-beta.apk',
        ]),
        isFalse,
      );
      expect(
        ApkDropResolver.looksLikeSplitApks(const ['/tmp/base.apk']),
        isFalse,
      );
    });
  });

  group('ApkDropResolver.resolvePaths', () {
    late Directory tempDir;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('fscrcpy_apk_drop_');
    });

    tearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('discovers immediate folder APKs, deduplicates, and sorts base first',
        () async {
      final splitDir = Directory(p.join(tempDir.path, 'bundle'));
      await splitDir.create();
      final baseApk = File(p.join(splitDir.path, 'base.apk'));
      final armApk = File(p.join(splitDir.path, 'split_config.arm64_v8a.apk'));
      final txtFile = File(p.join(tempDir.path, 'notes.txt'));
      final nestedDir = Directory(p.join(splitDir.path, 'nested'));
      await nestedDir.create();
      final nestedApk = File(p.join(nestedDir.path, 'ignored_nested.apk'));

      await baseApk.writeAsBytes(const [1, 2, 3]);
      await armApk.writeAsBytes(const [4, 5, 6]);
      await txtFile.writeAsString('ignore me');
      await nestedApk.writeAsBytes(const [7, 8, 9]);

      final resolution = await ApkDropResolver.resolvePaths([
        armApk.path,
        splitDir.path,
        txtFile.path,
      ]);

      expect(resolution.hasApks, isTrue);
      expect(resolution.apkPaths.length, 2);
      expect(p.basename(resolution.apkPaths.first), 'base.apk');
      expect(
        p.basename(resolution.apkPaths.last),
        'split_config.arm64_v8a.apk',
      );
      expect(resolution.recommendedMode, ApkInstallMode.splitMultiple);
      expect(resolution.ignoredPaths, contains(txtFile.path));
      expect(resolution.scannedDirectoryCount, 1);
    });
  });

  group('DesktopFileDropZone widget', () {
    testWidgets('hit-tests hover and drop events including GTK leave-before-drop',
        (tester) async {
      var hovering = false;
      var previewPaths = const <String>[];
      var droppedPaths = const <String>[];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: 300,
                height: 200,
                child: DesktopFileDropZone(
                  onDragStateChanged: (isHover, paths) {
                    hovering = isHover;
                    previewPaths = paths;
                  },
                  onFilesDropped: (paths) {
                    droppedPaths = paths;
                  },
                  child: const ColoredBox(color: Colors.blue),
                ),
              ),
            ),
          ),
        ),
      );

      // Enter inside bounds (100, 100)
      DesktopFileDropService.instance.emitForTesting(
        const DesktopFileDropEvent(
          phase: DesktopFileDropPhase.entered,
          paths: ['/tmp/demo.apk'],
          position: Offset(100, 100),
        ),
      );
      await tester.pump();
      expect(hovering, isTrue);
      expect(previewPaths, ['/tmp/demo.apk']);

      // Move outside bounds (450, 100)
      DesktopFileDropService.instance.emitForTesting(
        const DesktopFileDropEvent(
          phase: DesktopFileDropPhase.updated,
          position: Offset(450, 100),
        ),
      );
      await tester.pump();
      expect(hovering, isFalse);

      // Simulate GTK3 drag-leave right before drag-data-received inside bounds
      DesktopFileDropService.instance.emitForTesting(
        const DesktopFileDropEvent(phase: DesktopFileDropPhase.exited),
      );
      DesktopFileDropService.instance.emitForTesting(
        const DesktopFileDropEvent(
          phase: DesktopFileDropPhase.dropped,
          paths: ['/tmp/demo.apk'],
          position: Offset(50, 50),
        ),
      );
      await tester.pump();
      expect(hovering, isFalse);
      expect(droppedPaths, ['/tmp/demo.apk']);
    });
  });

  group('DroppedTransferClassifier', () {
    late Directory tempDir;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('fscrcpy_drop_cls_');
    });

    tearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('inspectHoverPaths summarizes mixed APKs, files, and folders', () {
      final sum = DroppedTransferClassifier.inspectHoverPaths(
        const [
          r'C:\tmp\app.apk',
          r'C:\tmp\photo.jpg',
          r'C:\tmp\video.mp4',
          r'C:\tmp\folder',
        ],
        isDirectoryCheck: (path) => path.endsWith('folder'),
      );
      expect(sum.apkCount, 1);
      expect(sum.regularFileCount, 2);
      expect(sum.directoryCount, 1);
      expect(sum.isMixed, isTrue);
      expect(sum.firstApkName, 'app.apk');
      expect(sum.firstRegularFileName, 'photo.jpg');
    });

    test('resolveForGeneralDrop separates APKs, regular files, and empty dirs',
        () async {
      final apk = File(p.join(tempDir.path, 'demo.apk'));
      final doc = File(p.join(tempDir.path, 'report.pdf'));
      final emptyDir = Directory(p.join(tempDir.path, 'empty_dir'));
      await apk.writeAsBytes(const [1, 2]);
      await doc.writeAsBytes(const [3, 4]);
      await emptyDir.create();

      final plan = await DroppedTransferClassifier.resolveForGeneralDrop([
        apk.path,
        doc.path,
        emptyDir.path,
      ]);
      expect(plan.apkPaths, [p.normalize(apk.path)]);
      expect(plan.regularFilePaths, [p.normalize(doc.path)]);
      expect(plan.skippedDirectories, [emptyDir.path]);
    });

    test('resolveForFileUpload treats APKs as uploadable files and skips dirs',
        () async {
      final apk = File(p.join(tempDir.path, 'upload_me.apk'));
      final subDir = Directory(p.join(tempDir.path, 'sub'));
      await apk.writeAsBytes(const [1, 2]);
      await subDir.create();

      final resolved = await DroppedTransferClassifier.resolveForFileUpload([
        apk.path,
        subDir.path,
      ]);
      expect(resolved.filePaths, [p.normalize(apk.path)]);
      expect(resolved.skippedDirectories, [subDir.path]);
    });
  });
}
