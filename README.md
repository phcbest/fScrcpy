<p align="center">
  <img src="assets/icon/app_icon.png" width="96" height="96" alt="fScrcpy icon" />
</p>

<h1 align="center">fScrcpy</h1>

<p align="center">
  <strong>A modern Flutter desktop ADB workbench and scrcpy orchestrator for Windows, macOS, and Linux.</strong>
</p>

<p align="center">
  <a href="README.md">English</a> · <a href="README_zh.md">简体中文</a> · <a href="https://github.com/phcbest/fScrcpy/releases">Releases</a> · <a href="CHANGELOG.md">Changelog</a>
</p>

<p align="center">
  <a href="https://github.com/phcbest/fScrcpy/releases"><img alt="GitHub Release" src="https://img.shields.io/github/v/release/phcbest/fScrcpy?include_prereleases&label=Release&color=10B981" /></a>
  <a href="https://github.com/phcbest/fScrcpy/actions/workflows/release.yml"><img alt="Release Build" src="https://github.com/phcbest/fScrcpy/actions/workflows/release.yml/badge.svg" /></a>
  <img alt="Flutter" src="https://img.shields.io/badge/Flutter-3.47.5-02569B?logo=flutter&logoColor=white" />
  <img alt="Dart" src="https://img.shields.io/badge/Dart-3.13+-0175C2?logo=dart&logoColor=white" />
  <img alt="Platforms" src="https://img.shields.io/badge/Platforms-Windows%20(x64%2FARM64)%20%7C%20macOS%20(arm64%2Fx64)%20%7C%20Linux%20(x64)-2563EB" />
  <img alt="Powered by scrcpy" src="https://img.shields.io/badge/Powered%20by-scrcpy%20v5.1-16A34A" />
</p>

<p align="center">
  <img src="docs/screenshots/en/01_hero_workbench_mirror.jpg" width="96%" alt="fScrcpy Desktop Workbench and Native Mirroring Companion Toolbar" />
</p>

<p align="center">
  <em>fScrcpy Desktop Workbench + Live Official scrcpy Mirroring Window with Native Win32 Companion Side Toolbar.</em>
</p>

---

## Screenshots

<table>
  <tr>
    <td width="50%" align="center">
      <img src="docs/screenshots/en/02_mirror_companion.jpg" alt="High-FPS Mirroring & Native Companion Side Toolbar" /><br/>
      <strong>High-FPS Mirroring &amp; Native Companion Toolbar</strong><br/>
      <sub>Custom app icon, 14 quick actions, QQ-style top-edge auto-hide &amp; native HUD toasts</sub>
    </td>
    <td width="50%" align="center">
      <img src="docs/screenshots/en/03_wireless_pairing.jpg" alt="Android 11+ Wireless QR Code & mDNS Pairing" /><br/>
      <strong>Android 11+ Wireless QR / Code / IP Pairing</strong><br/>
      <sub>Scan QR to auto-pair via mDNS, 6-digit TLS pairing code, or direct TCP/IP connect</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="docs/screenshots/en/04_shortcuts_controls.jpg" alt="Centralized Mouse Bindings & Keyboard Shortcuts" /><br/>
      <strong>Global Mouse Bindings &amp; Shortcut Matrix</strong><br/>
      <sub>Zero-latency scrcpy <code>--mouse-bind</code> presets &amp; keyboard shortcut reference</sub>
    </td>
    <td width="50%" align="center">
      <img src="docs/screenshots/en/05_settings_tray_reconnect.jpg" alt="Settings Center — Bilingual UI, Tray & Auto-Reconnect" /><br/>
      <strong>Settings Center — Bilingual UI, Tray &amp; Auto-Reconnect</strong><br/>
      <sub>Instant ZH/EN switching, system tray residency &amp; 20s disconnect auto-recovery</sub>
    </td>
  </tr>
</table>

---

## Download / Prebuilt Packages

