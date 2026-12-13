import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

/// Launcher-grade icon normalizer that eliminates inconsistent transparent
/// padding (such as Android Adaptive Icon 18dp safe margins) and harmonizes
/// square, pre-rounded, circular, and irregular icons into a uniform 96x96
/// full-bleed PNG ready for consistent squircle clipping.
class AppIconNormalizer {
  const AppIconNormalizer._();

  static const int outputSize = 96;
  static const int _decodeTargetWidth = 192;
  static const int _alphaThreshold = 24;

  /// Pure pixel-geometry classifier (also unit-testable without a GPU context).
  static ({
    int minX,
    int minY,
    int maxX,
    int maxY,
    double fillRatio,
    bool cornersOpaque,
    bool preRoundedSquare,
    int? sampledEdgeColorArgb,
  }) analyzeRgbaPixels(Uint8List rgba, int width, int height) {
    var minX = width;
    var minY = height;
    var maxX = -1;
    var maxY = -1;
    var opaqueCount = 0;

    for (var y = 0; y < height; y++) {
      final rowOffset = y * width * 4;
      for (var x = 0; x < width; x++) {
        final alpha = rgba[rowOffset + x * 4 + 3];
        if (alpha >= _alphaThreshold) {
          if (x < minX) minX = x;
          if (x > maxX) maxX = x;
          if (y < minY) minY = y;
          if (y > maxY) maxY = y;
          opaqueCount++;
        }
      }
    }

    if (maxX < minX || maxY < minY) {
      return (
        minX: 0,
        minY: 0,
        maxX: width - 1,
        maxY: height - 1,
        fillRatio: 0,
        cornersOpaque: false,
        preRoundedSquare: false,
        sampledEdgeColorArgb: null,
      );
    }

    final cw = maxX - minX + 1;
    final ch = maxY - minY + 1;
    final fillRatio = opaqueCount / (cw * ch);

    bool isOpaqueAt(int x, int y) {
      final cx = x.clamp(0, width - 1);
      final cy = y.clamp(0, height - 1);
      return rgba[(cy * width + cx) * 4 + 3] >= 200;
    }

    final inset1 = math.max(1, (math.min(cw, ch) * 0.03).round());
    final cornersOpaque = isOpaqueAt(minX + inset1, minY + inset1) &&
        isOpaqueAt(maxX - inset1, minY + inset1) &&
        isOpaqueAt(minX + inset1, maxY - inset1) &&
        isOpaqueAt(maxX - inset1, maxY - inset1);

    // At 10% diagonal inset from each corner:
    // - An inscribed circle is transparent (distance from center = 0.566 > 0.5)
    // - A rounded squircle (corner radius <= 28%) is opaque!
    final inset10X = math.max(1, (cw * 0.10).round());
    final inset10Y = math.max(1, (ch * 0.10).round());
    final diagOpaque = isOpaqueAt(minX + inset10X, minY + inset10Y) &&
        isOpaqueAt(maxX - inset10X, minY + inset10Y) &&
        isOpaqueAt(minX + inset10X, maxY - inset10Y) &&
        isOpaqueAt(maxX - inset10X, maxY - inset10Y);

    final aspect = cw / ch;
    final nearlySquare = aspect >= 0.88 && aspect <= 1.14;
    final preRoundedSquare =
        nearlySquare && !cornersOpaque && diagOpaque && fillRatio >= 0.85;

    // Sample the 4 edge midpoints inside the bounding box to get an accurate
    // backing color for pre-rounded icons so tiny outer corners never flash white.
    int? sampledEdgeColor;
    final midSamples = <(int, int)>[
      (minX + cw ~/ 2, minY + inset1),
      (minX + cw ~/ 2, maxY - inset1),
      (minX + inset1, minY + ch ~/ 2),
      (maxX - inset1, minY + ch ~/ 2),
    ];
    var sumR = 0;
    var sumG = 0;
    var sumB = 0;
    var validSamples = 0;
    for (final (sx, sy) in midSamples) {
      final cx = sx.clamp(0, width - 1);
      final cy = sy.clamp(0, height - 1);
      final idx = (cy * width + cx) * 4;
      if (rgba[idx + 3] >= 220) {
        sumR += rgba[idx];
        sumG += rgba[idx + 1];
        sumB += rgba[idx + 2];
        validSamples++;
      }
    }
    if (validSamples >= 3) {
      sampledEdgeColor = 0xFF000000 |
          ((sumR ~/ validSamples) << 16) |
          ((sumG ~/ validSamples) << 8) |
          (sumB ~/ validSamples);
    }

    return (
      minX: minX,
      minY: minY,
      maxX: maxX,
      maxY: maxY,
      fillRatio: fillRatio,
      cornersOpaque: cornersOpaque,
      preRoundedSquare: preRoundedSquare,
      sampledEdgeColorArgb: sampledEdgeColor,
    );
  }

