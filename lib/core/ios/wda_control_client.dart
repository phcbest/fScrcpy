import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' show Offset, Size;

/// Connected iOS / iPadOS WebDriverAgent session metadata.
class WdaDeviceInfo {
  const WdaDeviceInfo({
    required this.baseUrl,
    required this.mjpegUrl,
    required this.sessionId,
    required this.screenWidth,
    required this.screenHeight,
    this.deviceModel = 'iOS / iPadOS',
    this.osVersion = '',
    this.orientation = 'PORTRAIT',
  });

  final String baseUrl;
  final String mjpegUrl;
  final String sessionId;

  /// Logical screen width in UIKit points (e.g. 393 on iPhone 15, 1024 on iPad).
  final double screenWidth;

  /// Logical screen height in UIKit points.
  final double screenHeight;
  final String deviceModel;
  final String osVersion;
  final String orientation;

  double get aspectRatio =>
      screenHeight > 0 ? (screenWidth / screenHeight) : (9.0 / 16.0);

  WdaDeviceInfo copyWith({
    double? screenWidth,
    double? screenHeight,
    String? orientation,
  }) {
    return WdaDeviceInfo(
      baseUrl: baseUrl,
      mjpegUrl: mjpegUrl,
      sessionId: sessionId,
      screenWidth: screenWidth ?? this.screenWidth,
      screenHeight: screenHeight ?? this.screenHeight,
      deviceModel: deviceModel,
      osVersion: osVersion,
      orientation: orientation ?? this.orientation,
    );
  }
}

/// Pure geometric mapper translating local canvas pointer coordinates inside a
/// `BoxFit.contain` viewport into exact iOS / iPadOS logical points.
class WdaCoordinateMapper {
  const WdaCoordinateMapper._();

  /// Maps [localOffset] inside a [canvasSize] container rendering an image with
  /// [contentAspectRatio] (`width / height`) onto `[0..deviceWidth] x [0..deviceHeight]`.
  ///
  /// Returns `null` if the click lands outside the letterboxed device frame.
  static Offset? canvasToDevicePoints({
    required Offset localOffset,
    required Size canvasSize,
    required double contentAspectRatio,
    required double deviceWidth,
    required double deviceHeight,
  }) {
    if (canvasSize.width <= 0 ||
        canvasSize.height <= 0 ||
        contentAspectRatio <= 0 ||
        deviceWidth <= 0 ||
        deviceHeight <= 0) {
      return null;
    }

    final canvasRatio = canvasSize.width / canvasSize.height;
    late final double renderedW;
    late final double renderedH;
    late final double offsetX;
    late final double offsetY;

    if (canvasRatio > contentAspectRatio) {
      renderedH = canvasSize.height;
      renderedW = renderedH * contentAspectRatio;
      offsetX = (canvasSize.width - renderedW) / 2.0;
      offsetY = 0.0;
    } else {
      renderedW = canvasSize.width;
      renderedH = renderedW / contentAspectRatio;
      offsetX = 0.0;
      offsetY = (canvasSize.height - renderedH) / 2.0;
    }

    final relX = (localOffset.dx - offsetX) / renderedW;
    final relY = (localOffset.dy - offsetY) / renderedH;
    if (relX < 0.0 || relX > 1.0 || relY < 0.0 || relY > 1.0) {
      return null;
    }

    return Offset(
      (relX * deviceWidth).clamp(0.0, deviceWidth),
      (relY * deviceHeight).clamp(0.0, deviceHeight),
    );
  }

  /// Builds a W3C WebDriver touch tap action payload.
  static Map<String, dynamic> buildTapActions(
    double x,
    double y, {
    int pressDurationMs = 45,
  }) {
    final ix = x.round();
    final iy = y.round();
    return <String, dynamic>{
      'actions': <Map<String, dynamic>>[
        <String, dynamic>{
          'type': 'pointer',
          'id': 'finger1',
          'parameters': const <String, dynamic>{'pointerType': 'touch'},
          'actions': <Map<String, dynamic>>[
            <String, dynamic>{
              'type': 'pointerMove',
              'duration': 0,
              'x': ix,
              'y': iy,
            },
            const <String, dynamic>{'type': 'pointerDown', 'button': 0},
            <String, dynamic>{'type': 'pause', 'duration': pressDurationMs},
            const <String, dynamic>{'type': 'pointerUp', 'button': 0},
          ],
        },
      ],
    };
  }

