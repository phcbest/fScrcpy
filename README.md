<p align="center">
  <img src="assets/icon/app_icon.png" width="96" height="96" alt="fScrcpy icon" />
</p>

<h1 align="center">fScrcpy</h1>

<p align="center">
  <strong>A modern Flutter desktop Android (ADB / scrcpy) &amp; iOS / iPadOS (AirPlay 2) workbench for Windows, macOS, and Linux.</strong>
</p>

<p align="center">
  <a href="README.md">English</a> · <a href="README_zh.md">简体中文</a> · <a href="docs/IOS_IPADOS_GUIDE.md">iOS / iPadOS Guide</a> · <a href="https://github.com/phcbest/fScrcpy/releases">Releases</a> · <a href="CHANGELOG.md">Changelog</a>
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
      <img src="docs/screenshots/en/05_settings_tray_reconnect.jpg" alt="Settings Center — 6-Language UI, Tray & Auto-Reconnect" /><br/>
      <strong>Settings Center — 6-Language UI, Tray &amp; Auto-Reconnect</strong><br/>
      <sub>Instant EN / 简体 / 繁體 / 日本語 / 한국어 / Español switching, tray residency &amp; 20s auto-recovery</sub>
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
| **Android Studio** | `2024.1`–`2026.2+` | `fscrcpy-android-studio-companion-v*.zip` | Companion IDE plugin (also **bundled offline inside fScrcpy** for 1-click install!) |

> **macOS First-Launch Tip**: Because community builds are ad-hoc signed (not Apple-notarized), if macOS warns that `fScrcpy.app` cannot be opened, drag it to `/Applications` and run once: `xattr -cr /Applications/fScrcpy.app`.

---

## Overview

**fScrcpy** combines a pure-Dart **ADB 5037 TCP protocol engine** with an extensible **official `scrcpy` process orchestrator** and an **embedded + hot-updatable runtime manager**.

Instead of polling `adb devices` in a loop or reimplementing fragile video decoders that lag behind upstream `scrcpy`, fScrcpy lets you enjoy 100% of upstream `scrcpy` performance and features (such as SDL3, hardware decoding, audio forwarding, and virtual displays) while providing a fast, native-feeling desktop workspace for Android device management.

---

## Key Features

### Real-Time Dynamic ADB Engine
- **Zero-polling device tracking, dynamic server port & AS ADB alignment**: Connects directly to the ADB daemon via `host:track-devices-l` with automatic server startup and exponential-backoff reconnection. Supports custom ADB host/port, `ANDROID_ADB_SERVER_PORT`, automatic port-conflict fallback (no hardcoded `5037`), and **Android Studio SDK ADB conflict detection with one-click alignment** to prevent `killing adb server` debugger disconnects.
- **Single-RTT hardware inspection**: Collects manufacturer, model, Android version/API, ABI, battery level/charging status, display resolution/DPI, and WLAN IP in one batched shell round-trip.
- **Multi-connection device tree & identity normalization**: Maps each physical phone to its hardware `ro.serialno` (`deviceUid`), collapsing simultaneous USB + Wi-Fi IP + mDNS TLS links under a clean expandable tree with right-click offline cleanup.

### App Manager & Cross-Platform Native Drag-and-Drop
- **Real app names, squircle icons & list/grid views**: Pure-Dart remote ZIP partial parsing of `AndroidManifest.xml` + `resources.arsc` extracts localized app labels and Adaptive/legacy icons, normalizes them into crisp uniform squircles, and caches them across memory LRU + disk (`v2`) with concurrency-limited lazy loading. Preserves search/filter state across tab switches.
- **Zero-subprocess streaming APK / Split APK install**: Uses pipelined `addStream` TCP transfers and `abb_exec` / `pm install-create` streaming install for fast single-APK, batch-APK, and Split APKs deployment, plus foreground `Activity` inspector, one-click launch/force-stop/clear-data/uninstall/export APK, and direct jump to internal (`run-as` sandbox) or external app storage folders.
- **Zero-dependency native drag-and-drop everywhere**: Native Windows OLE `IDropTarget`, macOS `NSDraggingDestination`, and Linux GTK3 drop handlers let you drag `.apk` files, APK folders, or regular files directly onto the Apps tab, main workspace, or Windows `scrcpy` mirroring window with translucent hover overlays and persistent progress HUD toasts.

