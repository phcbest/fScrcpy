import '../binary/binary_info.dart';

/// Supported video codecs for scrcpy encoding.
enum ScrcpyVideoCodec {
  h264('h264', 'H.264 (兼容性最佳)'),
  h265('h265', 'H.265 / HEVC'),
  av1('av1', 'AV1');

  const ScrcpyVideoCodec(this.cliValue, this.label);
  final String cliValue;
  final String label;

  static ScrcpyVideoCodec parse(String? raw) {
    return values.where((v) => v.cliValue == raw).firstOrNull ??
        ScrcpyVideoCodec.h264;
  }
}

/// Strongly-typed mirroring configuration persisted per normalized device UID.
class ScrcpyLaunchConfig {
  const ScrcpyLaunchConfig({
    this.presetName = '日常开发',
    this.maxSize = 1280,
    this.videoBitRateMbps = 8,
    this.maxFps = 60,
    this.videoCodec = ScrcpyVideoCodec.h264,
    this.enableAudio = true,
    this.turnScreenOff = false,
    this.stayAwake = true,
    this.showTouches = false,
    this.alwaysOnTop = false,
    this.windowBorderless = false,
    this.powerOffOnClose = false,
    this.forceAdbForward = false,
    this.noControl = false,
    this.useNewDisplay = false,
    this.newDisplaySpec = '',
    this.startApp = '',
  });

  factory ScrcpyLaunchConfig.dailyDev() => const ScrcpyLaunchConfig(
        presetName: '日常开发',
        maxSize: 1280,
        videoBitRateMbps: 8,
        maxFps: 60,
        videoCodec: ScrcpyVideoCodec.h264,
        enableAudio: true,
        stayAwake: true,
      );

  factory ScrcpyLaunchConfig.highQuality() => const ScrcpyLaunchConfig(
        presetName: '高画质演示',
        maxSize: 0,
        videoBitRateMbps: 16,
        maxFps: 60,
        videoCodec: ScrcpyVideoCodec.h265,
        enableAudio: true,
        stayAwake: true,
      );

  factory ScrcpyLaunchConfig.lowLatencyScreenOff() => const ScrcpyLaunchConfig(
        presetName: '息屏省电',
        maxSize: 1024,
        videoBitRateMbps: 4,
        maxFps: 60,
        videoCodec: ScrcpyVideoCodec.h264,
        enableAudio: false,
        turnScreenOff: true,
        stayAwake: true,
        powerOffOnClose: true,
      );

  final String presetName;
  final int maxSize;
  final int videoBitRateMbps;
  final int maxFps;
  final ScrcpyVideoCodec videoCodec;
  final bool enableAudio;
  final bool turnScreenOff;
  final bool stayAwake;
  final bool showTouches;
  final bool alwaysOnTop;
  final bool windowBorderless;
  final bool powerOffOnClose;
  final bool forceAdbForward;
  final bool noControl;
  final bool useNewDisplay;
  final String newDisplaySpec;
  final String startApp;

