<p align="center">
  <img src="assets/icon/app_icon.png" width="96" height="96" alt="fScrcpy 图标" />
</p>

<h1 align="center">fScrcpy</h1>

<p align="center">
  <strong>基于 Flutter 构建的现代化跨平台桌面端 ADB 工具箱与 scrcpy 投屏编排工作台（支持 Windows / macOS / Linux）。</strong>
</p>

<p align="center">
  <a href="README.md">English</a> · <a href="README_zh.md">简体中文</a>
</p>

<p align="center">
  <img alt="Flutter" src="https://img.shields.io/badge/Flutter-3.47+-02569B?logo=flutter&logoColor=white" />
  <img alt="Dart" src="https://img.shields.io/badge/Dart-3.13+-0175C2?logo=dart&logoColor=white" />
  <img alt="Platforms" src="https://img.shields.io/badge/Platforms-Windows%20%7C%20macOS%20%7C%20Linux-2563EB" />
  <img alt="Powered by scrcpy" src="https://img.shields.io/badge/Powered%20by-scrcpy-16A34A" />
</p>

---

## 项目简介

**fScrcpy** 采用 **「纯 Dart ADB 5037 TCP 协议核心 + 官方 `scrcpy` 进程编排引擎 + 内嵌与在线原子热升级运行时」** 架构。

它既避免了许多套壳工具反复定时轮询 `adb devices` 导致的卡顿与转义缺陷，也避免了重写视频解码器导致长期滞后于上游 `scrcpy` 的问题——让你在第一时间享受官方最新 `scrcpy`（SDL3、硬件零拷贝解码、原生音频转发、虚拟屏等）全部性能红利的同时，拥有清爽、顺手的一体化桌面端 Android 调试工作台。

---

## 核心特性

### 实时 ADB 5037 协议引擎
- **零轮询设备监控**：纯 Dart `Socket` 直连本地 ADB Server（`127.0.0.1:5037`），通过 `host:track-devices-l` 长连接毫秒级感知 USB 插拔与无线设备上下线，支持无感自动拉起 `adb start-server` 与断线指数退避重连。
- **单次 RTT 批量属性探测**：一次聚合 Shell 请求同时采集厂商、型号、Android 版本/API、CPU ABI、电量/充电状态、分辨率/DPI 与 WLAN IP。
- **跨通道设备身份归一化**：基于硬件属性 `ro.serialno` 归一化生成持久化 `deviceUid`，同一台手机在 USB 与 Wi-Fi 无线调试之间切换时，设备别名与专属投屏参数自动无缝沿用。

### 完整无线调试闭环
- **Android 11+ 二维码扫码自动配对**：自动生成标准 `WIFI:T:ADB;S:<service>;P:<password>;;` 二维码，后台通过 `adb mdns services` 自动发现配对与连接端口，扫码即连。
- **6 位配对码配对**：支持输入 IP、配对端口与 6 位配对码完成 TLS 无线配对并自动连接。
- **IP 直连与 USB 一键切无线**：支持 `host:connect:<addr>` 快速直连，也支持对已插入的 USB 设备一键执行 `adb tcpip 5555` 并自动连接其 WLAN IP。

### 版本感知的 `scrcpy` 投屏编排引擎
- **强类型配置与设备级预设**：内置「日常开发」「高画质演示」「息屏省电」三套高频预设，所有微调自动绑定到当前 `deviceUid` 持久化保存。
- **版本能力矩阵**：自动探测 `scrcpy --version`，按实际版本号安全启停特性（音频转发、摄像头、`3.x+` 虚拟屏 `--new-display`、`--start-app` 独立应用窗口等）。
- **统一 ADB 版本防冲突**：拉起 `scrcpy` 子进程时自动注入当前解析到的 `ADB` 环境变量，避免客户端与服务端版本不一致互相 kill 重启。
- **stderr 智能诊断与一键修复**：自动识别未授权、MediaCodec 编码器不支持、音频转发失败、`adb reverse` 隧道冲突等常见报错，并提供一键降级/修复重试。
- **优雅退出清理**：通过桌面窗口关闭拦截，退出前自动终止由 `fScrcpy` 托管启动的 `scrcpy` 进程，**绝不误杀 `adb server`**，不影响 Android Studio 等其他调试会话。

### 内嵌标准版与原子热升级运行时
- **发版开箱即用**：官方 `scrcpy` 发行包同时自带 `scrcpy`、`scrcpy-server`、全套依赖动态库以及最新版 `adb`，发版构建时可随包内嵌标准基线，零环境变量折腾。
- **安全在线热升级**：支持查询 GitHub Releases（可选镜像加速前缀或自托管 `manifest.json`）、流式下载进度与中途取消、对照 `SHA256SUMS.txt` 校验完整性、后台 `Isolate` 解压至独立版本目录（规避 Windows 文件占用锁）、执行 `scrcpy --version` 冒烟自检，通过后原子切换 `active.json`。
- **离线导入与一键回滚**：支持手动导入本地官方 `.zip` / `.tar.gz` 离线压缩包升级，随时在历史版本间秒级回滚或恢复内嵌标准版。

### 原生感桌面端体验
- **零闪跳首帧居中**：Windows（原生 Win32 `CreateCentered`，支持多显示器光标所在屏、高 DPI 缩放与排除任务栏工作区 `rcWork`）与 macOS（`MainFlutterWindow`）启动即默认居中。
- **中英文混排字体栈**：针对 Windows（`Microsoft YaHei UI` + `Cascadia Mono`）、macOS（`PingFang SC` + `SF Mono`）、Linux（`Noto Sans CJK SC` + `JetBrains Mono`）统一字体与等宽回退策略，支持浅色 / 深色 / 跟随系统主题。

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

### Windows 发版构建
当 `third_party/scrcpy/windows/` 存在时，`windows/CMakeLists.txt` 会在构建阶段自动将整套运行时拷贝至输出目录的 `runtime/scrcpy/`：

```powershell
powershell -ExecutionPolicy Bypass -File scripts/fetch_scrcpy.ps1 -Version 5.1
flutter build windows --release
```

产物目录位于 `build/windows/x64/runner/Release/`（包含 `fscrcpy.exe` 与紧邻的 `runtime/scrcpy/`）。

### macOS 发版构建
`macos/Runner/DebugProfile.entitlements` 与 `macos/Runner/Release.entitlements` 已关闭 App Sandbox 并开启网络客户端权限，以支持直连本地 ADB（`127.0.0.1:5037`）与拉起外部进程。

```bash
bash scripts/fetch_scrcpy_macos.sh 5.1
flutter build macos --release
```

制作含内嵌标准版的 `.app` / DMG 时，请在 Xcode 的 Build Phases 中添加 Run Script，将 `third_party/scrcpy/macos/` 拷贝至 `Contents/Resources/runtime/scrcpy/`（完整脚本见 [third_party/scrcpy/README.md](third_party/scrcpy/README.md)）。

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
