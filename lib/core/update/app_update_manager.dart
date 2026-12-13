import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:archive/archive_io.dart';
import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;

import '../app_version.dart';
import '../binary/runtime_manager.dart';
import '../network/system_proxy_http_client.dart';
import 'app_update_models.dart';

/// Top-level helper so the closure passed to [Isolate.run] captures ONLY two
/// sendable [String] paths and never drags an enclosing method's lexical
/// context (e.g. `onProgress` -> `Notifier` -> `Timer`) across isolates.
Future<void> _extractArchiveInIsolate(String srcPath, String dstPath) {
  return Isolate.run<void>(() => extractFileToDisk(srcPath, dstPath));
}

/// Install-free in-place application updater for `fScrcpy`.
///
/// Flow:
/// 1. Queries GitHub Releases (respecting stable vs prerelease channel & mirror).
/// 2. Matches the platform/architecture portable archive + `SHA256SUMS.txt`.
/// 3. Streams download with progress/cancel, verifies SHA-256, and stages in an
///    isolated temp folder (stripping `portable.flag` so user mode is preserved).
/// 4. Launches a detached micro handoff script that waits for the current PID
///    to exit, backs up existing files, atomically swaps in the new build (with
///    automatic rollback on failure), and relaunches the updated application.
class AppUpdateManager {
  const AppUpdateManager({
    this.releasesApiUrl = defaultReleasesApiUrl,
    this.currentVersion = AppVersion.name,
    this.platformKeyOverride,
    this.executablePathOverride,
    this.tempRootProvider,
  });

  static const String defaultReleasesApiUrl =
      'https://api.github.com/repos/phcbest/fScrcpy/releases?per_page=20';

  final String releasesApiUrl;
  final String currentVersion;
  final String? platformKeyOverride;
  final String? executablePathOverride;
  final Future<Directory> Function()? tempRootProvider;

  /// Resolves the canonical `os_arch` key for release asset matching
  /// (e.g. `windows_x64`, `windows_arm64`, `macos_arm64`, `macos_x64`, `linux_x64`).
  String currentPlatformKey() {
    if (platformKeyOverride != null && platformKeyOverride!.isNotEmpty) {
      return platformKeyOverride!;
    }
    final verLower = Platform.version.toLowerCase();
    final isArm64 = verLower.contains('arm64') ||
        verLower.contains('aarch64') ||
        (Platform.isWindows &&
            (Platform.environment['PROCESSOR_ARCHITECTURE'] ?? '')
                .toUpperCase()
                .contains('ARM64'));
    final arch = isArm64 ? 'arm64' : 'x64';
    if (Platform.isWindows) return 'windows_$arch';
    if (Platform.isMacOS) return 'macos_$arch';
    return 'linux_$arch';
  }

  /// Resolves the root directory that would be swapped during in-place update.
  ///
  /// - Windows / Linux: directory containing the `fscrcpy` binary
  /// - macOS: enclosing `*.app` bundle path (or exe parent in dev runs)
  String resolveInstallTargetPath() {
    final exePath = executablePathOverride ?? Platform.resolvedExecutable;
    if (Platform.isMacOS) {
      var cur = File(exePath).parent;
      for (var i = 0; i < 6; i++) {
        if (cur.path.toLowerCase().endsWith('.app')) {
          return cur.path;
        }
        final parent = cur.parent;
        if (parent.path == cur.path) break;
        cur = parent;
      }
    }
    return File(exePath).parent.path;
  }