  /// Builds a W3C WebDriver touch drag/swipe action payload.
  static Map<String, dynamic> buildSwipeActions({
    required double fromX,
    required double fromY,
    required double toX,
    required double toY,
    int durationMs = 260,
  }) {
    return <String, dynamic>{
      'actions': <Map<String, dynamic>>[
        <String, dynamic>{
          'type': 'pointer',
          'id': 'finger1',
          'parameters': const <String, dynamic>{'pointerType': 'touch'},
          'actions': <Map<String, dynamic>>[
            <String, dynamic>{
              'type': 'pointerMove',
              'duration': 0,
              'x': fromX.round(),
              'y': fromY.round(),
            },
            const <String, dynamic>{'type': 'pointerDown', 'button': 0},
            const <String, dynamic>{'type': 'pause', 'duration': 20},
            <String, dynamic>{
              'type': 'pointerMove',
              'duration': durationMs.clamp(60, 2000),
              'x': toX.round(),
              'y': toY.round(),
            },
            const <String, dynamic>{'type': 'pointerUp', 'button': 0},
          ],
        },
      ],
    };
  }
}

/// Pure-Dart incremental parser for WDA MJPEG HTTP streams (`0xFFD8`..`0xFFD9`).
class MjpegFrameDecoder {
  final BytesBuilder _buffer = BytesBuilder(copy: false);
  static const int _maxBufferBytes = 4 * 1024 * 1024;

  /// Appends incoming chunk bytes and returns any complete JPEG frames found.
  List<Uint8List> addChunk(List<int> chunk) {
    _buffer.add(chunk);
    var bytes = _buffer.takeBytes();
    final frames = <Uint8List>[];

    var searchFrom = 0;
    while (true) {
      final soi = _findMarker(bytes, searchFrom, 0xFF, 0xD8);
      if (soi < 0) {
        // Keep only the last byte in case 0xFF sits right at chunk boundary.
        if (bytes.isNotEmpty && bytes.last == 0xFF) {
          _buffer.add(const <int>[0xFF]);
        }
        return frames;
      }

      final eoi = _findMarker(bytes, soi + 2, 0xFF, 0xD9);
      if (eoi < 0) {
        // Incomplete JPEG frame; retain from SOI onward unless runaway.
        final remaining = bytes.length - soi;
        if (remaining <= _maxBufferBytes) {
          _buffer.add(Uint8List.sublistView(bytes, soi));
        }
        return frames;
      }

      frames.add(Uint8List.fromList(bytes.sublist(soi, eoi + 2)));
      searchFrom = eoi + 2;
    }
  }

  static int _findMarker(Uint8List data, int start, int b0, int b1) {
    final limit = data.length - 1;
    for (var i = start; i < limit; i++) {
      if (data[i] == b0 && data[i + 1] == b1) {
        return i;
      }
    }
    return -1;
  }
}

/// Pure-Dart W3C WebDriverAgent HTTP client for controlling iOS & iPadOS
/// devices (tap, long press, swipe, scroll, keyboard typing, hardware buttons,
/// screenshots, and MJPEG live preview streaming).
class WdaControlClient {
  WdaControlClient({HttpClient? httpClient})
      : _http = httpClient ?? _createClient();

  final HttpClient _http;

  static HttpClient _createClient() {
    final client = HttpClient();
    client.connectionTimeout = const Duration(seconds: 5);
    client.findProxy = (_) => 'DIRECT';
    return client;
  }

