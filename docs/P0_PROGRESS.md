# fScrcpy P0 需求开发进度与验收文档

> **更新时间**：2026-12-13  
> **当前分支**：`master`（HEAD: `c5cb0d1`）  
> **总体状态**：**全部 4 项 P0 核心工作台模块 + 3 项底座增强已完成开发、单测与真机冒烟，待主人 GUI 人工点检验收**

---

## 一、P0 总进度总览

| 编号 | 模块 | 状态 | 核心实现 | 自动化测试 | 真机冒烟（MI 9 · Android 14） |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **P0-1** | **应用管理（Apps Tab）** | ✅ 已完成 | [`device_apps_service.dart`](../lib/core/adb/device_apps_service.dart)<br>[`device_apps_tab.dart`](../lib/features/apps/device_apps_tab.dart) | ✅ [`device_apps_service_test.dart`](../test/core/device_apps_service_test.dart) | ✅ 读出 77 个三方包 + `dumpsys` 详情解析 |
| **P0-2** | **文件管理（Files Tab · ADB `sync:`）** | ✅ 已完成 | [`adb_sync_client.dart`](../lib/core/adb/adb_sync_client.dart)<br>[`device_files_tab.dart`](../lib/features/files/device_files_tab.dart) | ✅ [`adb_sync_client_test.dart`](../test/core/adb_sync_client_test.dart) | ✅ `/sdcard` 16 项列表 + 96KB `SEND`/`STAT`/`RECV` 逐字节校验 |
| **P0-3** | **Logcat 查看器（Logcat Tab）** | ✅ 已完成 | [`logcat_parser.dart`](../lib/core/adb/logcat_parser.dart)<br>[`device_logcat_tab.dart`](../lib/features/logcat/device_logcat_tab.dart) | ✅ [`logcat_parser_test.dart`](../test/core/logcat_parser_test.dart) | ✅ 实时拉取解析 `logcat -v threadtime` 26 条入环 |
| **P0-4** | **快捷命令（Shortcuts Tab）** | ✅ 已完成 | [`device_shortcuts_service.dart`](../lib/core/adb/device_shortcuts_service.dart)<br>[`device_shortcuts_tab.dart`](../lib/features/tools/device_shortcuts_tab.dart) | ✅ [`device_shortcuts_service_test.dart`](../test/core/device_shortcuts_service_test.dart) | ✅ 单次 RTT 读取 8 项开关与前台 `Activity` |
| **底座-1** | **动态 ADB Server 端口（非固定 5037）** | ✅ 已完成 | [`adb_server_endpoint.dart`](../lib/core/adb/adb_server_endpoint.dart)<br>[`adb_socket_client.dart`](../lib/core/adb/adb_socket_client.dart) | ✅ [`adb_server_endpoint_test.dart`](../test/core/adb_server_endpoint_test.dart) | ✅ 环境变量 / 自定义 / 冲突避让 & 全链路子进程透传 |
| **底座-2** | **免安装原地自动更新 + 系统代理** | ✅ 已完成 | [`app_update_manager.dart`](../lib/core/update/app_update_manager.dart)<br>[`system_proxy_http_client.dart`](../lib/core/network/system_proxy_http_client.dart) | ✅ [`app_update_manager_test.dart`](../test/core/app_update_manager_test.dart)<br>[`system_proxy_http_client_test.dart`](../test/core/system_proxy_http_client_test.dart) | ✅ 桌面便携测试包实机走代理下载 + 原地热替换升级 |
| **底座-3** | **内核来源位置文案精简** | ✅ 已完成 | [`binary_info.dart`](../lib/core/binary/binary_info.dart)<br>[`shell_page.dart`](../lib/app/shell_page.dart) | ✅ 回归全绿 | ✅ 状态栏去噪 + 悬停展示完整路径 |

---

## 二、分模块功能完成明细与人工 GUI 验收项

