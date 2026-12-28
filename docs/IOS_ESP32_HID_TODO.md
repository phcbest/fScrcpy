# iOS & iPadOS Remote Control via ESP32-C3 BLE HID — Technical Plan & TODO
# iOS / iPadOS 免签名远程操控（ESP32-C3 蓝牙 HID 桥）技术方案与开发待办

> **Status / 当前状态**: `Planned (Waiting for ESP32-C3 Hardware)` / **规划中（待 ESP32-C3 开发板到货后立即启动联调）**  
> **Scope / 目标**: Provide zero-signing, cross-platform mouse, scroll, keyboard, and media-key remote control for **iPhone (iOS)** and **iPad (iPadOS)** alongside `fScrcpy`'s AirPlay 2 mirroring — with **no Apple ID signing, no Developer Mode, no WebDriverAgent, and no jailbreak**.

---

## 1. Why ESP32-C3 BLE HID? / 为什么选择 ESP32-C3 蓝牙 HID 方案？

1. **Zero Apple Ecosystem Friction / 彻底告别签名与开发者模式**  
   Unlike `WebDriverAgent (WDA)` (which requires enabling iOS Developer Mode, signing with an Apple ID, and re-signing every 7 days on free accounts), a standard **Bluetooth Low Energy HID (`0x1812` HOGP)** peripheral pairs directly in iOS / iPadOS Bluetooth settings just like an ordinary wireless mouse and keyboard — permanently, with zero expiration.
2. **Why PC Built-In Bluetooth Cannot Emulate It / 为什么不能直接用电脑自带蓝牙模拟？**  
   - **Windows 11** reserves the BLE HID over GATT profile (`0x1812`) and Classic BT L2CAP HID PSMs (`0x11` / `0x13`) for WHQL-signed kernel drivers; user-space WinRT advertising is aborted (`AdvertisementStatus.Aborted`).
   - **macOS** `CoreBluetooth` similarly restricts standard HID peripheral advertising from normal desktop apps.
3. **Ultra-Low Cost & Cross-Platform / 极低成本且全平台通吃**  
   A bare **ESP32-C3** USB-C board costs ~\$1.5 (~¥8–15), needs **no soldered pin headers**, requires **no extra Windows driver** (uses ESP32-C3's built-in USB-Serial/JTAG CDC interface), and works identically on **Windows, macOS, and Linux**.

---

## 2. Target Hardware Spec / 硬件选型规格

Any standard **ESP32-C3** board with the following specs will be 100% compatible with the upcoming firmware:

- **MCU**: Espressif `ESP32-C3` (RISC-V 160 MHz, BLE 5.0 + native USB-Serial/JTAG)
- **Flash**: **4 MB** (e.g. `ESP32-C3FH4` / `ESP32-C3-MINI-1` / `ESP32-C3-WROOM-02` / `C3 SuperMini` / `C3 Pro Mini`)
- **Connector**: **USB Type-C** (with a data-capable USB-C cable; no GPIO header pins required)
- **Buttons**: Onboard `BOOT` + `RST` buttons recommended for fail-safe firmware flashing

---

## 3. System Architecture / 系统架构设计

```mermaid
flowchart LR
    PC["fScrcpy Desktop (Windows / macOS / Linux)\nMouse · Scroll · Keyboard · Hotkeys"]
    Transport["IosHidTransport (Pluggable Interface)\n1. Esp32SerialHidBridge (USB-CDC)\n2. Future: AndroidBluetoothRelay (Optional)"]
    ESP["ESP32-C3 Firmware\nArduino/ESP-IDF + FreeRTOS + NimBLE\nComposite BLE HID (Mouse + Keyboard + Consumer)"]
    Apple["iPhone (iOS AssistiveTouch) /\niPad (iPadOS Native Cursor)"]

    PC --> Transport --> ESP -- "BLE 5.0 HID (0x1812)" --> Apple
```

### Pluggable Transport Layer (`lib/core/ios/hid/`)
We will keep the desktop input capture decoupled from the physical bridge via an `IosHidTransport` interface:
- **Primary Backend (`Esp32SerialHidBridge`)**: Auto-discovers the ESP32-C3 USB-CDC serial port (`COMx` / `/dev/cu.usbmodem*` / `/dev/ttyACM*`), manages handshake/reconnection, and streams compact HID frames over serial.
- **Future Optional Backend (`AndroidBluetoothRelay`)**: Uses an existing Android 9+ device's official `BluetoothHidDevice` API over ADB forwarding for users who want a zero-hardware fallback.

### Draft Serial Frame Protocol (PC → ESP32-C3)
Simple, fixed-framing binary packets with header + CRC/checksum for sub-millisecond parsing:
- `0x01` **Mouse Move / Buttons / Wheel**: `[buttons: u8, dx: i8, dy: i8, wheelV: i8, wheelH: i8]`
- `0x02` **Keyboard Report**: `[modifiers: u8, keycodes: u8[6]]` (standard 6-key rollover USB/BLE HID boot report)
- `0x03` **Consumer Control (System Keys)**: `[usageId: u16]` (`Home`, `AC Back`, `Power/Lock`, `Volume Up`, `Volume Down`, `Play/Pause`)
- `0x04` **Control / Heartbeat**: `PING` / `PONG`, query BLE pairing & connection state, clear bonding table (`RESET_BONDS`)

---

## 4. Implementation Roadmap & TODO Checklist / 开发与联调待办清单

### Phase 1 — ESP32-C3 Firmware Bring-Up (硬件到货首阶段)
- [ ] Create standalone firmware module under `firmware/esp32-c3-ble-hid/` (PlatformIO / Arduino-ESP32 + `NimBLE-Arduino`)
- [ ] Implement composite BLE HID GATT descriptor: **Relative Mouse + Wheel** + **Standard HID Keyboard** + **Consumer Control**
- [ ] Verify stable BLE pairing, auto-reconnect, and low-latency cursor movement on both **iPadOS** (native pointer) and **iOS** (AssistiveTouch)
- [ ] Implement USB-CDC serial command parser (`115200` / `921600` baud) with connection status LED & `PING`/`STATUS` telemetry
- [ ] Build & publish pre-compiled merged `.bin` firmware + **ESP Web Tools** browser 1-click flasher guide (no IDE required for end users)

### Phase 2 — `fScrcpy` Desktop Bridge & UI Integration (桌面端集成)
- [ ] Design decoupled `IosHidTransport` interface & `Esp32SerialHidBridge` under `lib/core/ios/hid/`
- [ ] Implement cross-platform serial port discovery (auto-detect Espressif USB VID `0x303A`) and live BLE connection status badge
- [ ] Add interactive input capture bar / touchpad + keyboard passthrough mode inside `IosMirrorWorkspace` (with pointer lock / sensitivity / scroll direction settings)
- [ ] Add quick hardware action buttons (`Home`, `Lock`, `Volume ±`, `Spotlight`, `Switch App`) mapped to BLE HID keyboard/consumer shortcuts
- [ ] Add full 6-language ARB localization (`en`, `zh`, `zh_Hant`, `ja`, `ko`, `es`) and unit tests for packet encoding/decoding & transport state machine

### Phase 3 — Polish & Distribution (打磨与发布)
- [ ] Stress-test continuous 60fps AirPlay 2 + BLE HID concurrent operation on Windows / macOS / Linux
- [ ] Update `docs/IOS_IPADOS_GUIDE.md` with step-by-step ESP32-C3 flashing, Bluetooth pairing, and iOS AssistiveTouch setup screenshots
- [ ] Release firmware artifact alongside `fScrcpy` GitHub Releases
