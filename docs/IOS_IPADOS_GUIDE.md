# iOS & iPadOS AirPlay 2 Mirroring Guide / iOS 与 iPadOS 无线投屏使用手册

> **Architecture Note / 架构说明**  
> `fScrcpy`'s iOS & iPadOS subsystem (`lib/core/ios/`, `lib/features/ios/`) is **100% decoupled** from Android ADB / `scrcpy`. You can mirror Android devices and iPhone / iPad side-by-side inside the same desktop workbench.  
> `fScrcpy` 的 iOS / iPadOS 子系统与现有 Android（ADB / `scrcpy`）**完全解耦**，你可以在同一桌面工作台中同时管理与投屏 Android 手机和 iPhone / iPad。

---

## Capabilities / 核心能力

- **Zero-Signing AirPlay 2 Wireless Mirroring**: Powered by `UxPlay` — no cable, no Apple ID signing, no Developer Mode, and no jailbreak required.
- **60fps Video & Audio Sync**: Supports `720p` / `1080p` / `2K` / `4K`, `30` / `60 fps`, low-latency mode, audio forwarding, and optional 4-digit PIN protection for both iPhone and iPad.
- **Unified Device Sidebar**: USB-connected (via pure-Dart `usbmuxd`) and active AirPlay iPhones/iPads appear right inside the main device list alongside Android devices.

---

## 1. Install or Auto-Download `UxPlay` / 安装或一键下载 `UxPlay`

### Windows (x64 / ARM64)
- **Pre-bundled in Windows releases**: Official Windows builds ship `uxplay-windows` (with bundled `mDNSResponder.exe` / `dnssd.dll`) out of the box.
- **In-app 1-click download**: If running from source or missing `UxPlay`, open **Settings → iOS / iPadOS** (or the AirPlay workspace) and click **Download UxPlay** or **Import Offline ZIP**.
- **Optional Bonjour Service**: If your system lacks Bonjour and AirPlay discovery does not appear on your phone, install **Bonjour Print Services for Windows** (or iTunes / Apple Devices) and ensure `Bonjour Service` is running.

### macOS (Apple Silicon & Intel)
macOS includes native mDNS (`mDNSResponder`) out of the box — click **Install via Homebrew** in `fScrcpy` or run:
```bash
brew install uxplay
```
`fScrcpy` automatically detects `/opt/homebrew/bin/uxplay` or `/usr/local/bin/uxplay`.

### Linux (Ubuntu / Debian / Arch)
Install `uxplay` and ensure `avahi-daemon` is active:
```bash
sudo apt update && sudo apt install -y uxplay avahi-daemon
sudo systemctl enable --now avahi-daemon
```

---

## 2. Start Mirroring from iPhone or iPad / 开始投屏

1. Keep your PC and iPhone/iPad on the **same Wi-Fi LAN**.
2. Click **Connect / Wireless → iPhone / iPad** (or **Mirror iPhone / iPad** on the welcome screen / `?` Quick Guide) and configure receiver name (default `fScrcpy`), resolution (`720p` / `1080p` / `2K` / `4K`), FPS (`30` / `60`), audio forwarding, and optional 4-digit PIN.
3. Click **Start AirPlay Receiver / 启动 AirPlay 接收端**.
4. Swipe down **Control Center** on your iPhone or iPad → tap **Screen Mirroring (屏幕镜像)** → choose **`fScrcpy`** (or your custom receiver name).
5. If PIN protection is enabled, enter the 4-digit PIN shown in the `fScrcpy` banner.

---

## Troubleshooting / 常见问题排查

- **iPhone / iPad cannot see `fScrcpy` in Screen Mirroring / 手机搜不到投屏接收端**
  - Verify both devices are on the same Wi-Fi subnet (disable router "AP Isolation" / guest Wi-Fi isolation).
  - On Windows, confirm **Bonjour Service** shows **Running** in `fScrcpy`, and allow `uxplay-windows.exe` / `mDNSResponder.exe` through Windows Defender Firewall (Private network).
- **Audio does not play or stutters / 无声音或画面卡顿**
  - Ensure **Forward device audio** is enabled before starting the receiver, or switch to `1080p` / `60 fps` with **Low-latency mode** enabled on crowded Wi-Fi networks.

---

## Upcoming: Zero-Signing Remote Control (ESP32-C3 BLE HID) / 后续规划：ESP32-C3 免签名蓝牙键鼠操控

- **Status / 状态**: `Planned` (awaiting ESP32-C3 hardware bring-up) / 规划中（待 ESP32-C3 硬件到货后启动联调）。
- To control iPhone / iPad with mouse, scroll wheel, keyboard, and system shortcuts **without Apple ID signing or Developer Mode**, `fScrcpy` plans to support a plug-and-play USB-C **ESP32-C3 BLE 5.0 HID bridge** with open-source NimBLE firmware and browser 1-click flashing.
- See the full technical plan and progress checklist in **[IOS_ESP32_HID_TODO.md](IOS_ESP32_HID_TODO.md)**.
