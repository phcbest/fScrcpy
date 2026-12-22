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

/// How scrcpy delivers PC keyboard input to the Android device.
enum ScrcpyKeyboardMode {
  /// Physical HID keyboard over Linux UHID (scrcpy 2.4+, USB & Wi-Fi).
  /// Allows native Chinese/CJK input via the phone's own IME and bypasses
  /// MIUI/ColorOS/OriginOS `INJECT_EVENTS` restrictions.
  uhid('uhid', 'UHID 实体键盘（推荐）'),

  /// Android SDK key/text injection (`INJECT_EVENTS`). Supports direct ASCII
  /// typing plus `Ctrl+V` clipboard paste for CJK text.
  sdk('sdk', 'SDK 注入（兼容模式）'),

  /// USB AOAv2 hardware keyboard fallback (USB-only, for older kernels without `/dev/uhid`).
  aoa('aoa', 'AOA 硬件键盘（仅 USB）');

  const ScrcpyKeyboardMode(this.cliValue, this.label);
  final String cliValue;
  final String label;

  static ScrcpyKeyboardMode parse(String? raw) {
    return values.where((v) => v.cliValue == raw).firstOrNull ??
        ScrcpyKeyboardMode.uhid;
  }
}

/// Curated `--mouse-bind` presets mapping secondary mouse buttons to Android
/// navigation actions (primary clicks : Shift+clicks).
enum ScrcpyMouseBindPreset {
  /// Right=Back, Middle=Home, X1=Recents, X2=Notifications; Shift+Right=Recents, Shift+Middle=Notifications.
  standard('standard', 'bhsn:sn++'),

  /// Right=Back, Middle=Recents (ideal for 3-button mice), X1=Home; Shift+Right=Home, Shift+Middle=Notifications.
  recentsOnMiddle('recentsOnMiddle', 'bshn:hn++'),

  /// Forward secondary clicks directly to Android apps/games; Shift+clicks trigger nav.
  passthrough('passthrough', '++++:bhsn');

  const ScrcpyMouseBindPreset(this.id, this.cliValue);
  final String id;
  final String cliValue;

  static ScrcpyMouseBindPreset parse(String? raw) {
    return values.where((v) => v.id == raw).firstOrNull ??
        ScrcpyMouseBindPreset.standard;
  }
}

/// Strongly-typed global mirroring configuration shared across devices.
class ScrcpyLaunchConfig {
  const ScrcpyLaunchConfig({
    this.presetName = '日常开发',
    this.maxSize = 1920,
    this.videoBitRateMbps = 12,
    this.maxFps = 60,
    this.videoCodec = ScrcpyVideoCodec.h264,
    this.keyboardMode = ScrcpyKeyboardMode.uhid,
    this.preferText = false,
    this.keepSoftKeyboard = true,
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
    this.initialWindowHeight = autoWindowHeight,
    this.rememberWindowBounds = true,
    this.showSideToolbar = true,
    this.autoHideOnTopEdge = true,
    this.savedWindowX,
    this.savedWindowY,
    this.savedWindowWidth,
    this.savedWindowHeight,
  });

  /// Sentinel value meaning "auto-fit ~72% of current display physical height".
  static const int autoWindowHeight = -1;

