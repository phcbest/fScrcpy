# fScrcpy 创新构想与后续演进备忘录

本文档用于沉淀 `fScrcpy` 在完成基础投屏与设备管理之后的差异化创新思路，作为后续版本规划与 Sprint 拆解的灵感库（Backlog / Icebox）。

---

## 一、产品差异化定位

市面上现有的 `scrcpy` / `QtScrcpy` 核心聚焦于**纯投屏与键鼠映射**；而 Android Studio 内置的 **Running Devices** 虽然集成在 IDE 内，但存在占用编辑区空间、内存开销高、高帧率与编码参数定制弱等问题。

`fScrcpy` 的长期差异化方向可以定位于：

> **面向 Android 研发的独立高帧外挂工作台（Android Studio Companion Workbench）**  
> 兼具独立原生投屏的高帧流畅体验、纯 Dart 5037 协议的底层控制力，以及与 IDE 研发上下文打通的调试闭环。

---

## 二、核心创新方向：Android Studio 深度联动

按实施成本与用户门槛，拆分为**零插件本机联动**与**轻量级 AS 插件双向闭环**两层渐进演进。

### 2.1 第一层：零插件本机联动（fScrcpy 单侧即可落地）

无需安装任何 IDE 插件，仅通过本机 Android SDK / 工程目录关联即可解决高频研发痛点：

1. **ADB 版本自动探测与对齐（防断连护航）** — ✅ *已落地于设置中心「路径与 ADB」与底部状态栏冲突提醒*
   - 自动扫描 `ANDROID_HOME` / `ANDROID_SDK_ROOT` / Android Studio `jdk.table.xml` 与默认 SDK 目录下的 `platform-tools/adb`。
   - 对比内置 `adb` 与 Android Studio 所用 `adb` 的协议版本号及 Platform-Tools 发行版本；若存在冲突或差异，主动提醒并提供「一键对齐 AS ADB」，彻底避免 `killing adb server` 导致 AS 断点、Logcat 和 Profiler 全断。
2. **「当前手机页面 → 一键跳 AS 源码」（Jump to Code）** — ⏸️ *暂缓（多项目频繁切换工程目录体验偏重）*
   - 通过 5037 通道执行 `dumpsys activity top` 等命令，实时提取手机当前顶层 `Activity` 与活跃 `Fragment` 全限定名。
   - 在关联的本地工程目录中检索对应的 `.kt` / `.java` 文件，调用 `studio64.exe --line <n> <filePath>`（macOS 为 `open -a "Android Studio"` / `studio` CLI）秒级打开源码。
3. **开发者选项秒切矩阵（Dev Quick Toggles）** — ✅ *已落地于「快捷命令」Tab 与「应用管理」详情弹窗*
   - 将藏在手机开发者选项深处的高频调试项抽成一键开关（已实现布局边界即时重绘、GPU 过度绘制、指针位置、显示触摸点、RTL 镜像布局即时生效、深色模式、动画缩放倍率、模拟后台进程回收，以及应用运行时权限 `pm grant` / `pm revoke` 一键授/撤开关）。
4. **Manifest DeepLink 发射台 & APK 构建产物感知** — 🟡 *手动 DeepLink 发射台与历史记录已落地；本地工程扫描暂缓*
   - 解析关联工程的 `AndroidManifest.xml`，自动提取所有 `intent-filter`（`scheme://host/path`）与 `exported Activity`，生成可视化 **DeepLink 发射台**，点选即可拉起深层业务页面。
   - 监听 `build/outputs/apk/` 目录产物变动，Gradle 构建完成后弹出轻量提示，支持一键安装到当前选中或全部在线真机。
5. **定向 Crash / ANR 现场一键打包** — ✅ *「崩溃时光机」已落地*
   - 仅针对当前调试包名监听 `FATAL EXCEPTION` 与 ANR 事件。
   - 捕获瞬间自动收集：**当前屏幕截图 + 完整堆栈 + 顶层 Activity/Fragment + 设备 ROM / Android 版本 / ABI / 分辨率**，一键导出标准 Bug 复现包（Markdown / ZIP）。

---

### 2.2 第二层：轻量级 Android Studio Companion Plugin（双向闭环）

