/// Stage of an online or offline scrcpy runtime installation.
enum RuntimeUpdateStage {
  idle,
  checking,
  downloading,
  verifying,
  extracting,
  validating,
  switching,
  completed,
  failed,
  cancelled,
}

/// Progress snapshot emitted while downloading or installing a runtime bundle.
class RuntimeUpdateProgress {
  const RuntimeUpdateProgress({
    required this.stage,
    required this.message,
    this.receivedBytes = 0,
    this.totalBytes = 0,
  });

  final RuntimeUpdateStage stage;
  final String message;
  final int receivedBytes;
  final int totalBytes;

  double? get fraction {
    if (totalBytes <= 0) return null;
    return (receivedBytes / totalBytes).clamp(0.0, 1.0);
  }
}

/// Cooperative cancellation token for runtime download/install tasks.
class RuntimeCancelToken {
  bool _cancelled = false;

  bool get isCancelled => _cancelled;

  void cancel() {
    _cancelled = true;
  }
}

/// Remote scrcpy release metadata fetched from GitHub Releases or custom manifest.
class RuntimeReleaseInfo {
  const RuntimeReleaseInfo({
    required this.version,
    required this.tagName,
    required this.assetName,
    required this.downloadUrl,
    this.sha256SumsUrl,
    this.expectedSha256,
    this.sizeBytes,
    this.publishedAt,
    this.releaseNotes,
  });

  final String version;
  final String tagName;
  final String assetName;
  final String downloadUrl;
  final String? sha256SumsUrl;
  final String? expectedSha256;
  final int? sizeBytes;
  final DateTime? publishedAt;
  final String? releaseNotes;
}

/// Metadata for a locally installed isolated scrcpy runtime version.
class InstalledRuntimeVersion {
  const InstalledRuntimeVersion({
    required this.version,
    required this.directoryName,
    required this.installedAt,
    this.sha256,
    this.origin = 'online',
  });

  final String version;
  final String directoryName;
  final DateTime installedAt;
  final String? sha256;
  final String origin;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'version': version,
        'directoryName': directoryName,
        'installedAt': installedAt.toIso8601String(),
        'sha256': sha256,
        'origin': origin,
      };

  factory InstalledRuntimeVersion.fromJson(Map<String, dynamic> json) {
    return InstalledRuntimeVersion(
      version: json['version']?.toString() ?? 'unknown',
      directoryName: json['directoryName']?.toString() ?? '',
      installedAt: DateTime.tryParse(json['installedAt']?.toString() ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
      sha256: json['sha256']?.toString(),
      origin: json['origin']?.toString() ?? 'online',
    );
  }
}

/// Snapshot of locally available managed and bundled scrcpy runtimes.
class RuntimeInventory {
  const RuntimeInventory({
    required this.rootDir,
    required this.activeVersion,
    required this.installedVersions,
    this.bundledDir,
  });

  final String rootDir;
  final String? activeVersion;
  final List<InstalledRuntimeVersion> installedVersions;
  final String? bundledDir;

  bool get hasBundledRuntime => bundledDir != null && bundledDir!.isNotEmpty;
}

/// Exception thrown by [RuntimeManager] on network, integrity, or validation failure.
class RuntimeUpdateException implements Exception {
  const RuntimeUpdateException(this.message, [this.cause]);

  final String message;
  final Object? cause;

  @override
  String toString() => cause == null ? message : '$message ($cause)';
}
