import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fscrcpy/core/adb/apk_icon_extractor.dart';
import 'package:fscrcpy/core/adb/app_icon_normalizer.dart';

Uint8List _samplePngBytes() {
  // Minimal valid PNG header + body bytes for parser/magic checks.
  return Uint8List.fromList(<int>[
    0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A,
    0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52,
    0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  ]);
}

Uint8List _sampleWebpBytes() {
  return Uint8List.fromList(<int>[
    0x52, 0x49, 0x46, 0x46, 0x10, 0x00, 0x00, 0x00,
    0x57, 0x45, 0x42, 0x50, 0x56, 0x50, 0x38, 0x20,
  ]);
}

Uint8List _buildUtf8StringPoolChunk(List<String> strings) {
  final strData = BytesBuilder();
  final offsets = <int>[];
  for (final s in strings) {
    offsets.add(strData.length);
    final utf8Bytes = utf8.encode(s);
    strData.addByte(s.length);
    strData.addByte(utf8Bytes.length);
    strData.add(utf8Bytes);
    strData.addByte(0);
  }
  while (strData.length % 4 != 0) {
    strData.addByte(0);
  }

  final headerSize = 28;
  final stringsStart = headerSize + strings.length * 4;
  final chunkSize = stringsStart + strData.length;
  final out = ByteData(chunkSize);
  out.setUint16(0, 0x0001, Endian.little); // RES_STRING_POOL_TYPE
  out.setUint16(2, headerSize, Endian.little);
  out.setUint32(4, chunkSize, Endian.little);
  out.setUint32(8, strings.length, Endian.little);
  out.setUint32(12, 0, Endian.little); // styleCount
  out.setUint32(16, 0x00000100, Endian.little); // UTF-8 flag
  out.setUint32(20, stringsStart, Endian.little);
  out.setUint32(24, 0, Endian.little);
  for (var i = 0; i < offsets.length; i++) {
    out.setUint32(headerSize + i * 4, offsets[i], Endian.little);
  }
  final bytes = out.buffer.asUint8List();
  bytes.setRange(stringsStart, chunkSize, strData.toBytes());
  return bytes;
}

Uint8List _buildMinimalManifestAxml({
  required int iconResId,
  int? roundIconResId,
}) {
  // String pool: [0]="icon", [1]="roundIcon", [2]="application"
  final sp = _buildUtf8StringPoolChunk(const ['icon', 'roundIcon', 'application']);

  // Resource map chunk: maps indices 0 and 1 to android:icon / android:roundIcon
  final resMapSize = 8 + 8;
  final resMap = ByteData(resMapSize);
  resMap.setUint16(0, 0x0180, Endian.little);
  resMap.setUint16(2, 8, Endian.little);
  resMap.setUint32(4, resMapSize, Endian.little);
  resMap.setUint32(8, 0x01010002, Endian.little);
  resMap.setUint32(12, 0x0101052c, Endian.little);

  final attrCount = roundIconResId != null ? 2 : 1;
  final startElemSize = 16 + 20 + attrCount * 20;
  final elem = ByteData(startElemSize);
  elem.setUint16(0, 0x0102, Endian.little); // RES_XML_START_ELEMENT_TYPE
  elem.setUint16(2, 16, Endian.little);
  elem.setUint32(4, startElemSize, Endian.little);
  elem.setInt32(16, -1, Endian.little); // ns
  elem.setInt32(20, 2, Endian.little); // name = "application"
  elem.setUint16(24, 20, Endian.little); // attrStart
  elem.setUint16(26, 20, Endian.little); // attrSize
  elem.setUint16(28, attrCount, Endian.little);

  // Attribute 0: android:icon
  var a = 36;
  elem.setInt32(a, -1, Endian.little);
  elem.setInt32(a + 4, 0, Endian.little);
  elem.setInt32(a + 8, -1, Endian.little);
  elem.setUint16(a + 12, 8, Endian.little);
  elem.setUint8(a + 15, 0x01); // TYPE_REFERENCE
  elem.setUint32(a + 16, iconResId, Endian.little);

  if (roundIconResId != null) {
    a += 20;
    elem.setInt32(a, -1, Endian.little);
    elem.setInt32(a + 4, 1, Endian.little);
    elem.setInt32(a + 8, -1, Endian.little);
    elem.setUint16(a + 12, 8, Endian.little);
    elem.setUint8(a + 15, 0x01);
    elem.setUint32(a + 16, roundIconResId, Endian.little);
  }

  final totalSize = 8 + sp.length + resMapSize + startElemSize;
  final out = BytesBuilder();
  final hdr = ByteData(8);
  hdr.setUint16(0, 0x0003, Endian.little); // RES_XML_TYPE
  hdr.setUint16(2, 8, Endian.little);
  hdr.setUint32(4, totalSize, Endian.little);
  out.add(hdr.buffer.asUint8List());
  out.add(sp);
  out.add(resMap.buffer.asUint8List());
  out.add(elem.buffer.asUint8List());
  return out.toBytes();
}

