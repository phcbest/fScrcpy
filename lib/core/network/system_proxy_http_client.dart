import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// Parsed OS-level HTTP/HTTPS system proxy configuration.
class SystemProxyConfig {
  const SystemProxyConfig({
    this.enabled = false,
    this.httpProxy,
    this.httpsProxy,
    this.bypassPatterns = const <String>[],
  });

  static const SystemProxyConfig disabled = SystemProxyConfig();

  final bool enabled;

  /// `host:port` for HTTP requests (and unified mixed-port proxies).
  final String? httpProxy;

  /// `host:port` for HTTPS requests.
  final String? httpsProxy;

  /// Wildcard host patterns that should bypass the proxy (e.g. `127.*`, `*.local`).
  final List<String> bypassPatterns;

  /// Resolves a `dart:io` `HttpClient.findProxy` directive for [uri].
  String findProxyForUri(
    Uri uri, {
    Map<String, String>? environment,
  }) {
    final host = uri.host.trim().toLowerCase();
    if (_isLoopbackHost(host)) {
      return 'DIRECT';
    }

    // 1. Respect explicit POSIX environment variables when configured.
    final envDirective = HttpClient.findProxyFromEnvironment(
      uri,
      environment: environment ?? Platform.environment,
    );
    if (envDirective != 'DIRECT') {
      return envDirective;
    }

    // 2. Apply OS system proxy settings (Windows Registry / macOS scutil).
    if (!enabled) return 'DIRECT';
    if (_matchesBypass(host, uri.hasPort ? uri.port : null)) {
      return 'DIRECT';
    }

    final scheme = uri.scheme.toLowerCase();
    final target = switch (scheme) {
      'https' => httpsProxy ?? httpProxy,
      'http' => httpProxy ?? httpsProxy,
      _ => httpProxy ?? httpsProxy,
    };
    if (target == null || target.isEmpty) {
      return 'DIRECT';
    }
    return 'PROXY $target; DIRECT';
  }

  bool _matchesBypass(String host, int? port) {
    for (final raw in bypassPatterns) {
      final pattern = raw.trim().toLowerCase();
      if (pattern.isEmpty) continue;
      if (pattern == '<local>') {
        if (!host.contains('.')) return true;
        continue;
      }
      if (_wildcardMatches(pattern, host)) return true;
      if (port != null && _wildcardMatches(pattern, '$host:$port')) {
        return true;
      }
    }
    return false;
  }

  static bool _isLoopbackHost(String host) {
    return host == 'localhost' ||
        host == '127.0.0.1' ||
        host == '::1' ||
        host.startsWith('127.');
  }

  static bool _wildcardMatches(String pattern, String input) {
    final buf = StringBuffer('^');
    for (var i = 0; i < pattern.length; i++) {
      final ch = pattern[i];
      if (ch == '*') {
        buf.write('.*');
      } else if (ch == '?') {
        buf.write('.');
      } else {
        buf.write(RegExp.escape(ch));
      }
    }
    buf.write(r'$');
    return RegExp(buf.toString(), caseSensitive: false).hasMatch(input);
  }

  static String? _normalizeHostPort(String? raw) {
    var v = raw?.trim() ?? '';
    if (v.isEmpty) return null;
    v = v.replaceFirst(RegExp(r'^https?://', caseSensitive: false), '');
    v = v.replaceFirst(RegExp(r'/.*$'), '').trim();
    if (v.isEmpty || !v.contains(':')) return null;
    return v;
  }

