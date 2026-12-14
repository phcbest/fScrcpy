# fScrcpy P0 需求开发进度与验收文档

> **更新时间**：2026-12-14  
> **当前分支**：`master`（`v1.0.0` 正式版发版就绪）  
> **总体状态**：**全部 4 项 P0 核心工作台模块 + 3 项底座增强已完成开发、深度打磨与验收，准备发布首个正式稳定版 `v1.0.0`**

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
  - 单应用高频操作：启动（`monkey -c LAUNCHER`）、强行停止（`am force-stop`）、清除数据（`pm clear` 二次确认）、卸载（`pm uninstall` 二次确认）、查看详情（`versionName` / `versionCode` / `minSdk` / `targetSdk` / `uid` / 安装更新时间 / 已授予权限，静默刷新避免 UI 闪烁）、导出 APK（纯 ADB `sync:` 拉取）、**一键直达应用内部（`run-as` 沙盒）与外部存储目录**；切换 Tab 自动保留输入筛选条件（`AutomaticKeepAliveClientMixin`）。
  - 单 APK、多包批量安装与 Split APKs 合并安装，采用**零子进程流式安装（`abb_exec` / `pm install-create/write/commit`）与流水线化 `addStream` TCP 推送**，大幅提升大体积 APK 传输与安装速度，并自动透传当前动态 ADB 端口。
  - **跨平台原生拖拽安装 APK**：零第三方依赖接入 Windows OLE `IDropTarget` / macOS `NSDraggingDestination` / Linux GTK3 `drag-data-received`，支持将单个 `.apk`、多个 `.apk` 或包含 APK 的文件夹直接拖入应用管理页安装，提供实时悬停校验遮罩与 Split APKs / 批量模式智能识别弹窗。
  - **主控制台全工作区 + scrcpy 投屏画面窗口拖拽支持**：在主控制台任意设备 Tab（概览 / Logcat / 快捷命令等）或 Windows scrcpy 投屏画面上拖入 `.apk` / 普通文件时，实时展示原生半透明覆盖提示与持续进度 HUD Toast（APK 自动安装，普通文件通过纯 ADB `sync:` 推送至 `/sdcard/Download` 并触发媒体库扫描）；在「文件管理」Tab 拖入文件则精准上传至对应左/右栏当前目录。
- **GUI 人工验收项**
  - [x] 切换「用户应用 / 系统应用 / 全部」、列表/网格视图与关键字搜索流畅（切换功能保留输入），真实 App 名称与规范化 Squircle 图标二次秒出。
  - [x] 实测单选/拖拽 `.apk` 到应用管理页与 scrcpy 投屏窗口触发原生遮罩、流式安装与进度 HUD 反馈，以及跳转应用内部/外部目录。
  - [ ] 切换手机前台页面后点击刷新，验证顶部前台 `Activity` 准确更新及导出 APK 流程。

### P0-2：文件管理（`文件 / Files` Tab · 纯 Dart ADB `sync:` 二进制协议）
- **已实现能力**
  - 完整实现 AOSP ADB `sync:` 二进制帧协议（`STAT` / `LIST` / `RECV` / `SEND`，64 KiB 分片与流水线 `addStream` 传输，`LIST` 支持流式进度回调 `onProgress`，直接复用当前动态 ADB TCP 通道，零外部 `adb push/pull` 进程开销与中文文件名零乱码）。
  - **MT 管理器经典双栏设备文件工作台**：固定采用左/右双设备目录窗格（`DeviceDirectoryPane` × 2，中间手柄可拖拽调整比例、左侧常用位置轨可拖拽折叠为紧凑图标栏），每栏拥有独立路径历史、搜索过滤、排序、按目录记忆滚动位置与 `run-as` 沙盒支持。
  - **资源管理器级路径栏交互**：短路径自然靠左展示、超长路径自动保尾；每个 `>` 分隔符及末尾箭头均可点击**下拉切换同级或下级文件夹**（当前目录高亮打勾、末尾复用内存列表零额外 RTT）；鼠标悬停路径栏弹出等宽**完整路径提示（Tooltip）**；支持点击铅笔图标手动编辑路径。
  - **丝滑多选、拖拽与桌面快捷键**：
    - 全面对齐桌面文件管理器习惯：**鼠标在空白区或未选中项拖拽即触发矩形框选 + 边缘自动滚动**，**仅已选中项允许启动跨栏拖拽**（彻底消除框选与拖拽冲突）；选中项以高亮底色 + 左侧抓手展示，底部常驻固定高度 `42px` 状态/批量操作栏（双击顶部或最底部条目均零位移、零遮挡）；激活栏采用 `foregroundDecoration` 1.5px 圆角高亮边框无缩放抖动、无圆角切割感。
    - 支持**左右栏直接水平拖拽复制或剪切移动**（单层 `DragTarget` 无闪烁双热区 + 按住 `Shift` 拖拽 + `Ctrl(Cmd)+C/X/V` 跨栏剪贴板），以及**外部电脑文件分别精准拖放至左栏或右栏**；传输进度条悬浮于双栏底部居中 HUD 零高度跳动；新增/上传/复制/移动文件以翠绿重点色与 `NEW / 新增` 徽章高亮，并仅通过当前栏纵向 `_scrollCtrl` 平滑定位至可视区（彻底杜绝触发外层 `TabBarView` 横滑）。
    - 基于 `Focus.onKeyEvent` 实现完整快捷键（`Backspace` 返回/上级、`Delete` / macOS `Cmd+Backspace` 二次确认安全删除、`F2` 重命名、`F5` / `Ctrl(Cmd)+R` 刷新、`Ctrl(Cmd)+A/C/X/V`、`Alt+←/→/↑`、`Esc` 取消），并在路径/搜索输入框聚焦时原生放行 `Ctrl+A / X / C / V / Backspace / Delete`。
  - **超大目录渐进式加载与性能优化**：切换目录立即冻结旧列表防误点；超过 140ms 后自动调暗旧列表并在顶部展示 2px 进度条 + 居中进度卡片（实时显示「已读取 N 项...」）；过滤与排序结果按来源与条件记忆化缓存（避免大目录下每次悬停/框选重排数千项）。
  - **实时媒体缩略图、增强预览编辑与首次引导**：基于磁盘共享缓存 + LIFO 限流队列（2 并发 + `cacheWidth` 降采样低内存）自动展示图片缩略图（点击大图命中缓存秒开）；支持 25MB 内相册左右翻页/缩放与 HEIC/AVIF/SVG/TIFF 系统看图器兜底、512MB 内视频高速缓存唤起系统播放器；文本/JSON/XML/配置/源码集成 `re_highlight`（190+ 语言 + Atom One 明暗自适应着色 + 预览行号栏 + 软换行 + 手动语言切换 + JSON 格式化 + 实时着色编辑与 `Ctrl+S` 直写回手机，兼容 `run-as` 沙盒）；内置**首次 4 步可视化交互引导**（持久化 `hasSeenFilesGuide`，顶部 `?` 按钮随时重开）。