  Future<WdaDeviceInfo> connect({
    required String baseUrl,
    required String mjpegUrl,
  }) async {
    final cleanBase = baseUrl.endsWith('/')
        ? baseUrl.substring(0, baseUrl.length - 1)
        : baseUrl;

    final status = await _requestJson('GET', '$cleanBase/status');
    final statusValue = status['value'];
    String? sessionId = status['sessionId']?.toString();
    var osVersion = '';
    var model = 'iOS / iPadOS';

    if (statusValue is Map) {
      final os = statusValue['os'];
      if (os is Map) {
        final name = os['name']?.toString() ?? '';
        final ver = os['version']?.toString() ?? '';
        osVersion = [name, ver].where((s) => s.isNotEmpty).join(' ');
      }
      final dev = statusValue['device']?.toString();
      if (dev != null && dev.isNotEmpty) {
        model = dev;
      }
    }

    if (sessionId == null || sessionId.isEmpty) {
      final sessionResp = await _requestJson(
        'POST',
        '$cleanBase/session',
        body: const <String, dynamic>{
          'capabilities': <String, dynamic>{},
        },
      );
      sessionId = sessionResp['sessionId']?.toString() ??
          (sessionResp['value'] is Map
              ? (sessionResp['value'] as Map)['sessionId']?.toString()
              : null);
    }

    if (sessionId == null || sessionId.isEmpty) {
      throw StateError('WebDriverAgent did not return a valid sessionId.');
    }

    final (w, h) = await getWindowSize(cleanBase, sessionId);
    final orientation = await getOrientation(cleanBase, sessionId);

    return WdaDeviceInfo(
      baseUrl: cleanBase,
      mjpegUrl: mjpegUrl,
      sessionId: sessionId,
      screenWidth: w,
      screenHeight: h,
      deviceModel: model,
      osVersion: osVersion,
      orientation: orientation,
    );
  }

  Future<(double, double)> getWindowSize(
    String baseUrl,
    String sessionId,
  ) async {
    final resp = await _requestJson(
      'GET',
      '$baseUrl/session/$sessionId/window/size',
    );
    final val = resp['value'];
    if (val is Map) {
      final w = (val['width'] as num?)?.toDouble();
      final h = (val['height'] as num?)?.toDouble();
      if (w != null && h != null && w > 0 && h > 0) {
        return (w, h);
      }
    }
    return (390.0, 844.0);
  }

  Future<String> getOrientation(String baseUrl, String sessionId) async {
    try {
      final resp = await _requestJson(
        'GET',
        '$baseUrl/session/$sessionId/orientation',
      );
      final val = resp['value']?.toString().trim();
      if (val != null && val.isNotEmpty) return val;
    } catch (_) {}
    return 'PORTRAIT';
  }

  Future<void> tap(WdaDeviceInfo info, double x, double y) async {
    await _requestJson(
      'POST',
      '${info.baseUrl}/session/${info.sessionId}/actions',
      body: WdaCoordinateMapper.buildTapActions(x, y),
    );
  }

  Future<void> longPress(
    WdaDeviceInfo info,
    double x,
    double y, {
    int durationMs = 680,
  }) async {
    await _requestJson(
      'POST',
      '${info.baseUrl}/session/${info.sessionId}/actions',
      body: WdaCoordinateMapper.buildTapActions(
        x,
        y,
        pressDurationMs: durationMs,
      ),
    );
  }

  Future<void> swipe(
    WdaDeviceInfo info, {
    required double fromX,
    required double fromY,
    required double toX,
    required double toY,
    int durationMs = 260,
  }) async {
    await _requestJson(
      'POST',
      '${info.baseUrl}/session/${info.sessionId}/actions',
      body: WdaCoordinateMapper.buildSwipeActions(
        fromX: fromX,
        fromY: fromY,
        toX: toX,
        toY: toY,
        durationMs: durationMs,
      ),
    );
  }

  Future<void> typeText(WdaDeviceInfo info, String text) async {
    if (text.isEmpty) return;
    final chars = text.runes.map(String.fromCharCode).toList(growable: false);
    await _requestJson(
      'POST',
      '${info.baseUrl}/session/${info.sessionId}/wda/keys',
      body: <String, dynamic>{'value': chars},
    );
  }

