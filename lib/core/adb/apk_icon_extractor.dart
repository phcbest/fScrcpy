import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'adb_socket_client.dart';
import 'device_shortcuts_service.dart';

/// Parsed entry from a ZIP/APK Central Directory without reading the whole APK.
class ZipCentralEntry {
  const ZipCentralEntry({
    required this.name,
    required this.compressionMethod,
    required this.compressedSize,
    required this.uncompressedSize,
    required this.localHeaderOffset,
  });

  final String name;
  final int compressionMethod;
  final int compressedSize;
  final int uncompressedSize;
  final int localHeaderOffset;
}

/// Resolved resource path entry from `resources.arsc`.
class ArscResourcePath {
  const ArscResourcePath({
    required this.path,
    required this.density,
  });

  final String path;
  final int density;
}

/// Resolved typed resource entry from `resources.arsc` with locale & density.
class ArscEntryValue {
  const ArscEntryValue({
    required this.resId,
    required this.density,
    required this.language,
    required this.country,
    this.stringValue,
    this.colorArgb,
  });

  final int resId;
  final int density;
  final String language;
  final String country;
  final String? stringValue;
  final int? colorArgb;
}

/// Extracted `<application>` attributes from binary `AndroidManifest.xml`.
class ManifestAppAttributes {
  const ManifestAppAttributes({
    this.labelLiteral,
    this.labelResId,
    this.iconResIds = const <int>[],
  });

  final String? labelLiteral;
  final int? labelResId;
  final List<int> iconResIds;
}

/// Extracted `<foreground>` and `<background>` layers from an Adaptive Icon XML.
class AdaptiveIconLayers {
  const AdaptiveIconLayers({
    this.foregroundResIds = const <int>[],
    this.backgroundResIds = const <int>[],
    this.backgroundColorArgb,
  });

  final List<int> foregroundResIds;
  final List<int> backgroundResIds;
  final int? backgroundColorArgb;
}

/// Raw visual metadata extracted remotely from an APK on a connected device.
class ApkAppVisualMetadata {
  const ApkAppVisualMetadata({
    this.label,
    this.iconBytes,
    this.backgroundBytes,
    this.backgroundColorArgb,
    this.isAdaptiveForeground = false,
  });

  final String? label;
  final Uint8List? iconBytes;
  final Uint8List? backgroundBytes;
  final int? backgroundColorArgb;
  final bool isAdaptiveForeground;
}

/// High-speed remote APK icon & display-name extractor using ZIP range reads
/// over ADB `exec:`.
///
/// Never downloads full APKs:
/// 1. Reads only the ZIP tail (64 KiB) + Central Directory to index the APK.
/// 2. Reads `AndroidManifest.xml` (binary AXML) + `resources.arsc` to extract
///    the localized `android:label` display name and exact `android:icon`
///    (including Adaptive Icon `<foreground>` + `<background>` layers and
///    AndResGuard / AAPT2 obfuscated resource paths).
/// 3. Reads only the single chosen raster icon entry (~10–25 KiB).
class ApkIconExtractor {
  const ApkIconExtractor._();

  static const int _eocdTailWindow = 65557; // 22 + 65535 max comment
  static const int _ddBlockSize = 4096;
  static const int _maxArscCompressedBytes = 12 * 1024 * 1024;
  static const int _maxIconUncompressedBytes = 4 * 1024 * 1024;
  static const int _maxManifestCompressedBytes = 2 * 1024 * 1024;

  static const int _attrLabelResId = 0x01010001;
  static const int _attrIconResId = 0x01010002;
  static const int _attrRoundIconResId = 0x0101052c;
  static const int _attrDrawableResId = 0x01010199;

