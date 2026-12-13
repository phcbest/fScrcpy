<p align="center">
  <img src="assets/icon/app_icon.png" width="96" height="96" alt="fScrcpy 图标" />
</p>

<h1 align="center">fScrcpy</h1>

<p align="center">
  <strong>基于 Flutter 构建的现代化跨平台桌面端 ADB 工具箱与 scrcpy 投屏编排工作台（支持 Windows / macOS / Linux）。</strong>
</p>

<p align="center">
  <a href="README.md">English</a> · <a href="README_zh.md">简体中文</a> · <a href="https://github.com/phcbest/fScrcpy/releases">下载发行版</a> · <a href="CHANGELOG.md">更新日志</a>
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
      <img src="docs/screenshots/05_settings_tray_reconnect.jpg" alt="设置中心 — 中英双语、系统托盘与自动重连" /><br/>
      <strong>设置中心 · 双语 / 系统托盘 / 断线重连</strong><br/>
      <sub>中英文秒切、最小化常驻系统托盘与 20 秒意外断连自动恢复投屏</sub>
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

> **macOS 首次打开提示**：开源免费构建未购买 Apple 公证签名，若系统提示「已损坏」或「无法验证开发者」，将 `fScrcpy.app` 拖入 `/Applications` 后在终端执行一次：`xattr -cr /Applications/fScrcpy.app` 即可正常启动。

---

## 项目简介

**fScrcpy** 采用 **「纯 Dart ADB 5037 TCP 协议核心 + 官方 `scrcpy` 进程编排引擎 + 内嵌与在线原子热升级运行时」** 架构。

它既避免了许多套壳工具反复定时轮询 `adb devices` 导致的卡顿与转义缺陷，也避免了重写视频解码器导致长期滞后于上游 `scrcpy` 的问题——让你在第一时间享受官方最新 `scrcpy`（SDL3、硬件零拷贝解码、原生音频转发、虚拟屏等）全部性能红利的同时，拥有清爽、顺手的一体化桌面端 Android 调试工作台。

---

## 核心特性

### 实时 ADB 5037 协议引擎
- **零轮询设备监控**：纯 Dart `Socket` 直连本地 ADB Server（`127.0.0.1:5037`），通过 `host:track-devices-l` 长连接毫秒级感知 USB 插拔与无线设备上下线，支持无感自动拉起 `adb start-server` 与断线指数退避重连。
- **单次 RTT 批量属性探测**：一次聚合 Shell 请求同时采集厂商、型号、Android 版本/API、CPU ABI、电量/充电状态、分辨率/DPI 与 WLAN IP。
- **多连接树状聚合与身份归一化**：基于硬件属性 `ro.serialno` 归一化生成持久化 `deviceUid`，同一台手机同时通过 USB、Wi-Fi IP、mDNS TLS 连接时自动折叠聚合展示，支持离线设备右键一键删除。

### 完整无线调试闭环
- **Android 11+ 二维码扫码自动配对**：自动生成标准 `WIFI:T:ADB;S:<service>;P:<password>;;` 二维码，后台通过 `adb mdns services` 自动发现配对与连接端口，扫码即连。
- **6 位配对码配对**：支持输入 IP、配对端口与 6 位配对码完成 TLS 无线配对并自动连接。
- **IP 直连与 USB 一键切无线**：支持 `host:connect:<addr>` 快速直连，也支持对已插入的 USB 设备一键执行 `adb tcpip 5555` 并自动连接其 WLAN IP。

### 版本感知的 `scrcpy` 投屏编排引擎与 Windows 伴生工具栏
- **设备级预设与丝滑交互**：内置「日常开发」「高画质演示」「息屏省电」预设，自适应初始尺寸与窗口坐标记忆；运行中修改参数自动出现 **「应用并重启」**（保留当前窗口位置与尺寸）；支持 **意外断连 20 秒自动重连** 与 **多设备一键并排平铺**。
- **Windows 原生伴生侧边工具栏**：主控制台退后台或最小化托盘仍稳定跟随不消失，支持自定义窗口图标、深浅色同步、悬停中文/英文气泡说明、老式 QQ 风格 **顶部贴边自动隐藏**、熄屏投屏、下拉通知栏、实时录屏计时与原生悬浮 HUD 提示。
- **统一鼠标快捷键配置**：在设置中心集中切换 `--mouse-bind` 方案（标准 / 三键中键多任务 / 游戏透传），首次投屏提供快捷键交互引导。
- **能力矩阵与 stderr 一键修复**：自动探测 `scrcpy` 版本能力（音频、摄像头、`3.x+` 虚拟屏与 `--start-app`），统一注入 `ADB` 路径，智能诊断 MediaCodec / 音频 / `adb reverse` 报错并提供一键修复，退出时优雅清理托管投屏且**绝不误杀 `adb server`**。

