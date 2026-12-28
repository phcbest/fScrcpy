/// Resolution presets for the AirPlay 2 receiver (`uxplay -s WxH@FPS`).
enum IosAirPlayResolutionPreset {
  hd720('1280x720', '720p HD'),
  fhd1080('1920x1080', '1080p FHD'),
  qhd1440('2560x1440', '2K QHD'),
  uhd4k('3840x2160', '4K UHD');

  const IosAirPlayResolutionPreset(this.cliValue, this.shortLabel);

  final String cliValue;
  final String shortLabel;

  static IosAirPlayResolutionPreset parse(String? raw) {
    return values
            .where((v) => v.name == raw || v.cliValue == raw)
            .firstOrNull ??
        IosAirPlayResolutionPreset.fhd1080;
  }
}

/// Persisted configuration for the decoupled iOS / iPadOS AirPlay 2 receiver
/// and optional WebDriverAgent (WDA) pure-software control bridge.
class IosAirPlayConfig {
  const IosAirPlayConfig({
    this.receiverName = 'fScrcpy',
    this.resolution = IosAirPlayResolutionPreset.fhd1080,
    this.maxFps = 60,
    this.enableAudio = true,
    this.enablePin = false,
    this.pinCode = '',
    this.lowLatency = true,
    this.customUxPlayPath,
    this.wdaEndpoint = 'http://127.0.0.1:8100',
    this.wdaMjpegPort = 9100,
    this.autoForwardUsb = true,
  });

  final String receiverName;
  final IosAirPlayResolutionPreset resolution;
  final int maxFps;
  final bool enableAudio;
  final bool enablePin;
  final String pinCode;
  final bool lowLatency;
  final String? customUxPlayPath;
  final String wdaEndpoint;
  final int wdaMjpegPort;
  final bool autoForwardUsb;

  String get normalizedReceiverName {
    final trimmed = receiverName.trim();
    return trimmed.isEmpty ? 'fScrcpy' : trimmed;
  }

  String get normalizedWdaEndpoint {
    final trimmed = wdaEndpoint.trim();
    if (trimmed.isEmpty) return 'http://127.0.0.1:8100';
    var normalized =
        (!trimmed.startsWith('http://') && !trimmed.startsWith('https://'))
            ? 'http://$trimmed'
            : trimmed;
    while (normalized.endsWith('/')) {
      normalized = normalized.substring(0, normalized.length - 1);
    }
    return normalized;
  }

  /// Derives the MJPEG stream URL from [normalizedWdaEndpoint] and [wdaMjpegPort].
  String get resolvedMjpegUrl {
    final uri = Uri.tryParse(normalizedWdaEndpoint);
    final host = (uri != null && uri.host.isNotEmpty) ? uri.host : '127.0.0.1';
    final port = wdaMjpegPort.clamp(1, 65535);
    return 'http://$host:$port';
  }

  /// Builds CLI arguments for `uxplay` (compatible across Windows, macOS, Linux).
  List<String> toUxPlayArgs() {
    final fps = maxFps <= 30 ? 30 : 60;
    final args = <String>[
      '-n',
      normalizedReceiverName,
      '-s',
      '${resolution.cliValue}@$fps',
      '-nh',
    ];

    if (lowLatency) {
      args.add('-async');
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
    bool? enableAudio,
    bool? enablePin,
    String? pinCode,
    bool? lowLatency,
    String? customUxPlayPath,
    bool clearCustomUxPlayPath = false,
    String? wdaEndpoint,
    int? wdaMjpegPort,
    bool? autoForwardUsb,
  }) {
    return IosAirPlayConfig(
      receiverName: receiverName ?? this.receiverName,
      resolution: resolution ?? this.resolution,
      maxFps: maxFps ?? this.maxFps,
      enableAudio: enableAudio ?? this.enableAudio,
      enablePin: enablePin ?? this.enablePin,
      pinCode: pinCode ?? this.pinCode,
      lowLatency: lowLatency ?? this.lowLatency,
      customUxPlayPath: clearCustomUxPlayPath
          ? null
          : (customUxPlayPath ?? this.customUxPlayPath),
      wdaEndpoint: wdaEndpoint ?? this.wdaEndpoint,
      wdaMjpegPort: wdaMjpegPort ?? this.wdaMjpegPort,
      autoForwardUsb: autoForwardUsb ?? this.autoForwardUsb,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'receiverName': receiverName,
        'resolution': resolution.name,
        'maxFps': maxFps,
        'enableAudio': enableAudio,
        'enablePin': enablePin,
        'pinCode': pinCode,
        'lowLatency': lowLatency,
        'customUxPlayPath': customUxPlayPath,
        'wdaEndpoint': wdaEndpoint,
        'wdaMjpegPort': wdaMjpegPort,
        'autoForwardUsb': autoForwardUsb,
      };

  factory IosAirPlayConfig.fromJson(Map<String, dynamic> json) {
    String? cleanStr(Object? raw) {
      final s = raw?.toString().trim();
      return (s == null || s.isEmpty) ? null : s;
    }

    final rawFps = json['maxFps'];
    final fps = rawFps is int ? (rawFps <= 30 ? 30 : 60) : 60;

    final rawMjpeg = json['wdaMjpegPort'];
    final mjpegPort = rawMjpeg is int && rawMjpeg >= 1 && rawMjpeg <= 65535
        ? rawMjpeg
        : 9100;

    return IosAirPlayConfig(
      receiverName: cleanStr(json['receiverName']) ?? 'fScrcpy',
      resolution: IosAirPlayResolutionPreset.parse(
        json['resolution']?.toString(),
      ),
      maxFps: fps,
      enableAudio:
          json['enableAudio'] is bool ? json['enableAudio'] as bool : true,
      enablePin:
          json['enablePin'] is bool ? json['enablePin'] as bool : false,
      pinCode: json['pinCode']?.toString().trim() ?? '',
      lowLatency:
          json['lowLatency'] is bool ? json['lowLatency'] as bool : true,
      customUxPlayPath: cleanStr(json['customUxPlayPath']),
      wdaEndpoint: cleanStr(json['wdaEndpoint']) ?? 'http://127.0.0.1:8100',
      wdaMjpegPort: mjpegPort,
      autoForwardUsb: json['autoForwardUsb'] is bool
          ? json['autoForwardUsb'] as bool
          : true,
    );
  }
}