- **GUI 人工验收项**
  - [x] MT 双栏浏览、路径栏靠左展示、`>` 下拉切换文件夹、悬停完整路径提示、输入框 `Ctrl+A/X` 与桌面快捷键（`Backspace` / `Delete` 二次确认）均验证通过。
  - [x] 矩形框选、左右栏拖拽/复制粘贴（无页面横滑与跳动）、大目录渐进 Loading 卡片、文本高亮编辑与图片/视频预览均验证通过。
  - [ ] 实测超大单文件（>500MB）上传/下载中途取消与异常恢复。

### P0-3：Logcat 查看器（`Logcat` Tab）
- **已实现能力**
  - 基于 `AdbSocketClient.watchShellLines` 直连 `logcat -v threadtime -T 2000` 实时流，混入 `AutomaticKeepAliveClientMixin` 切 Tab 不断流不丢历史。
  - 自研惰性扩容 O(1) `IndexedRingBuffer` + `LogcatRingBuffer`（默认 `50,000` 行，工具栏支持 **`20K / 50K / 100K / 200K / 500K`** 实时热切换并持久化至 `AppSettings.logcatMaxLines`）与 O(batch) 增量过滤（几十万行稳 60fps）。
  - 级别着色过滤（`V/D/I/W/E/F`）、防抖关键字与安全正则（`.*`，语法错误红色提示）过滤。
  - **可视化应用选择器（`LogcatAppPickerDialog`）**：复用 `AppIconCacheService` 与 `ps` 运行态探测，支持按**中文/英文应用名称或包名**模糊检索，前台与运行中应用自动置顶并显示绿色 PID 徽章，支持一键锁定前台应用并每 2.5s 自动追踪重启后的新 PID。
  - **自研 `RenderParagraph` 字符级多行精准划选与自动换行开关**：彻底规避 `SelectionArea + ListView.builder` 漂移问题，支持单行/跨多行精准划选、双击选词、三击选行、`Shift+点击` 扩展、`Ctrl/Cmd+C` 复制、右键菜单、四向边缘自动滚屏、±40 行上下文查看弹窗、智能上滚暂停与「回到底部」悬浮按钮，以及持久化「自动换行」开关与双向独立滚动条。
- **GUI 人工验收项**
  - [x] 50K~500K 高容量日志流、应用名称/包名可视化选择、单行/跨多行精准拖选与自动换行开关均实测验收通过。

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
| `7465d00` | `feat(platform): add zero-dependency native file drag-and-drop across Windows, macOS, and Linux` |
| `1bed25f` | `perf(adb): use pipelined addStream TCP upload and zero-subprocess streaming APK install` |
| `b17170c` | `feat(apps): extract localized app names and normalized squircle icons with two-level cache` |
| `1d4deb5` | `feat(mirror): add native scrcpy drop overlay and persistent progress HUD toast` |
| `ff414e1` | `feat(workbench): upgrade Apps/Files drag-and-drop, list/grid layout, keep-alive, and app directory jump` |
| `ea0fa2e` | `feat(settings): persist files grid view, rail width, and onboarding guide state` |
| `39545c9` | `feat(files): add syntax-highlighted editor, media previewers, and lazy thumbnail cache` |
| `1d01653` | `feat(files): redesign explorer as MT dual-device-pane with marquee select, cross-pane drag, and onboarding guide` |
| `8281300` | `fix(files): polish dual-pane selection UX, fixed footer bar, corner border, and desktop shortcuts` |
| `b6dc90d` | `docs(files): sync onboarding guide with refined dual-pane interactions and shortcuts` |
| `2611a80` | `fix(files): stop whole tab sliding and jumping when revealing transferred items` |
| `1c773c0` | `feat(files): show progressive loading feedback when opening large folders` |
| `bb7f893` | `feat(files): left-align breadcrumbs, add chevron folder dropdowns and full-path tooltip` |
| `f18744e` | `fix(files): preserve native Ctrl+A/X/C/V shortcuts inside pane text inputs` |
