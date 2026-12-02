import 'models/adb_device.dart';

/// Parsers for ADB `host:track-devices-l` payloads and batched device inspection.
class AdbDeviceParser {
  const AdbDeviceParser._();

  static const String sectionMarker = '===FSCRCPY_SEC===';

  /// Single-RTT batched shell command to collect device identity and hardware info.
  static const String batchedInspectCommand =
      'getprop ro.serialno; echo $sectionMarker;'
      'getprop ro.product.manufacturer; echo $sectionMarker;'
      'getprop ro.product.model; echo $sectionMarker;'
      'getprop ro.build.version.release; echo $sectionMarker;'
      'getprop ro.build.version.sdk; echo $sectionMarker;'
      'getprop ro.product.cpu.abi; echo $sectionMarker;'
      'dumpsys battery; echo $sectionMarker;'
      'wm size; echo $sectionMarker;'
      'wm density; echo $sectionMarker;'
      'ip route';

  /// Parses multi-line payload returned by `host:track-devices-l`.
  static List<AdbDeviceRaw> parseTrackDevicesLong(String payload) {
    final devices = <AdbDeviceRaw>[];
    final lines = payload.split(RegExp(r'\r?\n'));

    for (final rawLine in lines) {
      final line = rawLine.trim();
      if (line.isEmpty) continue;

      final tokens = line.split(RegExp(r'\s+'));
      if (tokens.length < 2) continue;

      final serial = tokens[0];
      final state = DeviceConnectionState.parse(tokens[1]);

      String? product;
      String? model;
      String? deviceName;
      String? transportId;

      for (var i = 2; i < tokens.length; i++) {
        final token = tokens[i];
        final sepIndex = token.indexOf(':');
        if (sepIndex <= 0) continue;
        final key = token.substring(0, sepIndex);
        final value = token.substring(sepIndex + 1);
        switch (key) {
          case 'product':
            product = value;
          case 'model':
            model = value;
          case 'device':
            deviceName = value;
          case 'transport_id':
            transportId = value;
        }
      }

      devices.add(
        AdbDeviceRaw(
          serial: serial,
          state: state,
          product: product,
          model: model,
          deviceName: deviceName,
          transportId: transportId,
        ),
      );
    }

    return devices;
  }

  /// Parses the output produced by [batchedInspectCommand].
  static DeviceDetails parseBatchedDetails(String output) {
    final sections = output.split(sectionMarker);
    String? sectionAt(int index) {
      if (index >= sections.length) return null;
      final value = sections[index].trim();
      return value.isEmpty ? null : value;
    }

    final serialNo = _firstNonEmptyLine(sectionAt(0));
    final manufacturer = _firstNonEmptyLine(sectionAt(1));
    final model = _firstNonEmptyLine(sectionAt(2));
    final androidVersion = _firstNonEmptyLine(sectionAt(3));
    final sdkInt = _firstNonEmptyLine(sectionAt(4));
    final abi = _firstNonEmptyLine(sectionAt(5));

    final batterySection = sectionAt(6) ?? '';
    final batteryLevel = _parseBatteryLevel(batterySection);
    final isCharging = _parseChargingState(batterySection);

    final resolution = _parseScreenResolution(sectionAt(7) ?? '');
    final density = _parseScreenDensity(sectionAt(8) ?? '');
    final wifiIp = _parseWifiIp(sectionAt(9) ?? '');

    return DeviceDetails(
      serialNo: serialNo,
      manufacturer: manufacturer,
      model: model,
      androidVersion: androidVersion,
      sdkInt: sdkInt,
      abi: abi,
      batteryLevel: batteryLevel,
      isCharging: isCharging,
      screenResolution: resolution,
      screenDensity: density,
      wifiIp: wifiIp,
    );
  }

  static String? _firstNonEmptyLine(String? input) {
    if (input == null) return null;
    for (final line in input.split(RegExp(r'\r?\n'))) {
      final trimmed = line.trim();
      if (trimmed.isNotEmpty) return trimmed;
    }
    return null;
  }

  static int? _parseBatteryLevel(String output) {
    final match = RegExp(r'^\s*level:\s*(\d+)', multiLine: true)
        .firstMatch(output);
    return int.tryParse(match?.group(1) ?? '');
  }

  static bool? _parseChargingState(String output) {
    final ac = RegExp(r'AC powered:\s*(true|false)').firstMatch(output)?.group(1);
    final usb =
        RegExp(r'USB powered:\s*(true|false)').firstMatch(output)?.group(1);
    final wireless = RegExp(r'Wireless powered:\s*(true|false)')
        .firstMatch(output)
        ?.group(1);
    if (ac == null && usb == null && wireless == null) return null;
    return ac == 'true' || usb == 'true' || wireless == 'true';
  }

  static String? _parseScreenResolution(String output) {
    final overrideMatch =
        RegExp(r'Override size:\s*(\d+x\d+)').firstMatch(output);
    if (overrideMatch != null) return overrideMatch.group(1);

    final physicalMatch =
        RegExp(r'Physical size:\s*(\d+x\d+)').firstMatch(output);
    return physicalMatch?.group(1);
  }

  static int? _parseScreenDensity(String output) {
    final overrideMatch =
        RegExp(r'Override density:\s*(\d+)').firstMatch(output);
    if (overrideMatch != null) {
      return int.tryParse(overrideMatch.group(1) ?? '');
    }

    final physicalMatch =
        RegExp(r'Physical density:\s*(\d+)').firstMatch(output);
    return int.tryParse(physicalMatch?.group(1) ?? '');
  }

  static String? _parseWifiIp(String output) {
    final wlanMatch = RegExp(
      r'dev\s+wlan\d+.*\bsrc\s+(\d{1,3}(?:\.\d{1,3}){3})',
    ).firstMatch(output);
    if (wlanMatch != null) return wlanMatch.group(1);

    final anySrcMatch =
        RegExp(r'\bsrc\s+(\d{1,3}(?:\.\d{1,3}){3})').firstMatch(output);
    return anySrcMatch?.group(1);
  }
}