  /// Parses `reg query "HKCU\Software\Microsoft\Windows\CurrentVersion\Internet Settings"`.
  factory SystemProxyConfig.parseWindowsRegistryOutput(String output) {
    final values = <String, String>{};
    final lineRe = RegExp(r'^\s*([A-Za-z0-9_]+)\s+REG_[A-Z_]+\s+(.*)$');
    for (final line in output.split(RegExp(r'\r?\n'))) {
      final m = lineRe.firstMatch(line);
      if (m == null) continue;
      values[m.group(1)!.toLowerCase()] = m.group(2)!.trim();
    }

    final rawEnable = values['proxyenable']?.toLowerCase() ?? '';
    final enabled = rawEnable == '0x1' || rawEnable == '1';
    if (!enabled) return SystemProxyConfig.disabled;

    final rawServer = values['proxyserver'] ?? '';
    if (rawServer.isEmpty) return SystemProxyConfig.disabled;

    String? httpProxy;
    String? httpsProxy;

    if (rawServer.contains('=')) {
      for (final part in rawServer.split(';')) {
        final eq = part.indexOf('=');
        if (eq <= 0) continue;
        final scheme = part.substring(0, eq).trim().toLowerCase();
        final endpoint = _normalizeHostPort(part.substring(eq + 1));
        if (endpoint == null) continue;
        if (scheme == 'http') {
          httpProxy = endpoint;
        } else if (scheme == 'https') {
          httpsProxy = endpoint;
        }
      }
    } else {
      final endpoint = _normalizeHostPort(rawServer);
      httpProxy = endpoint;
      httpsProxy = endpoint;
    }

    if (httpProxy == null && httpsProxy == null) {
      return SystemProxyConfig.disabled;
    }

    final rawOverride = values['proxyoverride'] ?? '';
    final bypass = rawOverride
        .split(RegExp(r'[;,\s]+'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList(growable: false);

    return SystemProxyConfig(
      enabled: true,
      httpProxy: httpProxy,
      httpsProxy: httpsProxy,
      bypassPatterns: bypass,
    );
  }

  /// Parses `scutil --proxy` output on macOS.
  factory SystemProxyConfig.parseMacOsScutilOutput(String output) {
    final kv = <String, String>{};
    final exceptions = <String>[];
    var inExceptions = false;

    for (final rawLine in output.split(RegExp(r'\r?\n'))) {
      final line = rawLine.trim();
      if (line.startsWith('ExceptionsList')) {
        inExceptions = true;
        continue;
      }
      if (inExceptions) {
        if (line == '}') {
          inExceptions = false;
          continue;
        }
        final colon = line.indexOf(':');
        if (colon > 0) {
          final item = line.substring(colon + 1).trim();
          if (item.isNotEmpty) exceptions.add(item);
        }
        continue;
      }
      final colon = line.indexOf(':');
      if (colon > 0) {
        final key = line.substring(0, colon).trim();
        final val = line.substring(colon + 1).trim();
        kv[key] = val;
      }
    }

    String? httpProxy;
    if (kv['HTTPEnable'] == '1') {
      final host = kv['HTTPProxy'];
      final port = kv['HTTPPort'];
      if (host != null && host.isNotEmpty && port != null && port.isNotEmpty) {
        httpProxy = '$host:$port';
      }
    }

    String? httpsProxy;
    if (kv['HTTPSEnable'] == '1') {
      final host = kv['HTTPSProxy'];
      final port = kv['HTTPSPort'];
      if (host != null && host.isNotEmpty && port != null && port.isNotEmpty) {
        httpsProxy = '$host:$port';
      }
    }

    if (httpProxy == null && httpsProxy == null) {
      return SystemProxyConfig.disabled;
    }

    return SystemProxyConfig(
      enabled: true,
      httpProxy: httpProxy,
      httpsProxy: httpsProxy,
      bypassPatterns: List<String>.unmodifiable(exceptions),
    );
  }
}

/// Factory creating `dart:io` [HttpClient] instances that automatically honor
/// both environment proxy variables and OS system proxy settings.
class SystemProxyHttpClient {
  SystemProxyHttpClient._();

  static const Duration _cacheTtl = Duration(seconds: 10);
  static SystemProxyConfig? _cachedConfig;
  static DateTime? _cachedAt;

  /// Clears cached OS proxy resolution (mainly for tests or manual refresh).
  static void clearCache() {
    _cachedConfig = null;
    _cachedAt = null;
  }

  /// Resolves the active OS system proxy settings with a short TTL cache.
  static Future<SystemProxyConfig> resolveConfig({
    bool forceRefresh = false,
  }) async {
    final now = DateTime.now();
    final cached = _cachedConfig;
    final cachedAt = _cachedAt;
    if (!forceRefresh &&
        cached != null &&
        cachedAt != null &&
        now.difference(cachedAt) < _cacheTtl) {
      return cached;
    }

    SystemProxyConfig resolved = SystemProxyConfig.disabled;
    try {
      if (Platform.isWindows) {
        final result = await Process.run(
          'reg',
          const [
            'query',
            r'HKCU\Software\Microsoft\Windows\CurrentVersion\Internet Settings',
          ],
          stdoutEncoding: const Utf8Codec(allowMalformed: true),
          stderrEncoding: const Utf8Codec(allowMalformed: true),
        ).timeout(const Duration(seconds: 2));
        if (result.exitCode == 0) {
          resolved = SystemProxyConfig.parseWindowsRegistryOutput(
            result.stdout?.toString() ?? '',
          );
        }
      } else if (Platform.isMacOS) {
        final result = await Process.run(
          'scutil',
          const ['--proxy'],
          stdoutEncoding: const Utf8Codec(allowMalformed: true),
          stderrEncoding: const Utf8Codec(allowMalformed: true),
        ).timeout(const Duration(seconds: 2));
        if (result.exitCode == 0) {
          resolved = SystemProxyConfig.parseMacOsScutilOutput(
            result.stdout?.toString() ?? '',
          );
        }
      }
    } catch (_) {
      resolved = SystemProxyConfig.disabled;
    }

    _cachedConfig = resolved;
    _cachedAt = now;
    return resolved;
  }

  /// Creates an [HttpClient] configured with system + environment proxy routing.
  static Future<HttpClient> create({
    Duration connectionTimeout = const Duration(seconds: 15),
  }) async {
    final config = await resolveConfig();
    final client = HttpClient()..connectionTimeout = connectionTimeout;
    client.findProxy = (uri) => config.findProxyForUri(uri);
    return client;
  }
}
