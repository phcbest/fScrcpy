/// Lifecycle stage of the in-app install-free updater.
enum AppUpdateStage {
  idle,
  checking,
  available,
  upToDate,
  downloading,
  verifying,
  staging,
  readyToApply,
  applying,
  failed,
  cancelled,
}

/// Strategy used to apply a verified downloaded update package.
enum AppUpdateApplyMode {
  /// Extracts and atomically swaps files in-place via a detached helper script,
  /// preserving `portable.flag` and `portable_data/` with zero installer wizard.
  inPlaceReplace,

  /// Read-only Windows directory fallback (e.g. `Program Files`): launches
  /// Inno Setup installer silently (`/VERYSILENT`).
  windowsSilentInstaller,

  /// Read-only non-Windows directory fallback (e.g. Linux `/opt/fscrcpy` `.deb`):
  /// verifies download and directs user to run one-step package install.
  manualPackage,
}

/// Downloadable asset belonging to a GitHub Release.
class AppUpdateAsset {
  const AppUpdateAsset({
    required this.name,
    required this.downloadUrl,
    required this.applyMode,
    this.sizeBytes,
  });

  final String name;
  final String downloadUrl;
  final AppUpdateApplyMode applyMode;
  final int? sizeBytes;
}

/// Resolved metadata for a publishable `fScrcpy` application release.
class AppReleaseInfo {
  const AppReleaseInfo({
    required this.version,
    required this.tagName,
    required this.isPrerelease,
    required this.releaseNotes,
    required this.htmlUrl,
    required this.primaryAsset,
    this.fallbackInstallerAsset,
    this.sha256SumsUrl,
    this.publishedAt,
  });

  final String version;
  final String tagName;
  final bool isPrerelease;
  final String releaseNotes;
  final String htmlUrl;
  final AppUpdateAsset primaryAsset;
  final AppUpdateAsset? fallbackInstallerAsset;
  final String? sha256SumsUrl;
  final DateTime? publishedAt;
}

/// Verified and extracted (or downloaded) update ready to be applied on restart.
class StagedAppUpdate {
  const StagedAppUpdate({
    required this.release,
    required this.applyMode,
    required this.workDir,
    required this.installDir,
    required this.executablePath,
    required this.sha256Hash,
    this.stagedPayloadDir,
    this.downloadedFilePath,
  });

  final AppReleaseInfo release;
  final AppUpdateApplyMode applyMode;
  final String workDir;
  final String installDir;
  final String executablePath;
  final String sha256Hash;
  final String? stagedPayloadDir;
  final String? downloadedFilePath;
}

/// Progress snapshot emitted during check, download, verify, and staging steps.
class AppUpdateProgress {
  const AppUpdateProgress({
    required this.stage,
    required this.message,
    this.receivedBytes = 0,
    this.totalBytes = 0,
  });

  final AppUpdateStage stage;
  final String message;
  final int receivedBytes;
  final int totalBytes;

  double? get fraction {
    if (totalBytes <= 0) return null;
    final ratio = receivedBytes / totalBytes;
    return ratio.clamp(0.0, 1.0);
  }
}

/// Cooperative cancellation token for in-flight application update downloads.
class AppUpdateCancelToken {
  bool _cancelled = false;

  bool get isCancelled => _cancelled;

  void cancel() {
    _cancelled = true;
  }
}

class AppUpdateException implements Exception {
  const AppUpdateException(this.message);

  final String message;

  @override
  String toString() => message;
}
