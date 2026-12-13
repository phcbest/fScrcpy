# Changelog

All notable changes to **fScrcpy** are documented in this file.

The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and [Semantic Versioning](https://semver.org/).

## [Unreleased]

## [1.0.0-beta.2] - 2026-12-13

### Highlights / 版本亮点

- **Linux x64 Packaging Support / 新增 Linux 全量打包支持**
  - Added embedded `scrcpy + adb` runtime bundling in `linux/CMakeLists.txt` and `scripts/package_linux.sh`.
  - Automatically publishes both native Debian/Ubuntu `.deb` installers (`/opt/fscrcpy` + desktop launcher & icon) and universal `-portable.tar.gz` bundles (`portable.flag`) in CI.
  - 新增 Linux 端内嵌 `scrcpy + adb` 运行时与自动化打包流水线，同时产出 Debian / Ubuntu 原生 `.deb` 安装包与全发行版通用 `.tar.gz` 便携包。
- **Windows x64 & ARM64 Installer Fix / 修复 Windows 双架构 EXE 安装包产出**
  - Fixed Inno Setup relative `/DOutputDir` resolution in `scripts/package_windows.ps1` so both `windows-x64-setup.exe` and native `windows-arm64-setup.exe` are reliably generated and attached to Releases alongside Portable ZIPs.
  - 修复 Inno Setup 相对输出路径偏差问题，完整产出 Windows x64 与原生 ARM64 的 `.exe` 安装包及免安装便携 ZIP。
- **Structured Release Notes & Bilingual Showcase / 规范化 Release Notes 与双语展示文档**
  - Added automated bilingual Release Notes generator with multi-arch download guide, first-launch tips, and collapsible categorized commit logs.
  - Enriched `README.md` (English UI) and `README_zh.md` (Chinese UI) with clean studio-framed screenshots and download tables.
  - 新增结构化中英双语 Release Notes 自动生成脚本，并补齐中英文 README 实景精修截图与多端下载矩阵。

## [1.0.0-beta.1] - 2026-12-13

### Highlights / 版本亮点

- **Pure-Dart ADB 5037 Workbench / 纯 Dart 5037 协议设备工作台**
  - Real-time USB & Wireless ADB discovery (`host:track-devices-l`), Android 11+ QR/mDNS wireless pairing, and multi-connection device tree grouping (USB + Wi-Fi IP + mDNS TLS deduplicated by hardware UID).
  - 实时 USB / 无线设备监听、Android 11+ 扫码与 mDNS 无线配对，以及按硬件 UID 聚合的多连接树状设备列表（支持离线设备右键移除）。
- **High-FPS Mirroring & Native Windows Companion Toolbar / 高帧投屏与原生伴生工具栏**
  - Per-device mirroring presets (resolution, bitrate, FPS, H.264/H.265/AV1, audio, virtual display), smart initial window sizing & bounds memory, apply-and-restart on config drift, optional 20s auto-reconnect, and one-click multi-device side-by-side tiling.
  - Windows companion side toolbar with custom app icon, dark/light theme sync, custom hover tooltips, classic QQ-style top-edge auto-hide, screen-off mirroring, native floating HUD toasts, and live recording timer.
  - 设备级投屏预设、窗口尺寸记忆、参数变更一键热重启、断线自动重连、多设备一键并排平铺；Windows 伴生工具栏支持自定义图标、吸顶自动隐藏、悬停中文/英文气泡、熄屏投屏与原生悬浮 HUD 提示。
- **Screenshot, Headless Recording & Crash Time Machine / 截图、无窗口录屏与崩溃时光机**
  - Clean white shutter flash with Desktop `fScrcpy` timestamped saves and automatic clipboard copy (`CF_DIB` + lossless `PNG`).
  - Silent headless H.264 + AAC MP4/MKV screen recording with graceful `CTRL_C_EVENT` finalization.
  - **Crash Time Machine**: continuous low-overhead Activity lifecycle recording over ADB 5037; automatically captures stack trace, Activity timeline, `dumpsys activity top/activities` (Task & Fragment state), logcat, and crash-moment screenshot whenever the active app crashes or ANRs.
  - 极简快门闪光截图与自动写剪贴板、无黑窗且全平台可播的 H.264+AAC 录屏，以及**崩溃时光机**自动黑匣子留档。
- **Embedded Runtime, Hot-Update & True Portable Mode / 内嵌运行时、热升级与真便携模式**
  - Ships bundled locked `scrcpy` + `adb` runtime with SHA-256 verified online hot-update, offline archive import, and instant rollback.
  - Zero-white-flash Windows cold start, persistent system tray, bilingual UI (简体中文 / English), customizable themes, and True Portable mode (`portable.flag` → `portable_data/`).
  - 内嵌锁定版 `scrcpy + adb` 并支持在线热升级/离线导入/回滚；冷启动零白屏、常驻系统托盘、中英双语、真便携模式与全平台多架构自动发布（Windows x64 / ARM64 + macOS Apple Silicon / Intel）。
