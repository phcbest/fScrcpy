<#
.SYNOPSIS
  Downloads and extracts an official Windows scrcpy release bundle into third_party/scrcpy/windows
  for embedded packaging in fScrcpy release builds.
.PARAMETER Version
  scrcpy release version without leading "v" (e.g. 3.1).
.PARAMETER MirrorPrefix
  Optional GitHub download mirror prefix (e.g. https://gh-proxy.com/).
#>
param(
  [string]$Version = "5.1",
  [string]$MirrorPrefix = ""
)

$ErrorActionPreference = "Stop"

$repoRoot = Split-Path -Parent $PSScriptRoot
$targetDir = Join-Path $repoRoot "third_party\scrcpy\windows"
$archiveName = "scrcpy-win64-v$Version.zip"
$githubUrl = "https://github.com/Genymobile/scrcpy/releases/download/v$Version/$archiveName"
$shaUrl = "https://github.com/Genymobile/scrcpy/releases/download/v$Version/SHA256SUMS.txt"

if ($MirrorPrefix -ne "") {
  $prefix = $MirrorPrefix.TrimEnd('/') + '/'
  $downloadUrl = "$prefix$githubUrl"
  $shaDownloadUrl = "$prefix$shaUrl"
} else {
  $downloadUrl = $githubUrl
  $shaDownloadUrl = $shaUrl
}

$tempRoot = Join-Path ([System.IO.Path]::GetTempPath()) ("fscrcpy_fetch_" + [System.Guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $tempRoot -Force | Out-Null

try {
  $zipPath = Join-Path $tempRoot $archiveName
  $shaPath = Join-Path $tempRoot "SHA256SUMS.txt"
  $extractPath = Join-Path $tempRoot "extract"

  Write-Host "Downloading $downloadUrl ..."
  Invoke-WebRequest -Uri $downloadUrl -OutFile $zipPath

  try {
    Write-Host "Fetching SHA256SUMS.txt for verification..."
    Invoke-WebRequest -Uri $shaDownloadUrl -OutFile $shaPath
    $shaLines = Get-Content $shaPath
    $expectedLine = $shaLines | Where-Object { $_ -match [regex]::Escape($archiveName) } | Select-Object -First 1
    if ($expectedLine) {
      $expectedHash = ($expectedLine -split '\s+')[0].ToLowerInvariant()
      $actualHash = (Get-FileHash -Path $zipPath -Algorithm SHA256).Hash.ToLowerInvariant()
      if ($actualHash -ne $expectedHash) {
        throw "SHA-256 mismatch! Expected $expectedHash, got $actualHash"
      }
      Write-Host "SHA-256 verified: $actualHash"
    }
  } catch {
    Write-Warning "Could not verify SHA256SUMS.txt: $_"
  }

  Write-Host "Extracting to $extractPath ..."
  Expand-Archive -Path $zipPath -DestinationPath $extractPath -Force

  $scrcpyExe = Get-ChildItem -Path $extractPath -Recurse -Filter "scrcpy.exe" | Select-Object -First 1
  if (-not $scrcpyExe) {
    throw "scrcpy.exe not found inside archive."
  }
  $sourceRoot = $scrcpyExe.Directory.FullName

  if (Test-Path $targetDir) {
    Remove-Item -Path $targetDir -Recurse -Force
  }
  New-Item -ItemType Directory -Path $targetDir -Force | Out-Null
  Copy-Item -Path (Join-Path $sourceRoot "*") -Destination $targetDir -Recurse -Force

  Write-Host "Bundled scrcpy v$Version ready at: $targetDir"
} finally {
  if (Test-Path $tempRoot) {
    Remove-Item -Path $tempRoot -Recurse -Force -ErrorAction SilentlyContinue
  }
}
