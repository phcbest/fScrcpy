#!/usr/bin/env bash
set -euo pipefail

# Packages a compiled Linux Flutter Release bundle with embedded scrcpy + adb
# runtime into BOTH:
#   1) A universal portable tarball (`fScrcpy-v<Version>-linux-<Arch>-portable.tar.gz`)
#      containing `portable.flag` for zero-install execution on any distro.
#   2) A native Debian/Ubuntu package (`fScrcpy-v<Version>-linux-<Arch>.deb`)
#      installing to `/opt/fscrcpy` with desktop launcher & icon.
#
# Usage:
#   ./scripts/package_linux.sh --version 1.0.0 --arch x64 [--bundle-dir ...] [--output-dir dist] [--skip-deb]

VERSION=""
ARCH="x64"
BUNDLE_DIR=""
OUTPUT_DIR=""
SKIP_DEB=0

while [[ $# -gt 0 ]]; do
  case "$1" in
    --version) VERSION="$2"; shift 2 ;;
    --arch) ARCH="$2"; shift 2 ;;
    --bundle-dir) BUNDLE_DIR="$2"; shift 2 ;;
    --output-dir) OUTPUT_DIR="$2"; shift 2 ;;
    --skip-deb) SKIP_DEB=1; shift ;;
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

if [[ -z "$BUNDLE_DIR" ]]; then
  BUNDLE_DIR="$REPO_ROOT/build/linux/${ARCH}/release/bundle"
fi
if [[ -z "$OUTPUT_DIR" ]]; then
  OUTPUT_DIR="$REPO_ROOT/dist"
fi

if [[ ! -x "$BUNDLE_DIR/fscrcpy" ]]; then
  echo "Error: Compiled Linux binary not found at $BUNDLE_DIR/fscrcpy" >&2
  exit 1
fi

mkdir -p "$OUTPUT_DIR"
OUTPUT_DIR="$(cd "$OUTPUT_DIR" && pwd)"

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

BASE_PAYLOAD="$TMP_DIR/payload"
mkdir -p "$BASE_PAYLOAD"
cp -a "$BUNDLE_DIR/." "$BASE_PAYLOAD/"
rm -f "$BASE_PAYLOAD/portable.flag"

# Ensure locked Linux scrcpy + adb runtime is bundled beside the executable
RUNTIME_DST="$BASE_PAYLOAD/runtime/scrcpy"
RUNTIME_SRC="$REPO_ROOT/third_party/scrcpy/linux"
if [[ ! -x "$RUNTIME_DST/scrcpy" || ! -x "$RUNTIME_DST/adb" ]]; then
  if [[ -x "$RUNTIME_SRC/scrcpy" && -x "$RUNTIME_SRC/adb" ]]; then
    mkdir -p "$RUNTIME_DST"
    cp -a "$RUNTIME_SRC/." "$RUNTIME_DST/"
  else
    echo "Error: Embedded Linux scrcpy/adb runtime missing from $RUNTIME_DST and $RUNTIME_SRC" >&2
    exit 1
  fi
fi
chmod +x "$BASE_PAYLOAD/fscrcpy" "$RUNTIME_DST/scrcpy" "$RUNTIME_DST/adb"

# 1. Universal Portable Tarball (.tar.gz)
PORTABLE_NAME="fScrcpy-v${VERSION}-linux-${ARCH}-portable"
PORTABLE_STAGE="$TMP_DIR/$PORTABLE_NAME"
mkdir -p "$PORTABLE_STAGE"
cp -a "$BASE_PAYLOAD/." "$PORTABLE_STAGE/"
if [[ -f "$REPO_ROOT/assets/icon/app_icon.png" ]]; then
  cp "$REPO_ROOT/assets/icon/app_icon.png" "$PORTABLE_STAGE/fscrcpy.png"
fi
cat > "$PORTABLE_STAGE/portable.flag" <<'EOF'
fScrcpy Portable Mode Marker - delete this file to store settings in standard XDG data directories.
EOF

TAR_PATH="$OUTPUT_DIR/${PORTABLE_NAME}.tar.gz"
rm -f "$TAR_PATH"
tar -C "$TMP_DIR" -czf "$TAR_PATH" "$PORTABLE_NAME"
if [[ ! -f "$TAR_PATH" ]]; then
  echo "Error: Expected Linux portable tarball was not created: $TAR_PATH" >&2
  exit 1
