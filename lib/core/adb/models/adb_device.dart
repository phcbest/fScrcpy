/// Device state reported by ADB `host:track-devices-l`.
enum DeviceConnectionState {
  device,
  offline,
  unauthorized,
  authorizing,
  bootloader,
  recovery,
  sideload,
  unknown;

  bool get isReady => this == DeviceConnectionState.device;

  String get label => switch (this) {
        DeviceConnectionState.device => 'Online',
        DeviceConnectionState.offline => 'Offline',
        DeviceConnectionState.unauthorized => 'Unauthorized',
        DeviceConnectionState.authorizing => 'Authorizing',
        DeviceConnectionState.bootloader => 'Bootloader',
        DeviceConnectionState.recovery => 'Recovery',
        DeviceConnectionState.sideload => 'Sideload',
        DeviceConnectionState.unknown => 'Unknown',
      };

  static DeviceConnectionState parse(String raw) {
    return switch (raw.trim().toLowerCase()) {
      'device' => DeviceConnectionState.device,
      'offline' => DeviceConnectionState.offline,
      'unauthorized' => DeviceConnectionState.unauthorized,
      'authorizing' => DeviceConnectionState.authorizing,
      'bootloader' => DeviceConnectionState.bootloader,
      'recovery' => DeviceConnectionState.recovery,
      'sideload' => DeviceConnectionState.sideload,
      _ => DeviceConnectionState.unknown,
    };
  }
}

/// Transport channel between host and Android device.
enum DeviceTransportType {
  usb,
  wifi;

  String get label => this == DeviceTransportType.usb ? 'USB' : 'Wi-Fi';

  static DeviceTransportType inferFromSerial(String serial) {
    if (serial.contains(':') || serial.contains('_adb-tls-connect._tcp')) {
      return DeviceTransportType.wifi;
    }
    return DeviceTransportType.usb;
  }
}

/// Raw device record streamed directly from ADB `host:track-devices-l`.
class AdbDeviceRaw {
  const AdbDeviceRaw({
    required this.serial,
    required this.state,
    this.product,
    this.model,
    this.deviceName,
    this.transportId,
  });

  final String serial;
  final DeviceConnectionState state;
  final String? product;
  final String? model;
  final String? deviceName;
  final String? transportId;

  DeviceTransportType get transportType =>
      DeviceTransportType.inferFromSerial(serial);
}

/// Enriched hardware and runtime metadata fetched over a single ADB shell RTT.
class DeviceDetails {
  const DeviceDetails({
    this.serialNo,
    this.manufacturer,
    this.model,
    this.androidVersion,
    this.sdkInt,
    this.batteryLevel,
    this.isCharging,
    this.screenResolution,
    this.screenDensity,
    this.wifiIp,
    this.abi,
  });

  final String? serialNo;
  final String? manufacturer;
  final String? model;
  final String? androidVersion;
  final String? sdkInt;
  final int? batteryLevel;
  final bool? isCharging;
  final String? screenResolution;
  final int? screenDensity;
  final String? wifiIp;
  final String? abi;
}

/// High-level device model exposed to UI and application state.
///
/// Uses [deviceUid] (normalized via `ro.serialno`) so USB and Wi-Fi connections
/// to the same physical phone share aliases and mirror presets seamlessly.
class ManagedDevice {
  const ManagedDevice({
    required this.deviceUid,
    required this.raw,
    this.alias,
    this.details,
    this.isLoadingDetails = false,
    this.detailsError,
  });

  final String deviceUid;
  final AdbDeviceRaw raw;
  final String? alias;
  final DeviceDetails? details;
  final bool isLoadingDetails;
  final String? detailsError;

  String get serial => raw.serial;
  DeviceConnectionState get state => raw.state;
  DeviceTransportType get transportType => raw.transportType;

  String get displayName {
    final trimmedAlias = alias?.trim();
    if (trimmedAlias != null && trimmedAlias.isNotEmpty) {
      return trimmedAlias;
    }
    final detailModel = details?.model?.trim();
    if (detailModel != null && detailModel.isNotEmpty) {
      return detailModel;
    }
    final rawModel = raw.model?.replaceAll('_', ' ').trim();
    if (rawModel != null && rawModel.isNotEmpty) {
      return rawModel;
    }
    return serial;
  }

  ManagedDevice copyWith({
    String? deviceUid,
    AdbDeviceRaw? raw,
    String? alias,
    bool clearAlias = false,
    DeviceDetails? details,
    bool? isLoadingDetails,
    String? detailsError,
    bool clearDetailsError = false,
  }) {
    return ManagedDevice(
      deviceUid: deviceUid ?? this.deviceUid,
      raw: raw ?? this.raw,
      alias: clearAlias ? null : (alias ?? this.alias),
      details: details ?? this.details,
      isLoadingDetails: isLoadingDetails ?? this.isLoadingDetails,
      detailsError:
          clearDetailsError ? null : (detailsError ?? this.detailsError),
    );
  }
}