在仓库中增加独立子模块（如 `plugins/android-studio/`，基于 Kotlin + IntelliJ Platform SDK），插件本身保持极轻，不承担渲染，仅通过本地 `127.0.0.1` WebSocket / JSON-RPC 与 `fScrcpy` 双向通信：

| 通信方向 | 联动能力 | 典型研发场景 |
| :--- | :--- | :--- |
| **AS → fScrcpy** | **一键唤起独立高帧投屏** | 在 AS 设备下拉栏旁提供入口，一键拉起 `fScrcpy` 独立置顶窗口 + 伴生工具栏，替代卡顿的 Running Devices。 |
| **AS → fScrcpy** | **工程上下文自动同步** | 切换 AS 工程窗口时，自动同步项目根路径、当前 Module 的 `applicationId` 与 Build Variant，免手动配置。 |
| **AS → fScrcpy** | **源码直达手机页面** | 在 AS 编辑器中右键某个 `Activity` / DeepLink 路由注解，一键在手机上跳转该页面并聚焦投屏窗口。 |
| **fScrcpy → AS** | **PSI 精准源码跳转** | 手机当前页面或 Crash 堆栈借助 AS PSI 索引精准定位到 `Activity`、`Fragment`、Compose 函数及精确行号。 |
| **fScrcpy → AS** | **一键 Attach Debugger** | 在投屏伴生工具栏点击「附加调试器」，直接通知 AS 将 Debugger 挂载到手机当前前台进程。 |
| **双向协同** | **时间戳对齐的复现录屏** | 投屏录制操作视频时同步标记对应时间段的进程 Logcat，复现偶现 Bug 时视频与日志一一对应。 |

#### 本地桥接协议构想（草案）

- **传输层**：本地环回 `ws://127.0.0.1:<port>/bridge`（端口与一次性 Token 写入用户目录下的轻量发现文件 `~/.fscrcpy/bridge.json`，避免固定端口冲突与跨进程未授权访问）。
- **消息格式**：标准 JSON-RPC 2.0，核心方法预留：
  - `ide.projectChanged`（推送工程路径、`applicationId`、当前选中设备 serial）
  - `ide.openFile`（按类名 / 文件路径 + 行号跳转源码）
  - `ide.attachDebugger`（触发对指定 `serial + packageName` 附加调试器）
  - `fscrcpy.launchMirror`（唤起或聚焦指定设备投屏）
  - `fscrcpy.openDeepLink`（向设备发送 Intent / DeepLink）

---

## 三、更多差异化创意方向

### 3.1 多机协同与适配对比

- **多机广播动作**：批量安装 APK、批量设置/清除抓包代理、批量执行 DeepLink 跳转、批量截图归档。
- **多分辨率 UI 适配对比画布**：向多台不同尺寸/DPI/暗黑模式的真机并发发送同一 DeepLink 并自动截屏，在工作台内并排拼图展示，快速发现文字截断、刘海屏遮挡与 Dark Mode 适配问题。

### 3.2 Bug 复现与日常提效

- **「时光机」环形缓存录屏**（✅ *已落地于概览快捷遥控栏*）：在投屏期间可选开启低开销环形录屏缓存（15s 分段轮转仅保留最近 ~30 秒），遇到偶现 UI 闪烁或崩溃时一键将刚才 30 秒的操作视频与同步 Logcat 一并落盘，不必等重现再录。
- **安全抓包代理模式**（✅ *已落地于「快捷命令」Tab*）：一键为手机配置本机代理（Reqable / Charles / Proxyman / Whistle / mitmproxy），自动探测局域网 IP 并提供常用端口模板；**退出应用或更新重启时自动清除手机全局代理**，彻底解决改完代理忘记还原导致手机断网的问题。
- **研发快捷输入与片段库**（✅ *已落地于「快捷命令」Tab*）：预设常用测试账号（支持账号→Tab→密码一键连填与脱敏查看）、验证码模板、中文长文本与 URL，智能直打 ASCII 或借由投屏剪贴板自动同步粘贴中文。

### 3.3 底层架构与跨平台演进

