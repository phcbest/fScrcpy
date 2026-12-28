import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:fscrcpy/core/ios/airplay_receiver_driver.dart';
import 'package:fscrcpy/core/ios/ios_mirror_config.dart';
import 'package:fscrcpy/core/ios/usbmuxd_client.dart';
import 'package:fscrcpy/core/ios/uxplay_runtime_manager.dart';
import 'package:fscrcpy/core/storage/app_settings_store.dart';

void main() {
  group('IosAirPlayConfig & AppSettings persistence', () {
    test('builds expected uxplay CLI args for 2K60, H.265, vsync no, muted audio, and 4-digit PIN', () {
      const cfg = IosAirPlayConfig(
        receiverName: 'Studio-iPad',
        resolution: IosAirPlayResolutionPreset.qhd1440,
        maxFps: 60,
        enableH265: true,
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
          '-fps',
          '60',
          '-nh',
          '-h265',
          '-vsync',
          'no',
          '-as',
          '0',
          '-pin',
          '2468',
        ]),
      );
    });

    test('supports portrait and iPad Pro Retina presets and disables -h265/-vsync when off', () {
      const cfg = IosAirPlayConfig(
        resolution: IosAirPlayResolutionPreset.ipadRetina,
        maxFps: 30,
        enableH265: false,
        enablePin: true,
        pinCode: '',
        lowLatency: false,
      );
      final args = cfg.toUxPlayArgs();
      expect(args, containsAllInOrder(<String>['-s', '2732x2048@30', '-fps', '30']));
      expect(args, contains('-pin'));
      expect(args, isNot(contains('-h265')));
      expect(args, isNot(contains('-vsync')));
      expect(args, isNot(contains('-as')));
      expect(IosAirPlayResolutionPreset.fhdPortrait.cliValue, '1080x1920');
      expect(IosAirPlayResolutionPreset.qhdPortrait.cliValue, '1440x2560');
      expect(IosAirPlayResolutionPreset.uhd4k.cliValue, '3840x2160');
    });

    test('round-trips IosAirPlayConfig inside AppSettings JSON without affecting Android fields', () {
      const original = AppSettings(
        iosMirrorConfig: IosAirPlayConfig(
          receiverName: 'MyiPadReceiver',
          resolution: IosAirPlayResolutionPreset.uhd4k,
          maxFps: 30,
          enableH265: false,
          enableAudio: false,
          enablePin: true,
          pinCode: '1357',
          customUxPlayPath: r'C:\tools\uxplay.exe',
        ),
      );

      final restored = AppSettings.fromJson(original.toJson());
      expect(restored.iosMirrorConfig.receiverName, 'MyiPadReceiver');
      expect(restored.iosMirrorConfig.resolution, IosAirPlayResolutionPreset.uhd4k);
      expect(restored.iosMirrorConfig.maxFps, 30);
      expect(restored.iosMirrorConfig.enableH265, isFalse);
      expect(restored.iosMirrorConfig.enableAudio, isFalse);
      expect(restored.iosMirrorConfig.enablePin, isTrue);
      expect(restored.iosMirrorConfig.pinCode, '1357');
      expect(restored.iosMirrorConfig.customUxPlayPath, r'C:\tools\uxplay.exe');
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

  group('Pure-Dart UsbmuxdProtocol & FrameDecoder', () {
    test('decodes split Attached/Detached/Result plist frames', () {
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
