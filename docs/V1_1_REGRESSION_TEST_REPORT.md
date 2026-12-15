# fScrcpy v1.1 研发与测试增强功能回归测试报告

> **测试日期**：2026-12-15  
> **测试环境**：Windows 11 (`10.0.26100`) · Flutter `3.47.5`  
> **真机设备**：Xiaomi MI 9（`9defb867` · `cepheus` · Android 14 / API 34 · USB）  
> **回归结论**：✅ **通过**（`dart analyze` 0 error / 0 warning；全量自动化测试全部通过；MI 9 真机写入与还原闭环全通过）

---

## 一、本次交付的功能模块

| 编号 | 功能模块 | 核心实现文件 | 状态 |
| :---: | :--- | :--- | :---: |
| **F-1** | **开发者选项扩展：RTL 镜像布局即时切换** | [`device_shortcuts_service.dart`](../lib/core/adb/device_shortcuts_service.dart)<br>[`device_shortcuts_tab.dart`](../lib/features/tools/device_shortcuts_tab.dart) | ✅ 完成并真机验证 |
| **F-2** | **开发者选项扩展：应用运行时权限一键授/撤开关** | [`device_apps_service.dart`](../lib/core/adb/device_apps_service.dart)<br>[`device_apps_tab.dart`](../lib/features/apps/device_apps_tab.dart) | ✅ 完成并真机验证 |
| **F-3** | **「时光机」30 秒环形缓存录屏** | [`rolling_record_ring.dart`](../lib/core/scrcpy/rolling_record_ring.dart)<br>[`rolling_record_notifier.dart`](../lib/features/mirroring/rolling_record_notifier.dart)<br>[`mirror_config_panel.dart`](../lib/features/mirroring/mirror_config_panel.dart)<br>[`app.dart`](../lib/app/app.dart) | ✅ 完成并真机验证 |
| **前置联动** | **ADB 版本冲突探测对齐 AS & 测试文本/账号快捷输入库** | [`binary_manager.dart`](../lib/core/binary/binary_manager.dart)、[`device_shortcuts_service.dart`](../lib/core/adb/device_shortcuts_service.dart) | ✅ 一并回归通过 |

---

## 二、静态分析与全量自动化测试结果

### 2.1 静态分析 (`dart analyze`)

- **命令**：`dart analyze`
- **结果**：退出码 `0`（**0 error / 0 warning**；所有新增与改动文件 **0 issue**；仅存仓库历史 8 条 `info` 级代码风格提示）。

### 2.2 全量单元与组件测试 (`flutter test`)

- **命令**：`flutter test`
- **结果**：**90 / 90 全部通过**（0 失败，0 跳过）。

| 测试文件 | 覆盖范围 | 结果 |
| :--- | :--- | :---: |
| [`rolling_record_ring_test.dart`](../test/core/rolling_record_ring_test.dart) *(新增)* | 4 段 15s 切片轮转自动淘汰并删除过期磁盘文件、30s 时间窗口切片筛选、`ffmpeg` 合并单文件 `last_30s.mp4` 导出、无 `ffmpeg` 多片段 `clip_01.mp4`/`clip_02.mp4` 降级导出、`logcat_window.txt` 与 `clip_info.txt` 生成、销毁清理临时目录 | ✅ 2 / 2 |
| [`device_apps_service_test.dart`](../test/core/device_apps_service_test.dart) *(扩展)* | `dumpsys package` 运行时权限块解析（同时提取 `granted=true` 与 `granted=false`）、`SYSTEM_FIXED` 系统锁定标记识别、隔离非 runtime 区块 | ✅ 4 / 4 |
| [`device_shortcuts_service_test.dart`](../test/core/device_shortcuts_service_test.dart) *(扩展)* | 单次 RTT 开发者状态解析（含 `__RTL__` 镜像状态）、`shellSingleQuote` 转义、快捷文本/账密库持久化、`isDirectAsciiInputSafe` ASCII/Unicode/`%s` 判定 | ✅ 6 / 6 |
| [`scrcpy_and_runtime_test.dart`](../test/core/scrcpy_and_runtime_test.dart) | `scrcpy` 2.x/3.x 参数编译、全局高清配置与窗口边界解耦、v1 配置迁移、Android Studio ADB 协议号/发行号解析与 `jdk.table.xml` 路径探测、五态冲突分类 | ✅ 17 / 17 |
| 其他核心与组件测试（ADB 5037 协议、动态端口、`sync:` 二进制传输、APK 拖拽与图标解析、崩溃时光机解析、Logcat 环形缓冲、原地更新、系统代理、`widget_test`） | 全链路历史能力回归校验 | ✅ 61 / 61 |

