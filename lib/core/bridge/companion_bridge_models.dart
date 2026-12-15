// Strongly-typed data models for the bidirectional JSON-RPC 2.0 bridge
// between fScrcpy desktop and the lightweight Android Studio Companion Plugin.

/// Discovery metadata written to `~/.fscrcpy/bridge.json` while fScrcpy runs.
class BridgeDiscoveryInfo {
  const BridgeDiscoveryInfo({
    required this.protocolVersion,
    required this.host,
    required this.port,
    required this.token,
    required this.pid,
    required this.executablePath,
    required this.appVersion,
    required this.startedAt,
  });

  static const int currentProtocolVersion = 1;

  final int protocolVersion;
  final String host;
  final int port;
  final String token;
  final int pid;
  final String executablePath;
  final String appVersion;
  final DateTime startedAt;

  String get wsUrl => 'ws://$host:$port/bridge';

  Map<String, dynamic> toJson() => <String, dynamic>{
        'protocolVersion': protocolVersion,
        'host': host,
        'port': port,
        'token': token,
        'pid': pid,
        'executablePath': executablePath,
        'appVersion': appVersion,
        'startedAt': startedAt.toUtc().toIso8601String(),
      };

  static BridgeDiscoveryInfo? fromJson(Map<String, dynamic> json) {
    final host = json['host']?.toString().trim();
    final port = json['port'];
    final token = json['token']?.toString().trim();
    final pid = json['pid'];
    if (host == null ||
        host.isEmpty ||
        port is! int ||
        port <= 0 ||
        token == null ||
        token.isEmpty ||
        pid is! int) {
      return null;
    }
    return BridgeDiscoveryInfo(
      protocolVersion: json['protocolVersion'] is int
          ? json['protocolVersion'] as int
          : currentProtocolVersion,
      host: host,
      port: port,
      token: token,
      pid: pid,
      executablePath: json['executablePath']?.toString() ?? '',
      appVersion: json['appVersion']?.toString() ?? '',
      startedAt: DateTime.tryParse(json['startedAt']?.toString() ?? '') ??
          DateTime.now().toUtc(),
    );
  }
}

/// Snapshot of one open project window inside Android Studio.
class IdeProjectInfo {
  const IdeProjectInfo({
    required this.projectId,
    required this.name,
    required this.basePath,
    this.applicationIds = const <String>[],
    this.activeVariant,
    this.gitBranch,
    this.gitCommit,
    this.selectedDeviceSerial,
    this.focused = false,
  });

  final String projectId;
  final String name;
  final String basePath;
  final List<String> applicationIds;
  final String? activeVariant;
  final String? gitBranch;
  final String? gitCommit;
  final String? selectedDeviceSerial;
  final bool focused;

  String? get primaryApplicationId =>
      applicationIds.isNotEmpty ? applicationIds.first : null;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'projectId': projectId,
        'name': name,
        'basePath': basePath,
        'applicationIds': applicationIds,
        if (activeVariant != null) 'activeVariant': activeVariant,
        if (gitBranch != null) 'gitBranch': gitBranch,
        if (gitCommit != null) 'gitCommit': gitCommit,
        if (selectedDeviceSerial != null)
          'selectedDeviceSerial': selectedDeviceSerial,
        'focused': focused,
      };

  factory IdeProjectInfo.fromJson(Map<String, dynamic> json) {
    final rawIds = json['applicationIds'];
    final ids = <String>[];
    if (rawIds is List) {
      for (final item in rawIds) {
        final s = item?.toString().trim();
        if (s != null && s.isNotEmpty && !ids.contains(s)) {
          ids.add(s);
        }
      }
    }
    String? clean(Object? raw) {
      final s = raw?.toString().trim();
      return (s == null || s.isEmpty) ? null : s;
    }

    return IdeProjectInfo(
      projectId: json['projectId']?.toString().trim() ??
          json['basePath']?.toString().trim() ??
          '',
      name: json['name']?.toString().trim() ?? 'Android Project',
      basePath: json['basePath']?.toString().trim() ?? '',
      applicationIds: List<String>.unmodifiable(ids),
      activeVariant: clean(json['activeVariant']),
      gitBranch: clean(json['gitBranch']),
      gitCommit: clean(json['gitCommit']),
      selectedDeviceSerial: clean(json['selectedDeviceSerial']),
      focused: json['focused'] == true,
    );
  }
}

/// Live state of a connected Android Studio instance.
class IdeClientSnapshot {
  const IdeClientSnapshot({
    required this.clientId,
    required this.ideName,
    required this.ideVersion,
    this.adbPath,
    this.projects = const <IdeProjectInfo>[],
    required this.connectedAt,
  });