  /// Extracts localized display name + raster icon (and optional Adaptive Icon
  /// background layer/color) for [apkPath] on [serial].
  static Future<ApkAppVisualMetadata> extractVisualMetadataFromDevice({
    required AdbSocketClient adbClient,
    required String serial,
    required String apkPath,
    bool preferEnglish = false,
  }) async {
    final trimmedPath = apkPath.trim();
    if (trimmedPath.isEmpty) return const ApkAppVisualMetadata();

    final quoted = DeviceShortcutsService.shellSingleQuote(trimmedPath);
    final tail = await adbClient.execRaw(
      serial,
      'tail -c $_eocdTailWindow $quoted 2>/dev/null',
      timeout: const Duration(seconds: 8),
    );
    if (tail.length < 22) return const ApkAppVisualMetadata();

    final eocd = parseEocd(tail);
    if (eocd == null) return const ApkAppVisualMetadata();

    final totalZipSize = eocd.cdOffset + eocd.cdSize + eocd.eocdSectionSize;
    final tailStartOffset = totalZipSize - tail.length;
    if (tailStartOffset < 0) return const ApkAppVisualMetadata();

    Future<Uint8List?> readRange(int offset, int length) async {
      if (offset < 0 || length <= 0) return null;
      if (offset >= tailStartOffset &&
          offset + length <= tailStartOffset + tail.length) {
        final start = offset - tailStartOffset;
        return Uint8List.sublistView(tail, start, start + length);
      }
      return _remoteReadRange(
        adbClient: adbClient,
        serial: serial,
        quotedApkPath: quoted,
        offset: offset,
        length: length,
      );
    }

    final cdBytes = await readRange(eocd.cdOffset, eocd.cdSize);
    if (cdBytes == null || cdBytes.length < eocd.cdSize) {
      return const ApkAppVisualMetadata();
    }

    final entries = parseCentralDirectory(cdBytes);
    if (entries.isEmpty) return const ApkAppVisualMetadata();

    final byName = <String, ZipCentralEntry>{
      for (final e in entries) e.name: e,
    };

    Future<Uint8List?> readEntry(ZipCentralEntry entry, int maxSize) async {
      if (entry.compressedSize <= 0 ||
          entry.compressedSize > maxSize ||
          entry.uncompressedSize > maxSize) {
        return null;
      }
      const headerSlack = 512;
      final chunk = await readRange(
        entry.localHeaderOffset,
        30 + entry.name.length + headerSlack + entry.compressedSize,
      );
      if (chunk == null) return null;
      return extractZipEntryBytes(chunk, entry);
    }

    // Step 1: Parse AndroidManifest.xml (typically 8-30 KiB) for label & icon IDs.
    ManifestAppAttributes manifestAttrs = const ManifestAppAttributes();
    final manifestEntry = byName['AndroidManifest.xml'];
    if (manifestEntry != null &&
        manifestEntry.compressedSize <= _maxManifestCompressedBytes) {
      final manifestBytes =
          await readEntry(manifestEntry, _maxManifestCompressedBytes);
      if (manifestBytes != null) {
        manifestAttrs = parseManifestAppAttributes(manifestBytes);
      }
    }

    String? resolvedLabel = _sanitizeLabel(manifestAttrs.labelLiteral);
    Uint8List? iconBytes;
    Uint8List? backgroundBytes;
    int? backgroundColorArgb;
    bool isAdaptiveForeground = false;

    final fastCandidate = selectBestFastIconEntry(entries);

    // Step 2: Load resources.arsc once when needed for label and/or icon.
    final needArscForLabel =
        resolvedLabel == null && manifestAttrs.labelResId != null;
    final needArscForIcon =
        manifestAttrs.iconResIds.isNotEmpty &&
        (fastCandidate == null ||
            fastCandidate.name.toLowerCase().contains('foreground') ||
            fastCandidate.name.toLowerCase().contains('round'));

    final arscEntry = byName['resources.arsc'];
    if ((needArscForLabel || needArscForIcon) &&
        arscEntry != null &&
        arscEntry.compressedSize <= _maxArscCompressedBytes) {
      final arscBytes = await readEntry(arscEntry, _maxArscCompressedBytes);
      if (arscBytes != null) {
        final targetIds = <int>[
          if (manifestAttrs.labelResId != null) manifestAttrs.labelResId!,
          ...manifestAttrs.iconResIds,
        ];
        final resolvedValues = resolveResourceValuesFromArsc(arscBytes, targetIds);

        if (resolvedLabel == null && manifestAttrs.labelResId != null) {
          final labelEntries = resolvedValues
              .where((v) => v.resId == manifestAttrs.labelResId)
              .toList(growable: false);
          resolvedLabel = selectBestLabel(
            labelEntries,
            preferEnglish: preferEnglish,
          );
        }

        // Resolve icon strictly respecting manifest order (`android:icon` first).
        for (final iconResId in manifestAttrs.iconResIds) {
          if (iconBytes != null) break;
          final candidates = resolvedValues
              .where((v) => v.resId == iconResId && v.stringValue != null)
              .map(
                (v) => ArscResourcePath(
                  path: v.stringValue!,
                  density: v.density,
                ),
              )
              .toList(growable: false);

          // 2a. Prefer direct raster icon resource (non-adaptive full icon).
          final directRaster = await _pickAndReadBestResolvedRaster(
            candidates,
            byName,
            readEntry,
          );
          if (directRaster != null) {
            iconBytes = directRaster.bytes;
            isAdaptiveForeground =
                directRaster.path.toLowerCase().contains('foreground');
            break;
          }

          // 2b. Resolve Adaptive Icon XML (<foreground> + <background>).
          for (final item in candidates) {
            if (!item.path.toLowerCase().endsWith('.xml')) continue;
            final xmlEntry = byName[item.path];
            if (xmlEntry == null || xmlEntry.compressedSize > 65536) continue;
            final xmlBytes = await readEntry(xmlEntry, 65536);
            if (xmlBytes == null) continue;

            final layers = parseAdaptiveIconLayers(xmlBytes);
            if (layers.foregroundResIds.isEmpty) continue;

            final layerIds = <int>[
              ...layers.foregroundResIds,
              ...layers.backgroundResIds,
            ];
            final layerValues =
                resolveResourceValuesFromArsc(arscBytes, layerIds);

            final fgPaths = layerValues
                .where(
                  (v) =>
                      layers.foregroundResIds.contains(v.resId) &&
                      v.stringValue != null,
                )
                .map(
                  (v) => ArscResourcePath(
                    path: v.stringValue!,
                    density: v.density,
                  ),
                )
                .toList(growable: false);
            final fgRaster = await _pickAndReadBestResolvedRaster(
              fgPaths,
              byName,
              readEntry,
            );
            if (fgRaster == null) continue;

            iconBytes = fgRaster.bytes;
            isAdaptiveForeground = true;
            backgroundColorArgb = layers.backgroundColorArgb;

            if (layers.backgroundResIds.isNotEmpty) {
              final bgEntries = layerValues
                  .where((v) => layers.backgroundResIds.contains(v.resId))
                  .toList(growable: false);
              // Prefer background color or raster background image.
              for (final bg in bgEntries) {
                if (bg.colorArgb != null) {
                  backgroundColorArgb ??= bg.colorArgb;
                  break;
                }
              }
              if (backgroundColorArgb == null) {
                final bgPaths = bgEntries
                    .where((v) => v.stringValue != null)
                    .map(
                      (v) => ArscResourcePath(
                        path: v.stringValue!,
                        density: v.density,
                      ),
                    )
                    .toList(growable: false);
                final bgRaster = await _pickAndReadBestResolvedRaster(
                  bgPaths,
                  byName,
                  readEntry,
                );
                if (bgRaster != null) {
                  backgroundBytes = bgRaster.bytes;
                }
              }
            }
            break;
          }
        }
      }
    }

    // Step 3: Fast filename fallback (if ARSC wasn't needed or didn't yield raster).
    if (iconBytes == null && fastCandidate != null) {
      final bytes = await readEntry(fastCandidate, _maxIconUncompressedBytes);
      if (bytes != null && isSupportedRasterImage(bytes)) {
        iconBytes = bytes;
        isAdaptiveForeground =
            fastCandidate.name.toLowerCase().contains('foreground');
      }
    }

    // Step 4: Relaxed launcher fallback.
    if (iconBytes == null) {
      final relaxed = selectBestFastIconEntry(entries, allowLooseFallback: true);
      if (relaxed != null && relaxed.name != fastCandidate?.name) {
        final bytes = await readEntry(relaxed, _maxIconUncompressedBytes);
        if (bytes != null && isSupportedRasterImage(bytes)) {
          iconBytes = bytes;
          isAdaptiveForeground =
              relaxed.name.toLowerCase().contains('foreground');
        }
      }
    }

    return ApkAppVisualMetadata(
      label: resolvedLabel,
      iconBytes: iconBytes,
      backgroundBytes: backgroundBytes,
      backgroundColorArgb: backgroundColorArgb,
      isAdaptiveForeground: isAdaptiveForeground,
    );
  }

