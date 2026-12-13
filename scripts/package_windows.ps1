<#
.SYNOPSIS
  Packages a compiled Flutter Windows Release build into BOTH:
  1) A True Portable ZIP archive (`fScrcpy-v<Version>-windows-<Arch>-portable.zip`)
     containing `portable.flag` and bundled VC++ Redistributable DLLs.
  2) A Windows EXE Installer (`fScrcpy-v<Version>-windows-<Arch>-setup.exe`)
     built via Inno Setup 6 (without `portable.flag`).
.PARAMETER Version
  Semantic version string without leading "v" (e.g. "1.0.0").
.PARAMETER Arch
  Target Windows architecture ("x64" or "arm64").
.PARAMETER BuildDir
  Optional override for the Flutter Release output directory.
.PARAMETER OutputDir
  Directory where final packages are written (default: <repo>/dist).
.PARAMETER SkipInstaller
  When set, only builds the Portable ZIP archive.
#>
param(
  [string]$Version = "",
  [ValidateSet("x64", "arm64")]
  [string]$Arch = "x64",
  [string]$BuildDir = "",
  [string]$OutputDir = "",
  [switch]$SkipInstaller
)

$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"

$repoRoot = Split-Path -Parent $PSScriptRoot

if ([string]::IsNullOrWhiteSpace($Version)) {
  $versionFile = Join-Path $repoRoot "VERSION"
  if (Test-Path $versionFile) {
    $rawVer = (Get-Content $versionFile -Raw).Trim()
    if ($rawVer -match '^([0-9]+\.[0-9]+\.[0-9]+(?:-[0-9A-Za-z.-]+)?)') {
      $Version = $Matches[1]
    }
  }
  if ([string]::IsNullOrWhiteSpace($Version)) {
    $pubspec = Get-Content (Join-Path $repoRoot "pubspec.yaml") -Raw
    if ($pubspec -match '(?m)^version:\s*([0-9]+\.[0-9]+\.[0-9]+(?:-[0-9A-Za-z.-]+)?)') {
      $Version = $Matches[1]
    } else {
      $Version = "1.0.0"
    }
  }
}

if ([string]::IsNullOrWhiteSpace($BuildDir)) {
  $candidate = Join-Path $repoRoot "build\windows\$Arch\runner\Release"
  if (Test-Path $candidate) {
    $BuildDir = $candidate
  } else {
    throw "Windows Release build directory for '$Arch' not found: $candidate"
  }
}

if ([string]::IsNullOrWhiteSpace($OutputDir)) {
  $OutputDir = Join-Path $repoRoot "dist"
}
New-Item -ItemType Directory -Path $OutputDir -Force | Out-Null
# Always resolve OutputDir to an absolute path because Inno Setup resolves
# relative OutputDir values relative to the .iss script directory.
$OutputDir = (Resolve-Path -Path $OutputDir).Path

# Verify executable and embedded scrcpy + adb runtime
$appExe = Join-Path $BuildDir "fscrcpy.exe"
$scrcpyExe = Join-Path $BuildDir "runtime\scrcpy\scrcpy.exe"
$adbExe = Join-Path $BuildDir "runtime\scrcpy\adb.exe"
if (-not (Test-Path $appExe)) {
  throw "Missing compiled executable: $appExe"
}
if (-not (Test-Path $scrcpyExe) -or -not (Test-Path $adbExe)) {
  throw "Embedded scrcpy/adb runtime missing from $BuildDir\runtime\scrcpy!"
}

function Find-VcRedistCrtDir {
  param([string]$TargetArch)
  $vswhere = "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe"
  $vsPaths = @()
  if (Test-Path $vswhere) {
    $found = & $vswhere -latest -products * -property installationPath 2>$null
    if ($found) { $vsPaths += $found.Trim() }
  }
  $vsPaths += @(
    "C:\Program Files\Microsoft Visual Studio\2022\Enterprise",
    "C:\Program Files\Microsoft Visual Studio\2022\Professional",
    "C:\Program Files\Microsoft Visual Studio\2022\Community",
    "C:\Program Files\Microsoft Visual Studio\2022\BuildTools"
  )

  foreach ($vsPath in ($vsPaths | Select-Object -Unique)) {
    if (-not (Test-Path $vsPath)) { continue }
    $redistRoot = Join-Path $vsPath "VC\Redist\MSVC"
    if (-not (Test-Path $redistRoot)) { continue }
    $verDirs = Get-ChildItem -Path $redistRoot -Directory | Sort-Object Name -Descending
    foreach ($verDir in $verDirs) {
      $archDir = Join-Path $verDir.FullName $TargetArch
      if (-not (Test-Path $archDir)) { continue }
      $crtDir = Get-ChildItem -Path $archDir -Directory -Filter "Microsoft.VC*.CRT" | Select-Object -First 1
      if ($crtDir) {
        return $crtDir.FullName
      }
    }
  }
  return $null
}

