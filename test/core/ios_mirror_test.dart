import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' show Offset, Size;

import 'package:flutter_test/flutter_test.dart';
import 'package:fscrcpy/core/ios/airplay_receiver_driver.dart';
import 'package:fscrcpy/core/ios/ios_mirror_config.dart';
import 'package:fscrcpy/core/ios/ios_usb_forwarder.dart';
import 'package:fscrcpy/core/ios/usbmuxd_client.dart';
import 'package:fscrcpy/core/ios/uxplay_runtime_manager.dart';
import 'package:fscrcpy/core/ios/wda_control_client.dart';
import 'package:fscrcpy/core/storage/app_settings_store.dart';

void main() {
  group('IosAirPlayConfig & AppSettings persistence', () {
    test('builds expected uxplay CLI args for 1080p60, muted audio, and 4-digit PIN', () {
      const cfg = IosAirPlayConfig(
        receiverName: 'Studio-iPad',
        resolution: IosAirPlayResolutionPreset.qhd1440,
        maxFps: 60,
        enableAudio: false,
        enablePin: true,
        pinCode: '2468',
        lowLatency: true,
      );

      expect(
        cfg.toUxPlayArgs(),
        equals(<String>[
          '-n',
          'Studio-iPad',
          '-s',
          '2560x1440@60',
          '-nh',
          '-async',
          '-as',
          '0',
          '-pin',
          '2468',
        ]),
      );
    });

    test('uses random PIN flag when enablePin is true with empty code', () {
      const cfg = IosAirPlayConfig(
        enablePin: true,
        pinCode: '',
        lowLatency: false,
      );
      final args = cfg.toUxPlayArgs();
      expect(args, contains('-pin'));
      expect(args, isNot(contains('-async')));
      expect(args, isNot(contains('-as')));
    });

    test('derives normalized WDA and MJPEG URLs cleanly', () {
      const cfg = IosAirPlayConfig(
        wdaEndpoint: '192.168.1.42:8100/',
        wdaMjpegPort: 9101,
      );
      expect(cfg.normalizedWdaEndpoint, 'http://192.168.1.42:8100');
      expect(cfg.resolvedMjpegUrl, 'http://192.168.1.42:9101');
    });

    test('round-trips IosAirPlayConfig inside AppSettings JSON without affecting Android fields', () {
      const original = AppSettings(
        iosMirrorConfig: IosAirPlayConfig(
          receiverName: 'MyiPadReceiver',
          resolution: IosAirPlayResolutionPreset.uhd4k,
          maxFps: 30,
          enableAudio: false,
          enablePin: true,
          pinCode: '1357',
          customUxPlayPath: r'C:\tools\uxplay.exe',
          wdaEndpoint: 'http://192.168.50.8:8100',
          wdaMjpegPort: 9105,
          autoForwardUsb: false,
        ),
      );

      final restored = AppSettings.fromJson(original.toJson());
      expect(restored.iosMirrorConfig.receiverName, 'MyiPadReceiver');
      expect(restored.iosMirrorConfig.resolution, IosAirPlayResolutionPreset.uhd4k);
      expect(restored.iosMirrorConfig.maxFps, 30);
      expect(restored.iosMirrorConfig.enableAudio, isFalse);
      expect(restored.iosMirrorConfig.enablePin, isTrue);
      expect(restored.iosMirrorConfig.pinCode, '1357');
      expect(restored.iosMirrorConfig.customUxPlayPath, r'C:\tools\uxplay.exe');
      expect(restored.iosMirrorConfig.wdaEndpoint, 'http://192.168.50.8:8100');
      expect(restored.iosMirrorConfig.wdaMjpegPort, 9105);
      expect(restored.iosMirrorConfig.autoForwardUsb, isFalse);
    });
  });

  group('AirPlayLogParser', () {
    test('parses listening, PIN, mirroring start, client name, resolution, and stop', () {
      expect(
        AirPlayLogParser.parseLine('Initialized server socket(s)').nextState,
        AirPlayReceiverState.listening,
      );

      final pinUpdate = AirPlayLogParser.parseLine('Using PIN 4829 for AirPlay');
      expect(pinUpdate.activePin, '4829');

      final startUpdate = AirPlayLogParser.parseLine('raop_rtp_mirror starting');
      expect(startUpdate.nextState, AirPlayReceiverState.mirroring);

      final clientUpdate = AirPlayLogParser.parseLine('Client name: HaiChen iPad Pro');
      expect(clientUpdate.clientName, 'HaiChen iPad Pro');

      final resUpdate = AirPlayLogParser.parseLine('video size: 2048x1536');
      expect(resUpdate.resolutionLabel, '2048×1536');

      final stopUpdate = AirPlayLogParser.parseLine('raop_rtp_mirror stopping');
      expect(stopUpdate.nextState, AirPlayReceiverState.listening);
      expect(stopUpdate.clearClient, isTrue);
    });
  });

  group('WdaCoordinateMapper & MjpegFrameDecoder', () {
    test('maps clicks inside pillarboxed portrait iPhone canvas accurately and ignores margins', () {
      // Canvas: 800x800, device: 400x800 (aspect 0.5)
      // Rendered rect inside canvas: x in [200, 600], y in [0, 800].
      expect(
        WdaCoordinateMapper.canvasToDevicePoints(
          localOffset: const Offset(100, 400),
          canvasSize: const Size(800, 800),
          contentAspectRatio: 0.5,
          deviceWidth: 400,
          deviceHeight: 800,
        ),
        isNull,
      );

      final center = WdaCoordinateMapper.canvasToDevicePoints(
        localOffset: const Offset(400, 400),
        canvasSize: const Size(800, 800),
        contentAspectRatio: 0.5,
        deviceWidth: 400,
        deviceHeight: 800,
      );
      expect(center, isNotNull);
      expect(center!.dx, closeTo(200.0, 0.01));
      expect(center.dy, closeTo(400.0, 0.01));
    });

    test('maps clicks inside letterboxed landscape iPad canvas accurately', () {
      // Canvas: 800x800, iPad landscape: 1024x768 (aspect 4/3)
      // Rendered rect: width=800, height=600, y in [100, 700].
      expect(
        WdaCoordinateMapper.canvasToDevicePoints(
          localOffset: const Offset(400, 50),
          canvasSize: const Size(800, 800),
          contentAspectRatio: 1024 / 768,
          deviceWidth: 1024,
          deviceHeight: 768,
        ),
        isNull,
      );

      final topLeft = WdaCoordinateMapper.canvasToDevicePoints(
        localOffset: const Offset(0, 100),
        canvasSize: const Size(800, 800),
        contentAspectRatio: 1024 / 768,
        deviceWidth: 1024,
        deviceHeight: 768,
      );
      expect(topLeft, isNotNull);
      expect(topLeft!.dx, closeTo(0.0, 0.01));
      expect(topLeft.dy, closeTo(0.0, 0.01));

      final bottomRight = WdaCoordinateMapper.canvasToDevicePoints(
        localOffset: const Offset(800, 700),
        canvasSize: const Size(800, 800),
        contentAspectRatio: 1024 / 768,
        deviceWidth: 1024,
        deviceHeight: 768,
      );
      expect(bottomRight, isNotNull);
      expect(bottomRight!.dx, closeTo(1024.0, 0.01));
      expect(bottomRight.dy, closeTo(768.0, 0.01));
    });

    test('decodes split JPEG frames across chunk boundaries cleanly', () {
      final decoder = MjpegFrameDecoder();
      final frame1 = <int>[0xFF, 0xD8, 0x01, 0x02, 0x03, 0xFF, 0xD9];
      final frame2 = <int>[0xFF, 0xD8, 0xAA, 0xBB, 0xFF, 0xD9];
      final boundary = utf8.encode('--Boundary\r\nContent-Type: image/jpeg\r\n\r\n');

      final raw = Uint8List.fromList(<int>[
        ...boundary,
        ...frame1,
        ...boundary,
        ...frame2,
      ]);

      // Feed in tiny 5-byte chunks to stress boundary splitting (including 0xFF|0xD8).
      final decoded = <Uint8List>[];
      for (var i = 0; i < raw.length; i += 5) {
        final end = (i + 5).clamp(0, raw.length);
        decoded.addAll(decoder.addChunk(raw.sublist(i, end)));
      }

      expect(decoded.length, 2);
      expect(decoded[0], equals(frame1));
      expect(decoded[1], equals(frame2));
    });
  });

  group('IosUsbForwarder & WdaControlClient HTTP E2E', () {
    test('builds forward arguments for iproxy, pymobiledevice3, and go-ios', () {
      expect(
        IosUsbForwarder.buildForwardArgs(
          kind: 'iproxy',
          localPort: 8100,
          remotePort: 8100,
          udid: 'abc123',
        ),
        equals(<String>['8100:8100', '-u', 'abc123']),
      );
      expect(
        IosUsbForwarder.buildForwardArgs(
          kind: 'pymobiledevice3',
          localPort: 9100,
          remotePort: 9100,
        ),
        equals(<String>['usbmux', 'forward', '9100', '9100']),
      );
      expect(
        IosUsbForwarder.buildForwardArgs(
          kind: 'ios',
          localPort: 8100,
          remotePort: 8100,
          udid: 'u1',
        ),
        equals(<String>['forward', '8100', '8100', '--udid=u1']),
      );
    });

    test('connects to mock WDA HTTP server, executes tap/swipe/keys/home, and captures screenshot', () async {
      final recorded = <String>[];
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));

      server.listen((req) async {
        final body = await utf8.decoder.bind(req).join();
        recorded.add('${req.method} ${req.uri.path}');

        Map<String, dynamic> resp;
        if (req.uri.path == '/status') {
          resp = {
            'sessionId': 'sess-ipad-1',
            'value': {
              'device': 'iPad',
              'os': {'name': 'iPadOS', 'version': '18.2'},
            },
          };
        } else if (req.uri.path == '/session/sess-ipad-1/window/size') {
          resp = {
            'value': {'width': 1024, 'height': 768},
          };
        } else if (req.uri.path == '/session/sess-ipad-1/orientation') {
          resp = {'value': 'LANDSCAPE'};
        } else if (req.uri.path == '/screenshot') {
          resp = {'value': base64Encode(const <int>[137, 80, 78, 71])};
        } else {
          if (req.uri.path.endsWith('/wda/keys')) {
            final parsed = jsonDecode(body) as Map<String, dynamic>;
            expect(parsed['value'], equals(<String>['你', '好']));
          }
          resp = {'value': null};
        }

        req.response.headers.contentType = ContentType.json;
        req.response.write(jsonEncode(resp));
        await req.response.close();
      });

      final client = WdaControlClient();
      addTearDown(client.close);

      final baseUrl = 'http://127.0.0.1:${server.port}';
      final info = await client.connect(
        baseUrl: baseUrl,
        mjpegUrl: 'http://127.0.0.1:9100',
      );

      expect(info.sessionId, 'sess-ipad-1');
      expect(info.deviceModel, 'iPad');
      expect(info.osVersion, 'iPadOS 18.2');
      expect(info.screenWidth, 1024);
      expect(info.screenHeight, 768);
      expect(info.orientation, 'LANDSCAPE');

      await client.tap(info, 512, 384);
      await client.swipe(info, fromX: 100, fromY: 400, toX: 800, toY: 400);
      await client.typeText(info, '你好');
      await client.pressHome(info);
      final png = await client.captureScreenshotPng(info);
      expect(png, equals(const <int>[137, 80, 78, 71]));

      expect(
        recorded,
        containsAllInOrder(<String>[
          'GET /status',
          'GET /session/sess-ipad-1/window/size',
          'GET /session/sess-ipad-1/orientation',
          'POST /session/sess-ipad-1/actions',
          'POST /session/sess-ipad-1/actions',
          'POST /session/sess-ipad-1/wda/keys',
          'POST /wda/homescreen',
          'GET /screenshot',
        ]),
      );
    });
  });

  group('Pure-Dart UsbmuxdProtocol & FrameDecoder', () {
    test('encodes htons ports and decodes split Attached/Detached/Result plist frames', () {
      expect(UsbmuxdProtocol.htons(8100), 0xA41F);
      expect(UsbmuxdProtocol.htons(9100), 0x8C23);

      const attachedXml = '''<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
  <key>MessageType</key><string>Attached</string>
  <key>DeviceID</key><integer>42</integer>
  <key>Properties</key><dict>
    <key>ConnectionType</key><string>USB</string>
    <key>ProductID</key><integer>4779</integer>
    <key>SerialNumber</key><string>00008120-001122334455</string>
  </dict>
</dict></plist>''';
      const detachedXml = '''<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
  <key>MessageType</key><string>Detached</string>
  <key>DeviceID</key><integer>42</integer>
</dict></plist>''';
      const resultXml = '''<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
  <key>MessageType</key><string>Result</string>
  <key>Number</key><integer>0</integer>
</dict></plist>''';

      final streamBytes = Uint8List.fromList(<int>[
        ...UsbmuxdProtocol.encodePlistPacket(resultXml, tag: 1),
        ...UsbmuxdProtocol.encodePlistPacket(attachedXml, tag: 2),
        ...UsbmuxdProtocol.encodePlistPacket(detachedXml, tag: 3),
      ]);

      final decoder = UsbmuxdFrameDecoder();
      final decodedXmls = <String>[];
      for (var i = 0; i < streamBytes.length; i += 19) {
        final end = (i + 19).clamp(0, streamBytes.length);
        decodedXmls.addAll(decoder.addChunk(streamBytes.sublist(i, end)));
      }
      expect(decodedXmls.length, 3);

      final ev0 = UsbmuxdProtocol.parsePlistPayload(decodedXmls[0]);
      final ev1 = UsbmuxdProtocol.parsePlistPayload(decodedXmls[1]);
      final ev2 = UsbmuxdProtocol.parsePlistPayload(decodedXmls[2]);

      expect(ev0, isA<UsbmuxdResultEvent>());
      expect((ev0 as UsbmuxdResultEvent).number, 0);

      expect(ev1, isA<UsbmuxdAttachedEvent>());
      final dev = (ev1 as UsbmuxdAttachedEvent).device;
      expect(dev.deviceId, 42);
      expect(dev.udid, '00008120-001122334455');
      expect(dev.looksLikeIpad, isTrue);

      expect(ev2, isA<UsbmuxdDetachedEvent>());
      expect((ev2 as UsbmuxdDetachedEvent).deviceId, 42);
    });
  });

  group('UxPlayRuntimeManager asset selection', () {
    test('selects non-arm64 uxplay-windows.zip on x64 and arm64 zip on ARM64', () {
      const assets = <Map<String, dynamic>>[
        {'name': 'uxplay-windows-arm64-UNTESTED.zip'},
        {'name': 'uxplay-windows.zip'},
        {'name': 'uxplaywindows-installer.msi'},
      ];

      expect(
        UxPlayRuntimeManager.selectWindowsZipAsset(assets, isArm64: false)?['name'],
        'uxplay-windows.zip',
      );
      expect(
        UxPlayRuntimeManager.selectWindowsZipAsset(assets, isArm64: true)?['name'],
        'uxplay-windows-arm64-UNTESTED.zip',
      );
    });
  });
}
