#!/usr/bin/env bash
set -euo pipefail

# Downloads and verifies an official macOS scrcpy release bundle into
# third_party/scrcpy/macos for embedded packaging in fScrcpy macOS builds.
#
# Usage:
#   ./scripts/fetch_scrcpy_macos.sh [version] [arch] [mirror_prefix]
# Example:
#   ./scripts/fetch_scrcpy_macos.sh 5.1 aarch64
#   ./scripts/fetch_scrcpy_macos.sh 5.1 x86_64 https://gh-proxy.com/

VERSION="${1:-5.1}"
ARCH_INPUT="${2:-}"
MIRROR_PREFIX="${3:-}"

if [[ -z "$ARCH_INPUT" ]]; then
  UNAME_ARCH="$(uname -m)"
  if [[ "$UNAME_ARCH" == "arm64" || "$UNAME_ARCH" == "aarch64" ]]; then
    ARCH="aarch64"
  else
    ARCH="x86_64"
  fi
else
  ARCH="$ARCH_INPUT"
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
TARGET_DIR="$REPO_ROOT/third_party/scrcpy/macos"

ARCHIVE_NAME="scrcpy-macos-${ARCH}-v${VERSION}.tar.gz"
GITHUB_URL="https://github.com/Genymobile/scrcpy/releases/download/v${VERSION}/${ARCHIVE_NAME}"
SHA_URL="https://github.com/Genymobile/scrcpy/releases/download/v${VERSION}/SHA256SUMS.txt"

if [[ -n "$MIRROR_PREFIX" ]]; then
  PREFIX="${MIRROR_PREFIX%/}/"
  DOWNLOAD_URL="${PREFIX}${GITHUB_URL}"
  SHA_DOWNLOAD_URL="${PREFIX}${SHA_URL}"
else
  DOWNLOAD_URL="$GITHUB_URL"
  SHA_DOWNLOAD_URL="$SHA_URL"
fi

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

ARCHIVE_PATH="$TMP_DIR/$ARCHIVE_NAME"
SHA_PATH="$TMP_DIR/SHA256SUMS.txt"
EXTRACT_DIR="$TMP_DIR/extract"
mkdir -p "$EXTRACT_DIR"

echo "Downloading $DOWNLOAD_URL ..."
curl -fL "$DOWNLOAD_URL" -o "$ARCHIVE_PATH"

if curl -fsL "$SHA_DOWNLOAD_URL" -o "$SHA_PATH"; then
  EXPECTED_HASH="$(grep -E "[[:space:]]${ARCHIVE_NAME}$" "$SHA_PATH" | awk '{print $1}' | head -n 1 | tr '[:upper:]' '[:lower:]')"
  if [[ -n "$EXPECTED_HASH" ]]; then
    ACTUAL_HASH="$(shasum -a 256 "$ARCHIVE_PATH" | awk '{print $1}' | tr '[:upper:]' '[:lower:]')"
    if [[ "$ACTUAL_HASH" != "$EXPECTED_HASH" ]]; then
      echo "SHA-256 mismatch! Expected $EXPECTED_HASH, got $ACTUAL_HASH" >&2
      exit 1
    fi
    echo "SHA-256 verified: $ACTUAL_HASH"
  fi
else
  echo "Warning: Could not download SHA256SUMS.txt; skipping hash check." >&2
fi

echo "Extracting to $EXTRACT_DIR ..."
tar -xzf "$ARCHIVE_PATH" -C "$EXTRACT_DIR"

SCRCPY_BIN="$(find "$EXTRACT_DIR" -type f -name "scrcpy" | head -n 1)"
if [[ -z "$SCRCPY_BIN" ]]; then
  echo "Error: scrcpy binary not found inside archive." >&2
  exit 1
fi
BUNDLE_SRC="$(dirname "$SCRCPY_BIN")"

rm -rf "$TARGET_DIR"
mkdir -p "$TARGET_DIR"
cp -R "$BUNDLE_SRC"/. "$TARGET_DIR"/

chmod +x "$TARGET_DIR/scrcpy" || true
if [[ -f "$TARGET_DIR/adb" ]]; then
  chmod +x "$TARGET_DIR/adb" || true
fi
if command -v xattr >/dev/null 2>&1; then
  xattr -dr com.apple.quarantine "$TARGET_DIR" 2>/dev/null || true
fi

echo "Bundled macOS scrcpy v${VERSION} (${ARCH}) ready at: $TARGET_DIR"