  /// Convenience wrapper returning only raw icon bytes.
  static Future<Uint8List?> extractIconFromDevice({
    required AdbSocketClient adbClient,
    required String serial,
    required String apkPath,
  }) async {
    final meta = await extractVisualMetadataFromDevice(
      adbClient: adbClient,
      serial: serial,
      apkPath: apkPath,
    );
    return meta.iconBytes;
  }

  static Future<({Uint8List bytes, String path})?>
      _pickAndReadBestResolvedRaster(
    List<ArscResourcePath> candidates,
    Map<String, ZipCentralEntry> byName,
    Future<Uint8List?> Function(ZipCentralEntry entry, int maxSize) readEntry,
  ) async {
    final rasters = candidates
        .where((c) => _isRasterExtension(c.path) && byName.containsKey(c.path))
        .toList();
    if (rasters.isEmpty) return null;

    rasters.sort(
      (a, b) => _densityScore(b.density).compareTo(_densityScore(a.density)),
    );
    for (final candidate in rasters) {
      final entry = byName[candidate.path]!;
      final bytes = await readEntry(entry, _maxIconUncompressedBytes);
      if (bytes != null && isSupportedRasterImage(bytes)) {
        return (bytes: bytes, path: candidate.path);
      }
    }
    return null;
  }

  static Future<Uint8List?> _remoteReadRange({
    required AdbSocketClient adbClient,
    required String serial,
    required String quotedApkPath,
    required int offset,
    required int length,
  }) async {
    final skipBlocks = offset ~/ _ddBlockSize;
    final leadingTrim = offset % _ddBlockSize;
    final neededBytes = leadingTrim + length;
    final blockCount = (neededBytes + _ddBlockSize - 1) ~/ _ddBlockSize;

    final raw = await adbClient.execRaw(
      serial,
      'dd if=$quotedApkPath bs=$_ddBlockSize skip=$skipBlocks count=$blockCount 2>/dev/null',
      timeout: const Duration(seconds: 12),
    );
    if (raw.length <= leadingTrim) return null;
    final end = (leadingTrim + length) <= raw.length
        ? (leadingTrim + length)
        : raw.length;
    return Uint8List.sublistView(raw, leadingTrim, end);
  }

  /// Parses the ZIP End of Central Directory (EOCD) record from [tail].
  static ({int cdOffset, int cdSize, int eocdSectionSize})? parseEocd(
    Uint8List tail,
  ) {
    if (tail.length < 22) return null;
    final bd = ByteData.sublistView(tail);
    for (var i = tail.length - 22; i >= 0; i--) {
      if (tail[i] == 0x50 &&
          tail[i + 1] == 0x4b &&
          tail[i + 2] == 0x05 &&
          tail[i + 3] == 0x06) {
        final commentLen = bd.getUint16(i + 20, Endian.little);
        if (i + 22 + commentLen != tail.length) {
          continue;
        }
        final cdSize = bd.getUint32(i + 12, Endian.little);
        final cdOffset = bd.getUint32(i + 16, Endian.little);
        if (cdSize == 0xFFFFFFFF || cdOffset == 0xFFFFFFFF) {
          return null;
        }
        return (
          cdOffset: cdOffset,
          cdSize: cdSize,
          eocdSectionSize: tail.length - i,
        );
      }
    }
    return null;
  }

