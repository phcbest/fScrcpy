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

/// Snapshot of developer options, active HTTP proxy, and foreground component.
class DeviceDeveloperState {
  const DeviceDeveloperState({
    this.layoutBounds = false,
    this.gpuOverdraw = false,
    this.pointerLocation = false,
    this.showTouches = false,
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

  /// Sends ASCII text via `input text` (escaping shell metacharacters).
  Future<void> inputAsciiText(String serial, String text) async {
    if (text.isEmpty) return;
    final escaped = text.replaceAll(' ', '%s');
    await _adbClient.shell(
      serial,
      'input text ${shellSingleQuote(escaped)}',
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
