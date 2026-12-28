/// Unified domain model for an Apple device (iPhone / iPad) shown inside the
/// main device sidebar alongside Android devices, while keeping its underlying
/// `usbmuxd` / AirPlay / WDA stack 100% decoupled from Android ADB.
class ManagedIosDevice {
  const ManagedIosDevice({
    required this.id,
    required this.displayName,
    this.usbmuxDeviceId,
    this.udid,
    this.isPad = false,
    this.hasUsb = false,
    this.hasAirPlay = false,
    this.hasWda = false,
    this.osVersion = '',
    this.streamResolution,
  });

  /// Stable identifier (`udid` when USB-attached, or `airplay:<name>` / `wda`).
  final String id;
  final String displayName;
  final int? usbmuxDeviceId;
  final String? udid;
  final bool isPad;
  final bool hasUsb;
  final bool hasAirPlay;
  final bool hasWda;
  final String osVersion;
  final String? streamResolution;

  String get platformTag => isPad ? 'iPadOS' : 'iOS';

  String get transportSummary {
    final tags = <String>[
      if (hasUsb) 'USB',
      if (hasAirPlay) 'AirPlay',
      if (hasWda) 'WDA',
    ];
    return tags.isEmpty ? 'AirPlay' : tags.join(' · ');
  }

  ManagedIosDevice copyWith({
    String? displayName,
    int? usbmuxDeviceId,
    String? udid,
    bool? isPad,
    bool? hasUsb,
    bool? hasAirPlay,
    bool? hasWda,
    String? osVersion,
    String? streamResolution,
  }) {
    return ManagedIosDevice(
      id: id,
      displayName: displayName ?? this.displayName,
      usbmuxDeviceId: usbmuxDeviceId ?? this.usbmuxDeviceId,
      udid: udid ?? this.udid,
      isPad: isPad ?? this.isPad,
      hasUsb: hasUsb ?? this.hasUsb,
      hasAirPlay: hasAirPlay ?? this.hasAirPlay,
      hasWda: hasWda ?? this.hasWda,
      osVersion: osVersion ?? this.osVersion,
      streamResolution: streamResolution ?? this.streamResolution,
    );
  }
}
