<p align="center">
  <img src="assets/icon/app_icon.png" width="96" height="96" alt="fScrcpy 图标" />
</p>

<h1 align="center">fScrcpy</h1>

<p align="center">
  <strong>基于 Flutter 构建的现代化跨平台桌面端 Android（ADB / scrcpy）与 iOS / iPadOS（AirPlay 2）投屏与调试工作台（支持 Windows / macOS / Linux）。</strong>
</p>

<p align="center">
  <a href="README.md">English</a> · <a href="README_zh.md">简体中文</a> · <a href="docs/IOS_IPADOS_GUIDE.md">iOS / iPadOS 使用手册</a> · <a href="https://github.com/phcbest/fScrcpy/releases">下载发行版</a> · <a href="CHANGELOG.md">更新日志</a>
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
  <img src="docs/screenshots/01_hero_workbench_mirror.jpg" width="96%" alt="fScrcpy 桌面工作台与原生伴生工具栏实景" />
</p>

<p align="center">
  <em>fScrcpy 桌面工作台 + 实时高帧独立投屏窗口与 Windows 原生伴生侧边工具栏。</em>
</p>

---

## 界面预览

<table>
  <tr>
    <td width="50%" align="center">
      <img src="docs/screenshots/02_mirror_companion.jpg" alt="高帧投屏与原生伴生侧边工具栏" /><br/>
      <strong>高帧投屏 &amp; 原生伴生侧边工具栏</strong><br/>
      <sub>自定义图标、14 项快捷操控、贴顶自动隐藏、闪光截图与原生悬浮 HUD 提示</sub>
    </td>
    <td width="50%" align="center">
      <img src="docs/screenshots/03_wireless_pairing.jpg" alt="Android 11+ 二维码扫码无线配对" /><br/>
      <strong>Android 11+ 三合一无线配对</strong><br/>
      <sub>二维码 mDNS 自动发现配对、6 位配对码 TLS 配对与 IP 直连</sub>
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <img src="docs/screenshots/04_shortcuts_controls.jpg" alt="全局鼠标快捷键与键盘映射中心" /><br/>
      <strong>全局鼠标映射 &amp; 快捷键中心</strong><br/>
      <sub>基于原生 <code>--mouse-bind</code> 零延迟映射，内置三键中键多任务等预设</sub>
    </td>
    <td width="50%" align="center">
      <img src="docs/screenshots/05_settings_tray_reconnect.jpg" alt="设置中心 — 6 语种国际化、系统托盘与自动重连" /><br/>
      <strong>设置中心 · 6 语种 / 系统托盘 / 断线重连</strong><br/>
      <sub>支持英 / 简 / 繁 / 日 / 韩 / 西 6 国语言秒切、系统托盘常驻与 20 秒断连自动恢复</sub>
    </td>
  </tr>
</table>

---

## 成品安装包下载