  /// Checks whether the current installation directory supports zero-UAC
  /// in-place file replacement (true for Portable Mode and per-user installs).
  Future<bool> canApplyInPlaceUpdate() async {
    final target = resolveInstallTargetPath();
    final probeDir = Platform.isMacOS && target.toLowerCase().endsWith('.app')
        ? Directory(target).parent
        : Directory(target);
    if (!await probeDir.exists()) return false;

    final probe = File(
      p.join(
        probeDir.path,
        '.fscrcpy_update_probe_${DateTime.now().microsecondsSinceEpoch}',
      ),
    );
    try {
      await probe.writeAsString('', flush: true);
      await probe.delete();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Full SemVer 2.0 comparison (`1.0.0-alpha.1 < 1.0.0-beta.2 < 1.0.0-rc.1 < 1.0.0`).
  static int compareSemVer(String a, String b) {
    final pa = _ParsedSemVer.parse(a);
    final pb = _ParsedSemVer.parse(b);

    if (pa.major != pb.major) return pa.major.compareTo(pb.major);
    if (pa.minor != pb.minor) return pa.minor.compareTo(pb.minor);
    if (pa.patch != pb.patch) return pa.patch.compareTo(pb.patch);

    final aPre = pa.prerelease;
    final bPre = pb.prerelease;
    if (aPre.isEmpty && bPre.isEmpty) return 0;
    if (aPre.isEmpty) return 1; // Stable > prerelease
    if (bPre.isEmpty) return -1;

    final maxLen = aPre.length > bPre.length ? aPre.length : bPre.length;
    for (var i = 0; i < maxLen; i++) {
      if (i >= aPre.length) return -1;
      if (i >= bPre.length) return 1;
      final idA = aPre[i];
      final idB = bPre[i];
      final numA = int.tryParse(idA);
      final numB = int.tryParse(idB);
      if (numA != null && numB != null) {
        if (numA != numB) return numA.compareTo(numB);
      } else if (numA != null) {
        return -1; // Numeric identifiers have lower precedence than non-numeric
      } else if (numB != null) {
        return 1;
      } else {
        final cmp = idA.compareTo(idB);
        if (cmp != 0) return cmp;
      }
    }
    return 0;
  }

  /// Returns `true` when [candidateVersion] is strictly newer than [currentVersion].
  bool isNewerVersion(String candidateVersion) {
    return compareSemVer(candidateVersion, currentVersion) > 0;
  }

  /// Queries GitHub Releases and selects the newest matching release for this OS/arch.
  Future<AppReleaseInfo?> checkLatestRelease({
    bool includePrerelease = false,
    String? mirrorPrefix,
  }) async {
    final raw = await _getString(releasesApiUrl);
    final decoded = jsonDecode(raw);
    final list = <Map<String, dynamic>>[];
    if (decoded is List) {
      for (final item in decoded) {
        if (item is Map<String, dynamic>) {
          list.add(item);
        }
      }
    } else if (decoded is Map<String, dynamic>) {
      list.add(decoded);
    }

    final platformKey = currentPlatformKey();
    AppReleaseInfo? best;

    for (final rel in list) {
      if (rel['draft'] == true) continue;
      final isPre = rel['prerelease'] == true;
      if (isPre && !includePrerelease) continue;

      final tagName = rel['tag_name']?.toString().trim() ?? '';
      if (tagName.isEmpty) continue;
      final version = tagName.replaceFirst(RegExp(r'^v'), '').trim();
      final assetsRaw = rel['assets'];
      if (assetsRaw is! List) continue;

      final matched = _matchAssetsForPlatform(assetsRaw, platformKey);
      if (matched.primary == null) continue;

      final candidate = AppReleaseInfo(
        version: version,
        tagName: tagName,
        isPrerelease: isPre,
        releaseNotes: rel['body']?.toString().trim() ?? '',
        htmlUrl: rel['html_url']?.toString().trim() ??
            'https://github.com/phcbest/fScrcpy/releases/tag/$tagName',
        primaryAsset: matched.primary!,
        fallbackInstallerAsset: matched.fallback,
        sha256SumsUrl: matched.sha256SumsUrl,
        publishedAt: DateTime.tryParse(rel['published_at']?.toString() ?? ''),
      );

      if (best == null || compareSemVer(candidate.version, best.version) > 0) {
        best = candidate;
      }
    }

    return best;
  }

  /// Downloads, verifies SHA-256, and stages [release] without modifying the
  /// running application until [launchStagedUpdate] is called.
  Future<StagedAppUpdate> downloadAndStageUpdate(
    AppReleaseInfo release, {
    String? mirrorPrefix,
    void Function(AppUpdateProgress progress)? onProgress,
    AppUpdateCancelToken? cancelToken,
  }) async {
    void emit(
      AppUpdateStage stage,
      String message, {
      int received = 0,
      int total = 0,
    }) {
      onProgress?.call(
        AppUpdateProgress(
          stage: stage,
          message: message,
          receivedBytes: received,
          totalBytes: total,
        ),
      );
    }

    final writable = await canApplyInPlaceUpdate();
    final AppUpdateAsset targetAsset;
    if (writable) {
      targetAsset = release.primaryAsset;
    } else if (release.fallbackInstallerAsset != null) {
      targetAsset = release.fallbackInstallerAsset!;
    } else {
      targetAsset = AppUpdateAsset(
        name: release.primaryAsset.name,
        downloadUrl: release.primaryAsset.downloadUrl,
        applyMode: AppUpdateApplyMode.manualPackage,
        sizeBytes: release.primaryAsset.sizeBytes,
      );
    }

    final workBase = tempRootProvider != null
        ? await tempRootProvider!()
        : Directory.systemTemp;
    final workDir = Directory(
      p.join(
        workBase.path,
        'fscrcpy_update_${release.version.replaceAll(RegExp(r'[^0-9A-Za-z._-]'), '_')}_${DateTime.now().millisecondsSinceEpoch}',
      ),
    );
    await workDir.create(recursive: true);

    final archivePath = p.join(workDir.path, targetAsset.name);
    final partFile = File('$archivePath.part');
    final archiveFile = File(archivePath);

    try {
      final downloadUrl =
          _applyMirrorPrefix(targetAsset.downloadUrl, mirrorPrefix);
      emit(
        AppUpdateStage.downloading,
        'Downloading ${targetAsset.name}...',
        received: 0,
        total: targetAsset.sizeBytes ?? 0,
      );

      await _downloadFile(
        url: downloadUrl,
        destination: partFile,
        cancelToken: cancelToken,
        onProgress: (rx, total) {
          emit(
            AppUpdateStage.downloading,
            'Downloading ${targetAsset.name}...',
            received: rx,
            total: total > 0 ? total : (targetAsset.sizeBytes ?? 0),
          );
        },
      );

      if (cancelToken?.isCancelled ?? false) {
        throw const AppUpdateException('Update download cancelled.');
      }
      await partFile.rename(archiveFile.path);

      // Verify SHA-256 against Release SHA256SUMS.txt
      emit(AppUpdateStage.verifying, 'Verifying SHA-256 integrity...');
      final actualHash = await _computeFileSha256(archiveFile);
      String? expectedHash;
      if (release.sha256SumsUrl != null && release.sha256SumsUrl!.isNotEmpty) {
        final sumsUrl =
            _applyMirrorPrefix(release.sha256SumsUrl!, mirrorPrefix);
        final sumsBody = await _getString(sumsUrl);
        expectedHash =
            RuntimeManager.parseSha256ForAsset(sumsBody, targetAsset.name);
      }

      if (expectedHash == null || expectedHash.isEmpty) {
        throw AppUpdateException(
          'SHA256SUMS.txt does not contain an entry for ${targetAsset.name}.',
        );
      }
      if (actualHash != expectedHash) {
        throw AppUpdateException(
          'SHA-256 mismatch for ${targetAsset.name}: expected $expectedHash, got $actualHash',
        );
      }

      final installDir = resolveInstallTargetPath();
      final exePath = executablePathOverride ?? Platform.resolvedExecutable;

      // Non-in-place fallback (Windows silent setup.exe or Linux .deb) or macOS .dmg
      if (targetAsset.applyMode != AppUpdateApplyMode.inPlaceReplace ||
          targetAsset.name.toLowerCase().endsWith('.dmg')) {
        emit(
          AppUpdateStage.readyToApply,
          'Update v${release.version} verified and ready.',
        );
        return StagedAppUpdate(
          release: release,
          applyMode: targetAsset.applyMode,
          workDir: workDir.path,
          installDir: installDir,
          executablePath: exePath,
          sha256Hash: actualHash,
          downloadedFilePath: archiveFile.path,
        );
      }

      // Extract Windows ZIP / Linux TAR.GZ in background isolate
      emit(AppUpdateStage.staging, 'Extracting update package...');
      final extractDir = Directory(p.join(workDir.path, 'extracted'));
      await extractDir.create(recursive: true);

      await _extractArchiveInIsolate(archiveFile.path, extractDir.path);

      final exeName = Platform.isWindows ? 'fscrcpy.exe' : 'fscrcpy';
      final extractedExe = await _findFileRecursively(extractDir, exeName);
      if (extractedExe == null) {
        throw AppUpdateException(
          'Invalid update archive: $exeName not found after extraction.',
        );
      }
      final payloadDir = extractedExe.parent;
      final dataDir = Directory(p.join(payloadDir.path, 'data'));
      if (!await dataDir.exists()) {
        throw const AppUpdateException(
          'Invalid update archive: Flutter data directory is missing.',
        );
      }

      // Strip portable.flag from staged payload so we NEVER alter whether the
      // user's existing installation is Portable Mode or Standard Installed Mode.
      final stagedFlag = File(p.join(payloadDir.path, 'portable.flag'));
      if (await stagedFlag.exists()) {
        await stagedFlag.delete();
      }

      emit(
        AppUpdateStage.readyToApply,
        'Update v${release.version} staged and ready to restart.',
      );
      return StagedAppUpdate(
        release: release,
        applyMode: AppUpdateApplyMode.inPlaceReplace,
        workDir: workDir.path,
        installDir: installDir,
        executablePath: exePath,
        sha256Hash: actualHash,
        stagedPayloadDir: payloadDir.path,
        downloadedFilePath: archiveFile.path,
      );
    } catch (e) {
      if (await partFile.exists()) {
        try {
          await partFile.delete();
        } catch (_) {}
      }
      if (cancelToken?.isCancelled ?? false) {
        try {
          if (await workDir.exists()) {
            await workDir.delete(recursive: true);
          }
        } catch (_) {}
      }
      rethrow;
    }
  }

  /// Launches the detached OS-specific updater handoff process.
  ///
  /// The caller must exit the application immediately after this returns `true`
  /// so file locks are released for in-place replacement.
  Future<bool> launchStagedUpdate(StagedAppUpdate staged) async {
    if (staged.applyMode == AppUpdateApplyMode.manualPackage) {
      return false;
    }

    if (staged.applyMode == AppUpdateApplyMode.windowsSilentInstaller) {
      final setupExe = staged.downloadedFilePath;
      if (setupExe == null || !await File(setupExe).exists()) {
        throw const AppUpdateException('Downloaded installer file is missing.');
      }
      await Process.start(
        setupExe,
        const [
          '/VERYSILENT',
          '/SUPPRESSMSGBOXES',
          '/CLOSEAPPLICATIONS',
          '/NORESTART',
        ],
        mode: ProcessStartMode.detached,
      );
      return true;
    }

    if (Platform.isWindows) {
      await _launchWindowsInPlaceHandoff(staged);
      return true;
    }
    if (Platform.isMacOS) {
      if (!staged.installDir.toLowerCase().endsWith('.app')) {
        throw const AppUpdateException(
          'In-place macOS update requires running from a packaged fScrcpy.app bundle.',
        );
      }
      await _launchMacOsDmgHandoff(staged);
      return true;
    }
    await _launchLinuxInPlaceHandoff(staged);
    return true;
  }

  /// Generates the Windows PowerShell in-place atomic swap + rollback script.
  ///
  /// Reads parameters from UTF-8 `update_params.json` in the same folder so
  /// paths containing spaces or CJK characters never suffer CLI encoding issues.
  static String buildWindowsHandoffScript() {
    return r'''
$ErrorActionPreference = "Stop"

$logPath = Join-Path ([System.IO.Path]::GetTempPath()) "fscrcpy_last_update.log"
function Write-UpdateLog([string]$msg) {
  try {
    $ts = (Get-Date).ToString("yyyy-MM-dd HH:mm:ss.fff")
    "[$ts] $msg" | Out-File -FilePath $logPath -Append -Encoding utf8
  } catch {}
}

"=== fScrcpy In-Place Update Handoff ===" | Out-File -FilePath $logPath -Encoding utf8

$paramsFile = Join-Path $PSScriptRoot "update_params.json"
$cfg = [System.IO.File]::ReadAllText($paramsFile, [System.Text.Encoding]::UTF8) | ConvertFrom-Json

$OldPid = [int]$cfg.oldPid
$InstallDir = [string]$cfg.installDir
$PayloadDir = [string]$cfg.payloadDir
$WorkDir = [string]$cfg.workDir
$ExeName = [string]$cfg.exeName

Write-UpdateLog "OldPid=$OldPid InstallDir=$InstallDir PayloadDir=$PayloadDir ExeName=$ExeName"

# 1. Wait up to 30 seconds for the running app process to release all DLL/EXE locks.
for ($i = 0; $i -lt 120; $i++) {
  if (-not (Get-Process -Id $OldPid -ErrorAction SilentlyContinue)) { break }
  Start-Sleep -Milliseconds 250
}
Start-Sleep -Milliseconds 450
Write-UpdateLog "Old process exited; starting atomic swap."

$backupDir = Join-Path $InstallDir ".update_backup"
$preserve = @("portable.flag", "portable_data", ".update_backup")

if (Test-Path $backupDir) {
  Remove-Item -Path $backupDir -Recurse -Force -ErrorAction SilentlyContinue
}
New-Item -ItemType Directory -Path $backupDir -Force | Out-Null

$swapped = $false
try {
  # 2. Move current install files aside into .update_backup (preserving user portable data).
  Get-ChildItem -Path $InstallDir -Force | ForEach-Object {
    if ($preserve -contains $_.Name.ToLowerInvariant()) { return }
    Move-Item -Path $_.FullName -Destination (Join-Path $backupDir $_.Name) -Force
  }

  # 3. Copy staged new version into InstallDir.
  Get-ChildItem -Path $PayloadDir -Force | ForEach-Object {
    if ($_.Name.ToLowerInvariant() -eq "portable.flag") { return }
    Copy-Item -Path $_.FullName -Destination (Join-Path $InstallDir $_.Name) -Recurse -Force
  }

  $newExe = Join-Path $InstallDir $ExeName
  if (-not (Test-Path $newExe)) {
    throw "Updated executable missing after copy: $newExe"
  }
  $swapped = $true
  Write-UpdateLog "Swap succeeded."
} catch {
  Write-UpdateLog "Swap failed: $($_.Exception.Message). Rolling back..."
  # Automatic rollback on any failure so installation is never left broken.
  Get-ChildItem -Path $InstallDir -Force | ForEach-Object {
    if ($preserve -contains $_.Name.ToLowerInvariant()) { return }
    Remove-Item -Path $_.FullName -Recurse -Force -ErrorAction SilentlyContinue
  }
  if (Test-Path $backupDir) {
    Get-ChildItem -Path $backupDir -Force | ForEach-Object {
      Move-Item -Path $_.FullName -Destination (Join-Path $InstallDir $_.Name) -Force -ErrorAction SilentlyContinue
    }
    Remove-Item -Path $backupDir -Recurse -Force -ErrorAction SilentlyContinue
  }
  Write-UpdateLog "Rollback completed."
}

if ($swapped -and (Test-Path $backupDir)) {
  Remove-Item -Path $backupDir -Recurse -Force -ErrorAction SilentlyContinue
}

$launchExe = Join-Path $InstallDir $ExeName
if (Test-Path $launchExe) {
  Write-UpdateLog "Launching $launchExe"
  Start-Process -FilePath $launchExe -WorkingDirectory $InstallDir
}

Start-Sleep -Seconds 2
Remove-Item -Path $WorkDir -Recurse -Force -ErrorAction SilentlyContinue
Write-UpdateLog "Cleanup done."
''';
  }

  Future<void> _launchWindowsInPlaceHandoff(StagedAppUpdate staged) async {
    final payloadDir = staged.stagedPayloadDir;
    if (payloadDir == null) {
      throw const AppUpdateException('Staged payload directory is missing.');
    }

    // Write UTF-8 JSON parameters next to the script so spaces / CJK paths
    // are read losslessly regardless of Windows ANSI codepage.
    final paramsFile = File(p.join(staged.workDir, 'update_params.json'));
    await paramsFile.writeAsString(
      jsonEncode(<String, Object>{
        'oldPid': pid,
        'installDir': staged.installDir,
        'payloadDir': payloadDir,
        'workDir': staged.workDir,
        'exeName': p.basename(staged.executablePath),
      }),
      flush: true,
    );

    // Write PowerShell script with UTF-8 BOM for PowerShell 5.1 compatibility.
    final scriptFile = File(p.join(staged.workDir, 'apply_update.ps1'));
    await scriptFile.writeAsString(
      '\uFEFF${buildWindowsHandoffScript()}',
      flush: true,
    );

    // IMPORTANT: On Windows, Dart `Process.start('powershell.exe', ...,
    // mode: ProcessStartMode.detached)` passes DETACHED_PROCESS without a
    // valid console, causing PowerShell 5.1 to abort silently before running
    // `-File`. Launching through `wscript.exe` (a GUI subsystem host) with a
    // UTF-16LE BOM script creates a clean hidden console (`0`) for PowerShell
    // with zero window flash and full Unicode path support.
    final escapedPs = scriptFile.path.replaceAll('"', '""');
    final vbsContent =
        'CreateObject("WScript.Shell").Run "powershell.exe -NoProfile '
        '-NonInteractive -ExecutionPolicy Bypass -WindowStyle Hidden '
        '-File ""$escapedPs""", 0, False\r\n';
    final vbsBytes = <int>[0xFF, 0xFE];
    for (final unit in vbsContent.codeUnits) {
      vbsBytes.add(unit & 0xFF);
      vbsBytes.add((unit >> 8) & 0xFF);
    }
    final vbsFile = File(p.join(staged.workDir, 'launch_update.vbs'));
    await vbsFile.writeAsBytes(vbsBytes, flush: true);

    await Process.start(
      'wscript.exe',
      ['//B', '//Nologo', vbsFile.path],
      workingDirectory: staged.workDir,
      mode: ProcessStartMode.detached,
    );
  }

  Future<void> _launchLinuxInPlaceHandoff(StagedAppUpdate staged) async {
    final payloadDir = staged.stagedPayloadDir;
    if (payloadDir == null) {
      throw const AppUpdateException('Staged payload directory is missing.');
    }
    final scriptFile = File(p.join(staged.workDir, 'apply_update.sh'));
    await scriptFile.writeAsString(r'''#!/usr/bin/env sh
set -eu
OLD_PID="$1"
INSTALL_DIR="$2"
PAYLOAD_DIR="$3"
WORK_DIR="$4"
EXE_NAME="$5"

i=0
while [ "$i" -lt 120 ]; do
  if ! kill -0 "$OLD_PID" 2>/dev/null; then break; fi
  sleep 0.25
  i=$((i + 1))
done
sleep 0.3

BACKUP_DIR="$INSTALL_DIR/.update_backup"
rm -rf "$BACKUP_DIR"
mkdir -p "$BACKUP_DIR"

rollback() {
  for item in "$INSTALL_DIR"/* "$INSTALL_DIR"/.[!.]*; do
    [ -e "$item" ] || continue
    base="$(basename "$item")"
    case "$base" in
      portable.flag|portable_data|.update_backup) continue ;;
    esac
    rm -rf "$item"
  done
  for item in "$BACKUP_DIR"/* "$BACKUP_DIR"/.[!.]*; do
    [ -e "$item" ] || continue
    mv "$item" "$INSTALL_DIR/" || true
  done
}

if (
  for item in "$INSTALL_DIR"/* "$INSTALL_DIR"/.[!.]*; do
    [ -e "$item" ] || continue
    base="$(basename "$item")"
    case "$base" in
      portable.flag|portable_data|.update_backup) continue ;;
    esac
    mv "$item" "$BACKUP_DIR/"
  done
  for item in "$PAYLOAD_DIR"/* "$PAYLOAD_DIR"/.[!.]*; do
    [ -e "$item" ] || continue
    base="$(basename "$item")"
    [ "$base" = "portable.flag" ] && continue
    cp -a "$item" "$INSTALL_DIR/"
  done
  chmod +x "$INSTALL_DIR/$EXE_NAME"
  [ -f "$INSTALL_DIR/runtime/scrcpy/scrcpy" ] && chmod +x "$INSTALL_DIR/runtime/scrcpy/scrcpy"
  [ -f "$INSTALL_DIR/runtime/scrcpy/adb" ] && chmod +x "$INSTALL_DIR/runtime/scrcpy/adb"
); then
  rm -rf "$BACKUP_DIR"
else
  rollback
fi

if [ -x "$INSTALL_DIR/$EXE_NAME" ]; then
  nohup "$INSTALL_DIR/$EXE_NAME" >/dev/null 2>&1 &
fi
sleep 2
rm -rf "$WORK_DIR"
''', flush: true);
    await Process.run('chmod', ['+x', scriptFile.path]);

    await Process.start(
      '/bin/sh',
      [
        scriptFile.path,
        '$pid',
        staged.installDir,
        payloadDir,
        staged.workDir,
        p.basename(staged.executablePath),
      ],
      mode: ProcessStartMode.detached,
    );
  }

  Future<void> _launchMacOsDmgHandoff(StagedAppUpdate staged) async {
    final dmgPath = staged.downloadedFilePath;
    if (dmgPath == null || !await File(dmgPath).exists()) {
      throw const AppUpdateException('Downloaded macOS DMG file is missing.');
    }
    final scriptFile = File(p.join(staged.workDir, 'apply_update_macos.sh'));
    await scriptFile.writeAsString(r'''#!/usr/bin/env sh
set -eu
OLD_PID="$1"
TARGET_APP="$2"
DMG_PATH="$3"
WORK_DIR="$4"

i=0
while [ "$i" -lt 120 ]; do
  if ! kill -0 "$OLD_PID" 2>/dev/null; then break; fi
  sleep 0.25
  i=$((i + 1))
done
sleep 0.3

MNT_DIR="$WORK_DIR/mnt"
BACKUP_APP="${TARGET_APP}.update_backup"
mkdir -p "$MNT_DIR"
rm -rf "$BACKUP_APP"

cleanup() {
  hdiutil detach "$MNT_DIR" -force >/dev/null 2>&1 || true
}
trap cleanup EXIT

if hdiutil attach -nobrowse -readonly -mountpoint "$MNT_DIR" "$DMG_PATH" >/dev/null 2>&1; then
  SRC_APP="$(find "$MNT_DIR" -maxdepth 1 -name '*.app' | head -n 1)"
  if [ -n "$SRC_APP" ] && [ -d "$SRC_APP" ]; then
    mv "$TARGET_APP" "$BACKUP_APP"
    if ditto "$SRC_APP" "$TARGET_APP"; then
      xattr -cr "$TARGET_APP" >/dev/null 2>&1 || true
      rm -rf "$BACKUP_APP"
    else
      rm -rf "$TARGET_APP"
      mv "$BACKUP_APP" "$TARGET_APP" || true
    fi
  fi
fi

cleanup
open "$TARGET_APP" >/dev/null 2>&1 || true
sleep 2
rm -rf "$WORK_DIR"
''', flush: true);
    await Process.run('chmod', ['+x', scriptFile.path]);

    await Process.start(
      '/bin/sh',
      [
        scriptFile.path,
        '$pid',
        staged.installDir,
        dmgPath,
        staged.workDir,
      ],
      mode: ProcessStartMode.detached,
    );
  }

  ({
    AppUpdateAsset? primary,
    AppUpdateAsset? fallback,
    String? sha256SumsUrl,
  }) _matchAssetsForPlatform(List<dynamic> assets, String platformKey) {
    AppUpdateAsset? primary;
    AppUpdateAsset? fallback;
    String? sha256SumsUrl;

    for (final raw in assets) {
      if (raw is! Map<String, dynamic>) continue;
      final name = raw['name']?.toString() ?? '';
      final lower = name.toLowerCase();
      final url = raw['browser_download_url']?.toString() ?? '';
      if (name.isEmpty || url.isEmpty) continue;
      final size =
          raw['size'] is num ? (raw['size'] as num).toInt() : null;

      if (lower == 'sha256sums.txt') {
        sha256SumsUrl = url;
        continue;
      }

      switch (platformKey) {
        case 'windows_x64':
          if (lower.endsWith('-windows-x64-portable.zip')) {
            primary = AppUpdateAsset(
              name: name,
              downloadUrl: url,
              applyMode: AppUpdateApplyMode.inPlaceReplace,
              sizeBytes: size,
            );
          } else if (lower.endsWith('-windows-x64-setup.exe')) {
            fallback = AppUpdateAsset(
              name: name,
              downloadUrl: url,
              applyMode: AppUpdateApplyMode.windowsSilentInstaller,
              sizeBytes: size,
            );
          }
        case 'windows_arm64':
          if (lower.endsWith('-windows-arm64-portable.zip')) {
            primary = AppUpdateAsset(
              name: name,
              downloadUrl: url,
              applyMode: AppUpdateApplyMode.inPlaceReplace,
              sizeBytes: size,
            );
          } else if (lower.endsWith('-windows-arm64-setup.exe')) {
            fallback = AppUpdateAsset(
              name: name,
              downloadUrl: url,
              applyMode: AppUpdateApplyMode.windowsSilentInstaller,
              sizeBytes: size,
            );
          }
        case 'macos_arm64':
          if (lower.endsWith('-macos-arm64.dmg')) {
            primary = AppUpdateAsset(
              name: name,
              downloadUrl: url,
              applyMode: AppUpdateApplyMode.inPlaceReplace,
              sizeBytes: size,
            );
          }
        case 'macos_x64':
          if (lower.endsWith('-macos-x64.dmg')) {
            primary = AppUpdateAsset(
              name: name,
              downloadUrl: url,
              applyMode: AppUpdateApplyMode.inPlaceReplace,
              sizeBytes: size,
            );
          }
        case 'linux_x64':
          if (lower.endsWith('-linux-x64-portable.tar.gz')) {
            primary = AppUpdateAsset(
              name: name,
              downloadUrl: url,
              applyMode: AppUpdateApplyMode.inPlaceReplace,
              sizeBytes: size,
            );
          } else if (lower.endsWith('-linux-x64.deb')) {
            fallback = AppUpdateAsset(
              name: name,
              downloadUrl: url,
              applyMode: AppUpdateApplyMode.manualPackage,
              sizeBytes: size,
            );
          }
      }
    }

    return (
      primary: primary,
      fallback: fallback,
      sha256SumsUrl: sha256SumsUrl,
    );
  }

  String _applyMirrorPrefix(String originalUrl, String? mirrorPrefix) {
    final trimmed = mirrorPrefix?.trim();
    if (trimmed == null || trimmed.isEmpty) return originalUrl;
    if (!originalUrl.startsWith('https://github.com/')) return originalUrl;
    final prefix = trimmed.endsWith('/') ? trimmed : '$trimmed/';
    return '$prefix$originalUrl';
  }

  Future<String> _getString(String url) async {
    final client = await SystemProxyHttpClient.create(
      connectionTimeout: const Duration(seconds: 15),
    );
    try {
      final request = await client.getUrl(Uri.parse(url));
      request.headers.set(HttpHeaders.userAgentHeader, 'fScrcpy-AppUpdater');
      request.headers.set(HttpHeaders.acceptHeader, 'application/vnd.github+json');
      final response =
          await request.close().timeout(const Duration(seconds: 20));
      final body = await response.transform(utf8.decoder).join();
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw AppUpdateException(
          'HTTP ${response.statusCode} when requesting $url',
        );
      }
      return body;
    } on TimeoutException {
      throw const AppUpdateException('Update check timed out.');
    } finally {
      client.close(force: true);
    }
  }

  Future<void> _downloadFile({
    required String url,
    required File destination,
    AppUpdateCancelToken? cancelToken,
    void Function(int received, int total)? onProgress,
  }) async {
    final client = await SystemProxyHttpClient.create(
      connectionTimeout: const Duration(seconds: 20),
    );
    IOSink? sink;
    try {
      final request = await client.getUrl(Uri.parse(url));
      request.headers.set(HttpHeaders.userAgentHeader, 'fScrcpy-AppUpdater');
      final response =
          await request.close().timeout(const Duration(seconds: 30));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw AppUpdateException(
          'Download failed (HTTP ${response.statusCode}): $url',
        );
      }
      final total = response.contentLength;
      var received = 0;
      sink = destination.openWrite();
      await for (final chunk in response) {
        if (cancelToken?.isCancelled ?? false) {
          throw const AppUpdateException('Update download cancelled.');
        }
        sink.add(chunk);
        received += chunk.length;
        onProgress?.call(received, total > 0 ? total : 0);
      }
      await sink.flush();
    } on TimeoutException {
      throw const AppUpdateException(
        'Download timed out. Try configuring a GitHub mirror prefix in Runtime Settings.',
      );
    } finally {
      await sink?.close();
      client.close(force: true);
    }
  }