  /// Normalizes [rawIconBytes] (plus optional Adaptive Icon background) into a
  /// crisp 96x96 PNG with consistent visual scale and full-bleed corners.
  static Future<Uint8List> normalize({
    required Uint8List rawIconBytes,
    Uint8List? backgroundBytes,
    int? backgroundColorArgb,
    bool isAdaptiveForeground = false,
  }) async {
    ui.Image? fgImage;
    ui.Image? bgImage;
    ui.Picture? picture;
    ui.Image? rendered;

    try {
      fgImage = await _decodeImage(rawIconBytes);
      if (fgImage == null) return rawIconBytes;

      final rgbaData = await fgImage.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      );
      if (rgbaData == null) return rawIconBytes;

      final rgba = rgbaData.buffer.asUint8List(
        rgbaData.offsetInBytes,
        rgbaData.lengthInBytes,
      );
      final stats = analyzeRgbaPixels(rgba, fgImage.width, fgImage.height);
      if (stats.fillRatio <= 0.001) return rawIconBytes;

      final cw = (stats.maxX - stats.minX + 1).toDouble();
      final ch = (stats.maxY - stats.minY + 1).toDouble();
      final srcRect = ui.Rect.fromLTWH(
        stats.minX.toDouble(),
        stats.minY.toDouble(),
        cw,
        ch,
      );

      final outSize = outputSize.toDouble();
      final fullDst = ui.Rect.fromLTWH(0, 0, outSize, outSize);
      final recorder = ui.PictureRecorder();
      final canvas = ui.Canvas(recorder, fullDst);
      final paint = ui.Paint()
        ..isAntiAlias = true
        ..filterQuality = ui.FilterQuality.high;

      final hasExplicitBg =
          backgroundBytes != null || backgroundColorArgb != null;

      if (isAdaptiveForeground || hasExplicitBg) {
        // Adaptive Icon composition: full-bleed background + visually balanced foreground.
        if (backgroundBytes != null) {
          bgImage = await _decodeImage(backgroundBytes);
        }
        if (bgImage != null) {
          _drawCover(canvas, bgImage, fullDst, paint, zoom: 1.16);
        } else {
          final bgColor = ui.Color(
            (backgroundColorArgb ?? 0xFFFFFFFF) | 0xFF000000,
          );
          canvas.drawRect(fullDst, ui.Paint()..color = bgColor);
        }

        final targetScale = stats.fillRatio >= 0.70 ? 0.72 : 0.78;
        final dstRect = _fitCentered(cw, ch, outSize * targetScale, outSize);
        canvas.drawImageRect(fgImage, srcRect, dstRect, paint);
      } else if (stats.cornersOpaque &&
          stats.fillRatio >= 0.90 &&
          (cw / ch) >= 0.88 &&
          (cw / ch) <= 1.14) {
        // Full-bleed square icon: crop any outer transparent margin and fill 100%.
        canvas.drawImageRect(fgImage, srcRect, fullDst, paint);
      } else if (stats.preRoundedSquare) {
        // Pre-rounded squircle icon: fill subtle edge backing and slightly bleed
        // 3% so every app matches the exact same outer squircle corner radius.
        final backingColor = ui.Color(
          stats.sampledEdgeColorArgb ?? 0xFFFFFFFF,
        );
        canvas.drawRect(fullDst, ui.Paint()..color = backingColor);
        final bleed = outSize * 0.025;
        final dstRect = ui.Rect.fromLTWH(
          -bleed,
          -bleed,
          outSize + bleed * 2,
          outSize + bleed * 2,
        );
        canvas.drawImageRect(fgImage, srcRect, dstRect, paint);
      } else {
        // Circular or irregular transparent-background icon: place on a clean
        // uniform white squircle backing at 80% visual scale.
        canvas.drawRect(fullDst, ui.Paint()..color = const ui.Color(0xFFFFFFFF));
        final dstRect = _fitCentered(cw, ch, outSize * 0.80, outSize);
        canvas.drawImageRect(fgImage, srcRect, dstRect, paint);
      }

      picture = recorder.endRecording();
      rendered = await picture.toImage(outputSize, outputSize);
      final pngData = await rendered.toByteData(format: ui.ImageByteFormat.png);
      if (pngData == null) return rawIconBytes;
      return pngData.buffer.asUint8List(
        pngData.offsetInBytes,
        pngData.lengthInBytes,
      );
    } catch (_) {
      return rawIconBytes;
    } finally {
      rendered?.dispose();
      picture?.dispose();
      bgImage?.dispose();
      fgImage?.dispose();
    }
  }

  static Future<ui.Image?> _decodeImage(Uint8List bytes) async {
    ui.Codec? codec;
    try {
      codec = await ui.instantiateImageCodec(
        bytes,
        targetWidth: _decodeTargetWidth,
      );
      final frame = await codec.getNextFrame();
      return frame.image;
    } catch (_) {
      return null;
    } finally {
      codec?.dispose();
    }
  }

  static ui.Rect _fitCentered(
    double srcW,
    double srcH,
    double maxBox,
    double canvasSize,
  ) {
    final scale = math.min(maxBox / srcW, maxBox / srcH);
    final dstW = srcW * scale;
    final dstH = srcH * scale;
    return ui.Rect.fromLTWH(
      (canvasSize - dstW) / 2,
      (canvasSize - dstH) / 2,
      dstW,
      dstH,
    );
  }

  static void _drawCover(
    ui.Canvas canvas,
    ui.Image image,
    ui.Rect dst,
    ui.Paint paint, {
    double zoom = 1.0,
  }) {
    final iw = image.width.toDouble();
    final ih = image.height.toDouble();
    final cropW = iw / zoom;
    final cropH = ih / zoom;
    final src = ui.Rect.fromLTWH(
      (iw - cropW) / 2,
      (ih - cropH) / 2,
      cropW,
      cropH,
    );
    canvas.drawImageRect(image, src, dst, paint);
  }
}
