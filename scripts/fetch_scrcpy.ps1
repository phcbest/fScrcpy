<#
.SYNOPSIS
  Downloads, verifies (SHA-256), and extracts the locked official Windows scrcpy
  runtime bundle into third_party/scrcpy/windows for embedded fScrcpy builds.
.PARAMETER Version
  Optional version override without leading "v" (defaults to third_party/scrcpy/runtime-lock.json).
.PARAMETER MirrorPrefix
  Optional GitHub download mirror prefix (e.g. https://gh-proxy.com/).
.PARAMETER Force
  Re-download and re-extract even if the locked version is already present.
#>
param(
  [string]$Version = "",
  [string]$MirrorPrefix = "",
  [switch]$Force
)

$ErrorActionPreference = "Stop"
# Disable PowerShell 5.1 progress bar rendering which severely throttles Invoke-WebRequest.
$ProgressPreference = "SilentlyContinue"

$repoRoot = Split-Path -Parent $PSScriptRoot
$lockPath = Join-Path $repoRoot "third_party\scrcpy\runtime-lock.json"
$targetDir = Join-Path $repoRoot "third_party\scrcpy\windows"
$stampFile = Join-Path $targetDir ".runtime-lock-sha256"

$expectedHash = ""
if ([string]::IsNullOrWhiteSpace($Version)) {
  if (-not (Test-Path $lockPath)) {
    throw "Lockfile not found: $lockPath"
  }
  $lock = Get-Content -Path $lockPath -Raw | ConvertFrom-Json
  $entry = $lock.platforms.'windows-x64'
  if (-not $entry) {
    throw "Missing windows-x64 entry in $lockPath"
  }
  $Version = [string]$lock.version
  $archiveName = [string]$entry.archive
  $githubUrl = [string]$entry.url
  $expectedHash = ([string]$entry.sha256).ToLowerInvariant()
} else {
  $archiveName = "scrcpy-win64-v$Version.zip"
  $githubUrl = "https://github.com/Genymobile/scrcpy/releases/download/v$Version/$archiveName"
}

$shaUrl = "https://github.com/Genymobile/scrcpy/releases/download/v$Version/SHA256SUMS.txt"

# Fast-path idempotency check when lockfile SHA-256 already matches installed bundle.
if (-not $Force -and $expectedHash -ne "" -and (Test-Path $stampFile) -and (Test-Path (Join-Path $targetDir "scrcpy.exe"))) {
  $installedHash = (Get-Content -Path $stampFile -Raw).Trim().ToLowerInvariant()
  if ($installedHash -eq $expectedHash) {
    Write-Host "Locked scrcpy v$Version ($expectedHash) already ready at: $targetDir"
    exit 0
  }
}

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
  [System.Net.ServicePointManager]::SecurityProtocol = [System.Net.SecurityProtocolType]::Tls12
  $wc = New-Object System.Net.WebClient
  try {
    $wc.DownloadFile($downloadUrl, $zipPath)
  } finally {
    $wc.Dispose()
  }

  $actualHash = (Get-FileHash -Path $zipPath -Algorithm SHA256).Hash.ToLowerInvariant()

  if ($expectedHash -ne "") {
    if ($actualHash -ne $expectedHash) {
      throw "SHA-256 mismatch against runtime-lock.json! Expected $expectedHash, got $actualHash"
    }
    Write-Host "SHA-256 verified against runtime-lock.json: $actualHash"
  } else {
    Write-Host "Fetching SHA256SUMS.txt for verification..."
    Invoke-WebRequest -Uri $shaDownloadUrl -OutFile $shaPath
    $shaLines = Get-Content $shaPath
    $expectedLine = $shaLines | Where-Object { $_ -match [regex]::Escape($archiveName) } | Select-Object -First 1
    if (-not $expectedLine) {
      throw "Could not find $archiveName in SHA256SUMS.txt"
    }
    $remoteHash = ($expectedLine -split '\s+')[0].ToLowerInvariant()
    if ($actualHash -ne $remoteHash) {
      throw "SHA-256 mismatch! Expected $remoteHash, got $actualHash"
    }
    $expectedHash = $remoteHash
    Write-Host "SHA-256 verified against SHA256SUMS.txt: $actualHash"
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
  Set-Content -Path $stampFile -Value $expectedHash -NoNewline

  Write-Host "Bundled scrcpy v$Version ready at: $targetDir"
} finally {
  if (Test-Path $tempRoot) {
    Remove-Item -Path $tempRoot -Recurse -Force -ErrorAction SilentlyContinue
  }
}