  Future<String> _computeFileSha256(File file) async {
    final digest = await sha256.bind(file.openRead()).first;
    return digest.toString().toLowerCase();
  }

  Future<File?> _findFileRecursively(Directory root, String fileName) async {
    final targetLower = fileName.toLowerCase();
    await for (final entity in root.list(recursive: true, followLinks: false)) {
      if (entity is File &&
          p.basename(entity.path).toLowerCase() == targetLower) {
        return entity;
      }
    }
    return null;
  }
}

class _ParsedSemVer {
  const _ParsedSemVer({
    required this.major,
    required this.minor,
    required this.patch,
    required this.prerelease,
  });

  final int major;
  final int minor;
  final int patch;
  final List<String> prerelease;

  static _ParsedSemVer parse(String raw) {
    var cleaned = raw.trim().replaceFirst(RegExp(r'^v'), '');
    final plusIdx = cleaned.indexOf('+');
    if (plusIdx >= 0) {
      cleaned = cleaned.substring(0, plusIdx);
    }
    String? pre;
    final dashIdx = cleaned.indexOf('-');
    if (dashIdx >= 0) {
      pre = cleaned.substring(dashIdx + 1);
      cleaned = cleaned.substring(0, dashIdx);
    }
    final core = cleaned.split('.');
    int part(int i) =>
        i < core.length ? (int.tryParse(core[i].trim()) ?? 0) : 0;

    return _ParsedSemVer(
      major: part(0),
      minor: part(1),
      patch: part(2),
      prerelease: (pre == null || pre.isEmpty)
          ? const []
          : pre.split('.').where((s) => s.isNotEmpty).toList(growable: false),
    );
  }
}
