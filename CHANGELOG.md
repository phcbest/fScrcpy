# Changelog

All notable changes to **fScrcpy** are documented in this file.

The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and [Semantic Versioning](https://semver.org/).

## [Unreleased]

## [1.2.1] - 2026-12-28

### Highlights / 版本亮点

- **Unified iOS / iPadOS AirPlay 2 Experience & Bundled UxPlay Runtime / 统一 iOS 投屏体验、内置 UxPlay 运行时与常驻功能引导**
  - Unified Apple devices (real-time pure-Dart `usbmuxd` USB discovery + active AirPlay 2 clients) directly into the main device sidebar alongside Android devices, added an **iPhone / iPad** tab to the Wireless Connect dialog, a dedicated **iOS / iPadOS** section in Settings Center, an onboarding card on the welcome screen, and a persistent **`?` Quick Guide** button in the sidebar header.
  - Bundled `uxplay-windows` (with `mDNSResponder.exe` / `dnssd.dll`) into Windows release packages, added in-app **1-click download / offline ZIP import / macOS Homebrew install** (`UxPlayRuntimeManager`), fixed `uxplay-windows` `arguments.txt` configuration, and ensured clean Windows child-process shutdown (`taskkill /T /F`).
  - 将 iPhone / iPad（纯 Dart `usbmuxd` USB 实时发现 + AirPlay 2 活跃设备）直接融入左侧统一设备列表，无线连接弹窗新增 Apple 标签页，设置中心独立拆出 **iOS / iPadOS** 栏目，并在欢迎页与侧边栏顶部新增常驻 `?` 功能引导入口；Windows 发行版直接内置 `UxPlay` 运行时，同时支持应用内一键下载、导入离线 ZIP 与 macOS Homebrew 安装。
- **High-Resolution AirPlay 2 Presets, H.265 (HEVC) & True 60fps Fixes / 高分辨率 AirPlay 2 预设、H.265 编码与真 60fps 修复**
  - Upgraded the default AirPlay 2 preset to **`2K QHD (2560×1440)` + H.265 + 60 fps** and expanded presets to **7 tiers**: `720p HD`, `1080p FHD`, `1080p Portrait (1080×1920)`, `2K QHD (2560×1440)`, `2K Portrait (1440×2560)`, `iPad Pro 4:3 (2732×2048)`, and `4K UHD (3840×2160)`, with an explicit **H.265 / HEVC** toggle synced across both the workspace and Settings Center.
  - Fixed three `UxPlay` protocol flags: added explicit `-fps <30|60>` (preventing UxPlay's default 30fps cap), added `-h265` (preventing 1080p H.264 fallback on 2K/4K streams), and replaced Audio-Only `-async` with Mirror low-latency `-vsync no`.
  - Streamlined the iOS workspace by removing the complex `WebDriverAgent (WDA)` signing/forwarding workflow in favor of a clean, zero-setup AirPlay 2 mirroring workbench (with 6-language ARB updates).
  - 默认 AirPlay 2 画质升级为 **`2K QHD (2560×1440)` + H.265 + 60fps**，扩展至 7 档覆盖横屏/iPhone 竖屏防模糊/iPad Pro 4:3/4K 超清的分辨率预设与显式 H.265 开关；修复 `UxPlay` 缺失 `-fps 60` 被限 30 帧、缺 `-h265` 无法突破 1080p 及 `-async` 误用（改为 `-vsync no`）三大底层参数问题；移除繁琐的 `WebDriverAgent` 签名连接方式，聚焦清爽零门槛的 AirPlay 2 无线投屏体验。

## [1.2.0] - 2026-12-28

### Highlights / 版本亮点

- **Decoupled iOS & iPadOS Wireless Mirroring (AirPlay 2) & Pure-Software Touch/Keyboard Control (WDA) / 独立解耦的 iOS / iPadOS 投屏与纯软件键鼠操控工作台**
  - Added a completely decoupled iOS & iPadOS subsystem (`lib/core/ios/`, `lib/features/ios/`) with a dedicated sidebar workspace entry — zero coupling to Android ADB or `scrcpy`, allowing simultaneous Android + iPhone/iPad workflows.
  - **AirPlay 2 Wireless Mirroring (`UxPlay`)**: Zero-cable, zero-signing 60fps H.264/HEVC display & audio mirroring for iPhone and iPad, with cross-platform environment probing (`uxplay`, Windows `Bonjour Service` / macOS mDNS / Linux Avahi), configurable receiver name, resolution (`720p–4K`), FPS (`30/60`), audio/low-latency toggles, optional 4-digit PIN protection, and live receiver log viewer.
  - **Pure-Software Control (`WebDriverAgent`)**: Built-in zero-dependency Dart W3C WebDriver client + optional automatic USB port forwarding (`iproxy` / `pymobiledevice3` / `go-ios`) and interactive live control canvas (MJPEG stream with automatic screenshot-sync fallback) supporting pixel-accurate tap, long-press, drag/swipe, wheel scroll, CJK/English text input, Home/Lock/Unlock/Volume buttons, iPad/iPhone rotation sync, and screenshot capture with clipboard copy.
  - Added bilingual **[iOS & iPadOS Guide](docs/IOS_IPADOS_GUIDE.md)**, 6-language ARB localization for all iOS workspace copy, and comprehensive unit/mock-HTTP E2E tests (`test/core/ios_mirror_test.dart`).
  - 新增与 Android 完全解耦的 **iOS / iPadOS** 独立工作台：内置 **AirPlay 2 无线投屏（`UxPlay` 编排，零线缆/零签名/60fps 音画同步 + 环境自动探测）** 与 **纯软件 `WebDriverAgent (WDA)` 精准键鼠操控**（交互式实时画布、点击/长按/拖拽/滚轮/中英文打字/物理按键/横竖屏同步/截图与 USB 自动端口转发），并补充完整双语使用手册与 6 语种词库。

## [1.1.2] - 2026-12-28

### Highlights / 版本亮点

- **Full Multi-Language i18n / L10n Architecture (6 Mainstream Languages) / 全量 6 语种国际化与标准化 ARB 架构**
  - Migrated all **1,080** user-facing UI strings, mirroring diagnostics (`ScrcpyErrorDiagnoser`), accent color labels, and background overlay HUD toasts from inline bilingual expressions to standard Flutter `gen-l10n` ARB catalogs (`lib/l10n/`).
  - Shipped complete, verified translations for **6 mainstream developer languages**: **English (`en`)**, **简体中文 (`zh`)**, **繁體中文 (`zh_Hant`)**, **日本語 (`ja`)**, **한국어 (`ko`)**, and **Español (`es`)**, plus automatic system locale routing (`zh_TW`/`zh_HK`/`zh_MO` → `zh_Hant`, unsupported OS locales → `en` fallback).
  - Upgraded Settings Center with an instant 6-language `ChoiceChip` selector and added automated L10n completeness tests (`test/l10n/l10n_completeness_test.dart`) enforcing 100% key and `{placeholder}` parity across all 6 catalogs.
  - 将全项目 1,080 条用户可见文案、投屏错误诊断与悬浮 HUD 提示全面抽离至标准 Flutter `gen-l10n` ARB 词库，内置 **英语、简体中文、繁體中文、日本語、한국어、Español** 六大主流语种与即时热切换，修复非中英系统默认回退中文的问题，并新增全量 L10n 完整性自动化测试。

## [1.1.1] - 2026-12-22

### Highlights / 版本亮点

- **UHID Physical Keyboard Input & Windows Host IME Suppression / 投屏键盘输入体验全面优化（UHID + Windows 获焦防外部输入法抢键）**
  - Added selectable **Keyboard Input Mode** in the mirroring panel (`UHID Physical` default on `scrcpy >= 2.4`, `SDK Inject` with optional `--prefer-text`, and `AOA Hardware` for USB) plus automatic stderr diagnosis with one-click fallback to SDK mode on unsupported kernels.
  - Added native Windows IMM32 IME suppression (`ImmGetDefaultIMEWnd` + `WM_IME_CONTROL`) when a `scrcpy` mirroring window gains focus so external Chinese IMEs (Microsoft Pinyin, Sogou, WeChat IME) no longer hijack keystrokes away from the phone, while leaving other desktop apps untouched.
  - Added **Force Soft Keyboard** (`keepSoftKeyboard`, enabled by default) to automatically apply `show_ime_with_hard_keyboard = 1` on session launch — preserving the full on-screen virtual keyboard height for QA layout testing (`adjustResize` / `imePadding`) instead of collapsing to a floating Pinyin strip — with live toggle support and automatic restoration on disconnect, plus a one-click shortcut to Android Physical Keyboard settings (`Alt+K`).
  - 新增投屏「键盘输入模式」（默认升级为 `UHID 实体键盘`，可选 `SDK 注入` / `AOA 硬件键盘` 并支持不支持内核一键降级）；Windows 原生侧在投屏窗口获焦时自动将宿主机输入法切为英文半角，彻底杜绝外部中文输入法抢焦点；默认开启「强制保留手机虚拟键盘」以保持真实软键盘高度便于测试界面布局（支持实时切换，退出投屏自动还原手机原设置）。

## [1.1.0] - 2026-12-15

### Highlights / 版本亮点

- **Android Studio Companion Plugin (`v1.0.3`) & Local JSON-RPC Bridge / 轻量级 Android Studio 伴生插件与双向联动闭环**
  - Built a standalone lightweight Kotlin/IntelliJ Platform plugin (`plugins/android-studio/`, `since-build="241"` through `2026.2+`) communicating with `fScrcpy` over an authenticated local loopback JSON-RPC 2.0 WebSocket (`127.0.0.1` ephemeral port, 256-bit token, anti-CSWSH `Origin` rejection, proxy-bypass loopback).
  - **Zero-Config Multi-Project Sync**: Follows focused Android Studio windows automatically, syncing `applicationId`, Build Variant, Git branch/commit, selected target device, and Android Studio SDK `adb` path.
  - **AS → fScrcpy**: Main toolbar one-click mirror button (brings existing mirroring windows to front natively via Win32 `FocusSession` or launches new sessions after cold-boot readiness), automatic left-side multi-device dropdown (`ComboBoxAction`) when 2+ devices are online, pinned default device & automatic AS toolbar device following, Java/Kotlin Activity & `AndroidManifest.xml` DeepLink gutter icons + editor right-click launch, optional Run/Debug auto-focus, and Gradle post-build APK push notification.
  - **fScrcpy → AS**: Multi-project IntelliJ PSI Jump-to-Source (`JavaPsiFacade` + `FilenameIndex` + library fallback) from foreground Activity and Crash Time Machine stack frames, plus one-click **Attach Debugger** and automatic project/variant/Git metadata enrichment in Crash `report.md` and 30s clip `clip_info.txt`.
  - **Offline One-Click Installer**: Bundled the plugin ZIP inside `fScrcpy` with homepage sidebar/empty-state/overview entry points, multi-version AS auto-discovery, version drift guard, and automatic GitHub Release attachment.
  - 新增独立轻量级 Android Studio 插件模块与本地鉴权双向 Bridge：零配置多项目上下文同步、工具栏左侧多设备下拉锚定、已有投屏原生置顶/未启动自动冷启、Activity/DeepLink 行号旁闪电拉起、跨多项目 PSI 精准跳源码与一键 Attach 调试器；内置离线一键安装引导并直达主页显眼入口。
- **30-Second Time Machine Rolling Buffer Recording / 「时光机」30 秒环形缓存录屏**
  - Added optional low-overhead circular H.264 screen recording (`15s` rolling segments keeping the latest ~30s) in the overview quick controls; saves timestamped clip segments, synced `logcat_window.txt`, and IDE project/Git metadata (`clip_info.txt`) in one click whenever an intermittent bug occurs.
  - 概览页新增可选 30 秒环形缓存录屏（15s 分段轮转），遇到偶现 UI 异常或崩溃时一键将刚才 30 秒视频、同步时段 Logcat 与 AS 研发元信息落盘留证。
- **Android Studio ADB Conflict Detection & One-Click Alignment / ADB 版本冲突探测与一键对齐 Android Studio**
  - Automatically scans Android Studio SDK `platform-tools/adb` (`ANDROID_HOME`, `ANDROID_SDK_ROOT`, `jdk.table.xml`, and platform defaults), detects protocol version conflicts and revision mismatches, alerts in the bottom status bar, and aligns with one click to stop `killing adb server` debugger disconnects.
  - 自动探测并对比当前 ADB 与 Android Studio SDK ADB 的协议/发行版本，发现冲突主动在状态栏提醒并提供一键对齐，避免 AS 断点与 Logcat 断连。
- **Quick Test Text & Account Input Library / 测试文本与账号快捷输入库**
  - Added persistent test accounts (masked password viewer + one-click `account -> Tab -> password` autofill) and reusable text snippets with smart delivery (direct `input text` for ASCII, clipboard sync + paste for Chinese/Unicode).
  - 快捷命令页新增持久化测试账号与文本片段库，支持密码脱敏查看、账号→Tab→密码一键连填及 ASCII/中文智能注入。
- **Developer Options Expansion / 开发者选项扩展（RTL 即时镜像 + 运行时权限开关）**
  - Added live **Force RTL Layout** toggle (with Android 14+ immediate redraw pulse and zero locale residue on restore) and per-app runtime permission grant/revoke switches (`pm grant` / `pm revoke`) inside App Manager details.
  - 新增无需重启即刻生效的 RTL 镜像布局开关（兼容 Android 14+ 且还原零残留）及应用详情页运行时权限一键授/撤开关。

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
