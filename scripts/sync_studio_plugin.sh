#!/usr/bin/env bash
set -euo pipefail

# Builds, tests, and syncs the Android Studio Companion Plugin ZIP into
# Flutter's bundled assets/plugins/fscrcpy-android-studio-companion.zip.

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PLUGIN_DIR="${REPO_ROOT}/plugins/android-studio"

STUDIO_PATH="${ANDROID_STUDIO_PATH:-}"
if [[ -z "$STUDIO_PATH" ]]; then
  for candidate in "/Applications/Android Studio.app/Contents" "/opt/android-studio"; do
    if [[ -d "$candidate" ]]; then
      STUDIO_PATH="$candidate"
      break
    fi
  done
fi

GRADLE_ARGS=("--no-daemon")
if [[ -n "$STUDIO_PATH" ]]; then
  for jbr_candidate in "${STUDIO_PATH}/jbr/Contents/Home" "${STUDIO_PATH}/jbr"; do
    if [[ -x "${jbr_candidate}/bin/java" ]]; then
      export JAVA_HOME="$jbr_candidate"
      GRADLE_ARGS+=("-Dorg.gradle.java.installations.paths=${jbr_candidate}")
      echo "Using Android Studio JBR: ${jbr_candidate}"
      break
    fi
  done
  GRADLE_ARGS+=("-PandroidStudioPath=${STUDIO_PATH}")
fi

cd "$PLUGIN_DIR"
gradle syncPluginAsset "${GRADLE_ARGS[@]}"
