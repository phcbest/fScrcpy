#!/usr/bin/env bash
set -euo pipefail

# Downloads, verifies (SHA-256), and extracts the locked official macOS scrcpy
# runtime bundle into third_party/scrcpy/macos for embedded fScrcpy builds.
#
# Usage:
#   ./scripts/fetch_scrcpy_macos.sh [--arch aarch64|x86_64] [--version 5.1] [--mirror https://...] [--force]

VERSION=""
ARCH_INPUT=""
MIRROR_PREFIX=""
FORCE=0

while [[ $# -gt 0 ]]; do
  case "$1" in
    --version) VERSION="$2"; shift 2 ;;
    --arch) ARCH_INPUT="$2"; shift 2 ;;
    --mirror) MIRROR_PREFIX="$2"; shift 2 ;;
    --force) FORCE=1; shift ;;
    *)
      # Backwards-compatible positional args: [version] [arch] [mirror]
      if [[ -z "$VERSION" ]]; then
        VERSION="$1"
      elif [[ -z "$ARCH_INPUT" ]]; then
        ARCH_INPUT="$1"
      elif [[ -z "$MIRROR_PREFIX" ]]; then
        MIRROR_PREFIX="$1"
      fi
      shift
      ;;
  esac
done

if [[ -z "$ARCH_INPUT" ]]; then
  UNAME_ARCH="$(uname -m)"
  if [[ "$UNAME_ARCH" == "arm64" || "$UNAME_ARCH" == "aarch64" ]]; then
    ARCH="aarch64"
    PLATFORM_KEY="macos-aarch64"
  else
    ARCH="x86_64"
    PLATFORM_KEY="macos-x64"
  fi
else
  if [[ "$ARCH_INPUT" == "arm64" || "$ARCH_INPUT" == "aarch64" ]]; then
    ARCH="aarch64"
    PLATFORM_KEY="macos-aarch64"
  else
    ARCH="x86_64"
    PLATFORM_KEY="macos-x64"
  fi
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
LOCK_PATH="$REPO_ROOT/third_party/scrcpy/runtime-lock.json"
TARGET_DIR="$REPO_ROOT/third_party/scrcpy/macos"
STAMP_FILE="$TARGET_DIR/.runtime-lock-sha256"

EXPECTED_HASH=""
if [[ -z "$VERSION" ]]; then
  if [[ ! -f "$LOCK_PATH" ]]; then
    echo "Error: Lockfile not found: $LOCK_PATH" >&2
    exit 1
  fi
  read -r VERSION ARCHIVE_NAME GITHUB_URL EXPECTED_HASH < <(
    python3 - "$LOCK_PATH" "$PLATFORM_KEY" <<'PY'
import json, sys
with open(sys.argv[1], "r", encoding="utf-8") as f:
    data = json.load(f)
entry = data["platforms"][sys.argv[2]]
print(data["version"], entry["archive"], entry["url"], entry["sha256"].lower())
PY
  )
else
  ARCHIVE_NAME="scrcpy-macos-${ARCH}-v${VERSION}.tar.gz"
  GITHUB_URL="https://github.com/Genymobile/scrcpy/releases/download/v${VERSION}/${ARCHIVE_NAME}"
fi

SHA_URL="https://github.com/Genymobile/scrcpy/releases/download/v${VERSION}/SHA256SUMS.txt"

if [[ "$FORCE" -eq 0 && -n "$EXPECTED_HASH" && -f "$STAMP_FILE" && -x "$TARGET_DIR/scrcpy" ]]; then
  INSTALLED_HASH="$(tr -d '[:space:]' < "$STAMP_FILE" | tr '[:upper:]' '[:lower:]')"
  if [[ "$INSTALLED_HASH" == "$EXPECTED_HASH" ]]; then
    echo "Locked macOS scrcpy v${VERSION} (${ARCH}) already ready at: $TARGET_DIR"
    exit 0
  fi
fi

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

ACTUAL_HASH="$(shasum -a 256 "$ARCHIVE_PATH" | awk '{print $1}' | tr '[:upper:]' '[:lower:]')"
if [[ -n "$EXPECTED_HASH" ]]; then
  if [[ "$ACTUAL_HASH" != "$EXPECTED_HASH" ]]; then
    echo "SHA-256 mismatch against runtime-lock.json! Expected $EXPECTED_HASH, got $ACTUAL_HASH" >&2
    exit 1
  fi
  echo "SHA-256 verified against runtime-lock.json: $ACTUAL_HASH"
else
  curl -fsL "$SHA_DOWNLOAD_URL" -o "$SHA_PATH"
  REMOTE_HASH="$(grep -E "[[:space:]]${ARCHIVE_NAME}$" "$SHA_PATH" | awk '{print $1}' | head -n 1 | tr '[:upper:]' '[:lower:]')"
  if [[ -z "$REMOTE_HASH" || "$ACTUAL_HASH" != "$REMOTE_HASH" ]]; then
    echo "SHA-256 mismatch! Expected ${REMOTE_HASH:-<missing>}, got $ACTUAL_HASH" >&2
    exit 1
  fi
  EXPECTED_HASH="$REMOTE_HASH"
  echo "SHA-256 verified against SHA256SUMS.txt: $ACTUAL_HASH"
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

printf '%s' "$EXPECTED_HASH" > "$STAMP_FILE"
echo "Bundled macOS scrcpy v${VERSION} (${ARCH}) ready at: $TARGET_DIR"