fi
echo "Created Linux Portable TAR.GZ: $TAR_PATH"
ls -lh "$TAR_PATH"

# 2. Native Debian/Ubuntu Package (.deb)
if [[ "$SKIP_DEB" -eq 0 ]]; then
  if ! command -v dpkg-deb >/dev/null 2>&1; then
    echo "Error: dpkg-deb not found! Install dpkg or pass --skip-deb." >&2
    exit 1
  fi

  case "$ARCH" in
    x64|amd64|x86_64) DEB_ARCH="amd64" ;;
    arm64|aarch64) DEB_ARCH="arm64" ;;
    *)
      echo "Error: Unsupported Linux architecture for .deb: $ARCH" >&2
      exit 1
      ;;
  esac

  # Follow Debian Policy 5.6.12: prerelease `-beta.1` uses `~beta.1` so it sorts before final `1.0.0`.
  DEB_VERSION="$(printf '%s' "$VERSION" | tr '-' '~')"

  DEB_STAGE="$TMP_DIR/deb_pkg"
  mkdir -p \
    "$DEB_STAGE/DEBIAN" \
    "$DEB_STAGE/opt/fscrcpy" \
    "$DEB_STAGE/usr/bin" \
    "$DEB_STAGE/usr/share/applications" \
    "$DEB_STAGE/usr/share/icons/hicolor/512x512/apps"

  cp -a "$BASE_PAYLOAD/." "$DEB_STAGE/opt/fscrcpy/"
  ln -s /opt/fscrcpy/fscrcpy "$DEB_STAGE/usr/bin/fscrcpy"

  if [[ -f "$REPO_ROOT/assets/icon/app_icon.png" ]]; then
    cp "$REPO_ROOT/assets/icon/app_icon.png" \
      "$DEB_STAGE/usr/share/icons/hicolor/512x512/apps/fscrcpy.png"
  fi

  cat > "$DEB_STAGE/usr/share/applications/fscrcpy.desktop" <<'EOF'
[Desktop Entry]
Type=Application
Name=fScrcpy
Comment=Modern Flutter desktop ADB workbench and scrcpy orchestrator
Exec=/opt/fscrcpy/fscrcpy
Icon=fscrcpy
Terminal=false
Categories=Development;Utility;
Keywords=android;adb;scrcpy;mirror;debug;
StartupWMClass=com.example.fscrcpy
EOF

  INSTALLED_SIZE="$(du -sk "$DEB_STAGE/opt" "$DEB_STAGE/usr" | awk '{sum+=$1} END {print sum}')"

  cat > "$DEB_STAGE/DEBIAN/control" <<EOF
Package: fscrcpy
Version: ${DEB_VERSION}
Section: devel
Priority: optional
Architecture: ${DEB_ARCH}
Installed-Size: ${INSTALLED_SIZE}
Depends: libgtk-3-0t64 | libgtk-3-0, libx11-6, libxi6, liblzma5
Maintainer: fScrcpy Contributors <https://github.com/phcbest/fScrcpy>
Homepage: https://github.com/phcbest/fScrcpy
Description: Modern desktop ADB workbench and scrcpy orchestrator
 Built with Flutter Desktop, combining a real-time ADB 5037 TCP engine
 with official scrcpy mirroring, wireless QR pairing, and bundled runtime.
EOF

  chmod 0755 "$DEB_STAGE/DEBIAN"
  chmod 0644 "$DEB_STAGE/DEBIAN/control"
  chmod 0644 "$DEB_STAGE/usr/share/applications/fscrcpy.desktop"

  DEB_NAME="fScrcpy-v${VERSION}-linux-${ARCH}.deb"
  DEB_PATH="$OUTPUT_DIR/$DEB_NAME"
  rm -f "$DEB_PATH"

  dpkg-deb --build --root-owner-group "$DEB_STAGE" "$DEB_PATH"
  if [[ ! -f "$DEB_PATH" ]]; then
    echo "Error: Expected Linux DEB package was not created: $DEB_PATH" >&2
    exit 1
  fi
  echo "Created Linux DEB Installer: $DEB_PATH"
  ls -lh "$DEB_PATH"
fi
