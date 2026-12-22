import 'dart:async';
import 'dart:io';

import 'adb_socket_client.dart';

/// User-saved custom ADB shell command snippet.
class ShellSnippet {
  const ShellSnippet({
    required this.id,
    required this.name,
    required this.command,
  });

  final String id;
  final String name;
  final String command;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'name': name,
        'command': command,
      };

  factory ShellSnippet.fromJson(Map<String, dynamic> json) {
    return ShellSnippet(
      id: json['id']?.toString().trim() ?? '',
      name: json['name']?.toString().trim() ?? '',
      command: json['command']?.toString().trim() ?? '',
    );
  }
}

/// Category tag for quick text / test account snippets.
enum QuickTextCategory {
  account,
  text,
  code,
  url;

  static QuickTextCategory parse(String? raw) {
    return values.where((v) => v.name == raw).firstOrNull ??
        QuickTextCategory.text;
  }
}

/// Persisted test text or test account/password entry for rapid device input.
class QuickTextSnippet {
  const QuickTextSnippet({
    required this.id,
    required this.name,
    required this.value,
    this.category = QuickTextCategory.text,
    this.secondaryValue,
    this.isSecret = false,
    this.appendEnter = false,
  });

  final String id;
  final String name;
  final String value;
  final QuickTextCategory category;

  /// Optional paired password / secondary field (typically used for [QuickTextCategory.account]).
  final String? secondaryValue;

  /// Masks primary value (or password) in the UI until revealed.
  final bool isSecret;

  /// Sends KEYCODE_ENTER after dispatching this snippet.
  final bool appendEnter;

  bool get hasSecondaryValue =>
      secondaryValue != null && secondaryValue!.isNotEmpty;

  QuickTextSnippet copyWith({
    String? id,
    String? name,
    String? value,
    QuickTextCategory? category,
    String? secondaryValue,
    bool clearSecondaryValue = false,
    bool? isSecret,
    bool? appendEnter,
  }) {
    return QuickTextSnippet(
      id: id ?? this.id,
      name: name ?? this.name,
      value: value ?? this.value,
      category: category ?? this.category,
      secondaryValue: clearSecondaryValue
          ? null
          : (secondaryValue ?? this.secondaryValue),
      isSecret: isSecret ?? this.isSecret,
      appendEnter: appendEnter ?? this.appendEnter,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'name': name,
        'value': value,
        'category': category.name,
        if (hasSecondaryValue) 'secondaryValue': secondaryValue,
        'isSecret': isSecret,
        'appendEnter': appendEnter,
      };

  factory QuickTextSnippet.fromJson(Map<String, dynamic> json) {
    final rawSecondary = json['secondaryValue']?.toString();
    return QuickTextSnippet(
      id: json['id']?.toString().trim() ?? '',
      name: json['name']?.toString().trim() ?? '',
      value: json['value']?.toString() ?? '',
      category: QuickTextCategory.parse(json['category']?.toString()),
      secondaryValue:
          (rawSecondary == null || rawSecondary.isEmpty) ? null : rawSecondary,
      isSecret: json['isSecret'] == true,
      appendEnter: json['appendEnter'] == true,
    );
  }
}

/// Strategy actually used to deliver text to an Android device.
enum TextInjectionMethod {
  adbInputText,
  adbClipboardPaste,
  mirrorClipboardPaste,
  hostClipboardOnly,
}

class TextInjectionResult {
  const TextInjectionResult({
    required this.method,
    required this.pastedDirectly,
  });

  final TextInjectionMethod method;
  final bool pastedDirectly;
}

/// Snapshot of developer options, active HTTP proxy, and foreground component.
class DeviceDeveloperState {
  const DeviceDeveloperState({
    this.layoutBounds = false,
    this.gpuOverdraw = false,
    this.pointerLocation = false,
    this.showTouches = false,
    this.forceRtl = false,
    this.animationScale = 1.0,
    this.nightMode = 'auto',
    this.httpProxy,
    this.foregroundPackage,
    this.foregroundActivity,
  });

  final bool layoutBounds;
  final bool gpuOverdraw;
  final bool pointerLocation;
  final bool showTouches;
  final bool forceRtl;
  final double animationScale;
  final String nightMode; // 'yes' | 'no' | 'auto'
  final String? httpProxy;
  final String? foregroundPackage;
  final String? foregroundActivity;

