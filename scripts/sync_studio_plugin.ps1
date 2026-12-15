<#
.SYNOPSIS
  Builds, tests, and syncs the Android Studio Companion Plugin ZIP into
  Flutter's bundled `assets/plugins/fscrcpy-android-studio-companion.zip`.

.EXAMPLE
  ./scripts/sync_studio_plugin.ps1
#>
param(
  [string]$AndroidStudioPath = ""
)

$ErrorActionPreference = "Stop"

$repoRoot = Split-Path -Parent $PSScriptRoot
$pluginDir = Join-Path $repoRoot "plugins\android-studio"

# 1. Resolve Android Studio installation & bundled JBR (needed for AS 2026.2+ JDK 25)
if (-not $AndroidStudioPath) {
  $candidates = @(
    @(
      $env:ANDROID_STUDIO_PATH,
      "C:\Program Files\Android\Android Studio",
      "$env:LOCALAPPDATA\Programs\Android Studio"
    ) | Where-Object { $_ -and (Test-Path $_) }
  )
  if ($candidates.Count -gt 0) {
    $AndroidStudioPath = $candidates[0]
  }
}

$extraGradleArgs = @("--no-daemon")
if ($AndroidStudioPath) {
  $jbrPath = Join-Path $AndroidStudioPath "jbr"
  if (Test-Path (Join-Path $jbrPath "bin\java.exe")) {
    $env:JAVA_HOME = $jbrPath
    $extraGradleArgs += "-Dorg.gradle.java.installations.paths=$jbrPath"
    Write-Host "Using Android Studio JBR: $jbrPath"
  }
  $extraGradleArgs += "-PandroidStudioPath=$AndroidStudioPath"
}

# 2. Resolve Gradle executable (PATH or newest cached Gradle 9+/8.11+)
$gradleCmd = (Get-Command "gradle.bat" -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Source -First 1)
if (-not $gradleCmd) {
  $gradleCmd = (Get-Command "gradle" -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Source -First 1)
}
if (-not $gradleCmd) {
  $distsRoot = Join-Path $env:USERPROFILE ".gradle\wrapper\dists"
  if (Test-Path $distsRoot) {
    $gradleBins = @(
      Get-ChildItem $distsRoot -Recurse -Filter "gradle.bat" -ErrorAction SilentlyContinue |
        Sort-Object FullName -Descending
    )
    if ($gradleBins.Count -gt 0) {
      $gradleCmd = $gradleBins[0].FullName
    }
  }
}
if (-not $gradleCmd) {
  throw "Could not locate Gradle binary. Install Gradle or open plugins/android-studio in Android Studio / IntelliJ IDEA."
}

Write-Host "Running syncPluginAsset with: $gradleCmd"
Push-Location $pluginDir
try {
  & $gradleCmd syncPluginAsset @extraGradleArgs
  if ($LASTEXITCODE -ne 0) {
    exit $LASTEXITCODE
  }
} finally {
  Pop-Location
}
