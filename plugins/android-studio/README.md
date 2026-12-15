# fScrcpy Companion for Android Studio

Lightweight bidirectional companion plugin bridging **Android Studio** (`2024.1+` / `241.*` through `2026.2+`) with **fScrcpy Desktop** over a local authenticated JSON-RPC 2.0 WebSocket bridge (`127.0.0.1` ephemeral port).

## Features

1. **Zero-Config Multi-Project Context Sync**
   - Automatically tracks all open Android Studio windows and follows the currently focused project.
   - Syncs `applicationId` / `namespace`, active Build Variant, Git branch & short commit hash, and Android Studio's SDK `adb` path to `fScrcpy`.
2. **Android Studio → fScrcpy**
   - **Toolbar One-Click Mirror & Multi-Device Anchoring**: Click the toolbar `fScrcpy` button to bring an already-running mirroring window to the front natively (or start a fresh high-FPS session, auto-launching `fScrcpy` desktop if closed). When 2+ online devices are detected, a compact device dropdown automatically appears to the **left** of the mirror button to anchor any device or follow Android Studio's selected device — zero popup interruptions.
   - **Editor Gutter & Context Menu**: Click the gutter icon or right-click inside any `Activity` class (Java/Kotlin) or `AndroidManifest.xml` `<data android:scheme=...>` DeepLink to launch it directly on the anchored device.
   - **Run Auto-Focus & Gradle APK Push**: Optionally focus/launch mirroring on Android Run/Debug (configurable in settings), and get a one-click balloon notification (or **Tools → fScrcpy Companion → Push Latest Built APK**) after Gradle APK builds.
3. **fScrcpy → Android Studio**
   - **Multi-Project PSI Jump-to-Source**: Click **Open in AS** on the foreground Activity or click any stack frame in Crash Time Machine to jump straight to the matching project & exact line (with library/decompiled fallback).
   - **One-Click Attach Debugger**: Click **Attach** beside the foreground process in `fScrcpy` to attach Android Studio's Java/Kotlin debugger (silent attach when available, with automatic fallback to focusing the matching project's Attach Debugger dialog).
4. **Automatic Dev Metadata Enrichment**
   - Crash Time Machine `report.md` and 30s Rolling Buffer `clip_info.txt` automatically embed the matching Android Studio project name, Build Variant, Git branch, and commit hash.

## Installation

### Option 1: One-Click Offline Install inside fScrcpy (Recommended)

1. Launch **fScrcpy Desktop**.
2. Click **Android Studio Plugin** in the left sidebar (or the homepage card / overview banner / Settings → Paths & ADB).
3. Select the auto-detected local Android Studio installation(s) and click **One-Click Install**.
4. Restart Android Studio — `fScrcpy` will connect automatically within 3 seconds.

### Option 2: Manual Install from Disk

1. Download `fscrcpy-android-studio-companion-v*.zip` from [GitHub Releases](https://github.com/phcbest/fScrcpy/releases) (or export it via **Export Plugin ZIP** inside `fScrcpy`).
2. Open Android Studio → **Settings / Preferences** → **Plugins** → gear icon (`⚙️`) → **Install Plugin from Disk...**
3. Select the ZIP archive and restart Android Studio.

Plugin preferences (auto-focus on Run, pinned default device, auto-follow AS selected device, Gradle APK push, custom executable path) can be customized at **Settings → Tools → fScrcpy Companion**.

## Building & Syncing into fScrcpy (Zero Manual Steps)

`gradle.properties` (`pluginVersion`) is the **single source of truth**. Whenever you update the plugin, run one command to compile, test, package, and overwrite `assets/plugins/fscrcpy-android-studio-companion.zip` (which `fScrcpy` reads its version from dynamically):

```powershell
# Windows
./scripts/sync_studio_plugin.ps1
```

```bash
# macOS / Linux
./scripts/sync_studio_plugin.sh
```

Or invoke the Gradle task directly:

```powershell
cd plugins/android-studio
gradle syncPluginAsset -PandroidStudioPath="C:\Program Files\Android\Android Studio"
```

## Local Bridge Security

- `fScrcpy` binds strictly to `127.0.0.1` on an OS-assigned ephemeral port (`port = 0`).
- Writes discovery metadata (`port`, `pid`, 256-bit random `token`) to `~/.fscrcpy/bridge.json` on startup and removes it on exit.
- Rejects any WebSocket upgrade request with an `Origin` header (prevents browser CSWSH) or an invalid `X-FScrcpy-Token` header.