  bool get hasHttpProxy =>
      httpProxy != null &&
      httpProxy!.isNotEmpty &&
      httpProxy != ':0' &&
      httpProxy!.toLowerCase() != 'null';

  DeviceDeveloperState copyWith({
    bool? layoutBounds,
    bool? gpuOverdraw,
    bool? pointerLocation,
    bool? showTouches,
    bool? forceRtl,
    double? animationScale,
    String? nightMode,
    String? httpProxy,
    bool clearHttpProxy = false,
    String? foregroundPackage,
    String? foregroundActivity,
  }) {
    return DeviceDeveloperState(
      layoutBounds: layoutBounds ?? this.layoutBounds,
      gpuOverdraw: gpuOverdraw ?? this.gpuOverdraw,
      pointerLocation: pointerLocation ?? this.pointerLocation,
      showTouches: showTouches ?? this.showTouches,
      forceRtl: forceRtl ?? this.forceRtl,
      animationScale: animationScale ?? this.animationScale,
      nightMode: nightMode ?? this.nightMode,
      httpProxy: clearHttpProxy ? null : (httpProxy ?? this.httpProxy),
      foregroundPackage: foregroundPackage ?? this.foregroundPackage,
      foregroundActivity: foregroundActivity ?? this.foregroundActivity,
    );
  }
}

/// Common HTTP capture tool proxy port presets.
class ProxyToolPreset {
  const ProxyToolPreset({
    required this.name,
    required this.port,
  });

  final String name;
  final int port;

  static const List<ProxyToolPreset> defaults = <ProxyToolPreset>[
    ProxyToolPreset(name: 'Reqable', port: 9000),
    ProxyToolPreset(name: 'Charles', port: 8888),
    ProxyToolPreset(name: 'Proxyman', port: 9090),
    ProxyToolPreset(name: 'Whistle', port: 8899),
    ProxyToolPreset(name: 'mitmproxy', port: 8080),
  ];
}

/// Pure ADB 5037 service for Android developer quick toggles, safe HTTP proxy
/// control, DeepLink launching, and custom shell execution.
class DeviceShortcutsService {
  DeviceShortcutsService(this._adbClient);

  final AdbSocketClient _adbClient;

  /// Tracks serials whose global HTTP proxy was configured by this app so we
  /// can restore `:0` cleanly on exit when safe-proxy auto-clear is enabled.
  final Set<String> _managedProxySerials = <String>{};

  Set<String> get managedProxySerials =>
      Set<String>.unmodifiable(_managedProxySerials);

  static String shellSingleQuote(String raw) {
    return "'${raw.replaceAll("'", "'\\''")}'";
  }

  /// Collects developer toggle state, active proxy, and foreground component
  /// in a single ADB 5037 shell round-trip.
  Future<DeviceDeveloperState> inspectDeveloperState(String serial) async {
    const cmd = 'echo "__LAYOUT__"; getprop debug.layout; '
        'echo "__OVERDRAW__"; getprop debug.hwui.overdraw; '
        'echo "__POINTER__"; settings get system pointer_location; '
        'echo "__TOUCHES__"; settings get system show_touches; '
        'echo "__RTL__"; settings get global debug.force_rtl; '
        'echo "__ANIM__"; settings get global window_animation_scale; '
        'echo "__NIGHT__"; cmd uimode night; '
        'echo "__PROXY__"; settings get global http_proxy; '
        'echo "__TOP__"; dumpsys activity activities 2>/dev/null | grep -E "topResumedActivity=|mResumedActivity:" | head -n 1';

    final raw = await _adbClient.shell(
      serial,
      cmd,
      timeout: const Duration(seconds: 8),
    );
    return parseDeveloperState(raw);
  }