- **Route B 原生同屏渲染演进**：基于已预留的 `MirrorSessionDriver` 接口，未来探索集成 `scrcpy-server` 原始 H.264/H.265 流解码 + Flutter `Texture` 渲染，实现工作台内多机监控墙、自定义标注画笔与零窗口碎片体验。
- **轻量自动化录制回放（Macro）**：录制高频重复回归步骤（点击、滑动、输入、等待 Activity 出现），保存为 JSON 脚本一键回放。
- **全平台原生体验对齐**：
  - macOS：状态栏常驻托盘（`NSStatusItem`）、原生跟随投屏伴生栏与快捷操作。
  - Linux：AppIndicator 系统托盘与桌面通知集成。

### 3.4 外网远程连接与远程配置中心（Remote Access & Cloud Config）

面向「居家/出差远程调试公司真机」「团队共享测试机」「云端统一配置下发」场景，拆分为三阶渐进架构：

1. **阶段 1：加密隧道远程 ADB Host（零自建服务器，最快落地）**
   - **SSH 隧道内置管理**：在工作台配置远程宿主主机（SSH 地址 + 密钥/跳板机），自动建立本地加密端口转发（如 `ssh -N -L <localPort>:127.0.0.1:5037 user@remote`），让 `AdbSocketClient` 支持多 ADB Server 端点；远端宿主机插着的全部真机直接挂载进左侧设备树（标记 `Remote` 来源）。
   - **虚拟局域网一键兼容**：无缝适配 Tailscale / ZeroTier / WireGuard 节点（直连 `100.x.y.z:5555` 或远端加密代理），个人跨网零额外服务器成本即可远控。
   - **外网弱网自适应投屏档位**：自动识别远端连接并提供「外网省流低延迟」预设（如 `1024px · 2~4 Mbps · 30fps · H.265`），避免跨运营商丢包与上行带宽打满。
2. **阶段 2：远程配置同步（Remote Profile & Config Sync）**
   - 扩展现有自定义 `manifest.json` 能力，支持订阅远端配置源（HTTPS JSON / Git 仓库 / Gist / 内网配置中心）：
     - 统一同步团队投屏预设、内部 `scrcpy` 镜像源、常用测试环境抓包代理模板、DeepLink 列表与快捷 Shell 命令片段。
     - 支持只读订阅与本地覆盖（Local Override），新人装好 `fScrcpy` 导入一条配置 URL 即可开箱就绪。
3. **阶段 3：自托管中继 / P2P 共享真机池（Cloud Device Farm）**
   - **Host 共享模式**：插着手机的宿主机开启轻量中继 Agent（基于 TLS / WebSocket / QUIC 或 WebRTC DataChannel），生成带过期时间与权限粒度的临时访问 Token。
   - **团队设备租约**：支持多人查看共享机架在线状态、一键独占/释放租约，配合弱网视频流控（WebRTC 拥塞控制 + NACK/FEC）实现高丢包外网下的稳定远控。

> **安全红线**：绝对禁止将未鉴权的裸 ADB `5037` / `5555` 端口直接暴露到公网；所有跨外网连接必须强制经过 SSH 密钥、WireGuard、mTLS 或短期动态 Token 加密隧道。

---

## 四、落地优先级参考

| 优先级 | 方向 | 价值与投入评估 |
| :--- | :--- | :--- |
| **P1（高价值 / 低耦合）** | ~~AS ADB 版本对齐~~ ✅ + ~~开发者选项扩展（RTL / 运行时权限）~~ ✅ + ~~安全抓包代理~~ ✅ + ~~测试文本/账号快捷输入库~~ ✅ | 研发高频能力已全部落地。 |
| **P2（核心差异化）** | ~~30s 时光机环形录屏~~ ✅ + **多机广播与适配对比画布 / SSH 远程 ADB Host & 远程配置订阅**（本地单工程 AS 联动暂缓） | 时光机 30s 环形录屏已落地；剩余多机协同与跨网远控待推进。 |
| **P3（护城河建设）** | 轻量级 Android Studio Companion Plugin（本地 JSON-RPC 双向联动） | 建立完整 IDE 闭环，支持一键高帧投屏与 Attach Debugger。 |
| **P4（进阶扩展）** | 时光机环形录屏、多机适配对比画布、macOS 原生伴生栏、Route B 同屏纹理渲染、**自托管加密中继与团队共享真机池** | 视用户反馈与生态阶段逐步推进。 |