### MT-Style Dual-Pane Android File Explorer
- **Pure-Dart ADB `sync:` binary protocol**: Implements `STAT` / `LIST` (with streaming progress) / `RECV` / `SEND` directly over the ADB TCP channel with pipelined 64 KiB chunks — zero external `adb push/pull` overhead and lossless UTF-8 filenames.
- **Dual device panes & Explorer-grade navigation**: Left ⇄ Right Android folder panes with resizable split handle and collapsible Places Rail; left-aligned breadcrumbs (auto-revealing tail on overflow), clickable `>` chevron sibling/subfolder dropdown menus, monospace full-path hover tooltips, per-folder scroll memory, and progressive loading cards with live scanned item counts for large directories.
- **OS-native selection, cross-pane drag & keyboard shortcuts**: Rubber-band marquee box selection with edge auto-scroll, selected-only cross-pane horizontal drag for on-device instant copy (`cp -r`) or move (`mv`), per-pane external PC file drop, fixed bottom status/batch footer (zero layout shift), emerald `NEW` item highlight + auto-reveal, full desktop shortcuts (`Backspace`, `Delete` with confirmation, `F2`, `F5`, `Ctrl/Cmd+A/C/X/V`, `Alt+Arrows`) with native text-input shortcuts preserved, and a 4-step interactive onboarding guide.
- **Syntax-highlighted editor & media previewers**: Built-in `re_highlight` code/text editor (190+ languages, Atom One light/dark themes, line numbers, JSON pretty-format, `Ctrl+S` direct save including `run-as` sandboxes), lazy disk-cached photo thumbnails, zoomable image gallery (with HEIC/AVIF/SVG system viewer fallback), and fast cached video preview.

### High-Performance Logcat Viewer & Developer Quick Tools
- **60fps Logcat Viewer**: Streams `logcat -v threadtime` over pure ADB TCP into a live-resizable O(1) indexed ring buffer (`20K–500K` lines, default `50K`) with O(batch) incremental filtering, tab keep-alive, level color coding (`V/D/I/W/E/F`), keyword & safe regex search, **searchable App Picker by localized app name or package** (with squircle icons, running PIDs & 1-click foreground lock), pixel-exact single & multi-line drag selection (`Ctrl/Cmd+C`, right-click menu, ±40-line context inspector), persisted soft-wrap toggle with dual scrollbars, and `.log` export.
- **Single-RTT dev toggles, quick test input library & safe capture proxy**: Toggle layout bounds (with instant redraw), **live Force RTL layout** (Android 14+ instant redraw with zero locale residue), GPU overdraw, pointer location, touch indicators, dark mode, animation scale (`0x–5x`), background process kill, and **per-app runtime permission switches (`pm grant` / `pm revoke`)** in one click; store reusable **test accounts (`account → Tab → password` 1-click autofill)** and Unicode/ASCII text snippets; configure HTTP capture proxies (`Reqable` / `Charles` / `Proxyman` / `Whistle` / `mitmproxy`) with auto-detected LAN IP and **automatic proxy reset on app exit**; launch saved DeepLinks and custom ADB shell snippets.

