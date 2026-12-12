import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:fscrcpy/core/adb/adb_device_parser.dart';
import 'package:fscrcpy/core/adb/adb_socket_client.dart';
import 'package:fscrcpy/core/adb/models/adb_device.dart';
import 'package:fscrcpy/core/binary/binary_info.dart';

void main() {
  group('AdbSocketConnection.encodeCommand', () {
    test('encodes 4-char hex length prefix and payload', () {
      final bytes = AdbSocketConnection.encodeCommand('host:track-devices-l');
      expect(utf8.decode(bytes), '0014host:track-devices-l');
    });
  });

  group('AdbDeviceParser', () {
    test('parses host:track-devices-l output with USB and Wi-Fi devices', () {
      const payload = '''
R3CN10ABCDE            device product:shiba model:Pixel_8 device:shiba transport_id:1
192.168.1.25:5555      device product:houji model:23127PN0CC device:houji transport_id:4
ZY22334455             unauthorized transport_id:7
''';
      final devices = AdbDeviceParser.parseTrackDevicesLong(payload);

      expect(devices, hasLength(3));
      expect(devices[0].serial, 'R3CN10ABCDE');
      expect(devices[0].state, DeviceConnectionState.device);
      expect(devices[0].transportType, DeviceTransportType.usb);
      expect(devices[0].model, 'Pixel_8');
      expect(devices[0].transportId, '1');

      expect(devices[1].serial, '192.168.1.25:5555');
      expect(devices[1].transportType, DeviceTransportType.wifi);
      expect(devices[1].transportId, '4');

      expect(devices[2].state, DeviceConnectionState.unauthorized);
    });

    test('parses batched inspection output', () {
      const m = AdbDeviceParser.sectionMarker;
      const sample = '''
R3CN10ABCDE
$m
Google
$m
Pixel 8
$m
15
$m
35
$m
arm64-v8a
$m
Current Battery Service state:
  AC powered: false
  USB powered: true
  Wireless powered: false
  level: 84
$m
Physical size: 1080x2400
$m
Physical density: 420
$m
192.168.1.0/24 dev wlan0 proto kernel scope link src 192.168.1.88
''';
      final details = AdbDeviceParser.parseBatchedDetails(sample);

      expect(details.serialNo, 'R3CN10ABCDE');
      expect(details.manufacturer, 'Google');
      expect(details.model, 'Pixel 8');
      expect(details.androidVersion, '15');
      expect(details.sdkInt, '35');
      expect(details.abi, 'arm64-v8a');
      expect(details.batteryLevel, 84);
      expect(details.isCharging, isTrue);
      expect(details.screenResolution, '1080x2400');
      expect(details.screenDensity, 420);
      expect(details.wifiIp, '192.168.1.88');
    });
  });

  group('ScrcpyCapability', () {
    test('detects scrcpy 3.x feature matrix accurately', () {
      final cap3 = ScrcpyCapability.parse('scrcpy 3.1 <https://github.com/Genymobile/scrcpy>');
      expect(cap3.isKnown, isTrue);
      expect(cap3.supportsAudio, isTrue);
      expect(cap3.supportsCamera, isTrue);
      expect(cap3.supportsNewDisplay, isTrue);
      expect(cap3.supportsStartApp, isTrue);
      expect(cap3.supportsGamepad, isTrue);

      final cap2 = ScrcpyCapability.parse('scrcpy 2.1.1');
      expect(cap2.supportsAudio, isTrue);
      expect(cap2.supportsCamera, isFalse);
      expect(cap2.supportsNewDisplay, isFalse);
    });
  });
}
