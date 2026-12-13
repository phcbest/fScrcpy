# fScrcpy 发版核对清单（Release Checklist）

每次发布新版本前，按以下顺序逐项确认，确保版本号、内嵌运行时、核心体验与多端安装包一致且无回归。

---

## 0. Git Tag 与版本号规范（SemVer）

`fScrcpy` 统一遵循语义化版本（Semantic Versioning）与单一真源原则：

- **版本号真源**：根目录 [`VERSION`](../VERSION)，格式为 `MAJOR.MINOR.PATCH[-prerelease]+BUILD`（例如 `1.0.0+1`、`1.0.0-beta.1+2`）。
- **Tag 与 `VERSION` 对应关系**：Git Tag 必须以小写 `v` 开头，且主体部分与 `VERSION`（去掉 `+BUILD`）保持一致。

| Tag 格式 | 示例 | 定位与适用阶段 | GitHub Actions 发布行为 |
| :--- | :--- | :--- | :--- |
| `vX.Y.Z` | `v1.0.0` | **正式稳定版（Stable）**：全量验收通过后发布 | 自动发布为 **Latest Release** |
| `vX.Y.Z-alpha.N` | `v1.0.0-alpha.1` | **内测版（Alpha）**：打包链路试跑或早期功能验证 | 自动勾选 **Pre-release**，不覆盖 Latest |
| `vX.Y.Z-beta.N` | `v1.0.0-beta.1` | **公测版（Beta）**：功能基本冻结，面向小范围真机实测 | 自动勾选 **Pre-release**，不覆盖 Latest |
| `vX.Y.Z-rc.N` | `v1.0.0-rc.1` | **发布候选版（RC）**：发版前最终回归，无阻塞问题即转正式版 | 自动勾选 **Pre-release**，不覆盖 Latest |

- **CI 判定规则**：只要推送的 Tag 名称包含 `-`（例如 `-alpha` / `-beta` / `-rc`），[`.github/workflows/release.yml`](../.github/workflows/release.yml) 会自动标记 `prerelease: true`；若只想测打包不发 Release，直接到 Actions 页面手动点 **Run workflow**（`workflow_dispatch`）下载 Artifacts 即可。
- **不可变纪律**：已公开发布的正式版 Tag 严禁删除重推；若发现问题，顺延递增预发布编号（如 `-beta.2`）或补丁版本号（如 `v1.0.1`），同时递增 `+BUILD`。

---

## 1. 版本号与文档同步

- [ ] 更新根目录 [`VERSION`](../VERSION) 文件（支持正式版如 `1.1.0+2` 或预发布版如 `1.0.0-beta.1+2`），一键更新并同步：
  ```powershell
  ./scripts/sync_version.ps1 -Set "1.0.0-beta.1+2"
  ```
- [ ] 确认 `pubspec.yaml` 与 `lib/core/app_version.dart` 已与 `VERSION` 一致：
  ```powershell
  ./scripts/sync_version.ps1 -Check
  ```
- [ ] 更新根目录 [`CHANGELOG.md`](../CHANGELOG.md)，在对应版本标题（如 `## [1.0.0] - YYYY-MM-DD`）下填写面向用户的版本亮点（CI 发版时会自动抽取并与安装包选型指引表、折叠提交记录拼装成 GitHub Release 正文）。
- [ ] 检查 [`third_party/scrcpy/runtime-lock.json`](../third_party/scrcpy/runtime-lock.json) 中锁定的 `scrcpy` 版本与四端 SHA-256 是否为目标版本；如有更新，先本地跑一次 `./scripts/fetch_scrcpy.ps1 -Force` 验证。
- [ ] 如有新增核心功能或快捷键变更，同步更新 `README.md` 与 `README_zh.md`。

---

## 2. 静态检查与自动化测试

- [ ] 运行静态分析确认零警告：
  ```powershell
  dart analyze
  ```
- [ ] 运行全部单元测试与 Widget 测试确认全绿：
  ```powershell
  flutter test
  ```
- [ ] 确认工作区无未提交的调试代码、临时文件或敏感配置（`git status` 干净）。

---

## 3. 核心功能冒烟测试（Windows / macOS）