### Android Studio Companion Plugin (Bidirectional IDE Bridge)
- **Built-in offline 1-click installer**: `fScrcpy` bundles the lightweight companion plugin (`plugins/android-studio/`, compatible with Android Studio `2024.1` through `2026.2+`) directly in the app — open the **AS Companion Plugin** entry from the homepage sidebar, empty home card, overview banner, or Settings to auto-detect all local Android Studio versions and install/upgrade offline in one click.
- **Zero-config multi-project context sync**: Connects over an authenticated local loopback JSON-RPC 2.0 WebSocket (`127.0.0.1` ephemeral port, 256-bit token, anti-CSWSH `Origin` rejection, proxy-bypass loopback), following whichever Android Studio window is focused and syncing `applicationId`, Build Variant, Git branch/commit, selected target device, and SDK `adb` path.
- **AS → fScrcpy control**: Main toolbar one-click high-FPS mirror button (brings existing mirroring windows to front natively or cold-starts `fScrcpy` and mirrors automatically), automatic left-side multi-device dropdown (`ComboBoxAction`) when 2+ devices are online, pinned default device & automatic AS toolbar device following, editor gutter icons & right-click menu on Java/Kotlin `Activity` classes and `AndroidManifest.xml` DeepLinks, optional Run/Debug auto-focus, and Gradle post-build APK push notification.
- **fScrcpy → AS reverse navigation & debugging**: Multi-project IntelliJ PSI Jump-to-Source (`JavaPsiFacade` + `FilenameIndex` + library fallback) from the foreground Activity card and Crash Time Machine stack frames, one-click **Attach Debugger**, and automatic project/variant/Git metadata enrichment in Crash `report.md` and 30s clip `clip_info.txt`.

### Complete Wireless Debugging Workflow
- **Android 11+ QR code auto-pairing**: Generates standard `WIFI:T:ADB;S:<service>;P:<password>;;` QR codes and monitors `adb mdns services` to pair and connect automatically.
- **6-digit pairing code**: Supports Android 11+ TLS pairing via IP, port, and pairing code.
- **Direct IP connect & one-click USB-to-Wi-Fi**: Connect directly via `host:connect:<addr>`, or switch a USB-attached phone to `tcpip 5555` and connect over its detected WLAN IP in one click.

### Version-Aware `scrcpy` Orchestrator & Windows Companion Toolbar
- **Global crisp presets & hot-restart**: Unified global mirroring profile (`1920 px · 12 Mbps · 60 FPS` *Daily Dev*, *High Quality*, *Battery Saver*) with per-device remembered window coordinates (`deviceWindowBounds`), **Apply & Restart** on config drift, optional **20s auto-reconnect** on unexpected disconnect, and **one-click multi-device side-by-side tiling**.
- **Native Windows companion side toolbar**: Follows each `scrcpy` window even when the main console is minimized to tray (Foreground-Lock safe), with custom app icon, dark/light theme sync, custom hover tooltips, classic QQ-style **top-edge auto-hide**, screen-off mirroring, expand notifications, native floating HUD toasts, and live recording timer.
- **Centralized mouse & shortcut controls**: Unified `--mouse-bind` presets (Standard / 3-Button Recents-on-Middle / Game Passthrough) in Settings Center with a first-time mirroring controls guide.
- **Capability matrix & stderr quick-fix**: Probes `scrcpy --version` (`audio`, `camera`, `3.x+` `--new-display` / `--start-app`), injects consistent `ADB` paths, diagnoses MediaCodec / audio / `adb reverse` failures with one-click fixes, and cleans up managed sessions on exit without killing `adb server`.

### Capture, 30s Rolling Time Machine & Crash Forensic Bundler
- **Lossless screenshot & clipboard copy**: Clean white shutter flash feedback, timestamped saves into `Desktop/fScrcpy` (or custom folder), and automatic clipboard write (native Windows `CF_DIB` + lossless `PNG`).
- **Silent headless screen recording & 30s Rolling Buffer**: Background H.264 + AAC MP4/MKV recording (`--no-window --no-control`) with graceful `CTRL_C_EVENT` / `SIGINT` trailer finalization, plus an optional **30-second Time Machine rolling buffer** (circular 15s segments) that saves the last ~30s of video, synced `logcat_window.txt`, and Android Studio project/Git metadata (`clip_info.txt`) in one click when an intermittent bug happens.
- **Crash Time Machine**: Optional continuous low-overhead Activity lifecycle recorder over pure ADB 5037 TCP; automatically dumps a timestamped forensic bundle (`report.md` with AS project/variant/Git context, `activity_stack_dump.txt`, `logcat_crash.txt`, and `screenshot.png`) whenever the foreground app crashes or ANRs, with clickable stack frames that jump straight into Android Studio via PSI.