  /// Parses all entries in a ZIP Central Directory byte slice.
  static List<ZipCentralEntry> parseCentralDirectory(Uint8List cdBytes) {
    final entries = <ZipCentralEntry>[];
    final bd = ByteData.sublistView(cdBytes);
    var offset = 0;

    while (offset + 46 <= cdBytes.length) {
      final sig = bd.getUint32(offset, Endian.little);
      if (sig != 0x02014b50) break;

      final method = bd.getUint16(offset + 10, Endian.little);
      final compSize = bd.getUint32(offset + 20, Endian.little);
      final uncompSize = bd.getUint32(offset + 24, Endian.little);
      final nameLen = bd.getUint16(offset + 28, Endian.little);
      final extraLen = bd.getUint16(offset + 30, Endian.little);
      final commentLen = bd.getUint16(offset + 32, Endian.little);
      final localHeaderOffset = bd.getUint32(offset + 42, Endian.little);

      final nameStart = offset + 46;
      final nextOffset = nameStart + nameLen + extraLen + commentLen;
      if (nextOffset > cdBytes.length) break;

      final name = utf8.decode(
        Uint8List.sublistView(cdBytes, nameStart, nameStart + nameLen),
        allowMalformed: true,
      );
      entries.add(
        ZipCentralEntry(
          name: name,
          compressionMethod: method,
          compressedSize: compSize,
          uncompressedSize: uncompSize,
          localHeaderOffset: localHeaderOffset,
        ),
      );
      offset = nextOffset;
    }

    return entries;
  }

  /// Extracts raw entry payload from a buffer starting at the entry's ZIP Local
  /// File Header (`0x04034b50`).
  static Uint8List? extractZipEntryBytes(
    Uint8List localChunk,
    ZipCentralEntry entry,
  ) {
    if (localChunk.length < 30) return null;
    final bd = ByteData.sublistView(localChunk);
    if (bd.getUint32(0, Endian.little) != 0x04034b50) return null;

    final nameLen = bd.getUint16(26, Endian.little);
    final extraLen = bd.getUint16(28, Endian.little);
    final dataStart = 30 + nameLen + extraLen;
    final dataEnd = dataStart + entry.compressedSize;
    if (dataEnd > localChunk.length) return null;

    final payload = Uint8List.sublistView(localChunk, dataStart, dataEnd);
    if (entry.compressionMethod == 0) {
      return Uint8List.fromList(payload);
    }
    if (entry.compressionMethod == 8) {
      try {
        final decoded = ZLibCodec(raw: true).decode(payload);
        return decoded is Uint8List ? decoded : Uint8List.fromList(decoded);
      } catch (_) {
        return null;
      }
    }
    return null;
  }

  /// Scores ZIP entries to quickly find standard full launcher icons without
  /// relying on pre-clipped circular variants unless necessary.
  static ZipCentralEntry? selectBestFastIconEntry(
    List<ZipCentralEntry> entries, {
    bool allowLooseFallback = false,
  }) {
    ZipCentralEntry? best;
    var bestScore = -1;

    for (final entry in entries) {
      if (entry.compressedSize <= 0 ||
          entry.uncompressedSize > _maxIconUncompressedBytes) {
        continue;
      }
      if (!_isRasterExtension(entry.name)) continue;

      final lower = entry.name.toLowerCase();
      final slashIdx = lower.lastIndexOf('/');
      final fileName = slashIdx >= 0 ? lower.substring(slashIdx + 1) : lower;
      final dotIdx = fileName.lastIndexOf('.');
      final stem = dotIdx > 0 ? fileName.substring(0, dotIdx) : fileName;

      if (fileName.endsWith('.9.png')) continue;
      if (stem.contains('background') ||
          stem.contains('monochrome') ||
          stem.contains('notification') ||
          stem.contains('splash') ||
          stem.contains('banner') ||
          stem.contains('badge') ||
          stem.contains('widget') ||
          stem.contains('shortcut') ||
          stem.contains('_bg')) {
        continue;
      }

      var nameScore = 0;
      if (stem == 'ic_launcher') {
        nameScore = 100;
      } else if (stem == 'app_icon' ||
          stem == 'ic_app_icon' ||
          stem == 'launcher_icon' ||
          stem == 'icon_launcher') {
        nameScore = 92;
      } else if (stem == 'ic_launcher_round') {
        nameScore = 84;
      } else if (stem == 'ic_launcher_foreground') {
        nameScore = 76;
      } else if (stem.startsWith('ic_launcher_') &&
          !stem.contains('adaptive')) {
        nameScore = 70;
      } else if (allowLooseFallback &&
          (stem == 'icon' ||
              stem == 'ic_app' ||
              stem.contains('launcher') ||
              stem.contains('app_icon'))) {
        nameScore = 45;
      } else {
        continue;
      }

      var dirScore = 0;
      if (lower.contains('mipmap')) {
        dirScore += 20;
      } else if (lower.contains('drawable')) {
        dirScore += 10;
      }

      var densityScore = 18;
      if (lower.contains('xxhdpi')) {
        densityScore = 42;
      } else if (lower.contains('xxxhdpi')) {
        densityScore = 40;
      } else if (lower.contains('xhdpi')) {
        densityScore = 36;
      } else if (lower.contains('hdpi')) {
        densityScore = 26;
      } else if (lower.contains('mdpi')) {
        densityScore = 14;
      } else if (lower.contains('ldpi')) {
        densityScore = 6;
      }

      final total = nameScore + dirScore + densityScore;
      if (total > bestScore) {
        bestScore = total;
        best = entry;
      }
    }

    return best;
  }