  Future<void> pressHome(WdaDeviceInfo info) async {
    await _requestJson('POST', '${info.baseUrl}/wda/homescreen');
  }

  Future<void> lock(WdaDeviceInfo info) async {
    await _requestJson(
      'POST',
      '${info.baseUrl}/session/${info.sessionId}/wda/lock',
    );
  }

  Future<void> unlock(WdaDeviceInfo info) async {
    await _requestJson(
      'POST',
      '${info.baseUrl}/session/${info.sessionId}/wda/unlock',
    );
  }

  Future<void> pressButton(WdaDeviceInfo info, String buttonName) async {
    await _requestJson(
      'POST',
      '${info.baseUrl}/session/${info.sessionId}/wda/pressButton',
      body: <String, dynamic>{'name': buttonName},
    );
  }

  Future<Uint8List> captureScreenshotPng(WdaDeviceInfo info) async {
    final resp = await _requestJson('GET', '${info.baseUrl}/screenshot');
    final b64 = resp['value']?.toString() ?? '';
    if (b64.isEmpty) {
      throw StateError('WDA /screenshot returned empty payload');
    }
    return base64Decode(b64.replaceAll(RegExp(r'\s+'), ''));
  }

  /// Opens a persistent MJPEG video stream connection from WDA (typically port
  /// `9100`) and emits decoded JPEG frames.
  Stream<Uint8List> streamMjpegFrames(String mjpegUrl) {
    final controller = StreamController<Uint8List>();
    HttpClient? streamClient;
    StreamSubscription<List<int>>? sub;

    Future<void> start() async {
      try {
        streamClient = _createClient();
        final req = await streamClient!.getUrl(Uri.parse(mjpegUrl));
        final res = await req.close().timeout(const Duration(seconds: 4));
        if (res.statusCode < 200 || res.statusCode >= 300) {
          throw HttpException('MJPEG HTTP ${res.statusCode}');
        }
        final decoder = MjpegFrameDecoder();
        sub = res.listen(
          (chunk) {
            if (controller.isClosed) return;
            final frames = decoder.addChunk(chunk);
            if (frames.isNotEmpty) {
              // Emit only the latest frame in this chunk to stay ultra-low-latency.
              controller.add(frames.last);
            }
          },
          onError: (Object err, StackTrace st) {
            if (!controller.isClosed) {
              controller.addError(err, st);
              unawaited(controller.close());
            }
          },
          onDone: () {
            if (!controller.isClosed) {
              unawaited(controller.close());
            }
          },
          cancelOnError: true,
        );
      } catch (e, st) {
        if (!controller.isClosed) {
          controller.addError(e, st);
          unawaited(controller.close());
        }
      }
    }

    controller.onCancel = () async {
      await sub?.cancel();
      streamClient?.close(force: true);
    };

    unawaited(start());
    return controller.stream;
  }

  Future<Map<String, dynamic>> _requestJson(
    String method,
    String url, {
    Map<String, dynamic>? body,
  }) async {
    final uri = Uri.parse(url);
    final req = await _http.openUrl(method, uri).timeout(
          const Duration(seconds: 6),
        );
    req.headers.set(HttpHeaders.acceptHeader, 'application/json');
    if (body != null) {
      final encoded = utf8.encode(jsonEncode(body));
      req.headers.set(
        HttpHeaders.contentTypeHeader,
        'application/json; charset=utf-8',
      );
      req.contentLength = encoded.length;
      req.add(encoded);
    }

    final res = await req.close().timeout(const Duration(seconds: 8));
    final text = await res.transform(utf8.decoder).join();
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw HttpException(
        'WDA $method $url failed (HTTP ${res.statusCode}): $text',
      );
    }
    if (text.trim().isEmpty) return const <String, dynamic>{};
    final decoded = jsonDecode(text);
    if (decoded is Map<String, dynamic>) {
      return decoded;
    }
    return <String, dynamic>{'value': decoded};
  }

  void close() {
    _http.close(force: true);
  }
}
