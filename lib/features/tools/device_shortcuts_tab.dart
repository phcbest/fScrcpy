import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_localizations.dart';
import '../../app/app_typography.dart';
import '../../app/providers.dart';
import '../../core/adb/device_shortcuts_service.dart';
import '../../core/adb/models/adb_device.dart';
import '../../core/storage/app_settings_store.dart';

/// High-frequency Android developer workbench tab:
/// - Developer Options quick toggle matrix (Layout bounds, Overdraw, Animation, Night mode)
/// - Safe HTTP capture proxy with host LAN IP auto-detection & exit auto-cleanup
/// - DeepLink / VIEW Intent launcher with history
/// - Custom ADB shell runner & persisted command snippets
class DeviceShortcutsTab extends ConsumerStatefulWidget {
  const DeviceShortcutsTab({
    super.key,
    required this.device,
  });

  final ManagedDevice device;

  @override
  ConsumerState<DeviceShortcutsTab> createState() => _DeviceShortcutsTabState();
}

class _DeviceShortcutsTabState extends ConsumerState<DeviceShortcutsTab>
    with AutomaticKeepAliveClientMixin {
  final TextEditingController _proxyHostCtrl = TextEditingController();
  final TextEditingController _proxyPortCtrl =
      TextEditingController(text: '9000');
  final TextEditingController _quickTextCtrl = TextEditingController();
  final TextEditingController _deepLinkCtrl = TextEditingController();
  final TextEditingController _shellCtrl = TextEditingController();

  DeviceDeveloperState _devState = const DeviceDeveloperState();
  List<String> _hostIps = const <String>[];
  bool _loadingState = false;
  bool _runningShell = false;
  bool _runningProxy = false;
  bool _runningDeepLink = false;
  bool _sendingQuickText = false;
  bool _quickTextAppendEnter = false;
  bool _runningIdeAction = false;
  QuickTextCategory? _quickTextFilter;
  final Set<String> _revealedSecretIds = <String>{};
  String _consoleOutput = '';
  String? _lastError;

  @override
  bool get wantKeepAlive => true;

  static const List<({String zhName, String enName, String cmd})>
      _builtInSnippets = [
    (
      zhName: '前台 Activity',
      enName: 'Top Activity',
      cmd: 'dumpsys activity activities | grep -E "topResumedActivity|mResumedActivity" | head -n 3',
    ),
    (
      zhName: '屏幕分辨率 / DPI',
      enName: 'Display & DPI',
      cmd: 'wm size && wm density',
    ),
    (
      zhName: 'WLAN IP',
      enName: 'WLAN IP',
      cmd: 'ip -f inet addr show wlan0 | grep inet',
    ),
    (
      zhName: '电池状态',
      enName: 'Battery Info',
      cmd: 'dumpsys battery',
    ),
  ];

  @override
  void initState() {
    super.initState();
    unawaited(_loadInitial());
  }

  @override
  void didUpdateWidget(covariant DeviceShortcutsTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.device.serial != widget.device.serial) {
      unawaited(_refreshDeveloperState());
    }
  }

  @override
  void dispose() {
    _proxyHostCtrl.dispose();
    _proxyPortCtrl.dispose();
    _quickTextCtrl.dispose();
    _deepLinkCtrl.dispose();
    _shellCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadInitial() async {
    final ips = await DeviceShortcutsService.detectHostLanIps();
    if (!mounted) return;
    setState(() {
      _hostIps = ips;
      if (_proxyHostCtrl.text.trim().isEmpty && ips.isNotEmpty) {
        _proxyHostCtrl.text = ips.first;
      }
    });
    await _refreshDeveloperState();
  }

  Future<void> _refreshDeveloperState() async {
    if (!widget.device.state.isReady) return;
    setState(() {
      _loadingState = true;
      _lastError = null;
    });
    try {
      final state = await ref
          .read(deviceShortcutsServiceProvider)
          .inspectDeveloperState(widget.device.serial);
      if (!mounted) return;
      setState(() {
        _devState = state;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _lastError = e.toString();
      });
    } finally {
      if (mounted) setState(() => _loadingState = false);
    }
  }

  Future<void> _runToggle(
    Future<void> Function() action, {
    required DeviceDeveloperState optimistic,
  }) async {
    final previous = _devState;
    setState(() {
      _devState = optimistic;
      _lastError = null;
    });
    try {
      await action();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _devState = previous;
        _lastError = e.toString();
      });
      _showSnack(e.toString());
    }
  }

  Future<void> _applyProxy() async {
    final s = AppStrings.of(context);
    final host = _proxyHostCtrl.text.trim();
    final port = int.tryParse(_proxyPortCtrl.text.trim());
    if (host.isEmpty || port == null || port < 1 || port > 65535) {
      _showSnack(
        s.isEn
            ? 'Please enter a valid proxy host and port (1-65535).'
            : '请输入有效的代理主机 IP 和端口（1 ~ 65535）。',
      );
      return;
    }
    final endpoint = '$host:$port';
    setState(() => _runningProxy = true);
    try {
      await ref
          .read(deviceShortcutsServiceProvider)
          .setHttpProxy(widget.device.serial, endpoint);
      if (!mounted) return;
      setState(() {
        _devState = _devState.copyWith(httpProxy: endpoint);
      });
      _showSnack(
        s.isEn
            ? 'HTTP proxy applied: $endpoint'
            : '已为设备设置抓包代理：$endpoint',
      );
    } catch (e) {
      if (!mounted) return;
      _showSnack(e.toString());
    } finally {
      if (mounted) setState(() => _runningProxy = false);
    }
  }

  Future<void> _clearProxy() async {
    final s = AppStrings.of(context);
    setState(() => _runningProxy = true);
    try {
      await ref
          .read(deviceShortcutsServiceProvider)
          .clearHttpProxy(widget.device.serial);
      if (!mounted) return;
      setState(() {
        _devState = _devState.copyWith(clearHttpProxy: true);
      });
      _showSnack(
        s.isEn ? 'HTTP proxy cleared (direct connection)' : '已清除设备抓包代理，恢复直连',
      );
    } catch (e) {
      if (!mounted) return;
      _showSnack(e.toString());
    } finally {
      if (mounted) setState(() => _runningProxy = false);
    }
  }

  Future<void> _launchDeepLink([String? overrideUri]) async {
    final s = AppStrings.of(context);
    final uri = (overrideUri ?? _deepLinkCtrl.text).trim();
    if (uri.isEmpty) return;
    if (overrideUri != null) {
      _deepLinkCtrl.text = uri;
    }
    setState(() => _runningDeepLink = true);
    try {
      final out = await ref
          .read(deviceShortcutsServiceProvider)
          .launchDeepLink(widget.device.serial, uri);
      await ref.read(appSettingsProvider.notifier).recordRecentDeepLink(uri);
      if (!mounted) return;
      setState(() {
        _consoleOutput = '\$ am start -a VIEW -d $uri\n${out.trim()}';
      });
      _showSnack(s.isEn ? 'DeepLink dispatched' : '已向设备发送 DeepLink');
    } catch (e) {
      if (!mounted) return;
      _showSnack(e.toString());
    } finally {
      if (mounted) setState(() => _runningDeepLink = false);
    }
  }

  Future<void> _runShell([String? overrideCmd]) async {
    final cmd = (overrideCmd ?? _shellCtrl.text).trim();
    if (cmd.isEmpty) return;
    if (overrideCmd != null) {
      _shellCtrl.text = cmd;
    }
    setState(() => _runningShell = true);
    try {
      final out = await ref
          .read(deviceShortcutsServiceProvider)
          .runShellCommand(widget.device.serial, cmd);
      if (!mounted) return;
      setState(() {
        final body = out.trim().isEmpty ? '(no output)' : out.trimRight();
        _consoleOutput = '\$ adb shell $cmd\n$body';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _consoleOutput = '\$ adb shell $cmd\n[ERROR] $e';
      });
    } finally {
      if (mounted) setState(() => _runningShell = false);
    }
  }

  Future<void> _simulateProcessDeath() async {
    final s = AppStrings.of(context);
    final pkg = _devState.foregroundPackage;
    if (pkg == null || pkg.isEmpty) {
      _showSnack(
        s.isEn
            ? 'No foreground package detected. Refresh first.'
            : '未检测到前台包名，请先点击刷新。',
      );
      return;
    }
    try {
      final out = await ref
          .read(deviceShortcutsServiceProvider)
          .simulateBackgroundProcessDeath(widget.device.serial, pkg);
      if (!mounted) return;
      setState(() {
        _consoleOutput =
            '\$ input keyevent HOME && am kill $pkg\n${out.trim().isEmpty ? "Process killed (task preserved). Re-open from Recents to test state restore." : out.trim()}';
      });
      _showSnack(
        s.isEn
            ? 'Sent $pkg to background & killed process. Reopen from Recents to test restore.'
            : '已将 $pkg 退至后台并模拟系统回收，切回多任务即可验证状态恢复。',
      );
    } catch (e) {
      if (!mounted) return;
      _showSnack(e.toString());
    }
  }

  Future<void> _promptSaveSnippet() async {
    final result = await showDialog<({String name, String command})>(
      context: context,
      builder: (_) => _ShellSnippetDialog(
        initialCommand: _shellCtrl.text.trim(),
      ),
    );
    if (result != null &&
        result.name.isNotEmpty &&
        result.command.isNotEmpty) {
      await ref.read(appSettingsProvider.notifier).saveShellSnippet(
            ShellSnippet(
              id: 'snip_${DateTime.now().millisecondsSinceEpoch}',
              name: result.name,
              command: result.command,
            ),
          );
    }
  }

  bool _hasActiveMirrorForDevice() {
    return ref
            .read(mirrorSessionsProvider.notifier)
            .activeSessionForSerial(widget.device.serial) !=
        null;
  }

  Future<void> _sendQuickText(
    String text, {
    bool appendEnter = false,
    String? label,
  }) async {
    if (text.isEmpty || _sendingQuickText) return;
    final s = AppStrings.of(context);
    setState(() => _sendingQuickText = true);
    try {
      final result = await ref
          .read(deviceShortcutsServiceProvider)
          .sendTextToDevice(
            widget.device.serial,
            text,
            appendEnter: appendEnter,
            hasActiveMirror: _hasActiveMirrorForDevice(),
            writeHostClipboard: (v) => Clipboard.setData(ClipboardData(text: v)),
          );
      if (!mounted) return;
      final tag = label == null ? '' : '「$label」';
      final msg = switch (result.method) {
        TextInjectionMethod.adbInputText => s.isEn
            ? 'Sent $tag via direct ADB input'
            : '已直接输入$tag到手机焦点输入框',
        TextInjectionMethod.adbClipboardPaste => s.isEn
            ? 'Pasted $tag via Android clipboard'
            : '已通过设备剪贴板粘贴$tag',
        TextInjectionMethod.mirrorClipboardPaste => s.isEn
            ? 'Synced via active mirroring & pasted $tag'
            : '已通过投屏剪贴板同步并粘贴$tag',
        TextInjectionMethod.hostClipboardOnly => s.isEn
            ? 'Copied $tag to PC clipboard (Unicode needs active mirroring to auto-paste; start mirroring or press Ctrl+V in mirror window)'
            : '已复制$tag到电脑剪贴板（中文/特殊字符需开启投屏才能自动同步粘贴，开启投屏后点击即可一键直贴）',
      };
      _showSnack(msg);
    } catch (e) {
      if (!mounted) return;
      _showSnack(e.toString());
    } finally {
      if (mounted) setState(() => _sendingQuickText = false);
    }
  }

  Future<void> _sendAccountPair(QuickTextSnippet snippet) async {
    if (!snippet.hasSecondaryValue || _sendingQuickText) return;
    final s = AppStrings.of(context);
    setState(() => _sendingQuickText = true);
    try {
      final result = await ref
          .read(deviceShortcutsServiceProvider)
          .sendAccountCredentials(
            widget.device.serial,
            username: snippet.value,
            password: snippet.secondaryValue!,
            submitAfter: snippet.appendEnter,
            hasActiveMirror: _hasActiveMirrorForDevice(),
            writeHostClipboard: (v) => Clipboard.setData(ClipboardData(text: v)),
          );
      if (!mounted) return;
      if (result.pastedDirectly) {
        _showSnack(
          s.isEn
              ? 'Filled credentials "${snippet.name}" (Account -> Tab -> Password)'
              : '已一键填充账密「${snippet.name}」（账号 → Tab → 密码）',
        );
      } else {
        _showSnack(
          s.isEn
              ? 'Copied to PC clipboard. Start mirroring to auto-paste Unicode credentials.'
              : '已复制到电脑剪贴板，含中文内容请先开启投屏后再一键填充。',
        );
      }
    } catch (e) {
      if (!mounted) return;
      _showSnack(e.toString());
    } finally {
      if (mounted) setState(() => _sendingQuickText = false);
    }
  }

  Future<void> _clearFocusedDeviceInput() async {
    if (_sendingQuickText) return;
    final s = AppStrings.of(context);
    setState(() => _sendingQuickText = true);
    try {
      await ref
          .read(deviceShortcutsServiceProvider)
          .clearFocusedInput(widget.device.serial);
      if (!mounted) return;
      _showSnack(
        s.isEn ? 'Sent select-all & delete to focused input' : '已发送全选清空指令到当前输入框',
      );
    } catch (e) {
      if (!mounted) return;
      _showSnack(e.toString());
    } finally {
      if (mounted) setState(() => _sendingQuickText = false);
    }
  }

  Future<void> _openQuickTextDialog({
    QuickTextSnippet? editing,
    String? initialValue,
  }) async {
    final snippet = await showDialog<QuickTextSnippet>(
      context: context,
      builder: (_) => _QuickTextEditorDialog(
        editing: editing,
        initialValue: initialValue,
        categoryLabelBuilder: _quickTextCategoryLabel,
      ),
    );
    if (snippet != null) {
      await ref
          .read(appSettingsProvider.notifier)
          .saveQuickTextSnippet(snippet);
    }
  }

  String _quickTextCategoryLabel(AppStrings s, QuickTextCategory cat) {
    return switch (cat) {
      QuickTextCategory.account => s.isEn ? 'Account' : '测试账号',
      QuickTextCategory.text => s.isEn ? 'Text' : '常用文本',
      QuickTextCategory.code => s.isEn ? 'Code / Token' : '验证码 / Token',
      QuickTextCategory.url => s.isEn ? 'URL' : '测试链接',
    };
  }

  IconData _quickTextCategoryIcon(QuickTextCategory cat) {
    return switch (cat) {
      QuickTextCategory.account => Icons.badge_outlined,
      QuickTextCategory.text => Icons.notes_rounded,
      QuickTextCategory.code => Icons.pin_outlined,
      QuickTextCategory.url => Icons.link_rounded,
    };
  }

  String _maskPreview(String raw) {
    if (raw.length <= 4) return '••••';
    return '${raw.substring(0, 2)}••••${raw.substring(raw.length - 2)}';
  }

  Future<void> _jumpForegroundInIde() async {
    final activity = _devState.foregroundActivity;
    if (activity == null || _runningIdeAction) return;
    final s = AppStrings.of(context);
    setState(() => _runningIdeAction = true);
    try {
      final res = await ref
          .read(companionBridgeProvider.notifier)
          .openSymbolInIde(
            className: activity,
            packageName: _devState.foregroundPackage,
          );
      if (!mounted) return;
      _showSnack(
        res.ok
            ? (s.isEn
                ? 'Opened in Android Studio${res.projectName != null ? " (${res.projectName})" : ""}'
                : '已在 Android Studio 打开源码${res.projectName != null ? "（${res.projectName}）" : ""}')
            : (res.message ?? (s.isEn ? 'Failed to open in IDE' : '跳源码失败')),
      );
    } finally {
      if (mounted) setState(() => _runningIdeAction = false);
    }
  }

  Future<void> _attachDebuggerInIde() async {
    final pkg = _devState.foregroundPackage;
    if (pkg == null || pkg.isEmpty || _runningIdeAction) return;
    final s = AppStrings.of(context);
    setState(() => _runningIdeAction = true);
    try {
      final res = await ref
          .read(companionBridgeProvider.notifier)
          .attachDebuggerInIde(
            serial: widget.device.serial,
            packageName: pkg,
          );
      if (!mounted) return;
      _showSnack(
        res.ok
            ? (s.isEn
                ? 'Attached Android Studio debugger to $pkg'
                : '已触发 Android Studio 附加调试器到 $pkg')
            : (res.message ??
                (s.isEn ? 'Attach Debugger failed' : '附加调试器失败')),
      );
    } finally {
      if (mounted) setState(() => _runningIdeAction = false);
    }
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), duration: const Duration(seconds: 3)),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final s = AppStrings.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final settings = ref.watch(appSettingsProvider).value ?? const AppSettings();
    final ideBridge = ref.watch(companionBridgeProvider);
    final ready = widget.device.state.isReady;
    final hasActiveMirror = ref
            .watch(mirrorSessionsProvider)
            .values
            .any((r) => r.isActive && r.deviceSerial == widget.device.serial);

    if (!ready) {
      return Center(
        child: Text(
          s.isEn
              ? 'Device is not ready (${widget.device.state.label}).'
              : '设备当前未就绪（${widget.device.state.label}），连接恢复后可使用快捷工具。',
          style: TextStyle(color: colorScheme.onSurfaceVariant),
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top foreground component & refresh bar
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: colorScheme.outlineVariant),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.layers_outlined,
                        size: 16,
                        color: colorScheme.primary,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        s.isEn ? 'Foreground: ' : '当前前台：',
                        style: TextStyle(
                          fontSize: 12,
                          color: colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Expanded(
                        child: Text(
                          _devState.foregroundActivity ??
                              _devState.foregroundPackage ??
                              (s.isEn ? 'Unknown' : '未探测'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.mono(context, fontSize: 12),
                        ),
                      ),
                      if (_devState.foregroundActivity != null) ...[
                        if (ideBridge.isIdeConnected) ...[
                          Tooltip(
                            message: s.isEn
                                ? 'Open foreground Activity via Android Studio PSI index'
                                : '通过 Android Studio 插件 PSI 索引精准跳转当前页面源码',
                            child: TextButton.icon(
                              style: TextButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 4,
                                ),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                textStyle: const TextStyle(fontSize: 11.5),
                              ),
                              onPressed:
                                  _runningIdeAction ? null : _jumpForegroundInIde,
                              icon: const Icon(Icons.code_rounded, size: 15),
                              label: Text(s.isEn ? 'Open in AS' : '跳源码'),
                            ),
                          ),
                          if (_devState.foregroundPackage != null)
                            Tooltip(
                              message: s.isEn
                                  ? 'Attach Android Studio debugger to ${_devState.foregroundPackage}'
                                  : '一键让 Android Studio 附加调试器到 ${_devState.foregroundPackage}',
                              child: TextButton.icon(
                                style: TextButton.styleFrom(
                                  visualDensity: VisualDensity.compact,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 4,
                                  ),
                                  minimumSize: Size.zero,
                                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                  textStyle: const TextStyle(fontSize: 11.5),
                                ),
                                onPressed: _runningIdeAction
                                    ? null
                                    : _attachDebuggerInIde,
                                icon: const Icon(
                                  Icons.bug_report_outlined,
                                  size: 15,
                                ),
                                label: Text(s.isEn ? 'Attach' : '附加调试'),
                              ),
                            ),
                        ],
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                            minWidth: 28,
                            minHeight: 28,
                          ),
                          tooltip: s.isEn ? 'Copy Activity' : '复制 Activity',
                          icon: const Icon(Icons.copy_rounded, size: 15),
                          onPressed: () {
                            Clipboard.setData(
                              ClipboardData(text: _devState.foregroundActivity!),
                            );
                            _showSnack(
                              s.isEn ? 'Copied to clipboard' : '已复制到剪贴板',
                            );
                          },
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              OutlinedButton.icon(
                onPressed: _loadingState ? null : _refreshDeveloperState,
                icon: _loadingState
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh_rounded, size: 16),
                label: Text(s.isEn ? 'Refresh' : '刷新状态'),
              ),
            ],
          ),
          if (_lastError != null) ...[
            const SizedBox(height: 8),
            Text(
              _lastError!,
              style: TextStyle(fontSize: 12, color: colorScheme.error),
            ),
          ],
          const SizedBox(height: 16),

          // Card 1: Developer Options Quick Toggles Matrix
          _ShortcutCard(
            icon: Icons.developer_mode_rounded,
            title: s.isEn ? 'Developer Options Quick Matrix' : '开发者选项秒切矩阵',
            subtitle: s.isEn
                ? 'One-click UI debugging & lifecycle testing over ADB 5037.'
                : '高频 UI 调试与生命周期压测开关，直连 ADB 实时生效。',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilterChip(
                      avatar: const Icon(Icons.grid_on_rounded, size: 15),
                      label: Text(s.isEn ? 'Layout Bounds' : '布局边界'),
                      selected: _devState.layoutBounds,
                      onSelected: (v) => _runToggle(
                        () => ref
                            .read(deviceShortcutsServiceProvider)
                            .setLayoutBounds(widget.device.serial, v),
                        optimistic: _devState.copyWith(layoutBounds: v),
                      ),
                    ),
                    FilterChip(
                      avatar: const Icon(Icons.gradient_rounded, size: 15),
                      label: Text(s.isEn ? 'GPU Overdraw' : 'GPU 过度绘制'),
                      selected: _devState.gpuOverdraw,
                      onSelected: (v) => _runToggle(
                        () => ref
                            .read(deviceShortcutsServiceProvider)
                            .setGpuOverdraw(widget.device.serial, v),
                        optimistic: _devState.copyWith(gpuOverdraw: v),
                      ),
                    ),
                    FilterChip(
                      avatar: const Icon(Icons.my_location_rounded, size: 15),
                      label: Text(s.isEn ? 'Pointer Location' : '指针位置'),
                      selected: _devState.pointerLocation,
                      onSelected: (v) => _runToggle(
                        () => ref
                            .read(deviceShortcutsServiceProvider)
                            .setPointerLocation(widget.device.serial, v),
                        optimistic: _devState.copyWith(pointerLocation: v),
                      ),
                    ),
                    FilterChip(
                      avatar: const Icon(Icons.touch_app_rounded, size: 15),
                      label: Text(s.isEn ? 'Show Touches' : '显示触摸点'),
                      selected: _devState.showTouches,
                      onSelected: (v) => _runToggle(
                        () => ref
                            .read(deviceShortcutsServiceProvider)
                            .setShowTouches(widget.device.serial, v),
                        optimistic: _devState.copyWith(showTouches: v),
                      ),
                    ),
                    FilterChip(
                      avatar: const Icon(
                        Icons.format_textdirection_r_to_l_rounded,
                        size: 15,
                      ),
                      label: Text(s.isEn ? 'Force RTL Layout' : 'RTL 镜像布局'),
                      selected: _devState.forceRtl,
                      onSelected: (v) => _runToggle(
                        () => ref
                            .read(deviceShortcutsServiceProvider)
                            .setForceRtl(
                              widget.device.serial,
                              v,
                              foregroundPackage: _devState.foregroundPackage,
                            ),
                        optimistic: _devState.copyWith(forceRtl: v),
                      ),
                    ),
                    ActionChip(
                      avatar: const Icon(
                        Icons.restart_alt_rounded,
                        size: 15,
                      ),
                      label: Text(
                        s.isEn
                            ? 'Kill Foreground (State Restore Test)'
                            : '模拟后台杀进程（测状态恢复）',
                      ),
                      onPressed: _simulateProcessDeath,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 16,
                  runSpacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          s.isEn ? 'Dark Mode:' : '深色模式：',
                          style: TextStyle(
                            fontSize: 12,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(width: 8),
                        SegmentedButton<String>(
                          style: const ButtonStyle(
                            visualDensity: VisualDensity.compact,
                          ),
                          segments: [
                            ButtonSegment(
                              value: 'auto',
                              label: Text(s.isEn ? 'Auto' : '自动'),
                            ),
                            ButtonSegment(
                              value: 'no',
                              label: Text(s.isEn ? 'Light' : '浅色'),
                            ),
                            ButtonSegment(
                              value: 'yes',
                              label: Text(s.isEn ? 'Dark' : '深色'),
                            ),
                          ],
                          selected: <String>{_devState.nightMode},
                          onSelectionChanged: (sel) {
                            if (sel.isEmpty) return;
                            final m = sel.first;
                            _runToggle(
                              () => ref
                                  .read(deviceShortcutsServiceProvider)
                                  .setNightMode(widget.device.serial, m),
                              optimistic: _devState.copyWith(nightMode: m),
                            );
                          },
                        ),
                      ],
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          s.isEn ? 'Animation:' : '动画倍率：',
                          style: TextStyle(
                            fontSize: 12,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(width: 8),
                        for (final scale in const [0.0, 0.5, 1.0, 2.0, 5.0])
                          Padding(
                            padding: const EdgeInsets.only(right: 4),
                            child: ChoiceChip(
                              visualDensity: VisualDensity.compact,
                              label: Text(
                                '${scale == scale.roundToDouble() ? scale.toInt() : scale}x',
                                style: const TextStyle(fontSize: 11.5),
                              ),
                              selected:
                                  (_devState.animationScale - scale).abs() <
                                      0.05,
                              onSelected: (_) => _runToggle(
                                () => ref
                                    .read(deviceShortcutsServiceProvider)
                                    .setAnimationScale(
                                      widget.device.serial,
                                      scale,
                                    ),
                                optimistic:
                                    _devState.copyWith(animationScale: scale),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Card 2: Quick Test Text & Account Input Library
          _buildQuickTextCard(
            context,
            s,
            settings,
            hasActiveMirror: hasActiveMirror,
          ),
          const SizedBox(height: 14),

          // Card 3: Safe HTTP Capture Proxy
          _ShortcutCard(
            icon: Icons.security_rounded,
            title: s.isEn ? 'Safe HTTP Capture Proxy' : '一键安全抓包代理',
            subtitle: s.isEn
                ? 'Sets device global HTTP proxy with host LAN IP detection and optional auto-clear on app exit.'
                : '自动识别本机局域网 IP 与主流抓包工具端口；退出 fScrcpy 时可自动还原，避免手机断网。',
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: _devState.hasHttpProxy
                    ? colorScheme.primaryContainer
                    : colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                _devState.hasHttpProxy
                    ? '${s.isEn ? "Active" : "已开启"}: ${_devState.httpProxy}'
                    : (s.isEn ? 'Direct' : '直连未代理'),
                style: AppTypography.mono(
                  context,
                  fontSize: 11,
                  color: _devState.hasHttpProxy
                      ? colorScheme.onPrimaryContainer
                      : colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_hostIps.isNotEmpty) ...[
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        s.isEn ? 'Host LAN IP:' : '本机局域网 IP：',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      for (final ip in _hostIps)
                        ActionChip(
                          visualDensity: VisualDensity.compact,
                          label: Text(
                            ip,
                            style: AppTypography.mono(context, fontSize: 11.5),
                          ),
                          onPressed: () {
                            _proxyHostCtrl.text = ip;
                            setState(() {});
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                ],
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      s.isEn ? 'Port Presets:' : '工具端口：',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    for (final preset in ProxyToolPreset.defaults)
                      ActionChip(
                        visualDensity: VisualDensity.compact,
                        label: Text(
                          '${preset.name} (${preset.port})',
                          style: const TextStyle(fontSize: 11.5),
                        ),
                        onPressed: () {
                          _proxyPortCtrl.text = '${preset.port}';
                          setState(() {});
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: TextField(
                        controller: _proxyHostCtrl,
                        decoration: InputDecoration(
                          labelText: s.isEn ? 'Proxy Host IP' : '代理主机 IP',
                          hintText: '192.168.1.10',
                          border: const OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 2,
                      child: TextField(
                        controller: _proxyPortCtrl,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(5),
                        ],
                        decoration: InputDecoration(
                          labelText: s.isEn ? 'Port' : '端口',
                          hintText: '9000',
                          border: const OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.icon(
                      onPressed: _runningProxy ? null : _applyProxy,
                      icon: const Icon(Icons.check_rounded, size: 16),
                      label: Text(s.isEn ? 'Apply' : '应用代理'),
                    ),
                    const SizedBox(width: 6),
                    OutlinedButton.icon(
                      onPressed: _runningProxy ? null : _clearProxy,
                      icon: const Icon(Icons.link_off_rounded, size: 16),
                      label: Text(s.isEn ? 'Clear' : '清除'),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  value: settings.autoClearProxyOnExit,
                  title: Text(
                    s.isEn
                        ? 'Auto-clear managed device proxies when fScrcpy exits'
                        : '退出 fScrcpy 时自动清除通过本工具设置的手机代理（推荐）',
                    style: const TextStyle(fontSize: 12.5),
                  ),
                  onChanged: (v) => ref
                      .read(appSettingsProvider.notifier)
                      .setAutoClearProxyOnExit(v),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Card 3: DeepLink / Intent Launcher
          _ShortcutCard(
            icon: Icons.rocket_launch_outlined,
            title: s.isEn ? 'DeepLink / Intent Launcher' : 'DeepLink 路由发射台',
            subtitle: s.isEn
                ? 'Dispatch custom scheme or HTTPS App Links directly to the phone.'
                : '直接向设备发送自定义 Scheme 或 HTTPS App Link 跳转深层页面。',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _deepLinkCtrl,
                        decoration: InputDecoration(
                          labelText: 'URI / DeepLink',
                          hintText: 'myapp://product/detail?id=1001',
                          border: const OutlineInputBorder(),
                          isDense: true,
                        ),
                        onSubmitted: (_) => _launchDeepLink(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.tonalIcon(
                      onPressed: _runningDeepLink ? null : _launchDeepLink,
                      icon: const Icon(Icons.send_rounded, size: 16),
                      label: Text(s.isEn ? 'Launch' : '拉起页面'),
                    ),
                  ],
                ),
                if (settings.recentDeepLinks.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final link in settings.recentDeepLinks)
                        ActionChip(
                          visualDensity: VisualDensity.compact,
                          label: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 280),
                            child: Text(
                              link,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.mono(context, fontSize: 11.5),
                            ),
                          ),
                          onPressed: () => _launchDeepLink(link),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Card 5: Custom ADB Shell & Saved Snippets
          _ShortcutCard(
            icon: Icons.terminal_rounded,
            title: s.isEn ? 'ADB Shell & Custom Snippets' : '自定义 ADB 命令与片段库',
            subtitle: s.isEn
                ? 'Execute shell commands directly over ADB 5037 and save reusable snippets.'
                : '直接通过 ADB 5037 通道执行常用调试命令，支持将高频命令保存为个人快捷片段。',
            trailing: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                visualDensity: VisualDensity.compact,
              ),
              onPressed: _promptSaveSnippet,
              icon: const Icon(Icons.bookmark_add_outlined, size: 15),
              label: Text(s.isEn ? 'Save Snippet' : '保存为片段'),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final item in _builtInSnippets)
                      ActionChip(
                        visualDensity: VisualDensity.compact,
                        label: Text(
                          s.isEn ? item.enName : item.zhName,
                          style: const TextStyle(fontSize: 12),
                        ),
                        onPressed:
                            _runningShell ? null : () => _runShell(item.cmd),
                      ),
                    for (final snip in settings.shellSnippets)
                      InputChip(
                        visualDensity: VisualDensity.compact,
                        avatar: const Icon(Icons.bolt_rounded, size: 14),
                        label: Text(
                          snip.name,
                          style: const TextStyle(fontSize: 12),
                        ),
                        tooltip: snip.command,
                        onPressed:
                            _runningShell ? null : () => _runShell(snip.command),
                        onDeleted: () => ref
                            .read(appSettingsProvider.notifier)
                            .deleteShellSnippet(snip.id),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _shellCtrl,
                        style: AppTypography.mono(context, fontSize: 12.5),
                        decoration: InputDecoration(
                          prefixText: 'adb shell ',
                          hintText: 'getprop ro.build.version.release',
                          border: const OutlineInputBorder(),
                          isDense: true,
                        ),
                        onSubmitted: (_) => _runShell(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.icon(
                      onPressed: _runningShell ? null : _runShell,
                      icon: _runningShell
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.play_arrow_rounded, size: 18),
                      label: Text(s.isEn ? 'Run' : '执行'),
                    ),
                  ],
                ),
                if (_consoleOutput.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    constraints: const BoxConstraints(maxHeight: 240),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: colorScheme.surfaceContainerLowest,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: colorScheme.outlineVariant),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Text(
                              s.isEn ? 'Output' : '执行输出',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                            const Spacer(),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(
                                minWidth: 26,
                                minHeight: 26,
                              ),
                              tooltip: s.isEn ? 'Copy Output' : '复制输出',
                              icon: const Icon(Icons.copy_rounded, size: 14),
                              onPressed: () {
                                Clipboard.setData(
                                  ClipboardData(text: _consoleOutput),
                                );
                                _showSnack(
                                  s.isEn ? 'Output copied' : '输出已复制',
                                );
                              },
                            ),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(
                                minWidth: 26,
                                minHeight: 26,
                              ),
                              tooltip: s.isEn ? 'Clear' : '清空',
                              icon: const Icon(Icons.clear_all_rounded, size: 15),
                              onPressed: () =>
                                  setState(() => _consoleOutput = ''),
                            ),
                          ],
                        ),
                        const Divider(height: 8),
                        Flexible(
                          child: SingleChildScrollView(
                            child: SelectableText(
                              _consoleOutput,
                              style: AppTypography.mono(context, fontSize: 12),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickTextCard(
    BuildContext context,
    AppStrings s,
    AppSettings settings, {
    required bool hasActiveMirror,
  }) {
    final cs = Theme.of(context).colorScheme;
    final allSnippets = settings.quickTextSnippets;
    final visibleSnippets = _quickTextFilter == null
        ? allSnippets
        : allSnippets.where((e) => e.category == _quickTextFilter).toList();
    final typedText = _quickTextCtrl.text;
    final typedHasUnicode =
        typedText.isNotEmpty && !DeviceShortcutsService.isDirectAsciiInputSafe(typedText);

    return _ShortcutCard(
      icon: Icons.keyboard_alt_outlined,
      title: s.isEn
          ? 'Quick Test Text & Account Library'
          : '测试文本 / 账号快捷输入库',
      subtitle: s.isEn
          ? 'Type ASCII/passwords directly (even in paste-blocked fields) or auto-paste Chinese/Emoji via active mirroring clipboard.'
          : 'ASCII 账号/密码直打输入（无视禁粘贴框），中文/Emoji/长文本借由投屏剪贴板自动同步粘贴，支持账号→Tab→密码一键连填。',
      trailing: FilledButton.tonalIcon(
        style: FilledButton.styleFrom(
          visualDensity: VisualDensity.compact,
        ),
        onPressed: () => _openQuickTextDialog(),
        icon: const Icon(Icons.add_rounded, size: 16),
        label: Text(s.isEn ? 'Add Template' : '新增模板'),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextField(
                  controller: _quickTextCtrl,
                  minLines: 1,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: s.isEn
                        ? 'Instant Input (type & send to focused phone field)'
                        : '即时输入（直接发往手机当前焦点输入框）',
                    hintText: s.isEn
                        ? 'Test account, phone, Chinese text, JSON, or URL...'
                        : '输入测试账号、手机号、中文内容、验证码或长 URL...',
                    border: const OutlineInputBorder(),
                    isDense: true,
                    suffixIcon: typedText.isEmpty
                        ? null
                        : IconButton(
                            tooltip: s.isEn ? 'Clear' : '清空',
                            icon: const Icon(Icons.clear, size: 16),
                            onPressed: () {
                              _quickTextCtrl.clear();
                              setState(() {});
                            },
                          ),
                  ),
                  onChanged: (_) => setState(() {}),
                  onSubmitted: (_) => _sendQuickText(
                    _quickTextCtrl.text,
                    appendEnter: _quickTextAppendEnter,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton.icon(
                onPressed: _sendingQuickText || typedText.isEmpty
                    ? null
                    : () => _sendQuickText(
                          _quickTextCtrl.text,
                          appendEnter: _quickTextAppendEnter,
                        ),
                icon: _sendingQuickText
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.send_rounded, size: 16),
                label: Text(s.isEn ? 'Send' : '发送'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              FilterChip(
                visualDensity: VisualDensity.compact,
                label: Text(
                  s.isEn ? 'Auto Enter' : '发送后回车',
                  style: const TextStyle(fontSize: 11.5),
                ),
                selected: _quickTextAppendEnter,
                onSelected: (v) => setState(() => _quickTextAppendEnter = v),
              ),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  textStyle: const TextStyle(fontSize: 11.5),
                ),
                onPressed: _sendingQuickText ? null : _clearFocusedDeviceInput,
                icon: const Icon(Icons.backspace_outlined, size: 14),
                label: Text(s.isEn ? 'Clear Phone Field' : '清空手机输入框'),
              ),
              if (typedText.isNotEmpty)
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    textStyle: const TextStyle(fontSize: 11.5),
                  ),
                  onPressed: () => _openQuickTextDialog(initialValue: typedText),
                  icon: const Icon(Icons.bookmark_add_outlined, size: 14),
                  label: Text(s.isEn ? 'Save as Template' : '存为模板'),
                ),
              if (typedHasUnicode && !hasActiveMirror)
                Text(
                  s.isEn
                      ? 'Tip: Start mirroring for automatic Chinese/Emoji paste'
                      : '提示：含中文/Emoji，开启投屏后可自动同步粘贴',
                  style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant),
                ),
            ],
          ),
          if (allSnippets.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                ChoiceChip(
                  visualDensity: VisualDensity.compact,
                  label: Text(
                    '${s.isEn ? "All" : "全部"} (${allSnippets.length})',
                    style: const TextStyle(fontSize: 11.5),
                  ),
                  selected: _quickTextFilter == null,
                  onSelected: (_) => setState(() => _quickTextFilter = null),
                ),
                for (final cat in QuickTextCategory.values)
                  ChoiceChip(
                    visualDensity: VisualDensity.compact,
                    label: Text(
                      _quickTextCategoryLabel(s, cat),
                      style: const TextStyle(fontSize: 11.5),
                    ),
                    selected: _quickTextFilter == cat,
                    onSelected: (_) => setState(() => _quickTextFilter = cat),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            if (visibleSnippets.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  s.isEn
                      ? 'No templates in this category.'
                      : '当前分类暂无模板。',
                  style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                ),
              )
            else
              Column(
                children: [
                  for (final snippet in visibleSnippets)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: _buildQuickTextRow(context, s, snippet),
                    ),
                ],
              ),
          ] else ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: cs.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: cs.outlineVariant.withValues(alpha: 0.7),
                ),
              ),
              child: Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    s.isEn ? 'Quick Samples:' : '快捷示例（点击直接输入）：',
                    style: TextStyle(fontSize: 11.5, color: cs.onSurfaceVariant),
                  ),
                  ActionChip(
                    visualDensity: VisualDensity.compact,
                    avatar: const Icon(Icons.phone_android_rounded, size: 14),
                    label: const Text('13800138000', style: TextStyle(fontSize: 11.5)),
                    onPressed: _sendingQuickText
                        ? null
                        : () => _sendQuickText('13800138000', label: '测试手机号'),
                  ),
                  ActionChip(
                    visualDensity: VisualDensity.compact,
                    avatar: const Icon(Icons.pin_outlined, size: 14),
                    label: Text(
                      s.isEn ? 'OTP 884888' : '验证码 884888',
                      style: const TextStyle(fontSize: 11.5),
                    ),
                    onPressed: _sendingQuickText
                        ? null
                        : () => _sendQuickText('884888', label: '验证码'),
                  ),
                  ActionChip(
                    visualDensity: VisualDensity.compact,
                    avatar: const Icon(Icons.translate_rounded, size: 14),
                    label: Text(
                      s.isEn ? 'Chinese Text' : '中文测试文本',
                      style: const TextStyle(fontSize: 11.5),
                    ),
                    onPressed: _sendingQuickText
                        ? null
                        : () => _sendQuickText(
                              '这是一段用于界面排版与输入联调的中文测试文本',
                              label: '中文测试文本',
                            ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildQuickTextRow(
    BuildContext context,
    AppStrings s,
    QuickTextSnippet snippet,
  ) {
    final cs = Theme.of(context).colorScheme;
    final revealed = _revealedSecretIds.contains(snippet.id);
    final primaryDisplay = snippet.isSecret && !revealed
        ? _maskPreview(snippet.value)
        : snippet.value.replaceAll('\n', ' ↵ ');
    final secondaryDisplay = !snippet.hasSecondaryValue
        ? null
        : (revealed ? snippet.secondaryValue! : '••••••••');

    return Material(
      color: cs.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.75)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Icon(
              _quickTextCategoryIcon(snippet.category),
              size: 16,
              color: cs.primary,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          snippet.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: cs.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          _quickTextCategoryLabel(s, snippet.category),
                          style: TextStyle(
                            fontSize: 10,
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                      ),
                      if (snippet.appendEnter) ...[
                        const SizedBox(width: 4),
                        Icon(
                          Icons.keyboard_return_rounded,
                          size: 13,
                          color: cs.onSurfaceVariant,
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    secondaryDisplay == null
                        ? primaryDisplay
                        : '$primaryDisplay   |   $secondaryDisplay',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.mono(
                      context,
                      fontSize: 11.5,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Wrap(
              spacing: 4,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (snippet.hasSecondaryValue) ...[
                  FilledButton.tonal(
                    style: FilledButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      textStyle: const TextStyle(fontSize: 11.5),
                    ),
                    onPressed:
                        _sendingQuickText ? null : () => _sendAccountPair(snippet),
                    child: Text(s.isEn ? 'Fill Both' : '一键填账密'),
                  ),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      textStyle: const TextStyle(fontSize: 11.5),
                    ),
                    onPressed: _sendingQuickText
                        ? null
                        : () => _sendQuickText(
                              snippet.value,
                              label: '${snippet.name}·账号',
                            ),
                    child: Text(s.isEn ? 'User' : '账号'),
                  ),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      textStyle: const TextStyle(fontSize: 11.5),
                    ),
                    onPressed: _sendingQuickText
                        ? null
                        : () => _sendQuickText(
                              snippet.secondaryValue!,
                              appendEnter: snippet.appendEnter,
                              label: '${snippet.name}·密码',
                            ),
                    child: Text(s.isEn ? 'Pass' : '密码'),
                  ),
                ] else
                  FilledButton.tonalIcon(
                    style: FilledButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      textStyle: const TextStyle(fontSize: 11.5),
                    ),
                    onPressed: _sendingQuickText
                        ? null
                        : () => _sendQuickText(
                              snippet.value,
                              appendEnter: snippet.appendEnter,
                              label: snippet.name,
                            ),
                    icon: const Icon(Icons.send_rounded, size: 13),
                    label: Text(s.isEn ? 'Input' : '输入'),
                  ),
                if (snippet.isSecret || snippet.hasSecondaryValue)
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 26,
                      minHeight: 26,
                    ),
                    tooltip: revealed
                        ? (s.isEn ? 'Hide' : '隐藏明文')
                        : (s.isEn ? 'Reveal' : '查看明文'),
                    icon: Icon(
                      revealed
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      size: 15,
                    ),
                    onPressed: () => setState(() {
                      if (!revealed) {
                        _revealedSecretIds.add(snippet.id);
                      } else {
                        _revealedSecretIds.remove(snippet.id);
                      }
                    }),
                  ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 26,
                    minHeight: 26,
                  ),
                  tooltip: s.isEn ? 'Copy to PC Clipboard' : '复制到电脑剪贴板',
                  icon: const Icon(Icons.copy_rounded, size: 14),
                  onPressed: () {
                    final copyText = snippet.hasSecondaryValue
                        ? '${snippet.value}\n${snippet.secondaryValue}'
                        : snippet.value;
                    Clipboard.setData(ClipboardData(text: copyText));
                    _showSnack(s.isEn ? 'Copied to clipboard' : '已复制到剪贴板');
                  },
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 26,
                    minHeight: 26,
                  ),
                  tooltip: s.isEn ? 'Edit' : '编辑',
                  icon: const Icon(Icons.edit_outlined, size: 14),
                  onPressed: () => _openQuickTextDialog(editing: snippet),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 26,
                    minHeight: 26,
                  ),
                  tooltip: s.isEn ? 'Delete' : '删除',
                  icon: const Icon(Icons.delete_outline_rounded, size: 15),
                  onPressed: () => ref
                      .read(appSettingsProvider.notifier)
                      .deleteQuickTextSnippet(snippet.id),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ShortcutCard extends StatelessWidget {
  const _ShortcutCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.child,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Material(
      color: colorScheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 18, color: colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                ?trailing,
              ],
            ),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}

class _ShellSnippetDialog extends StatefulWidget {
  const _ShellSnippetDialog({required this.initialCommand});

  final String initialCommand;

  @override
  State<_ShellSnippetDialog> createState() => _ShellSnippetDialogState();
}

class _ShellSnippetDialogState extends State<_ShellSnippetDialog> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _cmdCtrl;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController();
    _cmdCtrl = TextEditingController(text: widget.initialCommand);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _cmdCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _nameCtrl.text.trim();
    final command = _cmdCtrl.text.trim();
    if (name.isEmpty || command.isEmpty) {
      Navigator.of(context).pop();
      return;
    }
    Navigator.of(context).pop((name: name, command: command));
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return AlertDialog(
      title: Text(s.isEn ? 'Save Shell Snippet' : '保存自定义命令片段'),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _nameCtrl,
              autofocus: true,
              decoration: InputDecoration(
                labelText: s.isEn ? 'Snippet Name' : '片段名称',
                hintText: s.isEn ? 'e.g. Clear App Cache' : '例如：查看当前进程内存',
                border: const OutlineInputBorder(),
                isDense: true,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _cmdCtrl,
              decoration: InputDecoration(
                labelText: s.isEn ? 'ADB Shell Command' : 'ADB Shell 命令',
                hintText: 'dumpsys meminfo com.example.app',
                border: const OutlineInputBorder(),
                isDense: true,
              ),
              onSubmitted: (_) => _submit(),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(s.cancel),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(s.save),
        ),
      ],
    );
  }
}

