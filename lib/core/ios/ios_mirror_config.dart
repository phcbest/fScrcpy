/// Resolution presets for the AirPlay 2 receiver (`uxplay -s WxH@FPS`).
///
/// AirPlay 2 treats `-s WxH` as a maximum bounding box: iOS/iPadOS scales its
/// screen proportionally to fit inside `W x H`. Presets above 1080p work best
/// with H.265 (`-h265`) enabled so iOS/iPadOS does not cap the stream at 1080p.
enum IosAirPlayResolutionPreset {
  hd720('1280x720', '720p HD (1280×720)', false),
  fhd1080('1920x1080', '1080p FHD (1920×1080)', false),
  fhdPortrait('1080x1920', '1080p Portrait (1080×1920)', false),
  qhd1440('2560x1440', '2K QHD (2560×1440)', true),
  qhdPortrait('1440x2560', '2K Portrait (1440×2560)', true),
  ipadRetina('2732x2048', 'iPad Pro 4:3 (2732×2048)', true),
  uhd4k('3840x2160', '4K UHD (3840×2160)', true);

  const IosAirPlayResolutionPreset(
    this.cliValue,
    this.shortLabel,
    this.recommendsH265,
  );

  final String cliValue;
  final String shortLabel;

  /// Whether this preset exceeds standard 1080p H.264 bounds and benefits from
  /// enabling UxPlay's `-h265` (HEVC 4K) receiver capability.
  final bool recommendsH265;

  static IosAirPlayResolutionPreset parse(String? raw) {
    return values
            .where((v) => v.name == raw || v.cliValue == raw)
            .firstOrNull ??
        IosAirPlayResolutionPreset.qhd1440;
  }
}

/// Persisted configuration for the decoupled iOS / iPadOS AirPlay 2 receiver.
class IosAirPlayConfig {
  const IosAirPlayConfig({
    this.receiverName = 'fScrcpy',
    this.resolution = IosAirPlayResolutionPreset.qhd1440,
    this.maxFps = 60,
    this.enableH265 = true,
    this.enableAudio = true,
    this.enablePin = false,
    this.pinCode = '',
    this.lowLatency = true,
    this.customUxPlayPath,
  });

  final String receiverName;
  final IosAirPlayResolutionPreset resolution;
  final int maxFps;
  final bool enableH265;
  final bool enableAudio;
  final bool enablePin;
  final String pinCode;
  final bool lowLatency;
  final String? customUxPlayPath;

  String get normalizedReceiverName {
    final trimmed = receiverName.trim();
    return trimmed.isEmpty ? 'fScrcpy' : trimmed;
  }

  /// Builds CLI arguments for `uxplay` (compatible across Windows, macOS, Linux).
  List<String> toUxPlayArgs() {
    final fps = maxFps <= 30 ? 30 : 60;
    final args = <String>[
      '-n',
      normalizedReceiverName,
      '-s',
      '${resolution.cliValue}@$fps',
      '-fps',
      '$fps',
      '-nh',
    ];

    if (enableH265) {
      args.add('-h265');
    }

    if (lowLatency) {
      // Mirror mode low-latency: disable server-side audio/video timestamp
      // buffering (`-async` is for Audio-Only mode in UxPlay).
      args.addAll(const <String>['-vsync', 'no']);
    }

    if (!enableAudio) {
      args.addAll(const <String>['-as', '0']);
    }

    if (enablePin) {
      final digits = pinCode.replaceAll(RegExp(r'[^0-9]'), '');
      if (digits.length == 4) {
        args.addAll(<String>['-pin', digits]);
      } else {
        args.add('-pin');
      }
    }

    return args;
  }

  IosAirPlayConfig copyWith({
    String? receiverName,
    IosAirPlayResolutionPreset? resolution,
    int? maxFps,
    bool? enableH265,
    bool? enableAudio,
    bool? enablePin,
    String? pinCode,
    bool? lowLatency,
    String? customUxPlayPath,
    bool clearCustomUxPlayPath = false,
  }) {
    return IosAirPlayConfig(
      receiverName: receiverName ?? this.receiverName,
      resolution: resolution ?? this.resolution,
      maxFps: maxFps ?? this.maxFps,
      enableH265: enableH265 ?? this.enableH265,
      enableAudio: enableAudio ?? this.enableAudio,
      enablePin: enablePin ?? this.enablePin,
      pinCode: pinCode ?? this.pinCode,
      lowLatency: lowLatency ?? this.lowLatency,
      customUxPlayPath: clearCustomUxPlayPath
          ? null
          : (customUxPlayPath ?? this.customUxPlayPath),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'receiverName': receiverName,
        'resolution': resolution.name,
        'maxFps': maxFps,
        'enableH265': enableH265,
        'enableAudio': enableAudio,
        'enablePin': enablePin,
        'pinCode': pinCode,
        'lowLatency': lowLatency,
        'customUxPlayPath': customUxPlayPath,
      };

  factory IosAirPlayConfig.fromJson(Map<String, dynamic> json) {
    String? cleanStr(Object? raw) {
      final s = raw?.toString().trim();
      return (s == null || s.isEmpty) ? null : s;
    }

    final rawFps = json['maxFps'];
    final fps = rawFps is int ? (rawFps <= 30 ? 30 : 60) : 60;

    return IosAirPlayConfig(
      receiverName: cleanStr(json['receiverName']) ?? 'fScrcpy',
      resolution: IosAirPlayResolutionPreset.parse(
        json['resolution']?.toString(),
      ),
      maxFps: fps,
      enableH265:
          json['enableH265'] is bool ? json['enableH265'] as bool : true,
      enableAudio:
          json['enableAudio'] is bool ? json['enableAudio'] as bool : true,
      enablePin:
          json['enablePin'] is bool ? json['enablePin'] as bool : false,
      pinCode: json['pinCode']?.toString().trim() ?? '',
      lowLatency:
          json['lowLatency'] is bool ? json['lowLatency'] as bool : true,
      customUxPlayPath: cleanStr(json['customUxPlayPath']),
    );
  }
}