  ScrcpyLaunchConfig copyWith({
    String? presetName,
    int? maxSize,
    int? videoBitRateMbps,
    int? maxFps,
    ScrcpyVideoCodec? videoCodec,
    bool? enableAudio,
    bool? turnScreenOff,
    bool? stayAwake,
    bool? showTouches,
    bool? alwaysOnTop,
    bool? windowBorderless,
    bool? powerOffOnClose,
    bool? forceAdbForward,
    bool? noControl,
    bool? useNewDisplay,
    String? newDisplaySpec,
    String? startApp,
  }) {
    return ScrcpyLaunchConfig(
      presetName: presetName ?? this.presetName,
      maxSize: maxSize ?? this.maxSize,
      videoBitRateMbps: videoBitRateMbps ?? this.videoBitRateMbps,
      maxFps: maxFps ?? this.maxFps,
      videoCodec: videoCodec ?? this.videoCodec,
      enableAudio: enableAudio ?? this.enableAudio,
      turnScreenOff: turnScreenOff ?? this.turnScreenOff,
      stayAwake: stayAwake ?? this.stayAwake,
      showTouches: showTouches ?? this.showTouches,
      alwaysOnTop: alwaysOnTop ?? this.alwaysOnTop,
      windowBorderless: windowBorderless ?? this.windowBorderless,
      powerOffOnClose: powerOffOnClose ?? this.powerOffOnClose,
      forceAdbForward: forceAdbForward ?? this.forceAdbForward,
      noControl: noControl ?? this.noControl,
      useNewDisplay: useNewDisplay ?? this.useNewDisplay,
      newDisplaySpec: newDisplaySpec ?? this.newDisplaySpec,
      startApp: startApp ?? this.startApp,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'presetName': presetName,
        'maxSize': maxSize,
        'videoBitRateMbps': videoBitRateMbps,
        'maxFps': maxFps,
        'videoCodec': videoCodec.cliValue,
        'enableAudio': enableAudio,
        'turnScreenOff': turnScreenOff,
        'stayAwake': stayAwake,
        'showTouches': showTouches,
        'alwaysOnTop': alwaysOnTop,
        'windowBorderless': windowBorderless,
        'powerOffOnClose': powerOffOnClose,
        'forceAdbForward': forceAdbForward,
        'noControl': noControl,
        'useNewDisplay': useNewDisplay,
        'newDisplaySpec': newDisplaySpec,
        'startApp': startApp,
      };

  factory ScrcpyLaunchConfig.fromJson(Map<String, dynamic> json) {
    return ScrcpyLaunchConfig(
      presetName: json['presetName']?.toString() ?? '自定义',
      maxSize: json['maxSize'] is int ? json['maxSize'] as int : 1280,
      videoBitRateMbps: json['videoBitRateMbps'] is int
          ? json['videoBitRateMbps'] as int
          : 8,
      maxFps: json['maxFps'] is int ? json['maxFps'] as int : 60,
      videoCodec: ScrcpyVideoCodec.parse(json['videoCodec']?.toString()),
      enableAudio: json['enableAudio'] is bool
          ? json['enableAudio'] as bool
          : true,
      turnScreenOff: json['turnScreenOff'] == true,
      stayAwake:
          json['stayAwake'] is bool ? json['stayAwake'] as bool : true,
      showTouches: json['showTouches'] == true,
      alwaysOnTop: json['alwaysOnTop'] == true,
      windowBorderless: json['windowBorderless'] == true,
      powerOffOnClose: json['powerOffOnClose'] == true,
      forceAdbForward: json['forceAdbForward'] == true,
      noControl: json['noControl'] == true,
      useNewDisplay: json['useNewDisplay'] == true,
      newDisplaySpec: json['newDisplaySpec']?.toString() ?? '',
      startApp: json['startApp']?.toString() ?? '',
    );
  }
}

/// Compiles a [ScrcpyLaunchConfig] into version-safe scrcpy CLI arguments.
class ScrcpyArgsBuilder {
  const ScrcpyArgsBuilder._();

  static List<String> build({
    required ScrcpyLaunchConfig config,
    required String serial,
    required String windowTitle,
    required ScrcpyCapability capability,
  }) {
    final args = <String>[
      '-s',
      serial,
      '--window-title',
      windowTitle,
    ];

    if (config.maxSize > 0) {
      args.addAll(['--max-size', '${config.maxSize}']);
    }

    if (config.videoBitRateMbps > 0) {
      args.addAll(['--video-bit-rate', '${config.videoBitRateMbps}M']);
    }

    if (config.maxFps > 0) {
      args.addAll(['--max-fps', '${config.maxFps}']);
    }

    if (capability.supportsAudio) {
      if (config.videoCodec != ScrcpyVideoCodec.h264) {
        args.addAll(['--video-codec', config.videoCodec.cliValue]);
      }
      if (!config.enableAudio) {
        args.add('--no-audio');
      }
    }

    if (config.turnScreenOff) args.add('--turn-screen-off');
    if (config.stayAwake) args.add('--stay-awake');
    if (config.showTouches) args.add('--show-touches');
    if (config.alwaysOnTop) args.add('--always-on-top');
    if (config.windowBorderless) args.add('--window-borderless');
    if (config.powerOffOnClose) args.add('--power-off-on-close');
    if (config.forceAdbForward) args.add('--force-adb-forward');
    if (config.noControl) args.add('--no-control');

    if (capability.supportsNewDisplay && config.useNewDisplay) {
      final spec = config.newDisplaySpec.trim();
      if (spec.isEmpty) {
        args.add('--new-display');
      } else {
        args.add('--new-display=$spec');
      }
    }

    if (capability.supportsStartApp && config.startApp.trim().isNotEmpty) {
      args.add('--start-app=${config.startApp.trim()}');
    }

    return args;
  }
}