  /// Parses batched output from [inspectDeveloperState].
  static DeviceDeveloperState parseDeveloperState(String output) {
    final sections = <String, StringBuffer>{};
    String? currentKey;
    for (final line in output.split(RegExp(r'\r?\n'))) {
      final trimmed = line.trim();
      if (trimmed.startsWith('__') && trimmed.endsWith('__')) {
        currentKey = trimmed;
        sections.putIfAbsent(trimmed, StringBuffer.new);
        continue;
      }
      if (currentKey != null && trimmed.isNotEmpty) {
        final buf = sections[currentKey]!;
        if (buf.isNotEmpty) buf.writeln();
        buf.write(trimmed);
      }
    }

    String val(String key) => sections[key]?.toString().trim() ?? '';

    final layout = val('__LAYOUT__').toLowerCase() == 'true';
    final overdrawRaw = val('__OVERDRAW__').toLowerCase();
    final overdraw = overdrawRaw.isNotEmpty &&
        overdrawRaw != 'false' &&
        overdrawRaw != '0';
    final pointer = val('__POINTER__') == '1';
    final touches = val('__TOUCHES__') == '1';
    final rtlRaw = val('__RTL__').toLowerCase();
    final forceRtl = rtlRaw == '1' || rtlRaw == 'true';
    final animParsed = double.tryParse(val('__ANIM__'));
    final anim =
        (animParsed != null && animParsed >= 0 && animParsed <= 10)
            ? animParsed
            : 1.0;

    final nightRaw = val('__NIGHT__').toLowerCase();
    final nightMode = nightRaw.contains('yes')
        ? 'yes'
        : (nightRaw.contains('no') ? 'no' : 'auto');

    final proxyRaw = val('__PROXY__');
    final proxy = (proxyRaw.isEmpty ||
            proxyRaw == ':0' ||
            proxyRaw.toLowerCase() == 'null')
        ? null
        : proxyRaw;

    String? fgPkg;
    String? fgAct;
    final topRaw = val('__TOP__');
    final compMatch = RegExp(
      r'([a-zA-Z0-9_]+(?:\.[a-zA-Z0-9_]+)+)/([a-zA-Z0-9_.$]+)',
    ).firstMatch(topRaw);
    if (compMatch != null) {
      fgPkg = compMatch.group(1);
      final rawAct = compMatch.group(2)!;
      fgAct = rawAct.startsWith('.') ? '$fgPkg$rawAct' : rawAct;
    }

    return DeviceDeveloperState(
      layoutBounds: layout,
      gpuOverdraw: overdraw,
      pointerLocation: pointer,
      showTouches: touches,
      forceRtl: forceRtl,
      animationScale: anim,
      nightMode: nightMode,
      httpProxy: proxy,
      foregroundPackage: fgPkg,
      foregroundActivity: fgAct,
    );
  }

  Future<void> setLayoutBounds(String serial, bool enabled) async {
    final v = enabled ? 'true' : 'false';
    await _adbClient.shell(
      serial,
      'setprop debug.layout $v; service call activity 1599295570 >/dev/null 2>&1',
    );
  }

  Future<void> setGpuOverdraw(String serial, bool enabled) async {
    final v = enabled ? 'show' : 'false';
    await _adbClient.shell(
      serial,
      'setprop debug.hwui.overdraw $v; service call activity 1599295570 >/dev/null 2>&1',
    );
  }

  Future<void> setPointerLocation(String serial, bool enabled) async {
    await _adbClient.shell(
      serial,
      'settings put system pointer_location ${enabled ? 1 : 0}',
    );
  }

  Future<void> setShowTouches(String serial, bool enabled) async {
    await _adbClient.shell(
      serial,
      'settings put system show_touches ${enabled ? 1 : 0}',
    );
  }