  final String clientId;
  final String ideName;
  final String ideVersion;
  final String? adbPath;
  final List<IdeProjectInfo> projects;
  final DateTime connectedAt;

  IdeProjectInfo? get focusedProject {
    for (final p in projects) {
      if (p.focused) return p;
    }
    return projects.isNotEmpty ? projects.first : null;
  }

  IdeClientSnapshot copyWith({
    String? ideName,
    String? ideVersion,
    String? adbPath,
    List<IdeProjectInfo>? projects,
  }) {
    return IdeClientSnapshot(
      clientId: clientId,
      ideName: ideName ?? this.ideName,
      ideVersion: ideVersion ?? this.ideVersion,
      adbPath: adbPath ?? this.adbPath,
      projects: projects ?? this.projects,
      connectedAt: connectedAt,
    );
  }
}

/// Lightweight stack frame parsed from Crash Time Machine logs for IDE PSI jump.
class CrashStackFrameRef {
  const CrashStackFrameRef({
    required this.rawLine,
    required this.className,
    required this.methodName,
    this.fileName,
    this.lineNumber,
  });

  final String rawLine;
  final String className;
  final String methodName;
  final String? fileName;
  final int? lineNumber;

  String get simpleClassName {
    final idx = className.lastIndexOf('.');
    return idx >= 0 && idx < className.length - 1
        ? className.substring(idx + 1)
        : className;
  }

  String get displayLabel {
    if (fileName != null && lineNumber != null) {
      return '$fileName:$lineNumber ($simpleClassName.$methodName)';
    }
    if (fileName != null) {
      return '$fileName ($simpleClassName.$methodName)';
    }
    return '$simpleClassName.$methodName';
  }

  bool get isLikelyFrameworkFrame {
    return className.startsWith('android.') ||
        className.startsWith('androidx.') ||
        className.startsWith('com.android.') ||
        className.startsWith('java.') ||
        className.startsWith('javax.') ||
        className.startsWith('kotlin.') ||
        className.startsWith('kotlinx.') ||
        className.startsWith('dalvik.') ||
        className.startsWith('sun.') ||
        className.startsWith('com.google.android.');
  }

  static CrashStackFrameRef? parse(String line) {
    final m = RegExp(
      r'\bat\s+([a-zA-Z0-9_.$]+)\.([a-zA-Z0-9_<>$]+)\(([^():\r\n]+)(?::(\d+))?\)',
    ).firstMatch(line);
    if (m == null) return null;
    final rawClass = m.group(1)!;
    final method = m.group(2)!;
    final rawFile = m.group(3)!.trim();
    final lineNum = m.group(4) != null ? int.tryParse(m.group(4)!) : null;
    final dollar = rawClass.indexOf(r'$');
    final outerClass = dollar > 0 ? rawClass.substring(0, dollar) : rawClass;
    final cleanFile = (rawFile == 'Unknown Source' ||
            rawFile == 'Native Method' ||
            rawFile.isEmpty)
        ? null
        : rawFile;
    return CrashStackFrameRef(
      rawLine: line.trim(),
      className: outerClass,
      methodName: method,
      fileName: cleanFile,
      lineNumber: lineNum,
    );
  }

  static List<CrashStackFrameRef> extractTopFrames(
    Iterable<String> lines, {
    int maxFrames = 12,
  }) {
    final appFrames = <CrashStackFrameRef>[];
    final frameworkFrames = <CrashStackFrameRef>[];
    final seen = <String>{};
    for (final line in lines) {
      final frame = parse(line);
      if (frame == null) continue;
      final key = '${frame.className}|${frame.fileName}|${frame.lineNumber}';
      if (!seen.add(key)) continue;
      if (frame.isLikelyFrameworkFrame) {
        frameworkFrames.add(frame);
      } else {
        appFrames.add(frame);
      }
    }
    final merged = <CrashStackFrameRef>[...appFrames, ...frameworkFrames];
    return List<CrashStackFrameRef>.unmodifiable(
      merged.length > maxFrames ? merged.sublist(0, maxFrames) : merged,
    );
  }
}

/// Standard response returned for `fScrcpy -> IDE` RPC calls (`ide.openSymbol`,
/// `ide.attachDebugger`, etc.).
class IdeRpcActionResult {
  const IdeRpcActionResult({
    required this.ok,
    this.message,
    this.projectName,
    this.filePath,
    this.lineNumber,
    this.data,
  });

  final bool ok;
  final String? message;
  final String? projectName;
  final String? filePath;
  final int? lineNumber;
  final Map<String, dynamic>? data;
}
