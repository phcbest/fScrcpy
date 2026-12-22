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
  bool get supportsUhidKeyboard => _atLeast(2, 4);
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
    this.protocolVersion,
    this.packageVersion,
    this.error,
  });

  const BinaryInfo.missing({
    required this.name,
    this.source = BinarySource.missing,
    this.error,
  })  : path = null,
        version = null,
        rawOutput = '',
        protocolVersion = null,
        packageVersion = null;

  final String name;
  final String? path;
  final String? version;
  final String rawOutput;
  final BinarySource source;

  /// Numeric ADB protocol version (e.g. `41` from `1.0.41`).
  final int? protocolVersion;

  /// Platform-tools package version (e.g. `35.0.2-12147458`).
  final String? packageVersion;

  final String? error;

  bool get isCustomPath => source == BinarySource.custom;
  bool get isAvailable => path != null && path!.isNotEmpty && error == null;

  /// Concise platform-tools revision without build suffix (e.g. `35.0.2`).
  String? get shortPackageVersion {
    final pkg = packageVersion?.trim();
    if (pkg == null || pkg.isEmpty) return null;
    final dash = pkg.indexOf('-');
    return dash > 0 ? pkg.substring(0, dash) : pkg;
  }
}

/// Relationship between fScrcpy's active `adb` and the locally installed
/// Android Studio / Android SDK `platform-tools/adb`.
enum AdbAlignmentStatus {
  /// Active adb already points to the same executable as Android Studio's SDK.
  aligned,

  /// Different executable paths, but both protocol and package versions match.
  sameVersionDifferentPath,

  /// Numeric ADB protocol version differs (e.g. 40 vs 41) — guaranteed to kill
  /// and restart the shared ADB server, disrupting Android Studio debugging.
  protocolConflict,

  /// Same protocol version (e.g. 41) but different platform-tools package
  /// revision (e.g. 34.0.4 vs 37.0.1) — aligning avoids subtle incompatibilities.
  revisionMismatch,

  /// No Android Studio / Android SDK adb installation was detected locally.
  sdkNotFound,
}

/// Diagnostic comparison between fScrcpy's active ADB and Android Studio's SDK ADB.
class AdbAlignmentReport {
  const AdbAlignmentReport({
    required this.status,
    required this.activeAdb,
    this.studioAdb,
    this.discoverySource,
  });

  const AdbAlignmentReport.sdkNotFound(this.activeAdb)
      : status = AdbAlignmentStatus.sdkNotFound,
        studioAdb = null,
        discoverySource = null;

  final AdbAlignmentStatus status;
  final BinaryInfo activeAdb;
  final BinaryInfo? studioAdb;

  /// Human-readable hint of where the SDK adb was found (e.g. `ANDROID_HOME`,
  /// `Android Studio config`, `Default SDK`).
  final String? discoverySource;

  bool get hasStudioSdk => studioAdb != null && studioAdb!.isAvailable;
  bool get isAligned => status == AdbAlignmentStatus.aligned;
  bool get isProtocolConflict => status == AdbAlignmentStatus.protocolConflict;
  bool get hasConflictOrMismatch =>
      status == AdbAlignmentStatus.protocolConflict ||
      status == AdbAlignmentStatus.revisionMismatch;
  bool get canOneClickAlign => hasStudioSdk && !isAligned;
}

/// Aggregated environment check result for required desktop binaries.
class EnvironmentStatus {
  const EnvironmentStatus({
    required this.adb,
    required this.scrcpy,
    required this.scrcpyCapability,
    required this.checkedAt,
    this.adbAlignment,
  });

  final BinaryInfo adb;
  final BinaryInfo scrcpy;
  final ScrcpyCapability scrcpyCapability;
  final DateTime checkedAt;
  final AdbAlignmentReport? adbAlignment;
}