  /// Toggles Android Developer Option "Force RTL layout direction" with live
  /// foreground configuration refresh (verified on Android 13/14+ via
  /// `debug.force_rtl` + zero-residue `cmd locale set-app-locales` pulse).
  Future<void> setForceRtl(
    String serial,
    bool enabled, {
    String? foregroundPackage,
  }) async {
    final intVal = enabled ? 1 : 0;
    final boolVal = enabled ? 'true' : 'false';
    final explicitPkg = foregroundPackage?.trim();
    final pkgSnippet = (explicitPkg != null && explicitPkg.isNotEmpty)
        ? 'PKG=${shellSingleQuote(explicitPkg)}'
        : r'''PKG=$(dumpsys activity activities 2>/dev/null | grep -E "topResumedActivity=|mResumedActivity:" | head -n 1 | sed -n 's/.* \([a-zA-Z0-9_.]*\)\/.*/\1/p')''';

    final cmd = 'settings put global debug.force_rtl $intVal; '
        'setprop debug.force_rtl $boolVal; '
        'service call activity 1599295570 >/dev/null 2>&1; '
        '$pkgSnippet; '
        r'''if [ -n "$PKG" ]; then '''
        r'''LOC=$(getprop persist.sys.locale); [ -z "$LOC" ] && LOC=en-US; '''
        r'''PREV=$(cmd locale get-app-locales "$PKG" 2>/dev/null | sed -n 's/.*\[\(.*\)\].*/\1/p'); '''
        r'''if [ -z "$PREV" ]; then '''
        r'''cmd locale set-app-locales "$PKG" --locales "$LOC" >/dev/null 2>&1; '''
        r'''sleep 0.25; '''
        r'''cmd locale set-app-locales "$PKG" --locales "" >/dev/null 2>&1; '''
        r'''else '''
        r'''ALT=en-US; [ "$PREV" = "en-US" ] && ALT=zh-CN; '''
        r'''cmd locale set-app-locales "$PKG" --locales "$ALT" >/dev/null 2>&1; '''
        r'''sleep 0.25; '''
        r'''cmd locale set-app-locales "$PKG" --locales "$PREV" >/dev/null 2>&1; '''
        r'''fi; fi''';

    await _adbClient.shell(
      serial,
      cmd,
      timeout: const Duration(seconds: 8),
    );
  }

  Future<void> setAnimationScale(String serial, double scale) async {
    final s = scale.toStringAsFixed(scale == scale.roundToDouble() ? 0 : 1);
    await _adbClient.shell(
      serial,
      'settings put global window_animation_scale $s; '
      'settings put global transition_animation_scale $s; '
      'settings put global animator_duration_scale $s',
    );
  }

  Future<void> setNightMode(String serial, String mode) async {
    final safeMode = switch (mode) {
      'yes' => 'yes',
      'no' => 'no',
      _ => 'auto',
    };
    await _adbClient.shell(serial, 'cmd uimode night $safeMode');
  }

  /// Sends app to background and triggers Android process kill (`am kill`) so
  /// developers can test `onSaveInstanceState` / `SavedStateHandle` restoration.
  Future<String> simulateBackgroundProcessDeath(
    String serial,
    String packageName,
  ) async {
    final pkg = packageName.trim();
    if (pkg.isEmpty) {
      throw ArgumentError('Package name cannot be empty.');
    }
    await _adbClient.shell(serial, 'input keyevent 3');
    await Future<void>.delayed(const Duration(milliseconds: 300));
    return _adbClient.shell(serial, 'am kill ${shellSingleQuote(pkg)}');
  }

  /// Reads whether Android keeps showing the on-screen soft keyboard while a
  /// physical / UHID / AOA keyboard is connected (`show_ime_with_hard_keyboard`).
  Future<bool> getShowImeWithHardKeyboard(String serial) async {
    final raw = await _adbClient.shell(
      serial,
      'settings get secure show_ime_with_hard_keyboard',
      timeout: const Duration(seconds: 4),
    );
    return raw.trim() == '1';
  }

  /// Controls whether Android shows the on-screen virtual keyboard while a
  /// physical / UHID / AOA keyboard is attached (takes effect immediately
  /// without restarting scrcpy — ideal for testing `adjustResize` / `imePadding`).
  Future<void> setShowImeWithHardKeyboard(String serial, bool enabled) async {
    await _adbClient.shell(
      serial,
      'settings put secure show_ime_with_hard_keyboard ${enabled ? 1 : 0}',
      timeout: const Duration(seconds: 4),
    );
  }

  /// Applies global HTTP proxy (`host:port`) on the Android device.
  Future<void> setHttpProxy(String serial, String hostPort) async {
    final normalized = hostPort.trim();
    if (normalized.isEmpty || !normalized.contains(':')) {
      throw ArgumentError('Proxy address must be formatted as host:port');
    }
    await _adbClient.shell(
      serial,
      'settings put global http_proxy ${shellSingleQuote(normalized)}',
    );
    _managedProxySerials.add(serial);
  }