### Embedded Runtime, Install-Free App Auto-Update & True Portable Mode
- **Out-of-the-box standard bundle**: Ships SHA-256 locked official `scrcpy` + `adb` runtime via `third_party/scrcpy/runtime-lock.json`.
- **Install-free in-place app updates & system proxy detection**: Checks GitHub Releases for new `fScrcpy` builds, automatically follows Windows/macOS system HTTP proxies, verifies SHA-256, extracts in a background `Isolate`, and swaps binaries in-place with automatic rollback on failure — no installer wizard needed for portable builds.
- **Safe `scrcpy` runtime hot-updates & rollback**: Check GitHub Releases (with optional mirror prefix or custom `manifest.json`), stream download with progress & cancellation, verify SHA-256, extract in a background `Isolate`, run `--version` smoke test, atomically switch `active.json`, or roll back at any time.
- **True Portable Mode**: Placing `portable.flag` beside `fscrcpy.exe` redirects all config and hot-updated runtimes into `<exeDir>/portable_data/`, leaving zero footprint in `%APPDATA%`.

### iOS & iPadOS AirPlay 2 Wireless Mirroring (Decoupled)
- **100% decoupled from Android**: Lives in its own subsystem (`lib/core/ios/` & `lib/features/ios/`) and integrates smoothly into the unified device sidebar so Android and iPhone/iPad sessions run side-by-side without interfering with ADB or `scrcpy`.
- **Zero-signing AirPlay 2 wireless mirroring (`UxPlay`)**: 60fps H.264/HEVC video + audio sync for both iPhone and iPad with pre-bundled Windows runtime, in-app 1-click download / offline ZIP import, automatic environment checks (`uxplay`, Windows `Bonjour` / macOS mDNS / Linux Avahi), receiver name, 7 curated resolution presets (`720p`–`4K UHD`, portrait iPhone & `iPad Pro 4:3`), H.265 toggle, true `30/60fps`, optional 4-digit PIN, and live receiver logs. See the full **[iOS & iPadOS Guide](docs/IOS_IPADOS_GUIDE.md)**.
- **Zero-signing Remote Control via ESP32-C3 BLE HID *(Planned / Upcoming)***: Upcoming plug-and-play USB-C **ESP32-C3** Bluetooth 5.0 HID bridge (mouse, scroll, keyboard & system keys for iOS / iPadOS with zero Apple ID signing, zero Developer Mode, and browser 1-click firmware flashing — currently awaiting hardware arrival to begin bring-up). Track progress in **[docs/IOS_ESP32_HID_TODO.md](docs/IOS_ESP32_HID_TODO.md)**.

### Desktop Craftsmanship
- **Zero-white-flash centered launch**: Preloads user settings before frame 1, syncs Win32 titlebar & `WM_ERASEBKGND` theme brush, and defers window reveal until the first themed frame presents.
- **Persistent system tray, 6-language i18n & Settings Center**: Minimize-to-tray support, real-time 6-language UI (**English / 简体中文 / 繁體中文 / 日本語 / 한국어 / Español**) powered by Flutter `gen-l10n` ARB catalogs, Light/Dark/System themes, curated accent color schemes, and aligned CJK/Latin typography.

---

## Architecture

