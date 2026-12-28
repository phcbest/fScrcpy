<#
.SYNOPSIS
  Downloads and stages the portable Windows UxPlay AirPlay 2 receiver runtime
  into `third_party/uxplay/windows/` so `flutter build windows` bundles it into
  `runtime/uxplay/` next to `fscrcpy.exe` for zero-setup iOS/iPadOS mirroring.
.PARAMETER Arch
  Target Windows architecture ("x64" or "arm64"). Auto-detected if omitted.
.PARAMETER MirrorPrefix
  Optional GitHub mirror prefix (e.g. "https://gh-proxy.com/").
.PARAMETER Optional
  When set, logs a warning and exits 0 if upstream GitHub download is unavailable.
#>
param(
  [ValidateSet("", "x64", "arm64")]
  [string]$Arch = "",
  [string]$MirrorPrefix = "",
  [switch]$Optional
)

$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"

$repoRoot = Split-Path -Parent $PSScriptRoot
$destDir = Join-Path $repoRoot "third_party\uxplay\windows"

if ([string]::IsNullOrWhiteSpace($Arch)) {
  if (($env:PROCESSOR_ARCHITECTURE -as [string]) -match "ARM64") {
    $Arch = "arm64"
  } else {
    $Arch = "x64"
  }
}

$existingExe = Get-ChildItem -Path $destDir -Recurse -File -ErrorAction SilentlyContinue | Where-Object { $_.Name -ieq "uxplay.exe" -or $_.Name -ieq "uxplay-windows.exe" } | Select-Object -First 1
if ($existingExe) {
  Write-Host "UxPlay runtime already staged at $($existingExe.FullName)"
  exit 0
}

try {
  $apiUrl = "https://api.github.com/repos/leapbtw/uxplay-windows/releases/latest"
  $headers = @{
    "User-Agent" = "fScrcpy-CI"
    "Accept" = "application/vnd.github+json"
  }
  if (-not [string]::IsNullOrWhiteSpace($env:GITHUB_TOKEN)) {
    $headers["Authorization"] = "Bearer $($env:GITHUB_TOKEN)"
  }

  Write-Host "Fetching UxPlay Windows ($Arch) release metadata from $apiUrl ..."
  $release = Invoke-RestMethod -Uri $apiUrl -Headers $headers -TimeoutSec 30
  $tag = $release.tag_name
  $assets = @($release.assets)

  $zips = @($assets | Where-Object { ($_.name -as [string]).ToLowerInvariant().EndsWith(".zip") })
  $chosen = $null
  if ($Arch -eq "arm64") {
    $chosen = $zips | Where-Object { ($_.name -as [string]).ToLowerInvariant() -match "arm64|aarch64" } | Select-Object -First 1
  } else {
    $chosen = $zips | Where-Object { ($_.name -as [string]).ToLowerInvariant() -match "x64|amd64|win64" } | Select-Object -First 1
    if (-not $chosen) {
      $chosen = $zips | Where-Object { ($_.name -as [string]).ToLowerInvariant() -notmatch "arm64|aarch64" } | Select-Object -First 1
    }
  }
  if (-not $chosen) {
    $chosen = $zips | Select-Object -First 1
  }
  if (-not $chosen) {
    throw "No portable .zip asset found in leapbtw/uxplay-windows $tag"
  }

  $downloadUrl = $chosen.browser_download_url
  if (-not [string]::IsNullOrWhiteSpace($MirrorPrefix)) {
    $p = $MirrorPrefix.TrimEnd('/')
    $downloadUrl = "$p/$downloadUrl"
  }

  $tmpDir = Join-Path $env:TEMP ("fscrcpy_uxplay_" + [Guid]::NewGuid().ToString("N"))
  New-Item -ItemType Directory -Path $tmpDir -Force | Out-Null
  $zipFile = Join-Path $tmpDir $chosen.name

  try {
    Write-Host "Downloading $($chosen.name) ($tag) ..."
    Invoke-WebRequest -Uri $downloadUrl -OutFile $zipFile -Headers @{ "User-Agent" = "fScrcpy-CI" } -TimeoutSec 180

    if (Test-Path $destDir) {
      Remove-Item -Path $destDir -Recurse -Force
    }
    New-Item -ItemType Directory -Path $destDir -Force | Out-Null

    Write-Host "Extracting to $destDir ..."
    Expand-Archive -Path $zipFile -DestinationPath $destDir -Force

    $stagedExe = Get-ChildItem -Path $destDir -Recurse -File | Where-Object { $_.Name -ieq "uxplay.exe" -or $_.Name -ieq "uxplay-windows.exe" } | Select-Object -First 1
    if (-not $stagedExe) {
      throw "uxplay.exe / uxplay-windows.exe not found inside $($chosen.name)"
    }

    $notice = @"
UxPlay AirPlay 2 Receiver Runtime (Bundled External Executable)
License: GNU General Public License v3.0 (GPLv3)
Upstream Source:
  - https://github.com/FDH2/UxPlay
  - https://github.com/leapbtw/uxplay-windows
Version: $tag ($($chosen.name))

fScrcpy invokes uxplay.exe strictly as an independent external child process.
"@
    [System.IO.File]::WriteAllText(
      (Join-Path $destDir "THIRD_PARTY_UXPLAY_NOTICE.txt"),
      $notice,
      (New-Object System.Text.UTF8Encoding($false))
    )

    Write-Host "Successfully staged UxPlay $tag at $($stagedExe.FullName)"
  } finally {
    if (Test-Path $tmpDir) {
      Remove-Item -Path $tmpDir -Recurse -Force -ErrorAction SilentlyContinue
    }
  }
} catch {
  if ($Optional) {
    Write-Warning "Skipping optional UxPlay bundling: $_"
    exit 0
  }
  throw
}