### P0-1：应用管理（`应用 / Apps` Tab）
- **已实现能力**
  - 用户应用（`-3`）/ 系统应用（`-s`）/ 全部应用切换，支持按**应用名称 / 包名 / APK 路径**实时过滤（安全处理路径中 `=` 字符），支持**列表 / 网格视图切换**（自动持久化布局偏好）及**真实 App 名称 + Launcher 级统一规范化图标展示**（纯 Dart 远程 ZIP 分片解析 `AndroidManifest.xml + resources.arsc` 获取多语言名称、真实图标与 Adaptive Icon 前后景，自动裁剪透明出血留白并统一圆角 Squircle 尺寸，内置内存 LRU + 磁盘 `v2` 双层缓存与 3 并发限流懒加载）。
  - 顶部实时探测并展示当前前台包名与 `Activity`，提供一键复制、强停、清数据。
  - 单应用高频操作：启动（`monkey -c LAUNCHER`）、强行停止（`am force-stop`）、清除数据（`pm clear` 二次确认）、卸载（`pm uninstall` 二次确认）、查看详情（`versionName` / `versionCode` / `minSdk` / `targetSdk` / `uid` / 安装更新时间 / 已授予权限）、导出 APK（纯 ADB `sync:` 拉取）。
  - 单 APK、多包批量安装与 Split APKs 合并安装（`adb install -r -d` / `adb install-multiple -r -d`），自动透传当前动态 ADB 端口。
  - **跨平台原生拖拽安装 APK**：零第三方依赖接入 Windows OLE `IDropTarget` / macOS `NSDraggingDestination` / Linux GTK3 `drag-data-received`，支持将单个 `.apk`、多个 `.apk` 或包含 APK 的文件夹直接拖入应用管理页安装，提供实时悬停校验遮罩与 Split APKs / 批量模式智能识别弹窗。
  - **主控制台全工作区 + scrcpy 投屏画面窗口拖拽支持**：在主控制台任意设备 Tab（概览 / Logcat / 快捷命令等）或 Windows scrcpy 投屏画面上拖入 `.apk` / 普通文件时，实时展示半透明覆盖提示卡片（APK 自动安装，普通文件通过纯 ADB `sync:` 推送至 `/sdcard/Download` 并触发媒体库扫描）；在「文件管理」Tab 拖入文件则直接上传至当前浏览目录。
- **GUI 人工验收项**
  - [ ] 切换「用户应用 / 系统应用 / 全部」及关键字搜索响应流畅，列表与应用详情弹窗正常显示真实 App 图标且二次打开秒出（命中缓存）。
  - [ ] 切换手机前台页面后点击刷新，顶部前台 `Activity` 准确更新。
  - [ ] 实测单选 APK 安装、启动、导出 APK 与查看应用详情弹窗。
  - [ ] 实测直接拖拽单个 `.apk`、多个 `.apk`（含 Split APKs 或独立多包）及 APK 文件夹到应用管理页触发悬停遮罩与安装流程。

### P0-2：文件管理（`文件 / Files` Tab · 纯 Dart ADB `sync:` 二进制协议）
- **已实现能力**
  - 完整实现 AOSP ADB `sync:` 二进制帧协议（`STAT` / `LIST` / `RECV` / `SEND`，64 KiB 分片传输，直接复用 5037 TCP 通道，零外部 `adb push/pull` 进程开销与中文文件名零乱码）。
  - **MT 管理器经典双栏设备文件工作台**：固定采用左/右双设备目录窗格（`DeviceDirectoryPane` × 2，中间可拖拽调整 50/50 比例），每栏拥有独立路径历史、交互式面包屑/手动路径输入、搜索过滤、排序与 `run-as` 沙盒支持；内置**首次 4 步可视化交互引导**（持久化 `hasSeenFilesGuide`，顶部 `?` 按钮随时可重新打开）；全面对齐各桌面平台原生多选交互（**鼠标拖拽矩形框选器 + 边缘自动滚动**、**界面常驻复选框 + 表头三态全选框**、**底部停靠零位移批量操作栏**、**单击选中 / 双击打开 / `Ctrl(Cmd)+点击` 离散加选 / `Shift+点击` 连续范围多选 / `Ctrl(Cmd)+A` 全选 / `Esc` 取消 / `Enter` 打开 / 点击空白处清空**）；支持**左右栏直接水平拖拽复制或剪切移动**（单层 `DragTarget` 无闪烁双热区 + 按住 `Shift` 拖拽 + `Ctrl(Cmd)+C/X/V` 跨栏剪贴板），以及**外部电脑文件分别精准拖放至左栏或右栏**；所有新增/上传/复制/移动文件均以翠绿重点色与 `NEW / 新增` 徽章突出显示并**自动滚动定位至列表可视区**。
  - **实时媒体缩略图与增强预览编辑**：基于磁盘共享缓存 + LIFO 限流队列（2 并发 + `cacheWidth` 降采样低内存）自动展示手机与本机图片缩略图（点击大图直接命中缓存秒开）；支持 25MB 内相册左右翻页/缩放与 HEIC/AVIF/SVG/TIFF 系统看图器兜底、512MB 内视频高速缓存唤起系统播放器；文本/JSON/XML/配置/源码集成 `re_highlight`（190+ 语言 + Atom One 明暗自适应着色 + 预览行号栏 + 软换行 + 手动语言切换 + JSON 格式化 + 实时着色编辑与 `Ctrl+S` 直写回手机，兼容 `run-as` 沙盒）。
