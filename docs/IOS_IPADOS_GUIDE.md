# iOS & iPadOS Mirroring & Control Guide / iOS 与 iPadOS 投屏与操控使用手册

> **Architecture Note / 架构说明**  
> `fScrcpy`'s iOS & iPadOS subsystem (`lib/core/ios/`, `lib/features/ios/`) is **100% decoupled** from Android ADB / `scrcpy`. You can mirror and control Android devices and iPhone / iPad side-by-side inside the same desktop workbench.  
> `fScrcpy` 的 iOS / iPadOS 子系统与现有 Android（ADB / `scrcpy`）**完全解耦**，你可以在同一桌面工作台中同时管理与投屏 Android 手机和 iPhone / iPad。

---

## Quick Overview / 功能模式一览

| Mode / 模式 | Protocol / 协议 | Requirements / 前置条件 | Capabilities / 能力 |
| :--- | :--- | :--- | :--- |
| **Part 1: AirPlay 2 Wireless Mirroring**（零门槛无线投屏） | AirPlay 2 via `UxPlay` | Same Wi-Fi + `UxPlay` (+ Bonjour on Windows). **No cable, no Apple ID signing, no jailbreak.** | 60fps H.264/HEVC video + audio sync, iPhone & iPad portrait/landscape auto-fit, optional 4-digit PIN |
| **Part 2: WDA Pure-Software Control**（纯软件精准操控） | W3C WebDriverAgent (`HTTP 8100` + `MJPEG 9100`) | iOS/iPadOS Developer Mode + WebDriverAgent running on device (USB forward or Wi-Fi). **No extra hardware dongle needed.** | Pixel-accurate tap, long-press, drag/swipe, wheel scroll, CJK/English text input, Home/Lock/Unlock/Volume/Screenshot |

> **Recommended Combo / 黄金组合**：Turn on **AirPlay 2** (left pane) for 60fps native audio/video display, and optionally connect **WDA** (right pane) whenever you need mouse/keyboard control on iPhone or iPad.

---

## Part 1: AirPlay 2 Wireless Mirroring (Zero-Signing) / AirPlay 2 无线投屏（开箱即用）

### 1. Install `UxPlay` / 安装 `UxPlay`

#### Windows (x64 / ARM64)
1. **Install Bonjour Service** (required for AirPlay mDNS discovery on Windows):
   - If you already have iTunes or Apple Devices installed, `Bonjour Service` is usually already present.
   - Otherwise, install **Bonjour Print Services for Windows** (or Bonjour SDK for Windows) and verify `Bonjour Service` is **Running** in Windows Services (`services.msc`).