  /// Parses `<application>`'s `android:label`, `android:icon`, and
  /// `android:roundIcon` attributes from binary `AndroidManifest.xml`.
  static ManifestAppAttributes parseManifestAppAttributes(Uint8List axml) {
    final parsed = _parseAxmlHeader(axml);
    if (parsed == null) return const ManifestAppAttributes();

    final bd = ByteData.sublistView(axml);
    String? labelLiteral;
    int? labelResId;
    int? iconId;
    int? roundIconId;

    var offset = parsed.firstContentOffset;
    while (offset + 8 <= axml.length) {
      final chunkType = bd.getUint16(offset, Endian.little);
      final headerSize = bd.getUint16(offset + 2, Endian.little);
      final chunkSize = bd.getUint32(offset + 4, Endian.little);
      if (chunkSize < 8 || offset + chunkSize > axml.length) break;

      if (chunkType == 0x0102 && offset + headerSize + 20 <= axml.length) {
        final ext = offset + headerSize;
        final nameIdx = bd.getInt32(ext + 4, Endian.little);
        final attrStart = bd.getUint16(ext + 8, Endian.little);
        final attrSize = bd.getUint16(ext + 10, Endian.little);
        final attrCount = bd.getUint16(ext + 12, Endian.little);

        final elemName = (nameIdx >= 0 && nameIdx < parsed.strings.length)
            ? parsed.strings[nameIdx]
            : '';
        if (elemName == 'application' && attrSize >= 20) {
          var attrOffset = ext + attrStart;
          for (var i = 0; i < attrCount; i++) {
            if (attrOffset + attrSize > offset + chunkSize) break;
            final attrNameIdx = bd.getInt32(attrOffset + 4, Endian.little);
            final rawValueIdx = bd.getInt32(attrOffset + 8, Endian.little);
            final dataType = axml[attrOffset + 15];
            final data = bd.getUint32(attrOffset + 16, Endian.little);

            final mappedResId =
                (attrNameIdx >= 0 && attrNameIdx < parsed.resourceMap.length)
                    ? parsed.resourceMap[attrNameIdx]
                    : 0;
            final attrName =
                (attrNameIdx >= 0 && attrNameIdx < parsed.strings.length)
                    ? parsed.strings[attrNameIdx]
                    : '';

            if (mappedResId == _attrLabelResId || attrName == 'label') {
              if (dataType == 0x01 && data != 0) {
                labelResId ??= data;
              } else if (dataType == 0x03 && data < parsed.strings.length) {
                labelLiteral ??= parsed.strings[data];
              } else if (rawValueIdx >= 0 &&
                  rawValueIdx < parsed.strings.length) {
                labelLiteral ??= parsed.strings[rawValueIdx];
              }
            } else if (dataType == 0x01 && data != 0) {
              if (mappedResId == _attrIconResId || attrName == 'icon') {
                iconId ??= data;
              } else if (mappedResId == _attrRoundIconResId ||
                  attrName == 'roundIcon') {
                roundIconId ??= data;
              }
            }
            attrOffset += attrSize;
          }
          break;
        }
      }

      offset += chunkSize;
    }

    return ManifestAppAttributes(
      labelLiteral: _sanitizeLabel(labelLiteral),
      labelResId: labelResId,
      iconResIds: <int>[
        if (iconId != null) iconId,
        if (roundIconId != null && roundIconId != iconId) roundIconId,
      ],
    );
  }

  /// Parses binary `AndroidManifest.xml` (AXML) to extract `<application>`'s
  /// `android:icon` and `android:roundIcon` resource IDs (`0x7f......`).
  static List<int> parseManifestIconResIds(Uint8List axml) {
    return parseManifestAppAttributes(axml).iconResIds;
  }

  /// Parses an Adaptive Icon binary XML (`<adaptive-icon>`) to locate both its
  /// `<foreground>` and `<background>` drawables/colors.
  static AdaptiveIconLayers parseAdaptiveIconLayers(Uint8List axml) {
    final parsed = _parseAxmlHeader(axml);
    if (parsed == null) return const AdaptiveIconLayers();

    final bd = ByteData.sublistView(axml);
    final fgIds = <int>[];
    final bgIds = <int>[];
    int? bgColor;

    var offset = parsed.firstContentOffset;
    while (offset + 8 <= axml.length) {
      final chunkType = bd.getUint16(offset, Endian.little);
      final headerSize = bd.getUint16(offset + 2, Endian.little);
      final chunkSize = bd.getUint32(offset + 4, Endian.little);
      if (chunkSize < 8 || offset + chunkSize > axml.length) break;

      if (chunkType == 0x0102 && offset + headerSize + 20 <= axml.length) {
        final ext = offset + headerSize;
        final nameIdx = bd.getInt32(ext + 4, Endian.little);
        final attrStart = bd.getUint16(ext + 8, Endian.little);
        final attrSize = bd.getUint16(ext + 10, Endian.little);
        final attrCount = bd.getUint16(ext + 12, Endian.little);

        final elemName = (nameIdx >= 0 && nameIdx < parsed.strings.length)
            ? parsed.strings[nameIdx]
            : '';
        final isFg = elemName == 'foreground' || elemName == 'bitmap';
        final isBg = elemName == 'background';

        if ((isFg || isBg) && attrSize >= 20) {
          var attrOffset = ext + attrStart;
          for (var i = 0; i < attrCount; i++) {
            if (attrOffset + attrSize > offset + chunkSize) break;
            final attrNameIdx = bd.getInt32(attrOffset + 4, Endian.little);
            final dataType = axml[attrOffset + 15];
            final data = bd.getUint32(attrOffset + 16, Endian.little);
            final mappedResId =
                (attrNameIdx >= 0 && attrNameIdx < parsed.resourceMap.length)
                    ? parsed.resourceMap[attrNameIdx]
                    : 0;
            final attrName =
                (attrNameIdx >= 0 && attrNameIdx < parsed.strings.length)
                    ? parsed.strings[attrNameIdx]
                    : '';

            final isDrawableAttr = mappedResId == _attrDrawableResId ||
                attrName == 'drawable' ||
                attrName == 'src';
            if (isDrawableAttr) {
              if (dataType == 0x01 && data != 0) {
                if (isFg && !fgIds.contains(data)) fgIds.add(data);
                if (isBg && !bgIds.contains(data)) bgIds.add(data);
              } else if (isBg && _isColorType(dataType)) {
                bgColor ??= _normalizeArgbColor(dataType, data);
              }
            }
            attrOffset += attrSize;
          }
        }
      }

      offset += chunkSize;
    }

    return AdaptiveIconLayers(
      foregroundResIds: fgIds,
      backgroundResIds: bgIds,
      backgroundColorArgb: bgColor,
    );
  }