### 启动与基础工作台
- [ ] **冷启动零白屏**：深色模式与浅色模式下双击启动，主窗口无白底闪烁、标题栏深浅色与界面一致。
- [ ] **中英文切换 & 主题配色**：设置中心实时切换语言与配色，侧边栏、托盘菜单与伴生工具栏提示同步生效。
- [ ] **系统托盘与关闭行为**：点击右上角关闭按钮可按设定最小化到托盘（不留任务栏）或彻底退出；托盘右键菜单恢复/退出正常。

### 设备连接与投屏体验
- [ ] **USB / 无线连接**：USB 插拔自动识别；同一设备多连接（USB + Wi-Fi IP + mDNS TLS）按树状折叠展示；离线设备可右键删除。
- [ ] **投屏窗口与右侧伴生工具栏**：
  - [ ] 投屏窗口显示自定义图标、自适应初始尺寸并记忆上次关闭位置与大小。
  - [ ] 主控制台切到后台或最小化到托盘后，右侧工具栏仍稳定贴合不消失；切换到其他全屏/遮挡窗口时自动避让。
  - [ ] 顶部贴边吸顶自动隐藏（QQ 风格滑出/收起）开关实时生效。
  - [ ] 快捷按钮（返回/主页/多任务/下拉通知栏/音量+-/旋转/息屏/置顶/截屏/录屏）与悬停中文/英文气泡提示均正常。
- [ ] **鼠标快捷键与首次引导**：首次投屏弹出快捷键引导弹窗；设置中心切换鼠标按键预设后，点击「应用并重启」保留窗口尺寸热重启生效。
- [ ] **多设备平铺与断线重连**：双机投屏时「一键并排平铺」无重叠对齐；开启断线重连后拔插 USB 20 秒内自动恢复。

### 截图、录屏与崩溃时光机
- [ ] **截图**：纯白快门闪光反馈正常，默认保存至 `Desktop/fScrcpy/`（带格式化时间戳），剪贴板直接 `Ctrl+V` 可粘贴。
- [ ] **无窗口录屏**：开始/停止无额外黑窗弹出，悬停录屏按钮实时显示计时，1~2 秒内即可秒停，生成 MP4 在 Windows 播放器/微信可正常播放，退出伴生工具栏有 HUD 提示。
- [ ] **崩溃时光机**：开启状态下触发前台 App 崩溃，自动在 `Desktop/fScrcpy/timemachine_.../` 生成 `report.md`、`activity_stack_dump.txt`、`logcat_crash.txt` 与 `screenshot.png`，主窗口 SnackBar 与投屏 HUD 均弹出提醒。

### 便携模式验证
- [ ] 在便携包目录（含 `portable.flag`）运行 `fscrcpy.exe`，修改设置后确认生成 `<exe同级>/portable_data/fscrcpy_config.json`，未写入 `%APPDATA%`。
- [ ] 在安装版目录（无 `portable.flag`）运行，确认配置正常读写 `%APPDATA%`，不触发 `Program Files` 权限错误。

---

## 4. 打标签与 GitHub Actions 发布验证

- [ ] 推送全部提交到 `origin/master`：
  ```powershell
  git push origin master
  ```
- [ ] 创建并推送与 `VERSION` 一致的 Release Tag（测试版用 `v1.0.0-beta.1` 自动标 Pre-release；正式版用 `v1.0.0`）：
  ```powershell
  git tag v1.0.0-beta.1
  git push origin v1.0.0-beta.1
  ```
- [ ] 在 GitHub Actions 确认 **Desktop Release Build** 流水线全绿通过：
  - [ ] `Build Windows (x64)`：`fScrcpy-v<ver>-windows-x64-portable.zip` + `fScrcpy-v<ver>-windows-x64-setup.exe`
  - [ ] `Build Windows (arm64)`：`fScrcpy-v<ver>-windows-arm64-portable.zip` + `fScrcpy-v<ver>-windows-arm64-setup.exe`（原生 WoA ARM64 应用）
  - [ ] `Build macOS (arm64)`：`fScrcpy-v<ver>-macos-arm64.dmg`
  - [ ] `Build macOS (x64)`：`fScrcpy-v<ver>-macos-x64.dmg`
  - [ ] `Build Linux (x64)`：`fScrcpy-v<ver>-linux-x64-portable.tar.gz` + `fScrcpy-v<ver>-linux-x64.deb`
  - [ ] `Publish GitHub Release`：自动附带 `SHA256SUMS.txt` 与 Release Notes
- [ ] 抽检下载 1 份 Windows 便携包与 1 份安装版，核对 SHA-256 并实机双击启动确认可用。