### 截图、无窗口录屏与崩溃时光机
- **极简快门闪光截图**：默认保存至 `Desktop/fScrcpy/`（带格式化时间戳），支持 Windows 原生 `CF_DIB` + 无损 `PNG` 双格式自动写入剪贴板，即拍即 `Ctrl+V` 粘贴。
- **无窗口高质量录屏**：后台静默录制全平台兼容的 H.264 + AAC MP4/MKV（无额外黑窗弹出），优雅发送 `CTRL_C_EVENT` 写完整视频尾帧，随时秒停不损坏。
- **崩溃时光机（Crash Time Machine）**：通过 ADB 5037 通道低开销持续记录最近 150 条 Activity 生命周期轨迹；当前前台应用发生 Java/Kotlin 崩溃、Native 信号崩溃或 ANR 时，自动在截图同目录生成 `timemachine_.../` 现场包（含结构化 `report.md`、完整 `dumpsys activity top/activities` 任务栈与 Fragment 信息、`logcat_crash.txt` 与崩溃瞬间 `screenshot.png`）。

### 内嵌标准版、原子热升级与真便携模式
- **发版开箱即用**：通过 `third_party/scrcpy/runtime-lock.json` 锁定并内嵌官方 `scrcpy + adb` 基线。
- **安全在线热升级与回滚**：支持 GitHub Releases / 镜像加速 / 自定义 `manifest.json`、流式下载与取消、SHA-256 校验、独立目录解压、冒烟自检、原子切换与随时回滚。
- **真·便携模式（Portable Mode）**：程序同级存在 `portable.flag` 时，所有配置与热升级运行时均读写在 `<exe同级>/portable_data/`，拷进 U 盘即走，C 盘零残留。

### 原生感桌面端体验
- **冷启动零白屏与居中显窗**：启动前同步预加载用户主题配置 + Win32 原生主题底刷/标题栏联动 + 首帧绘制完成再显窗，彻底告别冷启动闪白。
- **常驻系统托盘与中英双语设置中心**：支持最小化到系统托盘（隐藏任务栏）、实时切换 **简体中文 / English**、浅色/深色/跟随系统、多套精选主题配色与中英文对齐字体栈。

---

## 系统架构