Uint8List _buildMinimalArsc({
  required String obfuscatedPath,
  required int typeId,
  required int entryId,
  required int density,
}) {
  final globalSp = _buildUtf8StringPoolChunk([obfuscatedPath]);

  // Build RES_TABLE_TYPE_TYPE chunk (header 64 bytes + 1 entry offset + 1 entry+value)
  const typeHeaderSize = 64;
  final entryCount = entryId + 1;
  final entriesStart = typeHeaderSize + entryCount * 4;
  const entryAndValueSize = 16; // 8-byte ResTable_entry + 8-byte Res_value
  final typeChunkSize = entriesStart + entryAndValueSize;
  final typeChunk = ByteData(typeChunkSize);
  typeChunk.setUint16(0, 0x0201, Endian.little); // RES_TABLE_TYPE_TYPE
  typeChunk.setUint16(2, typeHeaderSize, Endian.little);
  typeChunk.setUint32(4, typeChunkSize, Endian.little);
  typeChunk.setUint8(8, typeId);
  typeChunk.setUint8(9, 0); // standard 32-bit offsets
  typeChunk.setUint32(12, entryCount, Endian.little);
  typeChunk.setUint32(16, entriesStart, Endian.little);
  typeChunk.setUint32(20, 44, Endian.little); // ResTable_config.size
  typeChunk.setUint16(34, density, Endian.little); // ResTable_config.density

  for (var i = 0; i < entryCount; i++) {
    typeChunk.setUint32(
      typeHeaderSize + i * 4,
      i == entryId ? 0 : 0xFFFFFFFF,
      Endian.little,
    );
  }
  // ResTable_entry at entriesStart
  typeChunk.setUint16(entriesStart, 8, Endian.little); // size
  typeChunk.setUint16(entriesStart + 2, 0, Endian.little); // flags
  typeChunk.setUint32(entriesStart + 4, 0, Endian.little); // key
  // Res_value at entriesStart + 8
  typeChunk.setUint16(entriesStart + 8, 8, Endian.little);
  typeChunk.setUint8(entriesStart + 11, 0x03); // TYPE_STRING
  typeChunk.setUint32(entriesStart + 12, 0, Endian.little); // global string 0

  // Wrap inside RES_TABLE_PACKAGE_TYPE (header 288 bytes)
  const pkgHeaderSize = 288;
  final pkgChunkSize = pkgHeaderSize + typeChunkSize;
  final pkgHeader = ByteData(pkgHeaderSize);
  pkgHeader.setUint16(0, 0x0200, Endian.little);
  pkgHeader.setUint16(2, pkgHeaderSize, Endian.little);
  pkgHeader.setUint32(4, pkgChunkSize, Endian.little);
  pkgHeader.setUint32(8, 0x7f, Endian.little); // package ID 0x7f

  final totalSize = 12 + globalSp.length + pkgChunkSize;
  final tableHeader = ByteData(12);
  tableHeader.setUint16(0, 0x0002, Endian.little); // RES_TABLE_TYPE
  tableHeader.setUint16(2, 12, Endian.little);
  tableHeader.setUint32(4, totalSize, Endian.little);
  tableHeader.setUint32(8, 1, Endian.little); // packageCount

  final out = BytesBuilder();
  out.add(tableHeader.buffer.asUint8List());
  out.add(globalSp);
  out.add(pkgHeader.buffer.asUint8List());
  out.add(typeChunk.buffer.asUint8List());
  return out.toBytes();
}

