<#
.SYNOPSIS
  Single-source-of-truth version manager for fScrcpy.
  Reads the root `VERSION` file (format: `MAJOR.MINOR.PATCH+BUILD`, e.g. `1.0.0+1`)
  and synchronizes it to `pubspec.yaml` and `lib/core/app_version.dart`.
.PARAMETER Set
  Optional new version to write into `VERSION` before syncing (e.g. `-Set "1.1.0+2"`).
.PARAMETER Check
  CI verification mode: fails with non-zero exit code if `pubspec.yaml` or
  `lib/core/app_version.dart` is out of sync with `VERSION`.
#>
param(
  [string]$Set = "",
  [switch]$Check
)

$ErrorActionPreference = "Stop"

$repoRoot = Split-Path -Parent $PSScriptRoot
$versionFile = Join-Path $repoRoot "VERSION"
$pubspecFile = Join-Path $repoRoot "pubspec.yaml"
$dartVersionFile = Join-Path $repoRoot "lib\core\app_version.dart"

$utf8NoBom = New-Object System.Text.UTF8Encoding($false)

if (-not [string]::IsNullOrWhiteSpace($Set)) {
  if ($Check) {
    throw "Cannot combine -Set and -Check."
  }
  $trimmedSet = $Set.Trim()
  if ($trimmedSet -notmatch '^([0-9]+\.[0-9]+\.[0-9]+(?:-[0-9A-Za-z.-]+)?)\+([0-9]+)$') {
    throw "Invalid version format '$trimmedSet'. Expected MAJOR.MINOR.PATCH[-prerelease]+BUILD (e.g. 1.0.0+1 or 1.0.0-beta.1+2)."
  }
  [System.IO.File]::WriteAllText($versionFile, "$trimmedSet`n", $utf8NoBom)
  Write-Host "Updated VERSION -> $trimmedSet"
}

if (-not (Test-Path $versionFile)) {
  throw "Root VERSION file not found: $versionFile"
}

$rawVersion = (Get-Content -Path $versionFile -Raw).TrimStart([char]0xFEFF).Trim()
if ($rawVersion -notmatch '^([0-9]+\.[0-9]+\.[0-9]+(?:-[0-9A-Za-z.-]+)?)\+([0-9]+)$') {
  throw "Invalid VERSION content '$rawVersion'. Expected MAJOR.MINOR.PATCH[-prerelease]+BUILD (e.g. 1.0.0+1 or 1.0.0-beta.1+2)."
}
$verName = $Matches[1]
$verBuild = [int]$Matches[2]
$verFull = "$verName+$verBuild"

$pubspecRaw = Get-Content -Path $pubspecFile -Raw
if ($pubspecRaw -notmatch '(?m)^version:\s*([^\r\n]+)') {
  throw "Could not find 'version:' line in $pubspecFile"
}
$currentPubspecVer = $Matches[1].Trim()

$expectedDart = @"
/// Application version constants synchronized from the root ``VERSION`` file.
///
/// Update ``VERSION`` and run ``scripts/sync_version.ps1`` to keep ``pubspec.yaml``
/// and this file in sync.
class AppVersion {
  const AppVersion._();

  static const String full = '$verFull';
  static const String name = '$verName';
  static const int buildNumber = $verBuild;
  static const String display = 'v`$name';
}
"@

if ($Check) {
  $ok = $true
  if ($currentPubspecVer -ne $verFull) {
    Write-Error "pubspec.yaml version ($currentPubspecVer) does not match VERSION ($verFull). Run ./scripts/sync_version.ps1"
    $ok = $false
  }
  if (-not (Test-Path $dartVersionFile)) {
    Write-Error "Missing $dartVersionFile. Run ./scripts/sync_version.ps1"
    $ok = $false
  } else {
    $currentDart = (Get-Content -Path $dartVersionFile -Raw).Replace("`r`n", "`n").Trim()
    $normalizedExpected = $expectedDart.Replace("`r`n", "`n").Trim()
    if ($currentDart -ne $normalizedExpected) {
      Write-Error "lib/core/app_version.dart is out of sync with VERSION ($verFull). Run ./scripts/sync_version.ps1"
      $ok = $false
    }
  }
  if (-not $ok) { exit 1 }
  Write-Host "Version sync OK: $verFull"
  exit 0
}

if ($currentPubspecVer -ne $verFull) {
  $updatedPubspec = [regex]::Replace(
    $pubspecRaw,
    '(?m)^version:\s*[^\r\n]+',
    "version: $verFull",
    1
  )
  [System.IO.File]::WriteAllText($pubspecFile, $updatedPubspec, $utf8NoBom)
  Write-Host "Synced pubspec.yaml -> $verFull"
} else {
  Write-Host "pubspec.yaml already at $verFull"
}

[System.IO.File]::WriteAllText(
  $dartVersionFile,
  ($expectedDart.Replace("`r`n", "`n") + "`n"),
  $utf8NoBom
)
Write-Host "Synced lib/core/app_version.dart -> $verFull"