- **GUI 人工验收项**
  - [ ] 浏览 `/sdcard`、进入子目录、返回上级及快捷书签切换正常。
  - [ ] 实测上传一个较大文件并观察实时字节进度条与下载回本机。
  - [ ] 实测新建文件夹、重命名、删除流程。

### P0-3：Logcat 查看器（`Logcat` Tab）
- **已实现能力**
  - 基于 `AdbSocketClient.watchShellLines` 直连 `logcat -v threadtime -T 200` 实时流。
  - 内置 6000 条定长环形缓冲（`LogcatRingBuffer` 防 OOM）与 120ms 节流批量刷新（高吞吐下保持桌面 60fps 流畅）。
  - 级别着色过滤（`V/D/I/W/E/F`）、关键字与正则（`.*`）过滤（输入未闭合正则安全降级不崩溃）。
  - **按包名自动追踪 PID**：支持一键锁定当前前台应用，并每 2.5s 自动轮询 `pidof` 跟随 App 重启后的新 PID。
  - 支持暂停/继续、自动滚底、点击单行复制、清空面板、清空设备日志缓存（`logcat -c`）与导出 `.log` 文件。
- **GUI 人工验收项**
  - [ ] 打开 Tab 即实时滚动日志，颜色层级清晰、高刷不卡顿。
  - [ ] 点击「一键锁定前台应用」，重启手机前台 App 后自动追上新 PID。
  - [ ] 测试正则搜索、暂停/继续与导出 `.log` 文件。

### P0-4：快捷命令（`快捷命令 / Shortcuts` Tab）
- **已实现能力**
  - **单次 RTT 开发者选项秒切矩阵**：布局边界（附带 `service call activity 1599295570` 即时重绘）、GPU 过度绘制、指针位置、显示触摸点、深色模式（自动/浅色/深色）、动画倍率（`0x / 0.5x / 1x / 2x / 5x`）、模拟后台杀进程（退后台 + `am kill` 保留任务栈验证状态恢复）。
  - **一键安全抓包代理**：自动嗅探本机局域网 IP（优先排除虚拟网卡）+ 工具端口预设（`Reqable 9000` / `Charles 8888` / `Proxyman 9090` / `Whistle 8899` / `mitmproxy 8080`），开启「退出自动清除」后在退出或更新重启时自动清除手机全局代理（`:0`）防断网。
  - **DeepLink 路由发射台**：安全单引号转义发送 `VIEW` Intent，持久化最近 8 条历史记录。
  - **自定义 ADB Shell 与片段库**：内置常用命令 + 持久化保存/删除个人自定义命令片段 + 终端输出面板（支持复制与清空）。
- **GUI 人工验收项**
  - [ ] 切换布局边界、深色模式、动画倍率，真机画面实时生效。
  - [ ] 应用并清除抓包代理，确认本机局域网 IP 识别正确。
  - [ ] 发送 DeepLink、运行自定义 Shell 命令并保存/删除个人片段。

---

## 三、质量与测试记录

| 检查项 | 命令 / 场景 | 结果 |
| :--- | :--- | :--- |
| 静态分析 | `dart analyze` | ✅ **0 issues** |
| 全量自动化测试 | `flutter test` | ✅ **61 / 61 全部通过** |
| 真机集成冒烟 | MI 9（`9defb867`，Android 14）4 大 P0 引擎实测 | ✅ **4 / 4 全部通过** |
| Windows 原地更新沙盒 | 正常热替换（保留 `portable_data/`）+ 损坏包自动回滚 | ✅ **2 / 2 全部通过** |
| Windows 真机升级实测 | 桌面 `v1.0.0-beta.1` 便携包走系统代理热更至线上 `v1.0.0-beta.2` | ✅ 实测闭环通过 |

---

## 四、关联提交记录（尚未推送至 `origin/master`）

| Commit | 摘要 |
| :--- | :--- |
| `85d60e6` | `feat(adb): support dynamic ADB server host/port, conflict fallback, and env propagation` |
| `441be36` | `feat(update): add install-free in-place app updater with SHA-256 verify and rollback` |
| `36fb875` | `feat(ui): integrate dynamic ADB endpoint and install-free auto-update in settings and workbench` |
| `30135ae` | `feat(network): auto-detect Windows and macOS system proxy for app and runtime updates` |
| `67355a1` | `fix(update): isolate archive extraction closure and use wscript hidden handoff on Windows` |
| `29e597e` | `feat(adb): implement ADB sync binary client, apps, logcat ring buffer, and shortcuts services` |
| `bfd5408` | `feat(state): persist snippets and DeepLinks, register P0 services, and auto-clear proxies on exit` |
| `82c5573` | `feat(workbench): add Apps, Files, Logcat, and Shortcuts tabs and replace placeholders` |
| `c5cb0d1` | `refactor(ui): simplify scrcpy source labels to clear directory locations and declutter status bar` |