  /// Backward-compatible helper returning only `<foreground>` resource IDs.
  static List<int> parseAdaptiveIconForegroundResIds(Uint8List axml) {
    return parseAdaptiveIconLayers(axml).foregroundResIds;
  }

  /// Picks the best localized display name from resolved `resources.arsc`
  /// string values.
  static String? selectBestLabel(
    List<ArscEntryValue> entries, {
    required bool preferEnglish,
  }) {
    String? best;
    var bestScore = -1;

    for (final entry in entries) {
      final candidate = _sanitizeLabel(entry.stringValue);
      if (candidate == null) continue;
      // Guard against accidental file paths if an unusual resource table reuses IDs.
      if (candidate.startsWith('res/') || candidate.endsWith('.xml')) continue;

      final lang = entry.language.toLowerCase();
      final country = entry.country.toUpperCase();

      int score;
      if (preferEnglish) {
        if (lang == 'en' && (country == 'US' || country.isEmpty)) {
          score = 120;
        } else if (lang == 'en') {
          score = 110;
        } else if (lang.isEmpty) {
          score = 90;
        } else if (lang == 'zh') {
          score = 35;
        } else {
          score = 15;
        }
      } else {
        if (lang == 'zh' && (country == 'CN' || country == 'SG')) {
          score = 125;
        } else if (lang == 'zh' && country.isEmpty) {
          score = 110;
        } else if (lang.isEmpty) {
          score = 80;
        } else if (lang == 'zh') {
          score = 70;
        } else if (lang == 'en') {
          score = 35;
        } else {
          score = 15;
        }
      }

      if (score > bestScore) {
        bestScore = score;
        best = candidate;
      }
    }

    return best;
  }

  /// Resolves string & color resource values (including locale + density) for
  /// [resIds] inside a compiled Android `resources.arsc` table.
  static List<ArscEntryValue> resolveResourceValuesFromArsc(
    Uint8List arsc,
    List<int> resIds,
  ) {
    if (arsc.length < 12 || resIds.isEmpty) return const <ArscEntryValue>[];
    final bd = ByteData.sublistView(arsc);
    if (bd.getUint16(0, Endian.little) != 0x0002) {
      return const <ArscEntryValue>[];
    }

    final headerSize = bd.getUint16(2, Endian.little);
    final totalSize = bd.getUint32(4, Endian.little);
    final tableEnd = totalSize <= arsc.length ? totalSize : arsc.length;

    List<String> globalStrings = const <String>[];
    final results = <ArscEntryValue>[];

    final targetsByPkg = <int, Map<int, Set<int>>>{};
    for (final id in resIds) {
      final pkgId = (id >> 24) & 0xFF;
      final typeId = (id >> 16) & 0xFF;
      final entryId = id & 0xFFFF;
      targetsByPkg
          .putIfAbsent(pkgId, () => <int, Set<int>>{})
          .putIfAbsent(typeId, () => <int>{})
          .add(entryId);
    }

    var offset = headerSize;
    while (offset + 8 <= tableEnd) {
      final chunkType = bd.getUint16(offset, Endian.little);
      final chunkHeaderSize = bd.getUint16(offset + 2, Endian.little);
      final chunkSize = bd.getUint32(offset + 4, Endian.little);
      if (chunkSize < 8 || offset + chunkSize > tableEnd) break;

      if (chunkType == 0x0001 && globalStrings.isEmpty) {
        globalStrings = _parseStringPool(arsc, offset, chunkSize);
      } else if (chunkType == 0x0200 && offset + 12 <= tableEnd) {
        final pkgId = bd.getUint32(offset + 8, Endian.little);
        final typeTargets = targetsByPkg[pkgId];
        if (typeTargets != null && globalStrings.isNotEmpty) {
          _scanPackageChunk(
            arsc: arsc,
            bd: bd,
            pkgId: pkgId,
            pkgStart: offset,
            pkgHeaderSize: chunkHeaderSize,
            pkgEnd: offset + chunkSize,
            typeTargets: typeTargets,
            globalStrings: globalStrings,
            outResults: results,
          );
        }
      }

      offset += chunkSize;
    }

    return results;
  }

  /// Backward-compatible wrapper returning string file paths + densities.
  static List<ArscResourcePath> resolveResPathsFromArsc(
    Uint8List arsc,
    List<int> resIds,
  ) {
    return resolveResourceValuesFromArsc(arsc, resIds)
        .where((v) => v.stringValue != null && v.stringValue!.isNotEmpty)
        .map((v) => ArscResourcePath(path: v.stringValue!, density: v.density))
        .toList(growable: false);
  }