```mermaid
flowchart TB
    subgraph UI["Presentation Layer (Flutter Desktop)"]
        Sidebar["Device Sidebar & Wireless Pairing"]
        MirrorPanel["Overview, Mirroring Presets & Virtual Display"]
        Toolbox["Apps Manager · MT Dual-Pane Files · Logcat · Quick Tools"]
        RuntimeUI["App/Runtime Updaters & Settings Center"]
    end

    subgraph State["Application Layer (Riverpod 3)"]
        DeviceReg["DeviceRegistryNotifier (Identity Normalization)"]
        MirrorMgr["MirrorSessionNotifier & Crash Time Machine"]
        Updater["AppUpdateNotifier & RuntimeUpdaterNotifier"]
        Settings["AppSettingsNotifier (JSON Persistence)"]
    end

    subgraph Core["Core Layer (Pure Dart & Native Bridges)"]
        RuntimeMgr["RuntimeManager & AppUpdateManager (SHA-256 + Rollback)"]
        BinMgr["BinaryManager (4-Tier Lookup & AS ADB Alignment)"]
        AdbSock["AdbSocketClient & AdbSyncClient (Dynamic Host/Port TCP)"]
        AdbServices["Apps / Icon Extractor / Logcat / Shortcuts Services"]
        ScrcpyDrv["ScrcpyCliDriver, Rolling Buffer & Native Overlay Bridges"]
        IdeBridge["CompanionBridgeServer (127.0.0.1 JSON-RPC) & Plugin Installer"]
    end

    subgraph External["Host Runtime & IDE"]
        AdbDaemon["ADB Server (Dynamic Port)"]
        ScrcpyProc["Official scrcpy Binary"]
        AndroidStudio["Android Studio Companion Plugin (Optional)"]
    end

    UI --> State
    State --> Core
    BinMgr --> RuntimeMgr
    AdbServices --> AdbSock
    AdbSock --> AdbDaemon
    ScrcpyDrv --> ScrcpyProc
    ScrcpyProc -.-> AdbDaemon
    IdeBridge <--> AndroidStudio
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
│   │   ├── app_localizations.dart        # Bilingual EN/ZH strings
│   │   ├── app_typography.dart           # Cross-platform CJK/Latin & mono typography
│   │   ├── providers.dart                # Riverpod 3 service & state providers
│   │   └── shell_page.dart               # Multi-tab desktop workbench shell
│   ├── core/
│   │   ├── adb/
│   │   │   ├── adb_server_endpoint.dart  # Dynamic ADB host/port & conflict fallback
│   │   │   ├── adb_socket_client.dart    # Framed TCP client, track-devices-l & shell stream
│   │   │   ├── adb_sync_client.dart      # Pure-Dart ADB sync: STAT/LIST/RECV/SEND
│   │   │   ├── device_apps_service.dart  # Streaming APK install, app queries & actions
│   │   │   ├── apk_icon_extractor.dart   # Remote ZIP AndroidManifest/arsc icon & label parser
│   │   │   ├── logcat_parser.dart        # Threadtime parser & 6,000-entry ring buffer
│   │   │   ├── device_shortcuts_service.dart # Single-RTT dev toggles, proxy & DeepLinks
│   │   │   └── models/adb_device.dart
│   │   ├── binary/                       # 4-tier BinaryManager & atomic scrcpy RuntimeManager
│   │   ├── network/                      # Windows/macOS system proxy-aware HttpClient
│   │   ├── platform/                     # Zero-dependency Win/macOS/Linux native file drop
│   │   ├── scrcpy/                       # MirrorSessionDriver, presets, overlay bridge & diagnoser
│   │   ├── storage/                      # JSON settings store & true portable path resolver
│   │   └── update/                       # Install-free in-place app updater with rollback
│   └── features/
│       ├── apps/                         # Apps Manager (list/grid, icons, drag-drop install)
│       ├── devices/                      # DeviceRegistryNotifier & wireless pairing dialog
│       ├── files/                        # MT dual-pane explorer, syntax editor, thumbnails & guide
│       ├── logcat/                       # 60fps Logcat viewer with PID auto-tracking
│       ├── mirroring/                    # Mirror sessions, presets, recording & Crash Time Machine
│       ├── settings/                     # Settings Center, app & runtime updaters
│       └── tools/                        # Dev quick toggles, capture proxy, DeepLinks & snippets
├── scripts/                              # Runtime fetchers, version sync & Win/macOS/Linux packagers
├── third_party/scrcpy/                   # Local embedded runtime staging (git-ignored)
└── test/
    ├── widget_test.dart                  # Workbench smoke test
    └── core/                             # 13 unit & E2E suites (ADB, sync, apps, logcat, updater...)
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

- [x] **Sprint 1 — Core Infrastructure & ADB TCP Engine**: 4-tier `BinaryManager`, framed ADB TCP client (`host:track-devices-l`), `ro.serialno` identity normalization, three-pane workbench UI.
- [x] **Sprint 2 — scrcpy Orchestration, Wireless Pairing & Hot-Update Runtime**: Embedded standard runtime packaging, atomic online/offline hot-update with SHA-256 & rollback, typed presets, stderr diagnosis & quick-fix, Android 11+ QR & pairing-code wireless loop, graceful close cleanup.
- [x] **Sprint 3 — Full ADB Developer Toolbox & Distribution**:
  - Dynamic ADB Server host/port & conflict fallback, install-free in-place app auto-updater with system proxy auto-detection, and automated multi-arch CI releases (Windows x64/ARM64 installer & portable, macOS arm64/x64 DMG, Linux `.deb` & portable)
  - App Manager (list/grid view, localized names & normalized squircle icons, zero-subprocess streaming APK / Split APK install, native cross-platform drag-and-drop on workspace & scrcpy window, foreground Activity inspector, internal/external directory jump)
  - MT-Style Dual-Pane File Explorer built on ADB `sync:` (left⇄right device panes, Explorer-style breadcrumb dropdowns & full-path tooltips, marquee box select, cross-pane drag copy/cut, 190+ language syntax-highlighted editor, lazy image thumbnails & media previews, progressive large-folder loading)
  - 60fps Logcat Viewer (6,000-entry ring buffer, throttled UI, package-to-PID auto-tracking, regex search, `.log` export)
  - Developer Quick Tools (single-RTT dev toggles, one-click HTTP capture proxy with auto-clear on exit, DeepLink launcher, custom ADB shell snippets)
- [ ] **Sprint 4 — IDE Integration & Multi-Device Power Workflows** *(see [docs/INNOVATION_IDEAS.md](docs/INNOVATION_IDEAS.md))*:
  - Android Studio ADB version alignment & one-click Jump-to-Code from top Activity / Crash stack
  - Batch multi-device broadcast actions (multi-install, proxy toggle, DeepLink & UI comparison canvas)
  - Remote ADB host over encrypted SSH / Tailscale / WireGuard tunnels & remote profile sync
- [ ] **Sprint 5 — iOS / iPadOS Zero-Signing Remote Control via ESP32-C3 BLE HID *(Planned)*** *(see [docs/IOS_ESP32_HID_TODO.md](docs/IOS_ESP32_HID_TODO.md))*:
  - Open-source ESP32-C3 NimBLE composite HID firmware (Mouse + Wheel + Keyboard + Consumer Control) with browser 1-click ESP Web Tools flashing
  - Pluggable `IosHidTransport` & `Esp32SerialHidBridge` (USB-CDC auto-discovery, low-latency input capture & shortcut mapping for iPhone and iPad)

---

## Acknowledgements

- Powered by [Genymobile/scrcpy](https://github.com/Genymobile/scrcpy) (Apache License 2.0). When distributing release builds containing bundled `scrcpy` binaries, retain the upstream `LICENSE.txt` and third-party notices included in the official release archive.