2. **Install `UxPlay`**:
   - **Prebuilt portable release (recommended)**: Download the latest Windows build from [leapbtw/uxplay-windows Releases](https://github.com/leapbtw/uxplay-windows/releases) and extract `uxplay.exe`.
   - **Or via MSYS2**:
     ```bash
     pacman -S mingw-w64-ucrt-x86_64-uxplay
     ```
3. In `fScrcpy`, open **iOS / iPadOS** in the left sidebar:
   - If `uxplay.exe` is on your system `PATH` (or in `C:\msys64\ucrt64\bin\`), `fScrcpy` detects it automatically.
   - Otherwise click **Select uxplay / 选择 uxplay** and pick your extracted `uxplay.exe`.

#### macOS (Apple Silicon & Intel)
macOS includes native mDNS (`mDNSResponder`) out of the box — just install `uxplay` via Homebrew:
```bash
brew install uxplay
```
`fScrcpy` automatically detects `/opt/homebrew/bin/uxplay` or `/usr/local/bin/uxplay`.

#### Linux (Ubuntu / Debian / Arch)
Install `uxplay` and ensure `avahi-daemon` is active:
```bash
sudo apt update && sudo apt install -y uxplay avahi-daemon
sudo systemctl enable --now avahi-daemon
```

### 2. Start Mirroring from iPhone or iPad / 开始投屏
1. Keep your PC and iPhone/iPad on the **same Wi-Fi LAN**.
2. Open **iOS / iPadOS** in the `fScrcpy` sidebar and configure receiver name (default `fScrcpy`), resolution (`720p` / `1080p` / `2K` / `4K`), FPS (`30` / `60`), audio forwarding, and optional 4-digit PIN.
3. Click **Start AirPlay Receiver / 启动 AirPlay 接收端**.
4. Swipe down **Control Center** on your iPhone or iPad → tap **Screen Mirroring (屏幕镜像)** → choose **`fScrcpy`** (or your custom receiver name).
5. If PIN protection is enabled, enter the 4-digit PIN shown in the `fScrcpy` banner.

---

## Part 2: Pure-Software Touch & Keyboard Control (WDA) / 纯软件键鼠精准操控

WebDriverAgent (`WDA`) lets `fScrcpy` send pixel-accurate W3C pointer and keyboard commands to both **iOS** and **iPadOS** over USB or Wi-Fi — with **zero extra Bluetooth hardware**.

### 1. Prepare Your iPhone / iPad (One-Time Setup) / 手机与平板端一次性准备
1. **Enable Developer Mode (iOS 16+ / iPadOS 16+)**:
   - Open **Settings → Privacy & Security → Developer Mode** (`设置 → 隐私与安全性 → 开发者模式`), toggle it **On**, and reboot.
2. **Install & Launch WebDriverAgent (WDA)** on your device:
   - **macOS (Xcode)**: Clone [appium/WebDriverAgent](https://github.com/appium/WebDriverAgent), sign `WebDriverAgentRunner` with your Apple ID (free or paid), and run `Product → Test` targeting your iPhone/iPad.
   - **Windows / Linux**: Install Apple mobile device drivers (iTunes / Apple Devices on Windows), then launch a signed WDA bundle via `pymobiledevice3` or `go-ios` (`tidevice` / Appium WDA tools).
   - Once running, WDA listens on device port **`8100`** (control HTTP API) and **`9100`** (MJPEG live screen stream).

### 2. Optional: Install a USB Port Forwarder / 可选：安装 USB 端口转发工具
If you prefer connecting over **USB cable** (`http://127.0.0.1:8100`), install any ONE of the following tools onto your `PATH` — `fScrcpy` auto-detects it and forwards ports `8100` & `9100` automatically when **Auto USB Port Forward** is checked:

| Tool / 工具 | Install Command / 安装方式 |
| :--- | :--- |
| **`pymobiledevice3`** (Windows / macOS / Linux) | `pipx install pymobiledevice3` (or `pip install -U pymobiledevice3`) |
| **`iproxy`** (`libimobiledevice`) | macOS: `brew install libimobiledevice` · Linux: `sudo apt install libusbmuxd-tools` |
| **`go-ios`** | Download `ios` binary from [danielpaulus/go-ios](https://github.com/danielpaulus/go-ios/releases) |

> **Wi-Fi WDA Alternative / 免 USB 局域网直连**：If your device is on the same Wi-Fi and WDA is reachable at `http://<device-ip>:8100`, you don't need any USB forwarder — simply uncheck **Auto USB Port Forward**, enter `http://<device-ip>:8100`, and click **Connect WDA**.

### 3. Control Your iPhone / iPad Inside `fScrcpy` / 在工作台内实时操控
Once connected, the right-hand **Interactive Control Canvas** displays live frames (low-latency MJPEG stream on port `9100`, with automatic fallback to WDA `/screenshot` sync if `9100` is unavailable):

| Action / 操作 | Gesture / Shortcut |
| :--- | :--- |
| **Tap / 点按** | Left-click anywhere inside the device frame |
| **Long Press / 长按** | Click and hold (~0.7s) |
| **Swipe / Drag / 拖拽滑动** | Left-click and drag across the screen |
| **Scroll / 上下滚动** | Mouse scroll wheel over the canvas |
| **Type Text / 文本输入** | Use the bottom input bar (`Enter` to send — supports English, Chinese, Japanese, Korean & emojis) |
| **Hardware Buttons / 物理快捷键** | **Home**, **Lock**, **Unlock**, **Vol -**, **Vol +**, **Sync Rotation** (for iPad/iPhone orientation switch), **Screenshot** (auto-saved & copied to clipboard) |

---

## Troubleshooting / 常见问题排查

- **iPhone / iPad cannot see `fScrcpy` in Screen Mirroring / 手机搜不到投屏接收端**
  - Verify both devices are on the same Wi-Fi subnet (disable router "AP Isolation" / guest Wi-Fi isolation).
  - On Windows, confirm **Bonjour Service** shows **Running** in `fScrcpy`, and allow `uxplay.exe` through Windows Defender Firewall (Private network).
- **WDA connects but clicks are offset after rotating iPad / 旋转 iPad 后点击坐标偏移**
  - Click **Sync Rotation (同步横竖屏)** in the remote toolbar to refresh WDA's current logical window dimensions (`GET /window/size`).
- **Why not Windows built-in Bluetooth HID mouse control? / 为什么不在 Windows 上直接用系统蓝牙模拟鼠标？**
  - Windows 11 reserves the BLE HID over GATT profile (`0x1812`) for signed kernel-mode drivers and aborts user-space WinRT advertising (`AdvertisementStatus.Aborted`). Using AirPlay 2 + WDA keeps `fScrcpy` 100% portable, open-source, and free of kernel driver installations or extra hardware dongles.