  /// Clears global HTTP proxy on the Android device thoroughly.
  Future<void> clearHttpProxy(String serial) async {
    await _adbClient.shell(
      serial,
      'settings put global http_proxy :0; '
      'settings delete global global_http_proxy_host >/dev/null 2>&1; '
      'settings delete global global_http_proxy_port >/dev/null 2>&1',
    );
    _managedProxySerials.remove(serial);
  }

  /// Restores `:0` proxy on every device whose proxy was set during this session.
  Future<void> clearAllManagedProxies() async {
    final serials = _managedProxySerials.toList(growable: false);
    if (serials.isEmpty) return;
    await Future.wait(
      serials.map((s) async {
        try {
          await clearHttpProxy(s);
        } catch (_) {}
      }),
    );
  }

  /// Launches a DeepLink URI (`scheme://host/path` or `https://...`) via VIEW intent.
  Future<String> launchDeepLink(String serial, String uri) async {
    final trimmed = uri.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('DeepLink URI cannot be empty.');
    }
    return _adbClient.shell(
      serial,
      'am start -W -a android.intent.action.VIEW -d ${shellSingleQuote(trimmed)}',
      timeout: const Duration(seconds: 12),
    );
  }

  /// Executes an arbitrary ADB shell command and returns combined output.
  Future<String> runShellCommand(
    String serial,
    String command, {
    Duration timeout = const Duration(seconds: 15),
  }) async {
    final trimmed = command.trim();
    if (trimmed.isEmpty) return '';
    return _adbClient.shell(serial, trimmed, timeout: timeout);
  }

  /// Returns true when [text] can be typed reliably via `adb shell input text`
  /// (printable ASCII + optional newlines, no `%s` literal which Android parses as space).
  static bool isDirectAsciiInputSafe(String text) {
    if (text.isEmpty || text.length > 512) return false;
    if (text.contains('%s')) return false;
    for (final unit in text.codeUnits) {
      if (unit == 0x0A || unit == 0x0D) continue;
      if (unit < 0x20 || unit > 0x7E) return false;
    }
    return true;
  }