  static void _scanPackageChunk({
    required Uint8List arsc,
    required ByteData bd,
    required int pkgId,
    required int pkgStart,
    required int pkgHeaderSize,
    required int pkgEnd,
    required Map<int, Set<int>> typeTargets,
    required List<String> globalStrings,
    required List<ArscEntryValue> outResults,
  }) {
    var offset = pkgStart + pkgHeaderSize;
    while (offset + 8 <= pkgEnd) {
      final chunkType = bd.getUint16(offset, Endian.little);
      final chunkHeaderSize = bd.getUint16(offset + 2, Endian.little);
      final chunkSize = bd.getUint32(offset + 4, Endian.little);
      if (chunkSize < 8 || offset + chunkSize > pkgEnd) break;

      if (chunkType == 0x0201 && offset + 20 <= pkgEnd) {
        final typeId = arsc[offset + 8];
        final flags = arsc[offset + 9];
        final entryCount = bd.getUint32(offset + 12, Endian.little);
        final entriesStart = bd.getUint32(offset + 16, Endian.little);

        final wantedEntries = typeTargets[typeId];
        if (wantedEntries != null && entryCount > 0) {
          // ResTable_config begins at offset + 20:
          // +8..9 = language[2], +10..11 = country[2], +14..15 = density (u16).
          final language = (offset + 30 <= offset + chunkHeaderSize)
              ? _decodeConfigChars(arsc[offset + 28], arsc[offset + 29])
              : '';
          final country = (offset + 32 <= offset + chunkHeaderSize)
              ? _decodeConfigChars(arsc[offset + 30], arsc[offset + 31])
              : '';
          final density = (offset + 36 <= offset + chunkHeaderSize)
              ? bd.getUint16(offset + 34, Endian.little)
              : 0;

          final isSparse = (flags & 0x01) != 0;
          final isOffset16 = (flags & 0x02) != 0;
          final tableStart = offset + chunkHeaderSize;
          final dataBase = offset + entriesStart;
          final chunkEnd = offset + chunkSize;

          for (final entryIdx in wantedEntries) {
            final relOffset = _lookupArscEntryOffset(
              bd: bd,
              tableStart: tableStart,
              entryCount: entryCount,
              chunkEnd: chunkEnd,
              entryIdx: entryIdx,
              isSparse: isSparse,
              isOffset16: isOffset16,
            );
            if (relOffset == null) continue;

            final entryPos = dataBase + relOffset;
            if (entryPos + 8 > chunkEnd) continue;

            final entrySizeOrKey = bd.getUint16(entryPos, Endian.little);
            final entryFlags = bd.getUint16(entryPos + 2, Endian.little);

            int dataType;
            int dataValue;
            if ((entryFlags & 0x0008) != 0) {
              dataType = (entryFlags >> 8) & 0xFF;
              dataValue = bd.getUint32(entryPos + 4, Endian.little);
            } else {
              if ((entryFlags & 0x0001) != 0) continue;
              final valPos = entryPos + entrySizeOrKey;
              if (valPos + 8 > chunkEnd) continue;
              dataType = arsc[valPos + 3];
              dataValue = bd.getUint32(valPos + 4, Endian.little);
            }

            final fullResId = (pkgId << 24) | (typeId << 16) | entryIdx;
            if (dataType == 0x03 && dataValue < globalStrings.length) {
              final text = globalStrings[dataValue];
              if (text.isNotEmpty) {
                outResults.add(
                  ArscEntryValue(
                    resId: fullResId,
                    density: density,
                    language: language,
                    country: country,
                    stringValue: text,
                  ),
                );
              }
            } else if (_isColorType(dataType)) {
              outResults.add(
                ArscEntryValue(
                  resId: fullResId,
                  density: density,
                  language: language,
                  country: country,
                  colorArgb: _normalizeArgbColor(dataType, dataValue),
                ),
              );
            }
          }
        }
      }

      offset += chunkSize;
    }
  }

  static String _decodeConfigChars(int b0, int b1) {
    if (b0 == 0 && b1 == 0) return '';
    // Standard 2-letter ASCII ISO-639 / ISO-3166 code (ignore packed 3-letter).
    if (b0 >= 0x20 && b0 < 0x7F && b1 >= 0x20 && b1 < 0x7F) {
      return String.fromCharCodes(<int>[b0, b1]);
    }
    return '';
  }

  static bool _isColorType(int dataType) {
    return dataType >= 0x1c && dataType <= 0x1f;
  }

  static int _normalizeArgbColor(int dataType, int raw) {
    if (dataType == 0x1d) {
      // TYPE_INT_COLOR_RGB8 -> force opaque alpha
      return 0xFF000000 | (raw & 0x00FFFFFF);
    }
    if (dataType == 0x1e || dataType == 0x1f) {
      // 4-bit ARGB4 / RGB4
      final a = dataType == 0x1f ? 0xF : ((raw >> 12) & 0xF);
      final r = (raw >> 8) & 0xF;
      final g = (raw >> 4) & 0xF;
      final b = raw & 0xF;
      return ((a * 17) << 24) | ((r * 17) << 16) | ((g * 17) << 8) | (b * 17);
    }
    return raw & 0xFFFFFFFF;
  }

  static String? _sanitizeLabel(String? raw) {
    if (raw == null) return null;
    final trimmed = raw.replaceAll(RegExp(r'[\r\n\t]+'), ' ').trim();
    if (trimmed.isEmpty) return null;
    return trimmed;
  }

  static int? _lookupArscEntryOffset({
    required ByteData bd,
    required int tableStart,
    required int entryCount,
    required int chunkEnd,
    required int entryIdx,
    required bool isSparse,
    required bool isOffset16,
  }) {
    if (isSparse) {
      var low = 0;
      var high = entryCount - 1;
      while (low <= high) {
        final mid = (low + high) >>> 1;
        final pos = tableStart + mid * 4;
        if (pos + 4 > chunkEnd) return null;
        final idx = bd.getUint16(pos, Endian.little);
        if (idx == entryIdx) {
          final off16 = bd.getUint16(pos + 2, Endian.little);
          return off16 == 0xFFFF ? null : off16 * 4;
        }
        if (idx < entryIdx) {
          low = mid + 1;
        } else {
          high = mid - 1;
        }
      }
      return null;
    }

    if (entryIdx < 0 || entryIdx >= entryCount) return null;
    if (isOffset16) {
      final pos = tableStart + entryIdx * 2;
      if (pos + 2 > chunkEnd) return null;
      final off16 = bd.getUint16(pos, Endian.little);
      return off16 == 0xFFFF ? null : off16 * 4;
    }

    final pos = tableStart + entryIdx * 4;
    if (pos + 4 > chunkEnd) return null;
    final off32 = bd.getUint32(pos, Endian.little);
    return off32 == 0xFFFFFFFF ? null : off32;
  }

