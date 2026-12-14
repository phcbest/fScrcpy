# Changelog

All notable changes to **fScrcpy** are documented in this file.

The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and [Semantic Versioning](https://semver.org/).

## [Unreleased]

## [1.0.2] - 2026-12-14

### Highlights / 版本亮点

- **Windows Single-Instance Guard & Tray Window Wake-Up / Windows 单实例防多开与托盘自动唤醒**
  - Added a native Win32 RAII single-instance mutex (`Local\fScrcpy_SingleInstance_Mutex_v1`, isolated between Release and Debug builds) so launching `fScrcpy` again from the Start Menu, Desktop shortcut, or Taskbar focuses and restores the existing instance instead of spawning a duplicate process.
  - Reliably wakes windows hidden in the system tray or minimized via `EnumWindows + GetPropW`, `AllowSetForegroundWindow`, `ChangeWindowMessageFilterEx` (UIPI-safe), and an enhanced `RestoreFromTray()` activation fallback.
  - 新增原生 Win32 单实例互斥守卫（区分正式版与调试版命名），从开始菜单、桌面快捷方式或任务栏再次打开时自动恢复并置顶现有窗口（包含隐藏在系统托盘中的窗口），彻底避免多开冲突。
- **macOS Dock / Spotlight Reopen Window Restore / macOS 最小化窗口自动弹出**
  - Implemented `applicationShouldHandleReopen(_:hasVisibleWindows:)` in `AppDelegate.swift` so clicking the Dock icon or reopening via Spotlight automatically deminiaturizes and brings the main `fScrcpy` window to the front.
  - 在 macOS `AppDelegate.swift` 中补齐 `applicationShouldHandleReopen` 处理，主窗口最小化到 Dock 后再次点击图标或 Spotlight 打开时自动弹出并获焦。

## [1.0.1] - 2026-12-14

### Highlights / 版本亮点

- **Crisper Out-of-the-Box Mirroring Quality / 首屏默认画质全面提升**
  - Upgraded the default `Daily Dev` preset from `1280 px · 8 Mbps` to **`1920 px · 12 Mbps · 60 FPS · H.264`** (and `Battery Saver` to `1280 px · 4 Mbps`) for sharply legible text and crisp first-launch visuals on high-DPI desktop displays while keeping low latency.
  - 将默认「日常开发」预设从 `1280 px · 8 Mbps` 升级为 **`1920 px · 12 Mbps · 60 FPS · H.264`**（「息屏省电」同步升级至 `1280 px · 4 Mbps`），显著改善桌面高分屏下的首屏文字清晰度。
- **Unified Global Mirroring Profile with Per-Device Window Bounds / 全局统一投屏配置 + 窗口位置按设备独立记忆**
  - Switched mirroring parameters (resolution, bitrate, FPS, codec, audio, screen-off, toolbar, virtual display, etc.) to a single shared global profile so switching or plugging in new devices requires zero reconfiguration.
  - Decoupled remembered window coordinates and size (`deviceWindowBounds`) per device UID so multi-device mirroring windows never overlap or overwrite each other's geometry.
  - Built-in smooth migration from `v1.0.0`: untouched legacy `1280/8M` defaults automatically upgrade to `1920/12M`, previously customized settings are preserved as the global profile, and all remembered window bounds carry over seamlessly.
  - 投屏参数切换为全设备共享的全局配置，切换或接入新设备无需重复调参；窗口坐标与尺寸继续按设备 UID 独立记忆，多机同投不重叠；老版本 `v1.0.0` 配置自动平滑迁移。
- **Mirroring Stability Polish / 投屏细节加固**
  - Aligned `fallbackToH264` quick-fix resolution (`1280 px`) with dropdown presets and added defensive dropdown fallback handling to prevent assertion errors on legacy/custom values.
  - 修正 H.264 一键降级修复分辨率与下拉选项对齐，补充自定义参数下拉兜底防护。

## [1.0.0] - 2026-12-14

### Highlights / 版本亮点

- **Dynamic ADB Server Port & Install-Free App Auto-Update / 动态 ADB 端口与客户端免安装原地自动更新**
  - Removed hardcoded `5037` assumptions: supports custom ADB host/port, `ANDROID_ADB_SERVER_PORT`, automatic conflict fallback, and full env propagation to managed subprocesses.
  - Added install-free in-place app auto-updater with SHA-256 verification, background `Isolate` extraction, Windows/macOS system HTTP proxy auto-detection, and automatic rollback (preserving `portable.flag` and `portable_data/`).
  - 不再写死 `5037` 端口，支持自定义 Host/Port、`ANDROID_ADB_SERVER_PORT`、冲突自动避让与全链路透传；新增客户端免安装原地热更新（自动识别系统代理加速下载、SHA-256 强校验、失败自动回滚）。
- **App Manager & Cross-Platform Native Drag-and-Drop / 应用管理与全平台原生拖拽装包**
  - Pure-Dart remote ZIP partial parsing of `AndroidManifest.xml + resources.arsc` extracts real localized app names and normalized squircle icons with two-level memory/disk cache, list/grid layout toggle, foreground Activity inspector, and one-click jump to internal (`run-as`) / external app folders.
  - Upgraded to pipelined `addStream` TCP transfers and zero-subprocess streaming APK / Split APKs installation; added zero-dependency native Windows/macOS/Linux drag-and-drop onto the Apps tab, main workspace, and Windows `scrcpy` mirroring window with live progress HUD toasts.
  - 真实多语言应用名 + 规范化圆角图标双层缓存、列表/网格切换、一键直达应用内部/外部目录；采用零子进程流式装包与全平台原生拖拽（支持直接拖到主工作区与 `scrcpy` 投屏窗并实时展示进度 HUD）。
- **MT-Style Dual-Pane Android File Explorer / MT 管理器风格双栏设备文件管理**
  - Built on pure-Dart ADB `sync:` binary protocol (`STAT`/`LIST`/`RECV`/`SEND`) with left ⇄ right device panes, resizable split handle, collapsible Places Rail, left-aligned breadcrumbs with clickable `>` sibling/subfolder dropdowns, monospace full-path hover tooltips, rubber-band marquee selection, cross-pane drag copy/move, per-pane external file drop, emerald `NEW` item highlights, progressive large-folder loading cards, full desktop shortcuts, and a 4-step interactive onboarding guide.
  - Integrated `re_highlight` (190+ language syntax-highlighted code/text editor with `Ctrl+S` save including `run-as`), lazy disk-cached photo thumbnails, zoomable image gallery, and cached video preview.
  - 纯 Dart ADB `sync:` 协议双栏文件工作台：支持路径栏 `>` 下拉切换与全路径悬停提示、矩形框选、左右栏拖拽复制/移动、外部文件分栏拖入、超大目录渐进加载、190+ 语言高亮在线编辑、照片缩略图/相册与视频预览，以及首次 4 步交互引导。
- **60fps High-Capacity Logcat Viewer & Developer Quick Tools / 高性能 Logcat 查看器与研发快捷工具箱**
  - Upgraded Logcat to a live-resizable O(1) indexed ring buffer (`20K–500K` lines, default `50K`) with O(batch) incremental filtering, tab keep-alive, smart auto-scroll, searchable App Picker (by localized app name or package with icons & running PIDs), deterministic `RenderParagraph` single/multi-line text selection, ±40-line context inspector, and persisted soft-wrap toggle with dual scrollbars.
  - Added Developer Quick Tools: single-RTT dev toggles (layout bounds, GPU overdraw, dark mode, animation scale, background kill), one-click HTTP capture proxy with auto-clear on exit, DeepLink launcher, and custom ADB shell snippet library.
  - Logcat 全面升级为 20K~500K 可调高速环形缓冲（默认 50K）、切 Tab 保活、可视化应用名称/图标选择器、自研字符级跨多行精准划选、±40 行上下文弹窗与持久化自动换行开关；同步上线单次 RTT 开发者开关矩阵、退出自动还原抓包代理、DeepLink 发射台与自定义 Shell 片段库。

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
