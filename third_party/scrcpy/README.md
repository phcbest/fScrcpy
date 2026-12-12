# Embedded scrcpy Runtime (Lockfile-Driven)

`fScrcpy` follows a **lockfile + on-demand fetch** strategy so release builds bundle a verified standard `scrcpy` + `adb` runtime out of the box without bloating Git history with large binaries.

- **Single source of truth**: [`runtime-lock.json`](./runtime-lock.json) pins the exact official `scrcpy` version, download URLs, and SHA-256 checksums for Windows, macOS (`aarch64` / `x64`), and Linux.
- **Git-ignored binaries**: `windows/`, `macos/`, and `linux/` stay ignored in `.gitignore`.
- **Idempotent & cached**: Fetch scripts write a `.runtime-lock-sha256` stamp and skip re-downloading when the pinned version is already present (both locally and in GitHub Actions cache).
- **Upstream notices**: Keep upstream `LICENSE` / notice files included in the official `scrcpy` (Apache-2.0) archives when redistributing packaged builds.

## Local Setup Before Building

### Windows (x64)

```powershell
powershell -ExecutionPolicy Bypass -File scripts/fetch_scrcpy.ps1
# Optional GitHub mirror:
powershell -ExecutionPolicy Bypass -File scripts/fetch_scrcpy.ps1 -MirrorPrefix "https://gh-proxy.com/"
```

`windows/CMakeLists.txt` automatically copies `third_party/scrcpy/windows/` into `<AppDir>/runtime/scrcpy/` during Debug/Release builds.

### macOS (Apple Silicon / Intel)

```bash
bash scripts/fetch_scrcpy_macos.sh
# Optional explicit arch & mirror:
bash scripts/fetch_scrcpy_macos.sh --arch aarch64 --mirror https://gh-proxy.com/
```

During local `flutter run -d macos`, `RuntimeManager` auto-discovers `third_party/scrcpy/macos/`. For `.app` release packaging, copy `third_party/scrcpy/macos/` into `fscrcpy.app/Contents/Resources/runtime/scrcpy/` (handled automatically by `.github/workflows/release.yml`).

### Linux (x64)

```bash
bash scripts/fetch_scrcpy_linux.sh
```