---

## 三、MI 9（`9defb867` · Android 14）真机端到端实测记录

| 回归项 | 实测步骤与输出 | 判定 |
| :--- | :--- | :---: |
| **RTL 镜像布局真机写入、验屏与还原** | `setForceRtl(true)` → `dumpsys activity top` 确认前台页面配置从 `ldltr` 实时切为 **`ldrtl`** → `setForceRtl(false)` 确认恢复 **`ldltr`**，`cmd locale get-app-locales` 返回 `[]` 零残留（首次测试暴露仅 `SYSPROPS_TRANSACTION` 不触发布局重算，已通过零残留 `cmd locale` 脉冲刷新根治） | ✅ 通过 |
| **应用运行时权限 `pm grant` / `pm revoke` 真机实测** | 对 MI 9 已安装应用 `ai.hailuo.video` 的 `CAMERA` 运行时权限执行 `false → pm grant → true → pm revoke → false`，重读 `dumpsys package` 全链路状态一致 | ✅ 通过 |
| **30s 环形缓存真机真实 `scrcpy` MP4 录屏导出** | 直连 MI 9 用真实 `scrcpy` 录制 2 段 H.264 MP4 切片并执行 `RollingRecordRing.exportSnapshot`，逐文件校验二进制完整包含 `ftyp` 与 `moov` 原子（原生可播）且生成同步 `logcat_window.txt` 与 `clip_info.txt`，清理后临时目录完全删除 | ✅ 通过 |
| **AS SDK ADB 版本差异探测** | 识别当前 `fScrcpy` 内置 ADB `1.0.41 (37.0.4-17106620)` vs `AndroidStudio2026.2.1/options/jdk.table.xml` 中的 AS SDK ADB `1.0.41 (37.0.1-15733141)`，准确判定为 `revisionMismatch` | ✅ 通过 |

---

## 四、人工桌面 GUI 验收清单

- [ ] **RTL 镜像布局**：在「快捷命令」点击「RTL 镜像布局」，观察手机前台 App 实时左右镜像翻转及关闭复原。
- [ ] **运行时权限一键开关**：在「应用管理」打开任意三方 App 详情，切换单项运行时权限及「全部授予 / 全部撤销」，在系统应用信息页确认生效。
- [ ] **30s 时光机环形缓存录屏**：在「概览」快捷遥控栏点击「30s 回放缓存」，操作手机 20~35 秒后点击「保存近 30s」，确认导出的视频可播放且附带 `logcat_window.txt`，停止缓存或退出 `fScrcpy` 后无残留临时切片与僵尸 `scrcpy` 进程。

---

## 五、关键边界与设计说明

1. **RTL 镜像布局实时生效**：仅写 `settings put global debug.force_rtl` + `setprop debug.force_rtl` + `service call activity 1599295570` 在 Android 13/14+ 不会触发 `ActivityTaskManagerService` 重算 `Configuration`。`DeviceShortcutsService.setForceRtl` 会对当前前台应用执行一次零残留 `cmd locale set-app-locales` 脉冲刷新（自动保留原有 per-app locale 或恢复为空），确保画面立刻翻转且不污染语言设置。
2. **30s 环形录屏零依赖兜底与互斥保护**：本机存在 `ffmpeg` 时自动无损合并（`-c copy`）为单个 `last_30s.mp4`，未安装时自动保留按序编号的可播分段 `clip_01.mp4`/`clip_02.mp4`；启动手动正式录屏前会自动先停止环形缓存防止抢占编码器；应用退出时在 `_cleanupBeforeExit()` 中统一停止并删除临时缓存目录。