  static ({
    List<String> strings,
    List<int> resourceMap,
    int firstContentOffset,
  })? _parseAxmlHeader(Uint8List axml) {
    if (axml.length < 8) return null;
    final bd = ByteData.sublistView(axml);
    if (bd.getUint16(0, Endian.little) != 0x0003) return null;

    var offset = bd.getUint16(2, Endian.little);
    List<String> strings = const <String>[];
    List<int> resourceMap = const <int>[];

    while (offset + 8 <= axml.length) {
      final chunkType = bd.getUint16(offset, Endian.little);
      final chunkHeaderSize = bd.getUint16(offset + 2, Endian.little);
      final chunkSize = bd.getUint32(offset + 4, Endian.little);
      if (chunkSize < 8 || offset + chunkSize > axml.length) break;

      if (chunkType == 0x0001) {
        strings = _parseStringPool(axml, offset, chunkSize);
      } else if (chunkType == 0x0180) {
        final count = (chunkSize - chunkHeaderSize) ~/ 4;
        final list = List<int>.filled(count, 0);
        for (var i = 0; i < count; i++) {
          list[i] = bd.getUint32(offset + chunkHeaderSize + i * 4, Endian.little);
        }
        resourceMap = list;
      } else {
        return (
          strings: strings,
          resourceMap: resourceMap,
          firstContentOffset: offset,
        );
      }
      offset += chunkSize;
    }

    return null;
  }

  static List<String> _parseStringPool(
    Uint8List data,
    int chunkStart,
    int chunkSize,
  ) {
    if (chunkSize < 28 || chunkStart + chunkSize > data.length) {
      return const <String>[];
    }
    final bd = ByteData.sublistView(data);
    final headerSize = bd.getUint16(chunkStart + 2, Endian.little);
    final stringCount = bd.getUint32(chunkStart + 8, Endian.little);
    final flags = bd.getUint32(chunkStart + 16, Endian.little);
    final stringsStart = bd.getUint32(chunkStart + 20, Endian.little);
    final isUtf8 = (flags & 0x00000100) != 0;

    final offsetsBase = chunkStart + headerSize;
    final poolDataBase = chunkStart + stringsStart;
    final chunkEnd = chunkStart + chunkSize;
    if (offsetsBase + stringCount * 4 > chunkEnd || poolDataBase > chunkEnd) {
      return const <String>[];
    }

    final result = List<String>.filled(stringCount, '');
    for (var i = 0; i < stringCount; i++) {
      final strOffset = bd.getUint32(offsetsBase + i * 4, Endian.little);
      var pos = poolDataBase + strOffset;
      if (pos >= chunkEnd) continue;

      if (isUtf8) {
        final first = data[pos++];
        if ((first & 0x80) != 0 && pos < chunkEnd) pos++;
        if (pos >= chunkEnd) continue;
        var byteLen = data[pos++];
        if ((byteLen & 0x80) != 0 && pos < chunkEnd) {
          byteLen = ((byteLen & 0x7F) << 8) | data[pos++];
        }
        if (pos + byteLen > chunkEnd) continue;
        result[i] = utf8.decode(
          Uint8List.sublistView(data, pos, pos + byteLen),
          allowMalformed: true,
        );
      } else {
        if (pos + 2 > chunkEnd) continue;
        var charLen = bd.getUint16(pos, Endian.little);
        pos += 2;
        if ((charLen & 0x8000) != 0 && pos + 2 <= chunkEnd) {
          charLen = ((charLen & 0x7FFF) << 16) | bd.getUint16(pos, Endian.little);
          pos += 2;
        }
        final byteLen = charLen * 2;
        if (pos + byteLen > chunkEnd) continue;
        final codeUnits = List<int>.generate(
          charLen,
          (j) => bd.getUint16(pos + j * 2, Endian.little),
        );
        result[i] = String.fromCharCodes(codeUnits);
      }
    }

    return result;
  }

  /// Validates magic bytes for PNG, WebP, or JPEG so corrupt payloads never
  /// reach Flutter's image decoder.
  static bool isSupportedRasterImage(Uint8List bytes) {
    if (bytes.length < 12) return false;
    if (bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47) {
      return true;
    }
    if (bytes[0] == 0x52 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x46 &&
        bytes[8] == 0x57 &&
        bytes[9] == 0x45 &&
        bytes[10] == 0x42 &&
        bytes[11] == 0x50) {
      return true;
    }
    if (bytes[0] == 0xFF && bytes[1] == 0xD8 && bytes[2] == 0xFF) {
      return true;
    }
    return false;
  }

  static bool _isRasterExtension(String path) {
    final lower = path.toLowerCase();
    return lower.endsWith('.png') ||
        lower.endsWith('.webp') ||
        lower.endsWith('.jpg') ||
        lower.endsWith('.jpeg');
  }

  static int _densityScore(int density) {
    return switch (density) {
      480 => 100,
      640 => 95,
      320 => 85,
      240 => 70,
      160 => 50,
      0 => 40,
      _ => 60,
    };
  }
}
