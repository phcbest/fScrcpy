<p align="center">
  <img src="assets/icon/app_icon.png" width="96" height="96" alt="fScrcpy icon" />
</p>

<h1 align="center">fScrcpy</h1>

<p align="center">
  <strong>A modern Flutter desktop ADB workbench and scrcpy orchestrator for Windows, macOS, and Linux.</strong>
</p>

<p align="center">
  <a href="README.md">English</a> · <a href="README_zh.md">简体中文</a>
</p>

<p align="center">
  <img alt="Flutter" src="https://img.shields.io/badge/Flutter-3.47+-02569B?logo=flutter&logoColor=white" />
  <img alt="Dart" src="https://img.shields.io/badge/Dart-3.13+-0175C2?logo=dart&logoColor=white" />
  <img alt="Platforms" src="https://img.shields.io/badge/Platforms-Windows%20%7C%20macOS%20%7C%20Linux-2563EB" />
  <img alt="Powered by scrcpy" src="https://img.shields.io/badge/Powered%20by-scrcpy-16A34A" />
</p>

---

## Overview

**fScrcpy** combines a pure-Dart **ADB 5037 TCP protocol engine** with an extensible **official `scrcpy` process orchestrator** and an **embedded + hot-updatable runtime manager**.

Instead of polling `adb devices` in a loop or reimplementing fragile video decoders that lag behind upstream `scrcpy`, fScrcpy lets you enjoy 100% of upstream `scrcpy` performance and features (such as SDL3, hardware decoding, audio forwarding, and virtual displays) while providing a fast, native-feeling desktop workspace for Android device management.

---

## Key Features

### Real-Time ADB 5037 Engine
- **Zero-polling device tracking**: Connects directly to the local ADB daemon (`127.0.0.1:5037`) via `host:track-devices-l` with automatic server startup and exponential-backoff reconnection.
- **Single-RTT hardware inspection**: Collects manufacturer, model, Android version/API, ABI, battery level/charging status, display resolution/DPI, and WLAN IP in one batched shell round-trip.
- **Cross-transport identity normalization**: Maps each device to its hardware `ro.serialno` (`deviceUid`), so aliases and mirroring presets persist seamlessly when switching between USB and Wi-Fi.

### Complete Wireless Debugging Workflow
- **Android 11+ QR code auto-pairing**: Generates standard `WIFI:T:ADB;S:<service>;P:<password>;;` QR codes and monitors `adb mdns services` to pair and connect automatically.
- **6-digit pairing code**: Supports Android 11+ TLS pairing via IP, port, and pairing code.
- **Direct IP connect & one-click USB-to-Wi-Fi**: Connect directly via `host:connect:<addr>`, or switch a USB-attached phone to `tcpip 5555` and connect over its detected WLAN IP in one click.

### Version-Aware `scrcpy` Orchestrator
- **Strongly-typed presets**: Built-in presets (*Daily Dev*, *High Quality*, *Low Latency Screen-Off*) plus per-device automatic persistence keyed by `deviceUid`.
- **Capability matrix**: Automatically probes `scrcpy --version` and enables/guards version-specific features (audio forwarding, camera, `3.x+` virtual display `--new-display`, `--start-app`, gamepad).
- **Consistent ADB environment**: Injects the resolved `ADB` executable path into child `scrcpy` processes to prevent client/server version mismatch kills.
- **Stderr error diagnosis & quick-fix**: Detects common failures (unauthorized device, MediaCodec encoder errors, audio failures, `adb reverse` port conflicts) and offers one-click remediation and retry.
- **Graceful process cleanup**: Terminates managed `scrcpy` sessions on window close without killing the shared `adb server` used by Android Studio or other tools.

### Embedded Runtime & Atomic Hot-Updates
- **Out-of-the-box standard bundle**: Official `scrcpy` release archives include `scrcpy`, `scrcpy-server`, dependent DLLs/libraries, and `adb`, bundled alongside the app during release builds.
- **Safe in-app hot-updates**: Check GitHub Releases (with optional mirror prefix or custom `manifest.json`), stream download with progress & cancellation, verify SHA-256 against `SHA256SUMS.txt`, extract in a background `Isolate` into an isolated version directory (avoiding Windows file locks), run a `--version` smoke test, and atomically switch `active.json`.
- **Offline import & instant rollback**: Import local `.zip` / `.tar.gz` official release archives directly, roll back to retained previous versions, or reset to the bundled baseline at any time.

### Desktop Craftsmanship
- **Flicker-free centered launch**: Native Win32 (`CreateCentered` with per-monitor DPI & taskbar-aware `rcWork`) and macOS (`MainFlutterWindow`) centered startup.
- **Aligned CJK/Latin typography**: Platform-specific UI and monospace font stacks (`Microsoft YaHei UI` / `Cascadia Mono` on Windows, `PingFang SC` / `SF Mono` on macOS, `Noto Sans CJK SC` / `JetBrains Mono` on Linux) with Light/Dark/System themes.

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

### Windows Release Build
`windows/CMakeLists.txt` automatically copies `third_party/scrcpy/windows/` into `<build_output>/runtime/scrcpy/` when present:

```powershell
powershell -ExecutionPolicy Bypass -File scripts/fetch_scrcpy.ps1 -Version 5.1
flutter build windows --release
```

Output directory: `build/windows/x64/runner/Release/` (contains `fscrcpy.exe` and `runtime/scrcpy/`).

### macOS Release Build
App Sandbox is disabled in `macos/Runner/DebugProfile.entitlements` and `macos/Runner/Release.entitlements` so the app can connect to local ADB (`127.0.0.1:5037`) and spawn external binaries.

```bash
bash scripts/fetch_scrcpy_macos.sh 5.1
flutter build macos --release
```

To embed the runtime inside the `.app` bundle for DMG distribution, add a Copy / Run Script Build Phase in Xcode targeting `Contents/Resources/runtime/scrcpy/` (see [third_party/scrcpy/README.md](third_party/scrcpy/README.md)).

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
