/// Where a resolved executable was discovered from (priority high -> low).
enum BinarySource {
  custom,
  managed,
  bundled,
  systemPath,
  missing;

  String get label => switch (this) {
        BinarySource.custom => '自定义路径',
        BinarySource.managed => '应用数据目录',
        BinarySource.bundled => '应用内置目录',
        BinarySource.systemPath => '系统 PATH',
        BinarySource.missing => '未配置',
      };
}

/// Capability matrix inferred from the detected scrcpy binary version.
class ScrcpyCapability {
  const ScrcpyCapability({
    required this.major,
    required this.minor,
    required this.patch,
    required this.rawVersion,
  });

  const ScrcpyCapability.unknown()
      : major = 0,
        minor = 0,
        patch = 0,
        rawVersion = '';

  final int major;
  final int minor;
  final int patch;
  final String rawVersion;

  bool get isKnown => major > 0;
  bool get supportsAudio => _atLeast(2, 0);
  bool get supportsNoPlayback => _atLeast(2, 1);
  bool get supportsCamera => _atLeast(2, 2);
  bool get supportsMouseBind => _atLeast(2, 4);
  bool get supportsNoWindow => _atLeast(2, 4);
  bool get supportsNewDisplay => _atLeast(3, 0);
  bool get supportsStartApp => _atLeast(3, 0);
  bool get supportsGamepad => _atLeast(3, 0);

  String get displayVersion => isKnown ? '$major.$minor.$patch' : 'Unknown';

  bool _atLeast(int reqMajor, int reqMinor) {
    if (major != reqMajor) return major > reqMajor;
    return minor >= reqMinor;
  }

  static ScrcpyCapability parse(String output) {
    final match =
        RegExp(r'scrcpy\s+(\d+)\.(\d+)(?:\.(\d+))?').firstMatch(output);
    if (match == null) {
      return const ScrcpyCapability.unknown();
    }
    return ScrcpyCapability(
      major: int.tryParse(match.group(1) ?? '') ?? 0,
      minor: int.tryParse(match.group(2) ?? '') ?? 0,
      patch: int.tryParse(match.group(3) ?? '') ?? 0,
      rawVersion: match.group(0) ?? '',
    );
  }
}

/// Metadata describing a resolved external executable such as adb or scrcpy.
class BinaryInfo {
  const BinaryInfo({
    required this.name,
    required this.path,
    required this.version,
    required this.rawOutput,
    required this.source,
    this.error,
  });

  const BinaryInfo.missing({
    required this.name,
    this.source = BinarySource.missing,
    this.error,
  })  : path = null,
        version = null,
        rawOutput = '';

  final String name;
  final String? path;
  final String? version;
  final String rawOutput;
  final BinarySource source;
  final String? error;

  bool get isCustomPath => source == BinarySource.custom;
  bool get isAvailable => path != null && path!.isNotEmpty && error == null;
}

/// Aggregated environment check result for required desktop binaries.
class EnvironmentStatus {
  const EnvironmentStatus({
    required this.adb,
    required this.scrcpy,
    required this.scrcpyCapability,
    required this.checkedAt,
  });

  final BinaryInfo adb;
  final BinaryInfo scrcpy;
  final ScrcpyCapability scrcpyCapability;
  final DateTime checkedAt;
}