```mermaid
flowchart TB
    subgraph UI["表现层 Presentation Layer (Flutter Desktop)"]
        Sidebar["左侧设备栏 & 三合一无线配对"]
        MirrorPanel["投屏参数预设 & 虚拟屏启动"]
        SessionDlg["活跃投屏会话 & 实时日志"]
        RuntimeUI["运行时在线/离线热升级与设置"]
    end

    subgraph State["应用状态层 Application Layer (Riverpod 3)"]
        DeviceReg["DeviceRegistryNotifier (实时设备 & 身份归一化)"]
        MirrorMgr["MirrorSessionNotifier (多设备并发会话调度)"]
        Updater["RuntimeUpdaterNotifier (热升级状态机)"]
        Settings["AppSettingsNotifier (JSON 持久化)"]
    end

    subgraph Core["核心协议层 Core Layer (纯 Dart)"]
        RuntimeMgr["RuntimeManager (四级解析 & 原子热升级)"]
        BinMgr["BinaryManager (版本探测 & 能力矩阵)"]
        AdbSock["AdbSocketClient (直连 127.0.0.1:5037 TCP)"]
        AdbCli["AdbCliRunner (pair / tcpip / mdns)"]
        ScrcpyDrv["ScrcpyCliDriver (实现 MirrorSessionDriver)"]
    end

    subgraph External["宿主机运行时"]
        AdbDaemon["ADB Server (5037)"]
        ScrcpyProc["官方 scrcpy 二进制"]
    end

    UI --> State
    State --> Core
    BinMgr --> RuntimeMgr
    AdbSock --> AdbDaemon
    AdbCli --> AdbDaemon
    ScrcpyDrv --> ScrcpyProc
    ScrcpyProc -.-> AdbDaemon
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
│   │   ├── app.dart                      # 主题配置与退出前子进程清理托管
│   │   ├── app_typography.dart           # 跨平台中英混排与等宽字体系统
│   │   ├── providers.dart                # Riverpod 3 服务与状态注册中心
│   │   └── shell_page.dart               # 三区桌面工作台主壳
│   ├── core/
│   │   ├── adb/
│   │   │   ├── adb_socket_client.dart    # 5037 协议帧读写器与 track-devices-l
│   │   │   ├── adb_device_parser.dart    # 设备列表与单次 RTT 详情解析器
│   │   │   ├── adb_device_inspector.dart # 聚合硬件/系统信息探测器
│   │   │   ├── adb_cli_runner.dart       # pair / tcpip / mdns 受控 CLI 封装
│   │   │   ├── adb_protocol_exception.dart
│   │   │   └── models/adb_device.dart
│   │   ├── binary/
│   │   │   ├── binary_info.dart          # BinarySource、BinaryInfo、ScrcpyCapability
│   │   │   ├── binary_manager.dart       # 四级二进制解析与探测
│   │   │   ├── runtime_manager.dart      # 内嵌基线与在线/离线原子热升级核心
│   │   │   └── runtime_models.dart
│   │   ├── scrcpy/
│   │   │   ├── mirror_driver.dart        # MirrorSessionDriver 抽象接口
│   │   │   ├── scrcpy_launch_config.dart # 强类型参数、预设与版本安全参数构造器
│   │   │   ├── scrcpy_cli_driver.dart    # 官方 scrcpy 进程生命周期驱动
│   │   │   └── scrcpy_error_diagnoser.dart
│   │   └── storage/
│   │       └── app_settings_store.dart   # 本地 JSON 持久化（别名/预设/更新源）
│   └── features/
│       ├── devices/                      # 设备注册表与三合一无线配对弹窗
│       ├── mirroring/                    # 投屏会话调度、参数面板与日志弹窗
│       └── settings/                     # 运行时热升级状态机与设置中心
├── scripts/
│   ├── fetch_scrcpy.ps1                  # Windows 标准版拉取与校验脚本
│   └── fetch_scrcpy_macos.sh             # macOS 标准版拉取与校验脚本
├── third_party/scrcpy/                   # 本地内嵌运行时目录（已 git-ignore）
└── test/
    ├── widget_test.dart                  # 工作台 UI 冒烟测试
    └── core/
        ├── adb_device_parser_test.dart   # 5037 协议编码、解析器与能力矩阵单测
        ├── scrcpy_and_runtime_test.dart  # 参数构建、stderr 诊断与版本工具单测
        └── runtime_update_flow_test.dart # 基于本地 HttpServer 的 7 场景热升级端到端测试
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

- [x] **Sprint 1 — 工程基建与 ADB 5037 核心**：四级 `BinaryManager`、直连 `127.0.0.1:5037` 协议引擎、`host:track-devices-l` 实时流、`ro.serialno` 身份归一化、三区桌面工作台。
- [x] **Sprint 2 — scrcpy 编排、无线配对与热升级运行时**：内嵌标准版打包链路、在线/离线原子热升级（SHA-256 校验与一键回滚）、强类型设备级预设、stderr 诊断与一键修复、Android 11+ 二维码/配对码闭环、退出清理托管子进程。
- [ ] **Sprint 3 — 高频 ADB 开发者工具箱**：
  - 应用管理（包检索、窗口拖拽安装 APK / Split APKs、导出 APK、前台 Activity 探测）
  - 基于 ADB `sync` 二进制协议的可视化文件管理器（`LIST`/`STAT`/`SEND`/`RECV`，真实进度条与取消）
  - 高性能 Logcat 查看器（定长环形缓冲、节流刷新、按包名自动追踪 PID、正则过滤）
- [ ] **Sprint 4 — 效率增强与分发**：
  - 一键抓包代理开关、快捷硬件控制栏、自定义 ADB 命令片段
  - 群控批量操作与自动化 CI 发版流水线（Windows 安装包 / macOS DMG）

---

## 致谢与协议说明

- 核心投屏能力基于 [Genymobile/scrcpy](https://github.com/Genymobile/scrcpy)（Apache License 2.0）。对外分发包含内嵌 `scrcpy` 二进制的发布包时，请保留官方压缩包内的 `LICENSE.txt` 及第三方开源声明文件。
