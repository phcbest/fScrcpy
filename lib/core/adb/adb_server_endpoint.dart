import 'dart:io';

/// Indicates how the active ADB Server TCP endpoint was determined.
enum AdbEndpointSource {
  defaultPort,
  environment,
  custom,
  fallback,
}

/// Immutable TCP endpoint for connecting to an ADB server daemon.
///
/// Resolution priority:
/// 1. Explicit user configuration (`adbServerHost` / `adbServerPort`)
/// 2. Process environment (`ANDROID_ADB_SERVER_PORT` / `ANDROID_ADB_SERVER_ADDRESS`)
/// 3. Standard local default (`127.0.0.1:5037`)
class AdbServerEndpoint {
  const AdbServerEndpoint({
    this.host = defaultHost,
    this.port = defaultPort,
    this.source = AdbEndpointSource.defaultPort,
  });

  static const String defaultHost = '127.0.0.1';
  static const int defaultPort = 5037;

  /// Candidate local ports probed automatically when the primary local port
  /// is occupied by a non-ADB process and auto-fallback is enabled.
  static const List<int> fallbackPortCandidates = <int>[
    5038,
    5039,
    5040,
    5041,
    5042,
    5047,
    5057,
  ];

  final String host;
  final int port;
  final AdbEndpointSource source;

  bool get isLoopback {
    final normalized = host.trim().toLowerCase();
    return normalized == '127.0.0.1' ||
        normalized == 'localhost' ||
        normalized == '::1';
  }

  /// Compact display label for status bars (e.g. `5037`, `5038`, `10.0.0.5:5037`).
  String get displayLabel => isLoopback ? '$port' : '$host:$port';

  /// Full `host:port` address string.
  String get address => '$host:$port';

  /// Parses and validates a TCP port string (`1..65535`), returning `null` if invalid.
  static int? parsePort(String? raw) {
    final trimmed = raw?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    final parsed = int.tryParse(trimmed);
    if (parsed == null || parsed < 1 || parsed > 65535) return null;
    return parsed;
  }

  /// Resolves the configured ADB Server endpoint from user settings and environment.
  static AdbServerEndpoint resolve({
    String? customHost,
    int? customPort,
    Map<String, String>? environment,
  }) {
    final env = environment ?? Platform.environment;
    final envHost = env['ANDROID_ADB_SERVER_ADDRESS']?.trim();
    final envPort = parsePort(env['ANDROID_ADB_SERVER_PORT']);

    final trimmedCustomHost = customHost?.trim();
    final hasCustomHost =
        trimmedCustomHost != null && trimmedCustomHost.isNotEmpty;
    final hasCustomPort =
        customPort != null && customPort >= 1 && customPort <= 65535;

    if (hasCustomHost || hasCustomPort) {
      return AdbServerEndpoint(
        host: hasCustomHost
            ? trimmedCustomHost
            : (envHost != null && envHost.isNotEmpty ? envHost : defaultHost),
        port: hasCustomPort ? customPort : (envPort ?? defaultPort),
        source: AdbEndpointSource.custom,
      );
    }

    if (envPort != null || (envHost != null && envHost.isNotEmpty)) {
      return AdbServerEndpoint(
        host: (envHost != null && envHost.isNotEmpty) ? envHost : defaultHost,
        port: envPort ?? defaultPort,
        source: AdbEndpointSource.environment,
      );
    }

    return const AdbServerEndpoint();
  }

  /// Builds environment variable overrides for child `adb` / `scrcpy` processes
  /// so every spawned tool talks to this exact ADB server instance.
  Map<String, String> buildProcessEnvironment({
    Map<String, String>? baseEnvironment,
    String? adbExecutablePath,
  }) {
    final env = Map<String, String>.of(baseEnvironment ?? Platform.environment);
    if (adbExecutablePath != null && adbExecutablePath.isNotEmpty) {
      env['ADB'] = adbExecutablePath;
    }
    env['ANDROID_ADB_SERVER_PORT'] = '$port';
    if (!isLoopback) {
      env['ANDROID_ADB_SERVER_ADDRESS'] = host;
    } else {
      env.remove('ANDROID_ADB_SERVER_ADDRESS');
    }
    return env;
  }

  /// Returns leading CLI arguments (`-H`, `-P`) for direct `adb` CLI invocations.
  List<String> toAdbCliPrefixArgs() {
    final args = <String>[];
    if (!isLoopback) {
      args.addAll(['-H', host]);
    }
    args.addAll(['-P', '$port']);
    return args;
  }

  AdbServerEndpoint copyWith({
    String? host,
    int? port,
    AdbEndpointSource? source,
  }) {
    return AdbServerEndpoint(
      host: host ?? this.host,
      port: port ?? this.port,
      source: source ?? this.source,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is AdbServerEndpoint &&
        other.host == host &&
        other.port == port &&
        other.source == source;
  }

  @override
  int get hashCode => Object.hash(host, port, source);

  @override
  String toString() => 'AdbServerEndpoint($host:$port, source=$source)';
}