class _QuickTextEditorDialog extends StatefulWidget {
  const _QuickTextEditorDialog({
    required this.categoryLabelBuilder,
    this.editing,
    this.initialValue,
  });

  final QuickTextSnippet? editing;
  final String? initialValue;
  final String Function(AppStrings s, QuickTextCategory cat)
      categoryLabelBuilder;

  @override
  State<_QuickTextEditorDialog> createState() => _QuickTextEditorDialogState();
}

class _QuickTextEditorDialogState extends State<_QuickTextEditorDialog> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _valueCtrl;
  late final TextEditingController _secondaryCtrl;
  late QuickTextCategory _category;
  late bool _isSecret;
  late bool _appendEnter;

  @override
  void initState() {
    super.initState();
    final editing = widget.editing;
    _nameCtrl = TextEditingController(text: editing?.name ?? '');
    _valueCtrl = TextEditingController(
      text: editing?.value ?? (widget.initialValue ?? ''),
    );
    _secondaryCtrl = TextEditingController(text: editing?.secondaryValue ?? '');
    _category = editing?.category ?? QuickTextCategory.account;
    _isSecret = editing?.isSecret ?? false;
    _appendEnter = editing?.appendEnter ?? false;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _valueCtrl.dispose();
    _secondaryCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _nameCtrl.text.trim();
    final value = _valueCtrl.text;
    final secondary = _secondaryCtrl.text;
    if (name.isEmpty || value.isEmpty) {
      Navigator.of(context).pop();
      return;
    }
    Navigator.of(context).pop(
      QuickTextSnippet(
        id: widget.editing?.id ?? 'qt_${DateTime.now().millisecondsSinceEpoch}',
        name: name,
        value: value,
        category: _category,
        secondaryValue:
            _category == QuickTextCategory.account && secondary.isNotEmpty
                ? secondary
                : null,
        isSecret: _isSecret,
        appendEnter: _appendEnter,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return AlertDialog(
      title: Text(
        widget.editing == null
            ? (s.isEn ? 'Add Test Text / Account' : '新增测试文本 / 账号模板')
            : (s.isEn ? 'Edit Template' : '编辑模板'),
      ),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final cat in QuickTextCategory.values)
                    ChoiceChip(
                      visualDensity: VisualDensity.compact,
                      label: Text(widget.categoryLabelBuilder(s, cat)),
                      selected: _category == cat,
                      onSelected: (_) => setState(() => _category = cat),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _nameCtrl,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: s.isEn ? 'Template Name' : '模板名称',
                  hintText: _category == QuickTextCategory.account
                      ? (s.isEn ? 'e.g. QA Main Account' : '例如：测试环境主账号')
                      : (s.isEn
                          ? 'e.g. Chinese Address / JSON Payload'
                          : '例如：中文收货地址 / 测试验证码'),
                  border: const OutlineInputBorder(),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _valueCtrl,
                minLines: _category == QuickTextCategory.account ? 1 : 2,
                maxLines: _category == QuickTextCategory.account ? 1 : 4,
                decoration: InputDecoration(
                  labelText: _category == QuickTextCategory.account
                      ? (s.isEn ? 'Account / Phone / Email' : '账号 / 手机号 / 邮箱')
                      : (s.isEn ? 'Text Content' : '文本内容'),
                  hintText: _category == QuickTextCategory.account
                      ? '13800138000 / qa@example.com'
                      : (s.isEn
                          ? 'Supports ASCII, Chinese, Emoji, and multi-line text'
                          : '支持英文、中文、Emoji 与多行文本'),
                  border: const OutlineInputBorder(),
                  isDense: true,
                ),
              ),
              if (_category == QuickTextCategory.account) ...[
                const SizedBox(height: 12),
                TextField(
                  controller: _secondaryCtrl,
                  decoration: InputDecoration(
                    labelText: s.isEn
                        ? 'Password (optional, enables one-click Account -> Tab -> Password)'
                        : '密码（可选，填写后支持一键连填 账号 → Tab → 密码）',
                    hintText: 'Test@123456',
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ],
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                value: _isSecret,
                title: Text(
                  s.isEn
                      ? 'Mask value in list (click eye icon to reveal)'
                      : '列表中脱敏显示（点小眼睛可查看明文）',
                  style: const TextStyle(fontSize: 12.5),
                ),
                onChanged: (v) => setState(() => _isSecret = v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                value: _appendEnter,
                title: Text(
                  s.isEn
                      ? 'Press Enter automatically after input'
                      : '输入完成后自动发送回车键（Enter）',
                  style: const TextStyle(fontSize: 12.5),
                ),
                onChanged: (v) => setState(() => _appendEnter = v),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(s.cancel),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(s.save),
        ),
      ],
    );
  }
}
