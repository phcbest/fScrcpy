# fScrcpy 发版核对清单（Release Checklist）

每次发布新版本前，按以下顺序逐项确认，确保版本号、内嵌运行时、核心体验与多端安装包一致且无回归。

---

## 1. 版本号与文档同步

- [ ] 更新根目录 [`VERSION`](../VERSION) 文件（格式：`MAJOR.MINOR.PATCH+BUILD`，例如 `1.1.0+2`），或直接运行命令一步更新并同步：
  ```powershell
  ./scripts/sync_version.ps1 -Set "1.1.0+2"
  ```
- [ ] 确认 `pubspec.yaml` 与 `lib/core/app_version.dart` 已与 `VERSION` 一致：
  ```powershell
  ./scripts/sync_version.ps1 -Check
  ```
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
- [ ] 创建并推送与 `VERSION` 一致的 Release Tag（以 `v1.0.0` 为例）：
  ```powershell
  git tag v1.0.0
  git push origin v1.0.0
  ```
- [ ] 在 GitHub Actions 确认 **Desktop Release Build** 流水线绿灯通过：
  - [ ] `Build Windows (x64)`：`fScrcpy-v<ver>-windows-x64-portable.zip` + `fScrcpy-v<ver>-windows-x64-setup.exe`
  - [ ] `Build Windows (arm64)`：`fScrcpy-v<ver>-windows-arm64-portable.zip` + `fScrcpy-v<ver>-windows-arm64-setup.exe`
  - [ ] `Build macOS (arm64)`：`fScrcpy-v<ver>-macos-arm64.dmg`
  - [ ] `Build macOS (x64)`：`fScrcpy-v<ver>-macos-x64.dmg`
  - [ ] `Publish GitHub Release`：自动附带 `SHA256SUMS.txt` 与 Release Notes
- [ ] 抽检下载 1 份 Windows 便携包与 1 份安装版，核对 SHA-256 并实机双击启动确认可用。
