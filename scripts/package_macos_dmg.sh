#!/usr/bin/env bash
set -euo pipefail

# Packages a compiled macOS Flutter Release `.app` bundle with embedded scrcpy
# + adb runtime into a distributable drag-to-Applications `.dmg` disk image.
#
# Usage:
#   ./scripts/package_macos_dmg.sh --version 1.0.0 --arch arm64|x64 [--app-path ...] [--output-dir dist]

VERSION=""
ARCH=""
APP_PATH=""
OUTPUT_DIR=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --version) VERSION="$2"; shift 2 ;;
    --arch) ARCH="$2"; shift 2 ;;
    --app-path) APP_PATH="$2"; shift 2 ;;
    --output-dir) OUTPUT_DIR="$2"; shift 2 ;;
    *)
      echo "Unknown argument: $1" >&2
      exit 1
      ;;
  esac
done

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

if [[ -z "$VERSION" ]]; then
  if [[ -f "$REPO_ROOT/VERSION" ]]; then
    VERSION="$(sed '1s/^\xEF\xBB\xBF//' "$REPO_ROOT/VERSION" | tr -d '[:space:]' | cut -d'+' -f1)"
  fi
  if [[ -z "$VERSION" ]]; then
    VERSION="$(python3 - "$REPO_ROOT/pubspec.yaml" <<'PY'
import re, sys
with open(sys.argv[1], "r", encoding="utf-8") as f:
    m = re.search(r"^version:\s*([0-9]+\.[0-9]+\.[0-9]+(?:-[0-9A-Za-z.-]+)?)", f.read(), re.M)
print(m.group(1) if m else "1.0.0")
PY
)"
  fi
fi

if [[ -z "$ARCH" ]]; then
  UNAME_ARCH="$(uname -m)"
  if [[ "$UNAME_ARCH" == "arm64" || "$UNAME_ARCH" == "aarch64" ]]; then
    ARCH="arm64"
  else
    ARCH="x64"
  fi
fi

if [[ -z "$APP_PATH" ]]; then
  APP_PATH="$REPO_ROOT/build/macos/Build/Products/Release/fscrcpy.app"
fi
if [[ -z "$OUTPUT_DIR" ]]; then
  OUTPUT_DIR="$REPO_ROOT/dist"
fi

RUNTIME_SRC="$REPO_ROOT/third_party/scrcpy/macos"
if [[ ! -d "$APP_PATH" ]]; then
  echo "Error: Compiled macOS .app not found at $APP_PATH" >&2
  exit 1
fi
if [[ ! -x "$RUNTIME_SRC/scrcpy" || ! -x "$RUNTIME_SRC/adb" ]]; then
  echo "Error: Locked macOS scrcpy/adb runtime missing at $RUNTIME_SRC" >&2
  exit 1
fi

mkdir -p "$OUTPUT_DIR"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

DMG_STAGE="$TMP_DIR/dmg_stage"
mkdir -p "$DMG_STAGE"

STAGED_APP="$DMG_STAGE/fScrcpy.app"
cp -R "$APP_PATH" "$STAGED_APP"

# Embed architecture-matched scrcpy + adb inside the .app bundle
RUNTIME_DST="$STAGED_APP/Contents/Resources/runtime/scrcpy"
mkdir -p "$RUNTIME_DST"
cp -R "$RUNTIME_SRC/." "$RUNTIME_DST/"
chmod +x "$RUNTIME_DST/scrcpy" "$RUNTIME_DST/adb"

# Ad-hoc re-sign the bundle after embedding binaries (required on Apple Silicon)
if command -v codesign >/dev/null 2>&1; then
  echo "Ad-hoc signing $STAGED_APP ..."
  codesign --force --deep --sign - "$STAGED_APP"
fi

# Add standard /Applications drag-and-drop symlink
ln -s /Applications "$DMG_STAGE/Applications"

DMG_NAME="fScrcpy-v${VERSION}-macos-${ARCH}.dmg"
DMG_PATH="$OUTPUT_DIR/$DMG_NAME"
rm -f "$DMG_PATH"

echo "Creating macOS DMG: $DMG_PATH ..."
hdiutil create \
  -volname "fScrcpy v${VERSION}" \
  -srcfolder "$DMG_STAGE" \
  -ov \
  -format UDZO \
  -imagekey zlib-level=9 \
  "$DMG_PATH"

if [[ ! -f "$DMG_PATH" ]]; then
  echo "Error: Failed to create DMG at $DMG_PATH" >&2
  exit 1
fi

echo "Created macOS DMG ($ARCH): $DMG_PATH"
ls -lh "$DMG_PATH"