  factory ScrcpyLaunchConfig.dailyDev() => const ScrcpyLaunchConfig(
        presetName: '日常开发',
        maxSize: 1920,
        videoBitRateMbps: 12,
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
        maxSize: 1280,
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
  final ScrcpyKeyboardMode keyboardMode;
  final bool preferText;
  final bool keepSoftKeyboard;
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

  /// Initial window height in pixels (`-1` = auto-fit display, `0` = scrcpy native).
  final int initialWindowHeight;
  final bool rememberWindowBounds;
  final bool showSideToolbar;
  final bool autoHideOnTopEdge;
  final int? savedWindowX;
  final int? savedWindowY;
  final int? savedWindowWidth;
  final int? savedWindowHeight;

  bool get hasSavedWindowBounds =>
      savedWindowWidth != null &&
      savedWindowHeight != null &&
      savedWindowWidth! >= 180 &&
      savedWindowHeight! >= 180;

  ScrcpyLaunchConfig copyWith({
    String? presetName,
    int? maxSize,
    int? videoBitRateMbps,
    int? maxFps,
    ScrcpyVideoCodec? videoCodec,
    ScrcpyKeyboardMode? keyboardMode,
    bool? preferText,
    bool? keepSoftKeyboard,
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
    int? initialWindowHeight,
    bool? rememberWindowBounds,
    bool? showSideToolbar,
    bool? autoHideOnTopEdge,
    int? savedWindowX,
    int? savedWindowY,
    int? savedWindowWidth,
    int? savedWindowHeight,
    bool clearSavedWindowBounds = false,
  }) {
    return ScrcpyLaunchConfig(
      presetName: presetName ?? this.presetName,
      maxSize: maxSize ?? this.maxSize,
      videoBitRateMbps: videoBitRateMbps ?? this.videoBitRateMbps,
      maxFps: maxFps ?? this.maxFps,
      videoCodec: videoCodec ?? this.videoCodec,
      keyboardMode: keyboardMode ?? this.keyboardMode,
      preferText: preferText ?? this.preferText,
      keepSoftKeyboard: keepSoftKeyboard ?? this.keepSoftKeyboard,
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
      initialWindowHeight: initialWindowHeight ?? this.initialWindowHeight,
      rememberWindowBounds: rememberWindowBounds ?? this.rememberWindowBounds,
      showSideToolbar: showSideToolbar ?? this.showSideToolbar,
      autoHideOnTopEdge: autoHideOnTopEdge ?? this.autoHideOnTopEdge,
      savedWindowX:
          clearSavedWindowBounds ? null : (savedWindowX ?? this.savedWindowX),
      savedWindowY:
          clearSavedWindowBounds ? null : (savedWindowY ?? this.savedWindowY),
      savedWindowWidth: clearSavedWindowBounds
          ? null
          : (savedWindowWidth ?? this.savedWindowWidth),
      savedWindowHeight: clearSavedWindowBounds
          ? null
          : (savedWindowHeight ?? this.savedWindowHeight),
    );
  }

  /// Returns a copy stripped of per-device saved window bounds.
  ScrcpyLaunchConfig withoutWindowBounds() =>
      copyWith(clearSavedWindowBounds: true);

  /// True if this config matches the legacy v1.0.0 untouched default (`1280 · 8M`).
  bool get isLegacyUntouchedDefault {
    return presetName == '日常开发' &&
        maxSize == 1280 &&
        videoBitRateMbps == 8 &&
        maxFps == 60 &&
        videoCodec == ScrcpyVideoCodec.h264 &&
        enableAudio &&
        !turnScreenOff &&
        stayAwake &&
        !showTouches &&
        !alwaysOnTop &&
        !windowBorderless &&
        !powerOffOnClose &&
        !forceAdbForward &&
        !noControl &&
        !useNewDisplay &&
        newDisplaySpec.isEmpty &&
        startApp.isEmpty &&
        initialWindowHeight == autoWindowHeight &&
        rememberWindowBounds &&
        showSideToolbar &&
        autoHideOnTopEdge;
  }

  /// Applies a built-in preset while preserving the device's remembered window geometry
  /// and the user's preferred keyboard input mode.
  ScrcpyLaunchConfig applyPresetPreservingWindow(ScrcpyLaunchConfig preset) {
    return preset.copyWith(
      keyboardMode: keyboardMode,
      preferText: preferText,
      keepSoftKeyboard: keepSoftKeyboard,
      initialWindowHeight: initialWindowHeight,
      rememberWindowBounds: rememberWindowBounds,
      showSideToolbar: showSideToolbar,
      autoHideOnTopEdge: autoHideOnTopEdge,
      savedWindowX: savedWindowX,
      savedWindowY: savedWindowY,
      savedWindowWidth: savedWindowWidth,
      savedWindowHeight: savedWindowHeight,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'presetName': presetName,
        'maxSize': maxSize,
        'videoBitRateMbps': videoBitRateMbps,
        'maxFps': maxFps,
        'videoCodec': videoCodec.cliValue,
        'keyboardMode': keyboardMode.cliValue,
        'preferText': preferText,
        'keepSoftKeyboard': keepSoftKeyboard,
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
        'initialWindowHeight': initialWindowHeight,
        'rememberWindowBounds': rememberWindowBounds,
        'showSideToolbar': showSideToolbar,
        'autoHideOnTopEdge': autoHideOnTopEdge,
        'savedWindowX': savedWindowX,
        'savedWindowY': savedWindowY,
        'savedWindowWidth': savedWindowWidth,
        'savedWindowHeight': savedWindowHeight,
      };

  factory ScrcpyLaunchConfig.fromJson(Map<String, dynamic> json) {
    int? asInt(Object? raw) => raw is int ? raw : null;

    return ScrcpyLaunchConfig(
      presetName: json['presetName']?.toString() ?? '自定义',
      maxSize: asInt(json['maxSize']) ?? 1920,
      videoBitRateMbps: asInt(json['videoBitRateMbps']) ?? 12,
      maxFps: asInt(json['maxFps']) ?? 60,
      videoCodec: ScrcpyVideoCodec.parse(json['videoCodec']?.toString()),
      keyboardMode: ScrcpyKeyboardMode.parse(json['keyboardMode']?.toString()),
      preferText: json['preferText'] == true,
      keepSoftKeyboard: json['keepSoftKeyboard'] is bool
          ? json['keepSoftKeyboard'] as bool
          : true,
      enableAudio:
          json['enableAudio'] is bool ? json['enableAudio'] as bool : true,
      turnScreenOff: json['turnScreenOff'] == true,
      stayAwake: json['stayAwake'] is bool ? json['stayAwake'] as bool : true,
      showTouches: json['showTouches'] == true,
      alwaysOnTop: json['alwaysOnTop'] == true,
      windowBorderless: json['windowBorderless'] == true,
      powerOffOnClose: json['powerOffOnClose'] == true,
      forceAdbForward: json['forceAdbForward'] == true,
      noControl: json['noControl'] == true,
      useNewDisplay: json['useNewDisplay'] == true,
      newDisplaySpec: json['newDisplaySpec']?.toString() ?? '',
      startApp: json['startApp']?.toString() ?? '',
      initialWindowHeight:
          asInt(json['initialWindowHeight']) ?? autoWindowHeight,
      rememberWindowBounds: json['rememberWindowBounds'] is bool
          ? json['rememberWindowBounds'] as bool
          : true,
      showSideToolbar: json['showSideToolbar'] is bool
          ? json['showSideToolbar'] as bool
          : true,
      autoHideOnTopEdge: json['autoHideOnTopEdge'] is bool
          ? json['autoHideOnTopEdge'] as bool
          : true,
      savedWindowX: asInt(json['savedWindowX']),
      savedWindowY: asInt(json['savedWindowY']),
      savedWindowWidth: asInt(json['savedWindowWidth']),
      savedWindowHeight: asInt(json['savedWindowHeight']),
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
    ScrcpyMouseBindPreset mouseBindPreset = ScrcpyMouseBindPreset.standard,
    int? suggestedAutoWindowHeight,
  }) {
    final args = <String>[
      '-s',
      serial,
      '--window-title',
      windowTitle,
    ];

    // Window geometry: remembered user bounds take priority; otherwise apply
    // a comfortable initial window height while letting scrcpy preserve aspect ratio.
    if (config.rememberWindowBounds && config.hasSavedWindowBounds) {
      final w = config.savedWindowWidth!;
      final h = config.savedWindowHeight!;
      if (h >= w) {
        args.addAll(['--window-height', '$h']);
      } else {
        args.addAll(['--window-width', '$w']);
      }
      if (config.savedWindowX != null && config.savedWindowY != null) {
        args.addAll(['--window-x', '${config.savedWindowX}']);
        args.addAll(['--window-y', '${config.savedWindowY}']);
      }
    } else if (config.initialWindowHeight ==
        ScrcpyLaunchConfig.autoWindowHeight) {
      final targetHeight = (suggestedAutoWindowHeight ?? 760).clamp(480, 1400);
      args.addAll(['--window-height', '$targetHeight']);
    } else if (config.initialWindowHeight > 0) {
      args.addAll(['--window-height', '${config.initialWindowHeight}']);
    }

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
    if (!config.noControl) {
      if (capability.supportsMouseBind) {
        args.add('--mouse-bind=${mouseBindPreset.cliValue}');
      }
      if (capability.supportsUhidKeyboard) {
        args.add('--keyboard=${config.keyboardMode.cliValue}');
      }
      if (config.keyboardMode == ScrcpyKeyboardMode.sdk && config.preferText) {
        args.add('--prefer-text');
      }
    }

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