Prebuilt packages with **embedded `scrcpy v5.1` + `adb`** are published automatically on [GitHub Releases](https://github.com/phcbest/fScrcpy/releases):

| Platform | Architecture | Package | Notes |
| :--- | :--- | :--- | :--- |
| **Windows** | x64 (Intel / AMD) | `fScrcpy-v*-windows-x64-setup.exe` | Standard installer with Start Menu & Desktop shortcuts |
| **Windows** | x64 (Intel / AMD) | `fScrcpy-v*-windows-x64-portable.zip` | **True Portable** (`portable.flag` → `./portable_data/`, zero `%APPDATA%` writes) |
| **Windows (WoA)** | ARM64 (Snapdragon / Surface) | `fScrcpy-v*-windows-arm64-setup.exe` | Native Windows ARM64 installer |
| **Windows (WoA)** | ARM64 (Snapdragon / Surface) | `fScrcpy-v*-windows-arm64-portable.zip` | Native Windows ARM64 portable bundle |
| **macOS** | Apple Silicon (M1–M4) | `fScrcpy-v*-macos-arm64.dmg` | Native `arm64` `.app` + `scrcpy-aarch64` |
| **macOS** | Intel (x86_64) | `fScrcpy-v*-macos-x64.dmg` | Native `x86_64` `.app` + `scrcpy-x86_64` |
| **Linux** | x64 (x86_64) | `fScrcpy-v*-linux-x64.deb` | Debian / Ubuntu / Mint installer (`/opt/fscrcpy` + desktop entry) |
| **Linux** | x64 (x86_64) | `fScrcpy-v*-linux-x64-portable.tar.gz` | Universal portable bundle (`portable.flag` → `./portable_data/`) |

> **macOS First-Launch Tip**: Because community builds are ad-hoc signed (not Apple-notarized), if macOS warns that `fScrcpy.app` cannot be opened, drag it to `/Applications` and run once: `xattr -cr /Applications/fScrcpy.app`.

---

## Overview

**fScrcpy** combines a pure-Dart **ADB 5037 TCP protocol engine** with an extensible **official `scrcpy` process orchestrator** and an **embedded + hot-updatable runtime manager**.

Instead of polling `adb devices` in a loop or reimplementing fragile video decoders that lag behind upstream `scrcpy`, fScrcpy lets you enjoy 100% of upstream `scrcpy` performance and features (such as SDL3, hardware decoding, audio forwarding, and virtual displays) while providing a fast, native-feeling desktop workspace for Android device management.

---

## Key Features

### Real-Time ADB 5037 Engine
- **Zero-polling device tracking**: Connects directly to the local ADB daemon (`127.0.0.1:5037`) via `host:track-devices-l` with automatic server startup and exponential-backoff reconnection.
- **Single-RTT hardware inspection**: Collects manufacturer, model, Android version/API, ABI, battery level/charging status, display resolution/DPI, and WLAN IP in one batched shell round-trip.
- **Multi-connection device tree & identity normalization**: Maps each physical phone to its hardware `ro.serialno` (`deviceUid`), collapsing simultaneous USB + Wi-Fi IP + mDNS TLS links under a clean expandable tree with right-click offline cleanup.

### Complete Wireless Debugging Workflow
- **Android 11+ QR code auto-pairing**: Generates standard `WIFI:T:ADB;S:<service>;P:<password>;;` QR codes and monitors `adb mdns services` to pair and connect automatically.
- **6-digit pairing code**: Supports Android 11+ TLS pairing via IP, port, and pairing code.
- **Direct IP connect & one-click USB-to-Wi-Fi**: Connect directly via `host:connect:<addr>`, or switch a USB-attached phone to `tcpip 5555` and connect over its detected WLAN IP in one click.

### Version-Aware `scrcpy` Orchestrator & Windows Companion Toolbar
- **Strongly-typed presets & hot-restart**: Built-in presets (*Daily Dev*, *High Quality*, *Low Latency Screen-Off*) bound to `deviceUid`, smart initial sizing & bounds memory, **Apply & Restart** on config drift (preserving window geometry), optional **20s auto-reconnect** on unexpected disconnect, and **one-click multi-device side-by-side tiling**.
- **Native Windows companion side toolbar**: Follows each `scrcpy` window even when the main console is minimized to tray (Foreground-Lock safe), with custom app icon, dark/light theme sync, custom hover tooltips, classic QQ-style **top-edge auto-hide**, screen-off mirroring, expand notifications, native floating HUD toasts, and live recording timer.
- **Centralized mouse & shortcut controls**: Unified `--mouse-bind` presets (Standard / 3-Button Recents-on-Middle / Game Passthrough) in Settings Center with a first-time mirroring controls guide.
- **Capability matrix & stderr quick-fix**: Probes `scrcpy --version` (`audio`, `camera`, `3.x+` `--new-display` / `--start-app`), injects consistent `ADB` paths, diagnoses MediaCodec / audio / `adb reverse` failures with one-click fixes, and cleans up managed sessions on exit without killing `adb server`.

### Capture, Headless Recording & Crash Time Machine
- **Lossless screenshot & clipboard copy**: Clean white shutter flash feedback, timestamped saves into `Desktop/fScrcpy` (or custom folder), and automatic clipboard write (native Windows `CF_DIB` + lossless `PNG`).
- **Silent headless screen recording**: Background H.264 + AAC MP4/MKV recording (`--no-window --no-control`) with graceful `CTRL_C_EVENT` / `SIGINT` trailer finalization so videos play universally without corruption.
- **Crash Time Machine**: Optional continuous low-overhead Activity lifecycle recorder over pure ADB 5037 TCP; automatically dumps a timestamped forensic bundle (`report.md`, `activity_stack_dump.txt` with Task/Fragment/View state, `logcat_crash.txt`, and crash-moment `screenshot.png`) into the capture folder whenever the foreground app hits a Java/Kotlin crash, Native signal, or ANR.

### Embedded Runtime, Atomic Hot-Updates & True Portable Mode
- **Out-of-the-box standard bundle**: Ships SHA-256 locked official `scrcpy` + `adb` runtime via `third_party/scrcpy/runtime-lock.json`.
- **Safe in-app hot-updates & rollback**: Check GitHub Releases (with optional mirror prefix or custom `manifest.json`), stream download with progress & cancellation, verify SHA-256, extract in a background `Isolate`, run `--version` smoke test, atomically switch `active.json`, or roll back at any time.
- **True Portable Mode**: Placing `portable.flag` beside `fscrcpy.exe` redirects all config and hot-updated runtimes into `<exeDir>/portable_data/`, leaving zero footprint in `%APPDATA%`.

### Desktop Craftsmanship
- **Zero-white-flash centered launch**: Preloads user settings before frame 1, syncs Win32 titlebar & `WM_ERASEBKGND` theme brush, and defers window reveal until the first themed frame presents.
- **Persistent system tray & Settings Center**: Minimize-to-tray support, real-time bilingual UI (**English / 简体中文**), Light/Dark/System themes, curated accent color schemes, and aligned CJK/Latin typography.

---

## Architecture

```mermaid
flowchart TB
    subgraph UI["Presentation Layer (Flutter Desktop)"]
        Sidebar["Device Sidebar & Wireless Pairing"]
        MirrorPanel["Mirroring Presets & Virtual Display"]
        SessionDlg["Active Sessions & Live Logs"]
        RuntimeUI["Runtime Updater & Settings"]
    end

    subgraph State["Application Layer (Riverpod 3)"]
        DeviceReg["DeviceRegistryNotifier (Identity Normalization)"]
        MirrorMgr["MirrorSessionNotifier (Multi-Device Orchestration)"]
        Updater["RuntimeUpdaterNotifier"]
        Settings["AppSettingsNotifier (JSON Persistence)"]
    end

    subgraph Core["Core Layer (Pure Dart)"]
        RuntimeMgr["RuntimeManager (4-Tier Lookup & Atomic Hot-Update)"]
        BinMgr["BinaryManager (Version & Capability Probe)"]
        AdbSock["AdbSocketClient (127.0.0.1:5037 TCP)"]
        AdbCli["AdbCliRunner (pair / tcpip / mdns)"]
        ScrcpyDrv["ScrcpyCliDriver (MirrorSessionDriver)"]
    end

    subgraph External["Host Runtime"]
        AdbDaemon["ADB Server (5037)"]
        ScrcpyProc["Official scrcpy Binary"]
    end

    UI --> State
    State --> Core
    BinMgr --> RuntimeMgr
    AdbSock --> AdbDaemon
    AdbCli --> AdbDaemon
    ScrcpyDrv --> ScrcpyProc
    ScrcpyProc -.-> AdbDaemon
```

> **Extensibility Note**: Mirroring sessions are decoupled behind `MirrorSessionDriver` (`lib/core/scrcpy/mirror_driver.dart`). Today it is backed by `ScrcpyCliDriver`; a future native Texture-rendering driver can be plugged in without rewriting UI or state layers.

---

## Runtime Resolution & Custom Update Manifest

### 4-Tier Binary Resolution Priority
When locating `scrcpy` or `adb`, `BinaryManager` resolves paths in strict order from highest to lowest:

1. **L1 — Custom Path**: User-configured executable path in Settings.
2. **L2 — Managed Hot-Updated Runtime**: `<AppSupportDir>/runtime/scrcpy/versions/<active>/` (selected atomically via `active.json`).
3. **L3 — Bundled Standard Runtime**:
   - Windows release: `<AppDir>/runtime/scrcpy/`
   - macOS release: `fscrcpy.app/Contents/Resources/runtime/scrcpy/`
   - Source development fallback: `third_party/scrcpy/<platform>/`
4. **L4 — System PATH**: Standard OS `PATH` and common Android SDK / Homebrew / Scoop install directories.

### Custom `manifest.json` Schema (Optional)
For corporate intranets or regional CDNs, you can host a static JSON manifest and enter its URL in **Runtime & Settings**:

```json
{
  "version": "5.1",
  "notes": "scrcpy v5.1 standard runtime",
  "windows_x64": {
    "url": "https://cdn.example.com/scrcpy/scrcpy-win64-v5.1.zip",
    "assetName": "scrcpy-win64-v5.1.zip",
    "sha256": "<64-char-lowercase-sha256>",
    "size": 12345678
  },
  "macos_arm64": {
    "url": "https://cdn.example.com/scrcpy/scrcpy-macos-aarch64-v5.1.tar.gz",
    "assetName": "scrcpy-macos-aarch64-v5.1.tar.gz",
    "sha256": "<64-char-lowercase-sha256>"
  },
  "macos_x64": {
    "url": "https://cdn.example.com/scrcpy/scrcpy-macos-x86_64-v5.1.tar.gz",
    "assetName": "scrcpy-macos-x86_64-v5.1.tar.gz",
    "sha256": "<64-char-lowercase-sha256>"
  },
  "linux_x64": {
    "url": "https://cdn.example.com/scrcpy/scrcpy-linux-x86_64-v5.1.tar.gz",
    "assetName": "scrcpy-linux-x86_64-v5.1.tar.gz",
    "sha256": "<64-char-lowercase-sha256>"
  }
}
```

---

## Getting Started

### Prerequisites
- **Flutter SDK**: `3.47.5+` (Dart `3.13.4+`)
- **Windows**: Visual Studio 2022 with **Desktop development with C++**
- **macOS**: Xcode + CocoaPods
- **Linux**: GTK 3, X11, and Xi development headers (`libgtk-3-dev libx11-dev libxi-dev`)

### 1. Install Dependencies
```bash
flutter pub get
```

### 2. Fetch the Embedded Standard Runtime (Recommended)
Binary bundles under `third_party/scrcpy/<platform>/` are git-ignored. Run the helper script for your platform to download and SHA-256-verify the official `scrcpy` bundle (which also includes `adb`):

**Windows (PowerShell):**
```powershell
powershell -ExecutionPolicy Bypass -File scripts/fetch_scrcpy.ps1 -Version 5.1
# Optional mirror prefix if GitHub is slow:
# powershell -ExecutionPolicy Bypass -File scripts/fetch_scrcpy.ps1 -Version 5.1 -MirrorPrefix https://gh-proxy.com/
```

**macOS (Bash):**
```bash
bash scripts/fetch_scrcpy_macos.sh 5.1
# Auto-detects Apple Silicon (aarch64) or Intel (x86_64).
# Optional explicit arch & mirror:
# bash scripts/fetch_scrcpy_macos.sh 5.1 aarch64 https://gh-proxy.com/
```

### 3. Run the App
```bash
# Windows
flutter run -d windows

# macOS
flutter run -d macos

# Linux
flutter run -d linux
```

---

## Building & Release Packaging

Version numbers are managed from the root [`VERSION`](VERSION) file via `./scripts/sync_version.ps1`. See [docs/RELEASE_CHECKLIST.md](docs/RELEASE_CHECKLIST.md) for SemVer tag conventions (`vX.Y.Z`, `-alpha.N`, `-beta.N`, `-rc.N`) and release verification steps.

### Windows Release Build (Portable ZIP + Inno Setup Installer)
`windows/CMakeLists.txt` automatically copies `third_party/scrcpy/windows/` into `<build_output>/runtime/scrcpy/` when present:

```powershell
powershell -ExecutionPolicy Bypass -File scripts/fetch_scrcpy.ps1
flutter build windows --release
powershell -ExecutionPolicy Bypass -File scripts/package_windows.ps1 -Arch x64
```

Outputs in `dist/`: `fScrcpy-v<ver>-windows-<arch>-portable.zip` (with `portable.flag` and VC++ runtime DLLs) and `fScrcpy-v<ver>-windows-<arch>-setup.exe`.

### macOS Release Build (Apple Silicon / Intel DMG)
App Sandbox is disabled in `macos/Runner/DebugProfile.entitlements` and `macos/Runner/Release.entitlements` so the app can connect to local ADB (`127.0.0.1:5037`) and spawn external binaries.

```bash
bash scripts/fetch_scrcpy_macos.sh
flutter build macos --release
bash scripts/package_macos_dmg.sh --arch arm64   # or x64
```

Outputs in `dist/`: `fScrcpy-v<ver>-macos-<arch>.dmg` (embeds `scrcpy + adb` inside `Contents/Resources/runtime/scrcpy/` and ad-hoc signs the bundle).

### Linux Release Build (Portable TAR.GZ + Debian `.deb`)
When `third_party/scrcpy/linux/` is present, `linux/CMakeLists.txt` embeds `scrcpy + adb` into `<bundle>/runtime/scrcpy/`:

```bash
bash scripts/fetch_scrcpy_linux.sh
flutter build linux --release
bash scripts/package_linux.sh --arch x64
```

Outputs in `dist/`: `fScrcpy-v<ver>-linux-x64-portable.tar.gz` (universal portable bundle with `portable.flag`) and `fScrcpy-v<ver>-linux-x64.deb` (Debian/Ubuntu package with desktop launcher).

---

## Project Structure

```text
fScrcpy/
├── lib/
│   ├── main.dart
│   ├── app/
│   │   ├── app.dart                      # Theme & desktop close-cleanup guard
│   │   ├── app_typography.dart           # Cross-platform CJK/Latin & mono typography
│   │   ├── providers.dart                # Riverpod 3 service & state providers
│   │   └── shell_page.dart               # Three-pane desktop workbench UI
│   ├── core/
│   │   ├── adb/
│   │   │   ├── adb_socket_client.dart    # Framed 5037 TCP client & track-devices-l
│   │   │   ├── adb_device_parser.dart    # Device list & single-RTT inspection parser
│   │   │   ├── adb_device_inspector.dart # Batched hardware/runtime inspector
│   │   │   ├── adb_cli_runner.dart       # pair / tcpip / mdns CLI wrapper
│   │   │   ├── adb_protocol_exception.dart
│   │   │   └── models/adb_device.dart
│   │   ├── binary/
│   │   │   ├── binary_info.dart          # BinarySource, BinaryInfo, ScrcpyCapability
│   │   │   ├── binary_manager.dart       # 4-tier binary resolution & probing
│   │   │   ├── runtime_manager.dart      # Embedded & atomic hot-update engine
│   │   │   └── runtime_models.dart
│   │   ├── scrcpy/
│   │   │   ├── mirror_driver.dart        # MirrorSessionDriver interface
│   │   │   ├── scrcpy_launch_config.dart # Typed config, presets & CLI args builder
│   │   │   ├── scrcpy_cli_driver.dart    # Managed scrcpy process lifecycle
│   │   │   └── scrcpy_error_diagnoser.dart
│   │   └── storage/
│   │       └── app_settings_store.dart   # JSON settings, aliases & device presets
│   └── features/
│       ├── devices/                      # DeviceRegistryNotifier & wireless dialog
│       ├── mirroring/                    # MirrorSessionNotifier, config panel & logs
│       └── settings/                     # RuntimeUpdaterNotifier & settings dialog
├── scripts/
│   ├── fetch_scrcpy.ps1                  # Windows bundled runtime fetcher
│   └── fetch_scrcpy_macos.sh             # macOS bundled runtime fetcher
├── third_party/scrcpy/                   # Local embedded runtime staging (git-ignored)
└── test/
    ├── widget_test.dart                  # Workbench smoke test
    └── core/
        ├── adb_device_parser_test.dart   # 5037 encoding, parser & capability tests
        ├── scrcpy_and_runtime_test.dart  # Args builder, diagnoser & helper tests
        └── runtime_update_flow_test.dart # 7-scenario local HttpServer update E2E tests
```

---

## Testing

Run static analysis and the complete unit/integration test suite (no internet access required; runtime download/update scenarios run against a local loopback `HttpServer` in isolated temp directories):

```bash
dart analyze
flutter test
```

Run only the runtime hot-update end-to-end test suite:

```bash
flutter test test/core/runtime_update_flow_test.dart
```

---

## Roadmap

- [x] **Sprint 1 — Core Infrastructure & ADB 5037 Engine**: 4-tier `BinaryManager`, framed `127.0.0.1:5037` TCP client, real-time `host:track-devices-l`, `ro.serialno` identity normalization, three-pane workbench UI.
- [x] **Sprint 2 — scrcpy Orchestration, Wireless Pairing & Hot-Update Runtime**: Embedded standard runtime packaging, atomic online/offline hot-update with SHA-256 & rollback, typed presets, stderr diagnosis & quick-fix, Android 11+ QR & pairing-code wireless loop, graceful close cleanup.
- [ ] **Sprint 3 — Core ADB Toolbox**:
  - App Manager (package search, drag-and-drop APK / Split APK install, APK export, foreground Activity inspector)
  - Visual File Explorer built on the ADB `sync` binary protocol (`LIST`/`STAT`/`SEND`/`RECV` with cancelable byte progress)
  - High-performance Logcat Viewer (ring buffer, throttled UI updates, package-to-PID auto-tracking, regex filter)
- [ ] **Sprint 4 — Power Tools & Distribution**:
  - One-click HTTP proxy toggle for traffic capture, hardware shortcut bar, custom ADB shell snippets
  - Batch multi-device actions & automated CI release builds (Windows ZIP/Installer, macOS DMG)

---

## Acknowledgements

- Powered by [Genymobile/scrcpy](https://github.com/Genymobile/scrcpy) (Apache License 2.0). When distributing release builds containing bundled `scrcpy` binaries, retain the upstream `LICENSE.txt` and third-party notices included in the official release archive.