function Copy-VcRuntimeDlls {
  param(
    [string]$DestDir,
    [string]$TargetArch
  )
  $crtDir = Find-VcRedistCrtDir -TargetArch $TargetArch
  if (-not $crtDir) {
    Write-Warning "VC++ Redistributable CRT directory not found for $TargetArch; skipping DLL bundling."
    return
  }
  $dllNames = @("vcruntime140.dll", "vcruntime140_1.dll", "msvcp140.dll")
  foreach ($dll in $dllNames) {
    $src = Join-Path $crtDir $dll
    if (Test-Path $src) {
      Copy-Item -Path $src -Destination (Join-Path $DestDir $dll) -Force
      Write-Host "Bundled VC++ runtime DLL ($TargetArch): $dll"
    }
  }
}

$stageRoot = Join-Path ([System.IO.Path]::GetTempPath()) ("fscrcpy_pkg_" + [System.Guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $stageRoot -Force | Out-Null

try {
  $basePayload = Join-Path $stageRoot "payload"
  New-Item -ItemType Directory -Path $basePayload -Force | Out-Null
  Copy-Item -Path (Join-Path $BuildDir "*") -Destination $basePayload -Recurse -Force
  # Remove any stale portable.flag from build dir before splitting portable vs installer
  $staleFlag = Join-Path $basePayload "portable.flag"
  if (Test-Path $staleFlag) { Remove-Item $staleFlag -Force }

  Copy-VcRuntimeDlls -DestDir $basePayload -TargetArch $Arch

  # 1. Build True Portable ZIP with a clean top-level folder
  $portableFolderName = "fScrcpy-v$Version-windows-$Arch-portable"
  $portableStageDir = Join-Path $stageRoot $portableFolderName
  New-Item -ItemType Directory -Path $portableStageDir -Force | Out-Null
  Copy-Item -Path (Join-Path $basePayload "*") -Destination $portableStageDir -Recurse -Force
  Set-Content -Path (Join-Path $portableStageDir "portable.flag") -Value "fScrcpy Portable Mode Marker - delete this file to store settings in AppData." -Encoding UTF8

  $portableZipPath = Join-Path $OutputDir "$portableFolderName.zip"
  if (Test-Path $portableZipPath) { Remove-Item $portableZipPath -Force }
  Compress-Archive -Path $portableStageDir -DestinationPath $portableZipPath -CompressionLevel Optimal -Force
  Write-Host "Created Portable ZIP: $portableZipPath"

  # 2. Build Windows EXE Installer via Inno Setup 6
  if (-not $SkipInstaller) {
    $iscc = Get-Command "ISCC.exe" -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Source -First 1
    if (-not $iscc) {
      $candidates = @(
        "${env:ProgramFiles(x86)}\Inno Setup 6\ISCC.exe",
        "${env:ProgramFiles}\Inno Setup 6\ISCC.exe",
        "$env:LOCALAPPDATA\Programs\Inno Setup 6\ISCC.exe"
      )
      foreach ($c in $candidates) {
        if (Test-Path $c) {
          $iscc = $c
          break
        }
      }
    }
    if (-not $iscc) {
      throw "Inno Setup 6 compiler (ISCC.exe) not found! Install Inno Setup 6 or pass -SkipInstaller."
    }

    $issScript = Join-Path $repoRoot "packaging\windows\fscrcpy.iss"
    $setupBaseName = "fScrcpy-v$Version-windows-$Arch-setup"
    Write-Host "Compiling Windows EXE Installer with $iscc ..."
    & $iscc `
      "/DAppVersion=$Version" `
      "/DAppArch=$Arch" `
      "/DSourceDir=$basePayload" `
      "/DOutputDir=$OutputDir" `
      "/DOutputBaseFilename=$setupBaseName" `
      $issScript
    if ($LASTEXITCODE -ne 0) {
      throw "ISCC.exe failed with exit code $LASTEXITCODE"
    }
    $setupExePath = Join-Path $OutputDir "$setupBaseName.exe"
    if (-not (Test-Path $setupExePath)) {
      throw "Expected Windows EXE Installer was not generated at: $setupExePath"
    }
    Write-Host "Created Windows EXE Installer: $setupExePath"
  }
} finally {
  if (Test-Path $stageRoot) {
    Remove-Item -Path $stageRoot -Recurse -Force -ErrorAction SilentlyContinue
  }
}