每次发版均通过 GitHub Actions 自动产出 **内嵌官方 `scrcpy v5.1` + `adb`（开箱即用）** 的全架构安装包，前往 [GitHub Releases](https://github.com/phcbest/fScrcpy/releases) 直接下载：

| 平台 | 架构 | 安装包文件 | 说明 |
| :--- | :--- | :--- | :--- |
| **Windows** | x64（Intel / AMD） | `fScrcpy-v*-windows-x64-setup.exe` | 常规安装版，含开始菜单与桌面快捷方式（推荐） |
| **Windows** | x64（Intel / AMD） | `fScrcpy-v*-windows-x64-portable.zip` | **真·便携版**（内置 `portable.flag`，配置与热升级全存 `./portable_data/`，C 盘零残留） |
| **Windows (WoA)** | ARM64（骁龙 / Surface） | `fScrcpy-v*-windows-arm64-setup.exe` | 原生 Windows ARM64 安装版 |
| **Windows (WoA)** | ARM64（骁龙 / Surface） | `fScrcpy-v*-windows-arm64-portable.zip` | 原生 Windows ARM64 绿色便携版 |
| **macOS** | Apple Silicon（M1–M4） | `fScrcpy-v*-macos-arm64.dmg` | 原生 `arm64` 应用镜像 + `scrcpy-aarch64` |
| **macOS** | Intel（x86_64） | `fScrcpy-v*-macos-x64.dmg` | 原生 `x86_64` 应用镜像 + `scrcpy-x86_64` |
| **Linux** | x64（x86_64） | `fScrcpy-v*-linux-x64.deb` | Debian / Ubuntu / Mint 原生安装包（安装至 `/opt/fscrcpy` 含桌面图标） |
| **Linux** | x64（x86_64） | `fScrcpy-v*-linux-x64-portable.tar.gz` | 全发行版通用便携包（内置 `portable.flag`，解压即用） |
| **Android Studio** | `2024.1`–`2026.2+` | `fscrcpy-android-studio-companion-v*.zip` | 轻量级伴生插件（**已离线内置于 fScrcpy 客户端内**，打开主页即可一键安装！） |

> **macOS 首次打开提示**：开源免费构建未购买 Apple 公证签名，若系统提示「已损坏」或「无法验证开发者」，将 `fScrcpy.app` 拖入 `/Applications` 后在终端执行一次：`xattr -cr /Applications/fScrcpy.app` 即可正常启动。

---

## 项目简介

**fScrcpy** 采用 **「纯 Dart ADB 5037 TCP 协议核心 + 官方 `scrcpy` 进程编排引擎 + 内嵌与在线原子热升级运行时」** 架构。

它既避免了许多套壳工具反复定时轮询 `adb devices` 导致的卡顿与转义缺陷，也避免了重写视频解码器导致长期滞后于上游 `scrcpy` 的问题——让你在第一时间享受官方最新 `scrcpy`（SDL3、硬件零拷贝解码、原生音频转发、虚拟屏等）全部性能红利的同时，拥有清爽、顺手的一体化桌面端 Android 调试工作台。

---

## 核心特性

### 实时动态 ADB 协议引擎
- **零轮询设备监控、动态端口与 AS ADB 对齐**：纯 Dart `Socket` 直连 ADB Server，通过 `host:track-devices-l` 毫秒级感知设备上下线，支持自定义 ADB Host/Port、`ANDROID_ADB_SERVER_PORT`、端口冲突自动避让（不再写死 `5037`），以及 **Android Studio SDK ADB 冲突自动探测与一键对齐**，彻底避免 `killing adb server` 导致断点/Logcat 断连。
- **单次 RTT 批量属性探测**：一次聚合 Shell 请求同时采集厂商、型号、Android 版本/API、CPU ABI、电量/充电状态、分辨率/DPI 与 WLAN IP。
- **多连接树状聚合与身份归一化**：基于硬件属性 `ro.serialno` 归一化生成持久化 `deviceUid`，同一台手机同时通过 USB、Wi-Fi IP、mDNS TLS 连接时自动折叠聚合展示，支持离线设备右键一键删除。

### 应用管理与全平台原生拖拽安装
- **真实应用名、规范化图标与列表/网格视图**：纯 Dart 远程 ZIP 分片解析 `AndroidManifest.xml + resources.arsc` 提取多语言名称与 Adaptive/传统图标，自动裁剪出血并规范化为圆角 Squircle 尺寸，内置内存 LRU + 磁盘 `v2` 双层缓存与限流懒加载；切换 Tab 自动保留搜索筛选状态。
- **零子进程流式高速装包**：采用流水线化 `addStream` TCP 推送与 `abb_exec` / `pm install-create` 流式安装，支持单 APK、多包批量与 Split APKs 极速部署；提供前台 `Activity` 探测、启动/强停/清数据/卸载/导出 APK，以及**一键直达应用内部（`run-as` 沙盒）或外部存储目录**。
- **零依赖跨平台原生拖拽**：原生接入 Windows OLE `IDropTarget`、macOS `NSDraggingDestination` 与 Linux GTK3 拖拽通道，可将 `.apk`、APK 文件夹或普通文件直接拖入应用管理页、主工作区或 Windows `scrcpy` 投屏窗口，实时呈现半透明覆盖提示与持续进度 HUD Toast。

### MT 管理器风格双栏设备文件管理
- **纯 Dart ADB `sync:` 二进制协议**：原生实现 `STAT` / `LIST`（带实时扫描进度回调）/ `RECV` / `SEND` 64 KiB 流水线传输，零外部 `adb push/pull` 进程开销与中文文件名零乱码。
- **经典双栏与资源管理器级路径栏**：左 ⇄ 右双设备目录窗格（中间比例手柄与左侧常用位置轨均可拖拽调节）；短路径自然靠左、超长路径自动保尾；点击路径中任意 `>` 箭头可**下拉切换同级或下级文件夹**，鼠标悬停路径栏展示等宽**完整路径提示**；支持按目录记忆滚动位置，超大目录采用 140ms 防闪烁渐进式加载卡片（实时展示「已读取 N 项...」）。
- **桌面级多选、跨栏互传与快捷键**：支持空白区/未选中项拖拽**矩形框选 + 边缘自动滚动**、已选中项水平拖拽直接机内复制（`cp -r`）或剪切移动（`mv`）、外部电脑文件精准拖放至左/右栏、底部 `42px` 固定状态/批量栏（双击零跳动零遮挡）、翠绿 `NEW` 重点高亮并自动滚至可视区；支持 `Backspace`、`Delete`（二次确认）、`F2`、`F5`、`Ctrl/Cmd+A/C/X/V`、`Alt+方向键` 并原生放行输入框内的 `Ctrl+A / X / C / V`；内置 4 步首次可视化交互引导。
- **语法高亮在线编辑与媒体预览**：集成 `re_highlight`（190+ 语言、Atom One 明暗自适应着色、行号栏、JSON 格式化、`Ctrl+S` 直写回手机且兼容 `run-as` 沙盒）、磁盘共享缓存照片懒加载缩略图、可缩放翻页相册（支持 HEIC/AVIF/SVG 系统看图器兜底）与高速缓存视频预览。

### 高性能 Logcat 查看器与研发快捷工具箱
- **60fps Logcat 查看器**：直连 `logcat -v threadtime` 实时流，内置可实时调容的 O(1) 索引环形缓冲（`20K–500K` 行，默认 `50K`）与 O(batch) 增量过滤，切 Tab 保活不丢日志；支持级别着色（`V/D/I/W/E/F`）、关键字与安全正则过滤、**可视化应用选择器（按中文/英文应用名或包名搜索，附带图标、运行中 PID 置顶与一键锁定前台）**、字符级单行/跨多行精准划选（`Ctrl/Cmd+C`、右键菜单、±40 行上下文查看器）、持久化自动换行开关（双向滚动条）以及导出 `.log` 文件。
- **单次 RTT 开发者开关、测试输入库与安全抓包代理**：一键切换布局边界（即时重绘）、**RTL 镜像布局（Android 14+ 即刻生效且还原零残留）**、GPU 过度绘制、指针位置、触摸点、深色模式、动画倍率（`0x–5x`）、模拟后台杀进程及**应用运行时权限一键授/撤开关（`pm grant` / `pm revoke`）**；内置**测试账号与快捷文本库**（密码脱敏查看、账号→Tab→密码一键连填、ASCII/中文智能注入）；一键配置抓包代理（`Reqable` / `Charles` / `Proxyman` / `Whistle` / `mitmproxy`）并支持**退出应用自动清除手机代理防断网**；内置 DeepLink 发射台与自定义 ADB Shell 片段库。

### Android Studio 轻量级伴生插件（双向闭环联动）
- **内置离线一键安装引导**：`fScrcpy` 直接内置轻量级 Android Studio 插件模块（`plugins/android-studio/`，兼容 AS `2024.1` 至 `2026.2+`），在主页左侧栏、空态首页卡片、概览顶部横幅或设置中心均可一键打开安装引导，自动扫描本机多版本 Android Studio，离线秒装/升级/卸载。
- **零配置多项目上下文自动同步**：基于本地环回鉴权 JSON-RPC 2.0 WebSocket（`127.0.0.1` 随机端口 + 256-bit Token + 防 CSWSH `Origin` 校验 + 绕过系统代理），自动跟随当前焦点 AS 窗口，实时同步 `applicationId`、Build Variant、Git 分支/Commit、当前选中目标设备与 SDK `adb` 路径。
- **AS → fScrcpy 主动控制**：主工具栏一键拉起/置顶高帧独立投屏（已有投屏窗原生置顶、未启动自动冷启并拉起）；接入 ≥ 2 台设备时工具栏投屏按钮**左侧自动出现设备下拉锚定框**（单设备自动隐藏不占空间），支持固定默认设备或自动跟随 AS 工具栏设备；Java/Kotlin `Activity` 与 `AndroidManifest.xml` DeepLink 行号旁闪电图标 & 右键菜单一键拉起页面；可选 Run/Debug 自动聚焦与 Gradle 产包推送通知。
- **fScrcpy → AS 反向跳转与调试**：前台 Activity 卡片与崩溃时光机堆栈帧支持跨多项目 IntelliJ PSI 精准跳源码（`JavaPsiFacade` + `FilenameIndex` + 三方库反编译回退）；一键 **Attach Debugger** 附加调试器；崩溃 `report.md` 与 30s 录屏 `clip_info.txt` 自动写入工程/Variant/Git 上下文。

### 完整无线调试闭环
- **Android 11+ 二维码扫码自动配对**：自动生成标准 `WIFI:T:ADB;S:<service>;P:<password>;;` 二维码，后台通过 `adb mdns services` 自动发现配对与连接端口，扫码即连。
- **6 位配对码配对**：支持输入 IP、配对端口与 6 位配对码完成 TLS 无线配对并自动连接。
- **IP 直连与 USB 一键切无线**：支持 `host:connect:<addr>` 快速直连，也支持对已插入的 USB 设备一键执行 `adb tcpip 5555` 并自动连接其 WLAN IP。

### 版本感知的 `scrcpy` 投屏编排引擎与 Windows 伴生工具栏
- **全局高清晰预设与丝滑交互**：全设备共享高清晰全局投屏配置（默认「日常开发」`1920 px · 12 Mbps · 60 FPS`、另有「高画质演示」「息屏省电」），窗口坐标与尺寸按 `deviceUid` 独立记忆；运行中改参自动出现 **「应用并重启」**；支持 **意外断连 20 秒自动重连** 与 **多设备一键并排平铺**。
- **Windows 原生伴生侧边工具栏**：主控制台退后台或最小化托盘仍稳定跟随不消失，支持自定义窗口图标、深浅色同步、悬停中文/英文气泡说明、老式 QQ 风格 **顶部贴边自动隐藏**、熄屏投屏、下拉通知栏、实时录屏计时与原生悬浮 HUD 提示。
- **统一鼠标快捷键配置**：在设置中心集中切换 `--mouse-bind` 方案（标准 / 三键中键多任务 / 游戏透传），首次投屏提供快捷键交互引导。
- **能力矩阵与 stderr 一键修复**：自动探测 `scrcpy` 版本能力（音频、摄像头、`3.x+` 虚拟屏与 `--start-app`），统一注入 `ADB` 路径，智能诊断 MediaCodec / 音频 / `adb reverse` 报错并提供一键修复，退出时优雅清理托管投屏且**绝不误杀 `adb server`**。

### 截图、30s 时光机环形录屏与崩溃现场包
- **极简快门闪光截图**：默认保存至 `Desktop/fScrcpy/`（带格式化时间戳），支持 Windows 原生 `CF_DIB` + 无损 `PNG` 双格式自动写入剪贴板，即拍即 `Ctrl+V` 粘贴。
- **无窗口录屏与 30s 时光机环形缓存**：后台静默录制全平台兼容的 H.264 + AAC MP4/MKV（优雅发送 `CTRL_C_EVENT` 写完整尾帧），并支持在概览页开启低开销 **30 秒环形缓存录屏**（15s 分段轮转），偶现 Bug 发生后一键将刚才 30 秒视频、同步时段 `logcat_window.txt` 与 AS 工程元信息 `clip_info.txt` 一起落盘。
- **崩溃时光机（Crash Time Machine）**：通过 ADB 5037 通道持续记录最近 150 条 Activity 生命周期轨迹；前台应用发生崩溃或 ANR 时自动打包 `report.md`（附带 AS 工程/Variant/Git 信息）、`activity_stack_dump.txt`、`logcat_crash.txt` 与崩溃瞬间 `screenshot.png`，连接 AS 插件后点击堆栈帧可直跳源码精确行号。

### 内嵌标准版、免安装原地自动更新与真便携模式
- **发版开箱即用**：通过 `third_party/scrcpy/runtime-lock.json` 锁定并内嵌官方 `scrcpy + adb` 基线。
- **客户端免安装原地热更新 + 系统代理感知**：自动检测 GitHub Releases 新版 `fScrcpy`，自动读取 Windows/macOS 系统 HTTP 代理加速下载，完成 SHA-256 校验与后台 `Isolate` 解压后自动原地替换并重启拉起（失败自动回滚，保留便携配置目录）。
- **`scrcpy` 内核在线热升级与回滚**：支持 GitHub Releases / 镜像加速 / 自定义 `manifest.json`、流式下载与取消、SHA-256 校验、独立目录解压、冒烟自检、原子切换与随时回滚。
- **真·便携模式（Portable Mode）**：程序同级存在 `portable.flag` 时，所有配置与热升级运行时均读写在 `<exe同级>/portable_data/`，拷进 U 盘即走，C 盘零残留。

### iOS / iPadOS AirPlay 2 无线投屏（与 Android 彻底解耦）
- **完全独立解耦架构**：独立子系统（`lib/core/ios/` 与 `lib/features/ios/`）并无缝融入左侧统一设备栏，与 Android ADB / `scrcpy` 零耦合，可在同一工作台同时投屏 Android 手机与 iPhone / iPad。
- **零签名 AirPlay 2 无线投屏（`UxPlay` 编排）**：无需数据线、无需签名与越狱，为 iPhone 与 iPad 提供 60fps H.264/HEVC 高清画面与音频同步；Windows 发行版内置运行时，并支持应用内一键下载 / 导入离线 ZIP、自动探测 `uxplay` 与 `Bonjour` / mDNS / Avahi 环境，内置 7 档精选分辨率预设（`720p`–`4K UHD`、iPhone 竖屏与 `iPad Pro 4:3`）、H.265 开关、真 `30/60fps`、4 位 PIN 码保护与实时日志面板。详见完整 **[iOS / iPadOS 使用手册](docs/IOS_IPADOS_GUIDE.md)**。
- **ESP32-C3 免签名蓝牙 HID 远程操控 *（规划中 / 即将启动）***：规划基于低成本 USB-C **ESP32-C3** 开发板实现即插即用的 BLE 5.0 蓝牙键鼠与系统快捷键中转（无需 Apple ID 签名、无需开启开发者模式，支持浏览器一键烧录固件；当前待硬件到货后立即开始联调）。详见待办与技术方案 **[docs/IOS_ESP32_HID_TODO.md](docs/IOS_ESP32_HID_TODO.md)**。

### 原生感桌面端体验
- **冷启动零白屏与居中显窗**：启动前同步预加载用户主题配置 + Win32 原生主题底刷/标题栏联动 + 首帧绘制完成再显窗，彻底告别冷启动闪白。
- **常驻系统托盘与 6 语种国际化设置中心**：支持最小化到系统托盘（隐藏任务栏）、基于 Flutter `gen-l10n` ARB 的 **6 语种实时热切换（English / 简体中文 / 繁體中文 / 日本語 / 한국어 / Español）**、浅色/深色/跟随系统、多套精选主题配色与中英文对齐字体栈。

---

## 系统架构

```mermaid
flowchart TB
    subgraph UI["表现层 Presentation Layer (Flutter Desktop)"]
        Sidebar["左侧设备栏 & 三合一无线配对"]
        MirrorPanel["设备概览、投屏参数预设 & 虚拟屏"]
        Toolbox["应用管理 · MT 双栏文件 · Logcat · 快捷命令"]
        RuntimeUI["客户端/运行时热更新与设置中心"]
    end

    subgraph State["应用状态层 Application Layer (Riverpod 3)"]
        DeviceReg["DeviceRegistryNotifier (实时设备 & 身份归一化)"]
        MirrorMgr["MirrorSessionNotifier & 崩溃时光机"]
        Updater["AppUpdateNotifier & RuntimeUpdaterNotifier"]
        Settings["AppSettingsNotifier (JSON 持久化)"]
    end

    subgraph Core["核心协议层 Core Layer (纯 Dart & 原生桥接)"]
        RuntimeMgr["RuntimeManager & AppUpdateManager (SHA-256 & 回滚)"]
        BinMgr["BinaryManager (四级解析 & AS ADB 对齐)"]
        AdbSock["AdbSocketClient & AdbSyncClient (动态 Host/Port TCP)"]
        AdbServices["应用/图标提取 / Logcat 环形缓冲 / 快捷命令服务"]
        ScrcpyDrv["ScrcpyCliDriver、30s 环形录屏与原生伴生桥接"]
        IdeBridge["CompanionBridgeServer (127.0.0.1 JSON-RPC) & 插件一键安装器"]
    end

    subgraph External["宿主机运行时与 IDE"]
        AdbDaemon["ADB Server (动态端口)"]
        ScrcpyProc["官方 scrcpy 二进制"]
        AndroidStudio["Android Studio 伴生插件 (可选)"]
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

> **可扩展设计**：投屏引擎抽象在 `MirrorSessionDriver`（`lib/core/scrcpy/mirror_driver.dart`）接口之后。当前默认使用 `ScrcpyCliDriver` 编排官方进程；未来如需扩展画中画/内嵌 Flutter `Texture` 渲染，只需新增驱动实现，无需重构上层 UI 与业务状态。

---

## 运行时四级解析与自定义更新源

### 四级查找优先级（从高到低）
`BinaryManager` 在解析 `scrcpy` 与 `adb` 时严格按以下优先级生效：

1. **L1 — 用户自定义路径**：在设置页手动指定的可执行文件路径。
2. **L2 — 在线 / 离线热升级版**：`<AppSupportDir>/runtime/scrcpy/versions/<active>/`（由 `active.json` 原子指针决定当前激活版本）。
3. **L3 — 发版内嵌标准版**：
   - Windows 发布包：`<AppDir>/runtime/scrcpy/`
   - macOS 发布包：`fscrcpy.app/Contents/Resources/runtime/scrcpy/`
   - 源码开发期自动回退：`third_party/scrcpy/<platform>/`
4. **L4 — 系统 PATH 兜底**：系统环境变量 `PATH` 及 Android SDK / Homebrew / Scoop 常见安装路径。

### 自定义 `manifest.json` 格式（可选）
如需在企业内网或国内 CDN 托管运行时更新源，可放置如下静态 JSON，并在应用「运行时与设置」中填写其 URL：

```json
{
  "version": "5.1",
  "notes": "scrcpy v5.1 标准运行时",
  "windows_x64": {
    "url": "https://cdn.example.com/scrcpy/scrcpy-win64-v5.1.zip",
    "assetName": "scrcpy-win64-v5.1.zip",
    "sha256": "<64位小写SHA256>",
    "size": 12345678
  },
  "macos_arm64": {
    "url": "https://cdn.example.com/scrcpy/scrcpy-macos-aarch64-v5.1.tar.gz",
    "assetName": "scrcpy-macos-aarch64-v5.1.tar.gz",
    "sha256": "<64位小写SHA256>"
  },
  "macos_x64": {
    "url": "https://cdn.example.com/scrcpy/scrcpy-macos-x86_64-v5.1.tar.gz",
    "assetName": "scrcpy-macos-x86_64-v5.1.tar.gz",
    "sha256": "<64位小写SHA256>"
  },
  "linux_x64": {
    "url": "https://cdn.example.com/scrcpy/scrcpy-linux-x86_64-v5.1.tar.gz",
    "assetName": "scrcpy-linux-x86_64-v5.1.tar.gz",
    "sha256": "<64位小写SHA256>"
  }
}
```

---

## 快速开始

### 环境要求
- **Flutter SDK**：`3.47.5+`（Dart `3.13.4+`）
- **Windows**：Visual Studio 2022（勾选「使用 C++ 的桌面开发」工作负载）
- **macOS**：Xcode 与 CocoaPods
- **Linux**：GTK 3、X11 与 Xi 开发依赖（`libgtk-3-dev libx11-dev libxi-dev`）

### 1. 安装依赖
```bash
flutter pub get
```

### 2. 拉取内置标准版运行时（推荐）
`third_party/scrcpy/<platform>/` 中的大二进制默认被 `.gitignore` 忽略。执行对应平台脚本即可自动下载、校验 SHA-256 并解压官方标准版 `scrcpy`（内置最新 `adb`）：

**Windows（PowerShell）：**
```powershell
powershell -ExecutionPolicy Bypass -File scripts/fetch_scrcpy.ps1 -Version 5.1
# 若访问 GitHub 较慢，可附加镜像前缀：
# powershell -ExecutionPolicy Bypass -File scripts/fetch_scrcpy.ps1 -Version 5.1 -MirrorPrefix https://gh-proxy.com/
```

**macOS（Bash）：**
```bash
bash scripts/fetch_scrcpy_macos.sh 5.1
# 自动识别 Apple Silicon (aarch64) 与 Intel (x86_64)
# 可选显式指定架构与镜像前缀：
# bash scripts/fetch_scrcpy_macos.sh 5.1 aarch64 https://gh-proxy.com/
```

### 3. 运行项目
```bash
# Windows
flutter run -d windows

# macOS
flutter run -d macos

# Linux
flutter run -d linux
```

---

## 构建与发版打包

版本号统一由根目录 [`VERSION`](VERSION) 管理，通过 `./scripts/sync_version.ps1` 同步。完整的 SemVer 标签规范（`vX.Y.Z`、`-alpha.N`、`-beta.N`、`-rc.N`）与发版自检清单见 [docs/RELEASE_CHECKLIST.md](docs/RELEASE_CHECKLIST.md)。

### Windows 发版打包（便携版 ZIP + Inno Setup 安装包）
当 `third_party/scrcpy/windows/` 存在时，`windows/CMakeLists.txt` 会自动将其嵌入输出目录的 `runtime/scrcpy/`：

```powershell
powershell -ExecutionPolicy Bypass -File scripts/fetch_scrcpy.ps1
flutter build windows --release
powershell -ExecutionPolicy Bypass -File scripts/package_windows.ps1 -Arch x64
```

产物输出在 `dist/`：`fScrcpy-v<ver>-windows-<arch>-portable.zip`（含 `portable.flag` 与 VC++ 运行库 DLL）和 `fScrcpy-v<ver>-windows-<arch>-setup.exe`。

### macOS 发版打包（Apple Silicon / Intel DMG）
`macos/Runner/DebugProfile.entitlements` 与 `macos/Runner/Release.entitlements` 已关闭 App Sandbox 并开启网络客户端权限，以支持直连本地 ADB（`127.0.0.1:5037`）与拉起外部进程。

```bash
bash scripts/fetch_scrcpy_macos.sh
flutter build macos --release
bash scripts/package_macos_dmg.sh --arch arm64   # 或 x64
```

产物输出在 `dist/`：`fScrcpy-v<ver>-macos-<arch>.dmg`（自动嵌入 `scrcpy + adb` 至 `Contents/Resources/runtime/scrcpy/` 并完成 ad-hoc 重签名）。

### Linux 发版打包（通用便携包 TAR.GZ + Debian `.deb` 安装包）
当 `third_party/scrcpy/linux/` 存在时，`linux/CMakeLists.txt` 会自动将其嵌入输出目录的 `runtime/scrcpy/`：

```bash
bash scripts/fetch_scrcpy_linux.sh
flutter build linux --release
bash scripts/package_linux.sh --arch x64
```

产物输出在 `dist/`：`fScrcpy-v<ver>-linux-x64-portable.tar.gz`（内置 `portable.flag`，适用于所有主流发行版）和 `fScrcpy-v<ver>-linux-x64.deb`（适用于 Ubuntu / Debian / Mint，自带应用菜单图标）。

---

## 目录结构

```text
fScrcpy/
├── lib/
│   ├── main.dart
│   ├── app/
│   │   ├── app.dart                      # 主题配置与退出前子进程/代理清理托管
│   │   ├── app_localizations.dart        # 中英双语文案字典
│   │   ├── app_typography.dart           # 跨平台中英混排与等宽字体系统
│   │   ├── providers.dart                # Riverpod 3 服务与状态注册中心
│   │   └── shell_page.dart               # 多 Tab 桌面工作台主壳
│   ├── core/
│   │   ├── adb/
│   │   │   ├── adb_server_endpoint.dart  # 动态 ADB Host/Port 与冲突自动避让
│   │   │   ├── adb_socket_client.dart    # 协议帧读写器、track-devices-l 与 Shell 流
│   │   │   ├── adb_sync_client.dart      # 纯 Dart ADB sync: STAT/LIST/RECV/SEND
│   │   │   ├── device_apps_service.dart  # 流式装包、应用查询与操作服务
│   │   │   ├── apk_icon_extractor.dart   # 远程 ZIP 分片解析应用名与规范化图标
│   │   │   ├── logcat_parser.dart        # threadtime 解析器与 6,000 条环形缓冲
│   │   │   ├── device_shortcuts_service.dart # 单次 RTT 开发者开关、抓包代理与 DeepLink
│   │   │   └── models/adb_device.dart
│   │   ├── binary/                       # 四级 BinaryManager 与原子 scrcpy RuntimeManager
│   │   ├── network/                      # Windows/macOS 系统代理感知 HttpClient
│   │   ├── platform/                     # 零依赖 Win/macOS/Linux 原生文件拖拽通道
│   │   ├── scrcpy/                       # MirrorSessionDriver、预设、伴生遮罩桥接与诊断器
│   │   ├── storage/                      # 本地 JSON 持久化与真便携路径解析
│   │   └── update/                       # 客户端免安装原地自动更新与回滚引擎
│   └── features/
│       ├── apps/                         # 应用管理（列表/网格、图标、拖拽安装、跳目录）
│       ├── devices/                      # 设备注册表与三合一无线配对弹窗
│       ├── files/                        # MT 双栏文件管理、语法高亮编辑、缩略图与引导
│       ├── logcat/                       # 60fps Logcat 查看器与 PID 自动追踪
│       ├── mirroring/                    # 投屏会话、预设、录屏与崩溃时光机
│       ├── settings/                     # 设置中心、客户端与运行时更新状态机
│       └── tools/                        # 开发者秒切矩阵、安全抓包代理、DeepLink 与命令片段
├── scripts/                              # 运行时拉取、版本号同步与 Win/macOS/Linux 打包脚本
├── third_party/scrcpy/                   # 本地内嵌运行时目录（已 git-ignore）
└── test/
    ├── widget_test.dart                  # 工作台 UI 冒烟测试
    └── core/                             # 13 套单元与端到端测试（ADB/sync/应用/Logcat/更新器等）
```

---

## 自动化测试

项目全部测试零外网依赖；其中运行时热升级测试通过本地回环 `HttpServer` 在系统临时目录中完整演练下载、校验、解压、冒烟自检、取消下载与回滚全链路，不会污染本机用户数据：

```bash
dart analyze
flutter test
```

单独运行运行时下载安装端到端测试套件：

```bash
flutter test test/core/runtime_update_flow_test.dart
```

---

## 迭代路线图

- [x] **Sprint 1 — 工程基建与 ADB TCP 核心**：四级 `BinaryManager`、直连 ADB 协议引擎、`host:track-devices-l` 实时流、`ro.serialno` 身份归一化、三区桌面工作台。
- [x] **Sprint 2 — scrcpy 编排、无线配对与热升级运行时**：内嵌标准版打包链路、在线/离线原子热升级（SHA-256 校验与一键回滚）、强类型设备级预设、stderr 诊断与一键修复、Android 11+ 二维码/配对码闭环、退出清理托管子进程。
- [x] **Sprint 3 — 全能 ADB 开发者工具箱与多平台发版**：
  - 动态 ADB Server 端口与冲突自动避让、客户端免安装原地自动更新（含系统代理自动识别）、全架构 GitHub Actions CI 自动发版（Windows x64/ARM64 安装版与便携版、macOS arm64/x64 DMG、Linux `.deb` 与便携包）
  - 应用管理（列表/网格视图、真实多语言应用名与规范化图标、零子进程流式 APK / Split APKs 安装、主工作区与投屏窗全平台原生拖拽、前台 Activity 探测、一键直达应用内部/外部目录）
  - MT 风格双栏设备文件管理（ADB `sync:` 协议、资源管理器级路径栏下拉切目录与悬停全路径、矩形框选与跨栏拖拽、190+ 语言高亮编辑、照片缩略图与媒体预览、大目录渐进加载）
  - 高性能 60fps Logcat 查看器（6,000 条环形缓冲、节流刷新、按包名自动追踪 PID、正则过滤与 `.log` 导出）
  - 研发快捷工具箱（单次 RTT 开发者开关矩阵、退出自动还原的一键安全抓包代理、DeepLink 发射台与自定义 ADB Shell 片段库）
- [ ] **Sprint 4 — IDE 深度联动与多机协同** *（详见 [docs/INNOVATION_IDEAS.md](docs/INNOVATION_IDEAS.md)）*：
  - Android Studio ADB 版本对齐 & 顶层 Activity / Crash 堆栈一键跳转源码
  - 多机广播批量操作（批量装包、批量切代理、多分辨率 DeepLink 适配对比画布）
  - 基于 SSH / Tailscale / WireGuard 加密隧道的远程 ADB Host 与远端配置源订阅
- [ ] **Sprint 5 — iOS / iPadOS 免签名硬件蓝牙 HID 远程操控（ESP32-C3）*（规划中）*** *（详见 [docs/IOS_ESP32_HID_TODO.md](docs/IOS_ESP32_HID_TODO.md)）*：
  - 开源 ESP32-C3 NimBLE 复合蓝牙 HID 固件（鼠标 + 滚轮 + 键盘 + 系统多媒体键），支持浏览器 ESP Web Tools 一键烧录
  - 可插拔 `IosHidTransport` 与 `Esp32SerialHidBridge`（USB-CDC 串口自动发现、低延迟键鼠捕获与 iOS / iPadOS 快捷键映射）

---

## 致谢与协议说明

- 核心投屏能力基于 [Genymobile/scrcpy](https://github.com/Genymobile/scrcpy)（Apache License 2.0）。对外分发包含内嵌 `scrcpy` 二进制的发布包时，请保留官方压缩包内的 `LICENSE.txt` 及第三方开源声明文件。