void main() {
  group('ApkIconExtractor ZIP range parsing', () {
    test('parses EOCD, central directory, selects xxhdpi icon, and extracts PNG',
        () {
      final png = _samplePngBytes();
      final archive = Archive()
        ..addFile(ArchiveFile('res/mipmap-mdpi-v4/ic_launcher.png', png.length, png))
        ..addFile(ArchiveFile('res/mipmap-xxhdpi-v4/ic_launcher_background.png', png.length, png))
        ..addFile(ArchiveFile('res/mipmap-xxhdpi-v4/ic_launcher.png', png.length, png));

      final zipBytes = Uint8List.fromList(ZipEncoder().encode(archive));
      final eocd = ApkIconExtractor.parseEocd(zipBytes);
      expect(eocd, isNotNull);

      final cd = Uint8List.sublistView(
        zipBytes,
        eocd!.cdOffset,
        eocd.cdOffset + eocd.cdSize,
      );
      final entries = ApkIconExtractor.parseCentralDirectory(cd);
      expect(entries.length, 3);

      final best = ApkIconExtractor.selectBestFastIconEntry(entries);
      expect(best, isNotNull);
      expect(best!.name, 'res/mipmap-xxhdpi-v4/ic_launcher.png');

      final localSlice = Uint8List.sublistView(zipBytes, best.localHeaderOffset);
      final extracted = ApkIconExtractor.extractZipEntryBytes(localSlice, best);
      expect(extracted, isNotNull);
      expect(extracted, equals(png));
      expect(ApkIconExtractor.isSupportedRasterImage(extracted!), isTrue);
    });

    test('validates PNG and WebP headers and rejects garbage bytes', () {
      expect(ApkIconExtractor.isSupportedRasterImage(_samplePngBytes()), isTrue);
      expect(ApkIconExtractor.isSupportedRasterImage(_sampleWebpBytes()), isTrue);
      expect(
        ApkIconExtractor.isSupportedRasterImage(Uint8List.fromList([1, 2, 3, 4])),
        isFalse,
      );
    });
  });

  group('ApkIconExtractor AXML + resources.arsc fallback', () {
    test('extracts android:icon and roundIcon IDs from binary AndroidManifest.xml',
        () {
      final axml = _buildMinimalManifestAxml(
        iconResId: 0x7f080005,
        roundIconResId: 0x7f080006,
      );
      final ids = ApkIconExtractor.parseManifestIconResIds(axml);
      expect(ids, equals([0x7f080005, 0x7f080006]));
    });

    test('resolves obfuscated resource paths from resources.arsc', () {
      final arsc = _buildMinimalArsc(
        obfuscatedPath: 'r/k/a1.webp',
        typeId: 0x08,
        entryId: 0x0005,
        density: 480,
      );
      final paths = ApkIconExtractor.resolveResPathsFromArsc(
        arsc,
        const [0x7f080005],
      );
      expect(paths.length, 1);
      expect(paths.first.path, 'r/k/a1.webp');
      expect(paths.first.density, 480);
    });

    test('selectBestLabel prefers Chinese or English according to UI locale',
        () {
      const entries = <ArscEntryValue>[
        ArscEntryValue(
          resId: 0x7f100001,
          density: 0,
          language: 'en',
          country: 'US',
          stringValue: 'WeChat',
        ),
        ArscEntryValue(
          resId: 0x7f100001,
          density: 0,
          language: 'zh',
          country: 'CN',
          stringValue: '微信',
        ),
      ];
      expect(
        ApkIconExtractor.selectBestLabel(entries, preferEnglish: false),
        '微信',
      );
      expect(
        ApkIconExtractor.selectBestLabel(entries, preferEnglish: true),
        'WeChat',
      );
    });
  });

  group('AppIconNormalizer.analyzeRgbaPixels', () {
    test('detects transparent padding and distinguishes full square vs circle',
        () {
      // 40x40 image with a 24x24 solid square centered inside transparent padding.
      const size = 40;
      final squareRgba = Uint8List(size * size * 4);
      for (var y = 8; y < 32; y++) {
        for (var x = 8; x < 32; x++) {
          final idx = (y * size + x) * 4;
          squareRgba[idx] = 37;
          squareRgba[idx + 1] = 99;
          squareRgba[idx + 2] = 235;
          squareRgba[idx + 3] = 255;
        }
      }
      final sq = AppIconNormalizer.analyzeRgbaPixels(squareRgba, size, size);
      expect(sq.minX, 8);
      expect(sq.maxX, 31);
      expect(sq.cornersOpaque, isTrue);
      expect(sq.fillRatio, closeTo(1.0, 0.01));

      // 40x40 inscribed circle (radius 18) -> transparent corners & fillRatio ~ pi/4.
      final circleRgba = Uint8List(size * size * 4);
      for (var y = 0; y < size; y++) {
        for (var x = 0; x < size; x++) {
          final dx = x - 19.5;
          final dy = y - 19.5;
          if (dx * dx + dy * dy <= 18.0 * 18.0) {
            final idx = (y * size + x) * 4;
            circleRgba[idx] = 16;
            circleRgba[idx + 1] = 185;
            circleRgba[idx + 2] = 129;
            circleRgba[idx + 3] = 255;
          }
        }
      }
      final cir = AppIconNormalizer.analyzeRgbaPixels(circleRgba, size, size);
      expect(cir.cornersOpaque, isFalse);
      expect(cir.preRoundedSquare, isFalse);
      expect(cir.fillRatio, inInclusiveRange(0.74, 0.82));
    });
  });
}
