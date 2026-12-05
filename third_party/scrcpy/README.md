# Embedded scrcpy Runtime Directory

This directory holds platform-specific standard `scrcpy` release bundles packaged alongside `fScrcpy` during release builds.

- Binary contents under `windows/`, `macos/`, and `linux/` are git-ignored so large executables stay out of Git history.
- Please retain upstream `LICENSE` / notice files included in the official `scrcpy` (Apache-2.0) distribution.

## Windows

- Fetch the standard bundle:
  ```powershell
  powershell -ExecutionPolicy Bypass -File scripts/fetch_scrcpy.ps1 -Version 5.1
  ```
- `windows/CMakeLists.txt` automatically copies `third_party/scrcpy/windows/` to `<AppDir>/runtime/scrcpy/` during Debug/Release builds.

## macOS

- Fetch the standard bundle (auto-detects Apple Silicon `aarch64` or Intel `x86_64`):
  ```bash
  bash scripts/fetch_scrcpy_macos.sh 5.1
  ```
- During local `flutter run -d macos`, `RuntimeManager` automatically detects `third_party/scrcpy/macos/`.
- For `.app` / DMG release packaging, copy `third_party/scrcpy/macos/` into `fscrcpy.app/Contents/Resources/runtime/scrcpy/` (e.g. via an Xcode Build Phase Run Script):
  ```bash
  SRC="${SRCROOT}/../third_party/scrcpy/macos"
  if [ -d "$SRC" ]; then
    DST="${BUILT_PRODUCTS_DIR}/${UNLOCALIZED_RESOURCES_FOLDER_PATH}/runtime/scrcpy"
    rm -rf "$DST" && mkdir -p "$DST"
    cp -R "$SRC/." "$DST/"
  fi
  ```