  /// Sends ASCII text via `input text` (escaping spaces as `%s` and splitting lines).
  Future<void> inputAsciiText(
    String serial,
    String text, {
    bool appendEnter = false,
  }) async {
    if (text.isEmpty) return;
    final normalized = text.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
    final lines = normalized.split('\n');
    final commands = <String>[];
    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      if (line.isNotEmpty) {
        final escaped = line.replaceAll(' ', '%s');
        commands.add('input text ${shellSingleQuote(escaped)}');
      }
      if (i < lines.length - 1) {
        commands.add('input keyevent 66');
      }
    }
    if (appendEnter) {
      commands.add('input keyevent 66');
    }
    if (commands.isEmpty) return;
    await _adbClient.shell(
      serial,
      commands.join(' && '),
      timeout: const Duration(seconds: 12),
    );
  }

  /// Sends arbitrary text (including Chinese, Emoji, multi-line JSON, and symbols)
  /// to the focused input field on [serial] using the most reliable available channel:
  /// 1. Printable ASCII -> direct `input text` (works even in paste-blocked password fields).
  /// 2. Unicode / clipboard mode -> tries Android `cmd clipboard set-text` + `KEYCODE_PASTE`.
  /// 3. Fallback -> writes host clipboard via [writeHostClipboard]; when [hasActiveMirror]
  ///    is true, waits briefly for scrcpy clipboard sync and triggers `KEYCODE_PASTE`.
  Future<TextInjectionResult> sendTextToDevice(
    String serial,
    String text, {
    bool appendEnter = false,
    bool preferClipboard = false,
    bool hasActiveMirror = false,
    Future<void> Function(String text)? writeHostClipboard,
  }) async {
    if (text.isEmpty) {
      return const TextInjectionResult(
        method: TextInjectionMethod.adbInputText,
        pastedDirectly: false,
      );
    }

    if (!preferClipboard && isDirectAsciiInputSafe(text)) {
      await inputAsciiText(serial, text, appendEnter: appendEnter);
      return const TextInjectionResult(
        method: TextInjectionMethod.adbInputText,
        pastedDirectly: true,
      );
    }

    // Try native Android shell clipboard command (available on some Android 15+ / ROM builds).
    try {
      final clipOut = await _adbClient.shell(
        serial,
        'cmd clipboard set-text ${shellSingleQuote(text)} 2>&1; echo "__RC=\$?"',
        timeout: const Duration(seconds: 6),
      );
      final lower = clipOut.toLowerCase();
      final supported = clipOut.contains('__RC=0') &&
          !lower.contains('no shell command') &&
          !lower.contains('unknown command') &&
          !lower.contains('exception') &&
          !lower.contains('error:');
      if (supported) {
        final pasteCmd =
            appendEnter ? 'input keyevent 279 && input keyevent 66' : 'input keyevent 279';
        await _adbClient.shell(serial, pasteCmd);
        return const TextInjectionResult(
          method: TextInjectionMethod.adbClipboardPaste,
          pastedDirectly: true,
        );
      }
    } catch (_) {
      // Fall through to host clipboard / scrcpy sync.
    }

    if (writeHostClipboard != null) {
      await writeHostClipboard(text);
    }

    if (hasActiveMirror) {
      // Allow scrcpy's bidirectional clipboard daemon a brief beat to push to Android.
      await Future<void>.delayed(const Duration(milliseconds: 220));
      final pasteCmd =
          appendEnter ? 'input keyevent 279 && input keyevent 66' : 'input keyevent 279';
      await _adbClient.shell(serial, pasteCmd);
      return const TextInjectionResult(
        method: TextInjectionMethod.mirrorClipboardPaste,
        pastedDirectly: true,
      );
    }

    return const TextInjectionResult(
      method: TextInjectionMethod.hostClipboardOnly,
      pastedDirectly: false,
    );
  }

  /// Dispatches a username -> Tab -> password sequence into an Android login form.
  Future<TextInjectionResult> sendAccountCredentials(
    String serial, {
    required String username,
    required String password,
    bool submitAfter = false,
    bool hasActiveMirror = false,
    Future<void> Function(String text)? writeHostClipboard,
  }) async {
    final userRes = await sendTextToDevice(
      serial,
      username,
      appendEnter: false,
      hasActiveMirror: hasActiveMirror,
      writeHostClipboard: writeHostClipboard,
    );
    if (!userRes.pastedDirectly) {
      return userRes;
    }
    await Future<void>.delayed(const Duration(milliseconds: 90));
    await _adbClient.shell(serial, 'input keyevent 61'); // KEYCODE_TAB
    await Future<void>.delayed(const Duration(milliseconds: 90));
    return sendTextToDevice(
      serial,
      password,
      appendEnter: submitAfter,
      hasActiveMirror: hasActiveMirror,
      writeHostClipboard: writeHostClipboard,
    );
  }

  /// Attempts to select-all and clear the currently focused Android text field.
  Future<void> clearFocusedInput(String serial) async {
    await _adbClient.shell(
      serial,
      'input keyevent 123; input keycombination 113 29 2>/dev/null; input keyevent 67',
      timeout: const Duration(seconds: 6),
    );
  }

  /// Discovers non-loopback IPv4 LAN addresses on the host PC, prioritizing
  /// private RFC1918 subnets (`192.168.x.x`, `10.x.x.x`, `172.16-31.x.x`).
  static Future<List<String>> detectHostLanIps() async {
    try {
      final interfaces = await NetworkInterface.list(
        type: InternetAddressType.IPv4,
        includeLoopback: false,
      );
      final preferred = <String>[];
      final others = <String>[];
      for (final iface in interfaces) {
        final nameLower = iface.name.toLowerCase();
        final isVirtualHint = nameLower.contains('vethernet') ||
            nameLower.contains('wsl') ||
            nameLower.contains('docker') ||
            nameLower.contains('vmware') ||
            nameLower.contains('virtualbox');
        for (final addr in iface.addresses) {
          final ip = addr.address;
          if (ip.startsWith('169.254.') || ip.startsWith('127.')) continue;
          final isPrivate = ip.startsWith('192.168.') ||
              ip.startsWith('10.') ||
              RegExp(r'^172\.(1[6-9]|2\d|3[01])\.').hasMatch(ip);
          if (isPrivate && !isVirtualHint) {
            preferred.add(ip);
          } else {
            others.add(ip);
          }
        }
      }
      return <String>{...preferred, ...others}.toList(growable: false);
    } catch (_) {
      return const <String>[];
    }
  }
}
