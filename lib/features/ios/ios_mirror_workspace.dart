import 'dart:async';
import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_localizations.dart';
import '../../app/app_typography.dart';
import '../../app/providers.dart';
import '../../core/ios/airplay_receiver_driver.dart';
import '../../core/ios/ios_device.dart';
import '../../core/ios/ios_mirror_config.dart';
import '../../core/ios/ios_runtime_resolver.dart';
import '../../core/ios/wda_control_client.dart';
import '../../core/storage/app_settings_store.dart';
import 'ios_mirror_notifier.dart';

/// Completely decoupled iOS & iPadOS device workspace combining:
/// 1. Zero-signing AirPlay 2 wireless display & audio via `uxplay`
/// 2. Pure-software WebDriverAgent (WDA) touch, swipe, scroll, keyboard &
///    hardware-key control with an interactive live preview canvas.
class IosMirrorWorkspace extends ConsumerStatefulWidget {
  const IosMirrorWorkspace({
    super.key,
    this.selectedDevice,
  });

  final ManagedIosDevice? selectedDevice;

  @override
  ConsumerState<IosMirrorWorkspace> createState() => _IosMirrorWorkspaceState();
}

class _IosMirrorWorkspaceState extends ConsumerState<IosMirrorWorkspace> {
  final TextEditingController _receiverNameCtrl = TextEditingController();
  final TextEditingController _pinCtrl = TextEditingController();
  final TextEditingController _wdaUrlCtrl = TextEditingController();
  final TextEditingController _mjpegPortCtrl = TextEditingController();
  final TextEditingController _textInputCtrl = TextEditingController();
  bool _controllersSeeded = false;

  @override
  void dispose() {
    _receiverNameCtrl.dispose();
    _pinCtrl.dispose();
    _wdaUrlCtrl.dispose();
    _mjpegPortCtrl.dispose();
    _textInputCtrl.dispose();
    super.dispose();
  }

  void _seedControllers(IosAirPlayConfig cfg) {
    if (_controllersSeeded) return;
    _controllersSeeded = true;
    _receiverNameCtrl.text = cfg.receiverName;
    _pinCtrl.text = cfg.pinCode;
    _wdaUrlCtrl.text = cfg.wdaEndpoint;
    _mjpegPortCtrl.text = '${cfg.wdaMjpegPort}';
  }

  Future<void> _updateConfig(
    IosAirPlayConfig Function(IosAirPlayConfig current) transform,
  ) async {
    final current =
        (ref.read(appSettingsProvider).value ?? const AppSettings())
            .iosMirrorConfig;
    await ref
        .read(appSettingsProvider.notifier)
        .setIosMirrorConfig(transform(current));
  }

  Future<void> _browseUxPlay() async {
    final file = await openFile(
      acceptedTypeGroups: Platform.isWindows
          ? const <XTypeGroup>[
              XTypeGroup(label: 'Executable', extensions: <String>['exe']),
            ]
          : const <XTypeGroup>[],
    );
    if (file == null || !mounted) return;
    await _updateConfig((c) => c.copyWith(customUxPlayPath: file.path));
    await ref.read(iosEnvironmentProvider.notifier).refresh();
  }

  Future<void> _importOfflineUxPlayZip() async {
    final file = await openFile(
      acceptedTypeGroups: const <XTypeGroup>[
        XTypeGroup(label: 'ZIP Archive', extensions: <String>['zip']),
      ],
    );
    if (file == null || !mounted) return;
    await ref.read(uxPlayInstallerProvider.notifier).importOfflineZip(file.path);
  }

  Future<void> _clearCustomUxPlay() async {
    await _updateConfig((c) => c.copyWith(clearCustomUxPlayPath: true));
    await ref.read(iosEnvironmentProvider.notifier).refresh();
  }

  Future<void> _commitTextFieldsToConfig() async {
    final port = int.tryParse(_mjpegPortCtrl.text.trim());
    await _updateConfig(
      (c) => c.copyWith(
        receiverName: _receiverNameCtrl.text.trim().isEmpty
            ? 'fScrcpy'
            : _receiverNameCtrl.text.trim(),
        pinCode: _pinCtrl.text.replaceAll(RegExp(r'[^0-9]'), ''),
        wdaEndpoint: _wdaUrlCtrl.text.trim().isEmpty
            ? 'http://127.0.0.1:8100'
            : _wdaUrlCtrl.text.trim(),
        wdaMjpegPort: (port != null && port >= 1 && port <= 65535)
            ? port
            : c.wdaMjpegPort,
      ),
    );
  }

  Future<void> _sendQuickText() async {
    final text = _textInputCtrl.text;
    if (text.isEmpty) return;
    _textInputCtrl.clear();
    await ref.read(iosWdaControllerProvider.notifier).typeText(text);
  }

  Future<void> _captureIosScreenshot(AppStrings s) async {
    final saved =
        await ref.read(iosWdaControllerProvider.notifier).saveScreenshot();
    if (!mounted || saved == null) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(s.t.iosWdaScreenshotSaved(saved)),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final cs = Theme.of(context).colorScheme;
    final settings =
        ref.watch(appSettingsProvider).value ?? const AppSettings();
    final config = settings.iosMirrorConfig;
    _seedControllers(config);

    final envAsync = ref.watch(iosEnvironmentProvider);
    final airPlay = ref.watch(iosAirPlayProvider);
    final wda = ref.watch(iosWdaControllerProvider);

    return Column(
      children: [
        _buildHeader(context, s, cs, airPlay, wda),
        Divider(height: 1, color: cs.outlineVariant.withValues(alpha: 0.7)),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 960;
              if (wide) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      width: 430,
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(16),
                        child: _buildAirPlayColumn(
                          context,
                          s,
                          cs,
                          config,
                          envAsync,
                          airPlay,
                        ),
                      ),
                    ),
                    VerticalDivider(
                      width: 1,
                      color: cs.outlineVariant.withValues(alpha: 0.65),
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: _buildWdaColumn(
                          context,
                          s,
                          cs,
                          config,
                          envAsync,
                          wda,
                          fillHeight: true,
                        ),
                      ),
                    ),
                  ],
                );
              }
              return SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildAirPlayColumn(
                      context,
                      s,
                      cs,
                      config,
                      envAsync,
                      airPlay,
                    ),
                    const SizedBox(height: 16),
                    _buildWdaColumn(
                      context,
                      s,
                      cs,
                      config,
                      envAsync,
                      wda,
                      fillHeight: false,
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildHeader(
    BuildContext context,
    AppStrings s,
    ColorScheme cs,
    IosAirPlayState airPlay,
    IosWdaState wda,
  ) {
    final (airLabel, airColor) = switch (airPlay.status) {
      AirPlayReceiverState.mirroring => (
          s.t.iosAirPlayStatusMirroring,
          Colors.green
        ),
      AirPlayReceiverState.listening => (
          s.t.iosAirPlayStatusListening,
          cs.primary
        ),
      AirPlayReceiverState.starting => (
          s.t.iosAirPlayStatusStarting,
          Colors.orange
        ),
      AirPlayReceiverState.error => (s.t.iosAirPlayStatusError, cs.error),
      AirPlayReceiverState.stopped => (
          s.t.iosAirPlayStatusStopped,
          cs.onSurfaceVariant
        ),
    };

    final (wdaLabel, wdaColor) = switch (wda.status) {
      IosWdaStatus.connected => (s.t.iosWdaStatusConnected, Colors.green),
      IosWdaStatus.connecting => (s.t.iosWdaConnecting, Colors.orange),
      IosWdaStatus.error => (s.t.iosAirPlayStatusError, cs.error),
      IosWdaStatus.disconnected => (
          s.t.iosWdaStatusDisconnected,
          cs.onSurfaceVariant
        ),
    };

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 14, 16, 14),
      color: cs.surface,
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: cs.primaryContainer.withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              (widget.selectedDevice?.isPad ?? false)
                  ? Icons.tablet_mac_rounded
                  : Icons.phone_iphone_rounded,
              color: cs.primary,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.selectedDevice?.displayName ?? s.t.iosWorkspaceTitle,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  widget.selectedDevice != null
                      ? '${widget.selectedDevice!.platformTag} · ${widget.selectedDevice!.transportSummary}${widget.selectedDevice!.osVersion.isNotEmpty ? " · ${widget.selectedDevice!.osVersion}" : ""}'
                      : s.t.iosWorkspaceSubtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    color: cs.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          _StatusPill(label: airLabel, color: airColor),
          const SizedBox(width: 8),
          _StatusPill(label: wdaLabel, color: wdaColor),
          const SizedBox(width: 10),
          OutlinedButton.icon(
            onPressed: () =>
                ref.read(iosEnvironmentProvider.notifier).refresh(),
            icon: const Icon(Icons.refresh_rounded, size: 16),
            label: Text(s.t.iosRefreshEnv),
          ),
        ],
      ),
    );
  }

  Widget _buildAirPlayColumn(
    BuildContext context,
    AppStrings s,
    ColorScheme cs,
    IosAirPlayConfig config,
    AsyncValue<IosEnvironmentStatus> envAsync,
    IosAirPlayState airPlay,
  ) {
    final env = envAsync.value;
    final uxReady = env?.uxPlay.isAvailable ?? false;
    final installer = ref.watch(uxPlayInstallerProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SectionCard(
          title: s.t.iosAirPlayCardTitle,
          subtitle: s.t.iosAirPlayCardDesc,
          icon: Icons.cast_rounded,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildEnvStatusWrap(s, cs, env, config),
              if (installer.isBusy) ...[
                const SizedBox(height: 10),
                LinearProgressIndicator(value: installer.fraction),
                const SizedBox(height: 4),
                Text(
                  installer.message,
                  style: TextStyle(fontSize: 11.5, color: cs.onSurfaceVariant),
                ),
              ] else if (installer.errorMessage != null) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: cs.errorContainer.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    installer.errorMessage!,
                    style: TextStyle(fontSize: 12, color: cs.onErrorContainer),
                  ),
                ),
              ],
              if (env != null && !uxReady && !installer.isBusy) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (Platform.isWindows || Platform.isMacOS)
                      FilledButton.icon(
                        onPressed: () async {
                          final ok = Platform.isWindows
                              ? await ref
                                  .read(uxPlayInstallerProvider.notifier)
                                  .downloadLatestWindows()
                              : await ref
                                  .read(uxPlayInstallerProvider.notifier)
                                  .installViaHomebrew();
                          if (ok && mounted) {
                            await ref
                                .read(iosAirPlayProvider.notifier)
                                .startReceiver();
                          }
                        },
                        icon: const Icon(Icons.download_rounded, size: 17),
                        label: Text(
                          Platform.isWindows
                              ? s.t.iosDownloadUxPlay
                              : s.t.iosInstallUxPlayBrew,
                        ),
                      ),
                    OutlinedButton.icon(
                      onPressed: _importOfflineUxPlayZip,
                      icon: const Icon(Icons.archive_outlined, size: 16),
                      label: Text(s.t.iosImportUxPlayZip),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      style: airPlay.isActive
                          ? FilledButton.styleFrom(
                              backgroundColor: cs.error,
                              foregroundColor: cs.onError,
                            )
                          : null,
                      onPressed: installer.isBusy
                          ? null
                          : () async {
                              if (airPlay.isActive) {
                                await ref
                                    .read(iosAirPlayProvider.notifier)
                                    .stopReceiver();
                              } else {
                                await _commitTextFieldsToConfig();
                                await ref
                                    .read(iosAirPlayProvider.notifier)
                                    .startReceiver();
                              }
                            },
                      icon: Icon(
                        airPlay.isActive
                            ? Icons.stop_rounded
                            : Icons.play_arrow_rounded,
                        size: 18,
                      ),
                      label: Text(
                        airPlay.isActive
                            ? s.t.iosAirPlayStop
                            : s.t.iosAirPlayStart,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: _browseUxPlay,
                    icon: const Icon(Icons.folder_open_rounded, size: 16),
                    label: Text(s.t.iosEnvBrowseUxPlay),
                  ),
                  if (config.customUxPlayPath != null) ...[
                    const SizedBox(width: 6),
                    TextButton(
                      onPressed: _clearCustomUxPlay,
                      child: Text(s.t.iosEnvClearUxPlay),
                    ),
                  ],
                ],
              ),
              if (airPlay.activePin != null &&
                  airPlay.activePin!.isNotEmpty) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: cs.primaryContainer.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.pin_rounded, size: 18, color: cs.primary),
                      const SizedBox(width: 8),
                      Text(
                        s.t.iosActivePinBanner(airPlay.activePin!),
                        style: AppTypography.mono(
                          context,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: cs.onPrimaryContainer,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (airPlay.connectedClientName != null ||
                  airPlay.streamResolution != null) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.green.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: Colors.green.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.check_circle_rounded,
                        size: 16,
                        color: Colors.green,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          s.t.iosConnectedDeviceLabel(
                            [
                              if (airPlay.connectedClientName != null)
                                airPlay.connectedClientName!,
                              if (airPlay.streamResolution != null)
                                airPlay.streamResolution!,
                            ].join(' · '),
                          ),
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (airPlay.errorMessage != null) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: cs.errorContainer.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    airPlay.errorMessage!,
                    style: TextStyle(
                      fontSize: 12,
                      color: cs.onErrorContainer,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 14),
              TextField(
                controller: _receiverNameCtrl,
                enabled: !airPlay.isActive,
                decoration: InputDecoration(
                  isDense: true,
                  labelText: s.t.iosReceiverNameLabel,
                  border: const OutlineInputBorder(),
                  prefixIcon: const Icon(Icons.airplay_rounded, size: 18),
                ),
                onSubmitted: (_) => _commitTextFieldsToConfig(),
                onTapOutside: (_) => _commitTextFieldsToConfig(),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: DropdownButtonFormField<IosAirPlayResolutionPreset>(
                      initialValue: config.resolution,
                      decoration: InputDecoration(
                        isDense: true,
                        labelText: s.t.iosResolutionLabel,
                        border: const OutlineInputBorder(),
                      ),
                      items: [
                        for (final preset in IosAirPlayResolutionPreset.values)
                          DropdownMenuItem(
                            value: preset,
                            child: Text(preset.shortLabel),
                          ),
                      ],
                      onChanged: airPlay.isActive
                          ? null
                          : (v) {
                              if (v != null) {
                                _updateConfig((c) => c.copyWith(resolution: v));
                              }
                            },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: DropdownButtonFormField<int>(
                      initialValue: config.maxFps <= 30 ? 30 : 60,
                      decoration: InputDecoration(
                        isDense: true,
                        labelText: s.t.iosFpsLabel,
                        border: const OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem(value: 60, child: Text('60 fps')),
                        DropdownMenuItem(value: 30, child: Text('30 fps')),
                      ],
                      onChanged: airPlay.isActive
                          ? null
                          : (v) {
                              if (v != null) {
                                _updateConfig((c) => c.copyWith(maxFps: v));
                              }
                            },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              SwitchListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(
                  s.t.iosAudioToggle,
                  style: const TextStyle(fontSize: 13),
                ),
                value: config.enableAudio,
                onChanged: airPlay.isActive
                    ? null
                    : (v) => _updateConfig((c) => c.copyWith(enableAudio: v)),
              ),
              SwitchListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(
                  s.t.iosLowLatencyToggle,
                  style: const TextStyle(fontSize: 13),
                ),
                value: config.lowLatency,
                onChanged: airPlay.isActive
                    ? null
                    : (v) => _updateConfig((c) => c.copyWith(lowLatency: v)),
              ),
              SwitchListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(
                  s.t.iosPinToggle,
                  style: const TextStyle(fontSize: 13),
                ),
                value: config.enablePin,
                onChanged: airPlay.isActive
                    ? null
                    : (v) => _updateConfig((c) => c.copyWith(enablePin: v)),
              ),
              if (config.enablePin) ...[
                const SizedBox(height: 4),
                TextField(
                  controller: _pinCtrl,
                  enabled: !airPlay.isActive,
                  maxLength: 4,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    isDense: true,
                    counterText: '',
                    hintText: s.t.iosPinCodeHint,
                    border: const OutlineInputBorder(),
                  ),
                  onSubmitted: (_) => _commitTextFieldsToConfig(),
                  onTapOutside: (_) => _commitTextFieldsToConfig(),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        _SectionCard(
          title: s.t.iosAirPlayGuideTitle,
          icon: Icons.tips_and_updates_outlined,
          child: Text(
            s.t.iosAirPlayGuideSteps(config.normalizedReceiverName),
            style: TextStyle(
              fontSize: 12.5,
              height: 1.55,
              color: cs.onSurfaceVariant,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          margin: EdgeInsets.zero,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.7)),
          ),
          clipBehavior: Clip.antiAlias,
          child: ExpansionTile(
            dense: true,
            leading: const Icon(Icons.terminal_rounded, size: 18),
            title: Text(
              '${s.t.iosAirPlayConsoleTitle} (${airPlay.logs.length})',
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: s.copy,
                  icon: const Icon(Icons.copy_rounded, size: 16),
                  onPressed: airPlay.logs.isEmpty
                      ? null
                      : () => Clipboard.setData(
                            ClipboardData(text: airPlay.logs.join('\n')),
                          ),
                ),
                IconButton(
                  tooltip: s.clear,
                  icon: const Icon(Icons.delete_outline_rounded, size: 16),
                  onPressed: airPlay.logs.isEmpty
                      ? null
                      : () =>
                          ref.read(iosAirPlayProvider.notifier).clearLogs(),
                ),
                const Icon(Icons.expand_more_rounded, size: 18),
              ],
            ),
            children: [
              Container(
                width: double.infinity,
                height: 150,
                padding: const EdgeInsets.all(10),
                color: cs.surfaceContainerLowest,
                child: SingleChildScrollView(
                  reverse: true,
                  child: SelectableText(
                    airPlay.logs.isEmpty ? '—' : airPlay.logs.join('\n'),
                    style: AppTypography.mono(
                      context,
                      fontSize: 11,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildEnvStatusWrap(
    AppStrings s,
    ColorScheme cs,
    IosEnvironmentStatus? env,
    IosAirPlayConfig config,
  ) {
    if (env == null) {
      return Text(
        s.detecting,
        style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
      );
    }

    final bonjourChip = switch (env.bonjourStatus) {
      IosBonjourStatus.nativeSupported => (
          s.t.iosEnvBonjourNative,
          Colors.green
        ),
      IosBonjourStatus.running => (s.t.iosEnvBonjourRunning, Colors.green),
      IosBonjourStatus.installedStopped => (
          s.t.iosEnvBonjourStopped,
          Colors.orange
        ),
      IosBonjourStatus.missing => (s.t.iosEnvBonjourMissing, cs.error),
      IosBonjourStatus.unknown => (s.t.iosEnvBonjourStopped, cs.outline),
    };

    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        _EnvChip(
          label: env.uxPlay.isAvailable
              ? s.t.iosEnvUxPlayReady(
                  switch (env.uxPlay.sourceLabel) {
                    'bundled' => s.t.iosSourceBundled,
                    'managed' => s.t.iosSourceManaged,
                    'custom' => s.t.iosSourceCustom,
                    _ => env.uxPlay.sourceLabel ?? 'PATH',
                  },
                )
              : s.t.iosEnvUxPlayMissing,
          color: env.uxPlay.isAvailable ? Colors.green : cs.error,
          tooltip: env.uxPlay.executablePath,
        ),
        _EnvChip(label: bonjourChip.$1, color: bonjourChip.$2),
        _EnvChip(
          label: env.usbForwarder.isAvailable
              ? s.t.iosEnvUsbBridgeReady(env.usbForwarderKind ?? 'USB')
              : s.t.iosEnvUsbBridgeMissing,
          color: env.usbForwarder.isAvailable
              ? Colors.green
              : cs.onSurfaceVariant,
          tooltip: env.usbForwarder.executablePath,
        ),
      ],
    );
  }

  Widget _buildWdaColumn(
    BuildContext context,
    AppStrings s,
    ColorScheme cs,
    IosAirPlayConfig config,
    AsyncValue<IosEnvironmentStatus> envAsync,
    IosWdaState wda, {
    required bool fillHeight,
  }) {
    final controlCard = _SectionCard(
      title: s.t.iosWdaCardTitle,
      subtitle: s.t.iosWdaCardDesc,
      icon: Icons.touch_app_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                flex: 3,
                child: TextField(
                  controller: _wdaUrlCtrl,
                  enabled: !wda.isConnected,
                  decoration: InputDecoration(
                    isDense: true,
                    labelText: s.t.iosWdaEndpointLabel,
                    border: const OutlineInputBorder(),
                    prefixIcon: const Icon(Icons.link_rounded, size: 17),
                  ),
                  onSubmitted: (_) => _commitTextFieldsToConfig(),
                  onTapOutside: (_) => _commitTextFieldsToConfig(),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 112,
                child: TextField(
                  controller: _mjpegPortCtrl,
                  enabled: !wda.isConnected,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    isDense: true,
                    labelText: s.t.iosWdaMjpegPortLabel,
                    border: const OutlineInputBorder(),
                  ),
                  onSubmitted: (_) => _commitTextFieldsToConfig(),
                  onTapOutside: (_) => _commitTextFieldsToConfig(),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton.icon(
                style: wda.isConnected
                    ? FilledButton.styleFrom(
                        backgroundColor: cs.error,
                        foregroundColor: cs.onError,
                      )
                    : null,
                onPressed: wda.status == IosWdaStatus.connecting
                    ? null
                    : () async {
                        if (wda.isConnected) {
                          await ref
                              .read(iosWdaControllerProvider.notifier)
                              .disconnect();
                        } else {
                          await _commitTextFieldsToConfig();
                          await ref
                              .read(iosWdaControllerProvider.notifier)
                              .connect(
                                selectedUdid: widget.selectedDevice?.udid,
                                usbmuxDeviceId:
                                    widget.selectedDevice?.usbmuxDeviceId,
                              );
                        }
                      },
                icon: Icon(
                  wda.isConnected
                      ? Icons.link_off_rounded
                      : Icons.usb_rounded,
                  size: 16,
                ),
                label: Text(
                  wda.status == IosWdaStatus.connecting
                      ? s.t.iosWdaConnecting
                      : (wda.isConnected
                          ? s.t.iosWdaDisconnect
                          : s.t.iosWdaConnect),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: CheckboxListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: Text(
                    s.t.iosWdaAutoForwardUsb,
                    style: const TextStyle(fontSize: 12.5),
                  ),
                  value: config.autoForwardUsb,
                  onChanged: wda.isConnected
                      ? null
                      : (v) {
                          if (v != null) {
                            _updateConfig(
                              (c) => c.copyWith(autoForwardUsb: v),
                            );
                          }
                        },
                ),
              ),
              TextButton.icon(
                onPressed: () {
                  showDialog<void>(
                    context: context,
                    builder: (_) => AlertDialog(
                      title: Text(s.t.iosWdaSetupGuideTitle),
                      content: SizedBox(
                        width: 480,
                        child: SelectableText(
                          s.t.iosWdaSetupGuideBody,
                          style: const TextStyle(height: 1.55),
                        ),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.of(context).pop(),
                          child: Text(s.close),
                        ),
                      ],
                    ),
                  );
                },
                icon: const Icon(Icons.help_outline_rounded, size: 16),
                label: Text(
                  s.t.iosWdaSetupGuideTitle,
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            ],
          ),
          if (wda.errorMessage != null) ...[
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: cs.errorContainer.withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(8),
              ),
              child: SelectableText(
                wda.errorMessage!,
                style: TextStyle(fontSize: 11.5, color: cs.onErrorContainer),
              ),
            ),
          ],
        ],
      ),
    );

    final canvasWidget = _IosInteractiveCanvas(
      wda: wda,
      onTapDevice: (pt) =>
          ref.read(iosWdaControllerProvider.notifier).tap(pt.dx, pt.dy),
      onLongPressDevice: (pt) =>
          ref.read(iosWdaControllerProvider.notifier).longPress(pt.dx, pt.dy),
      onSwipeDevice: (from, to) => ref
          .read(iosWdaControllerProvider.notifier)
          .swipe(fromX: from.dx, fromY: from.dy, toX: to.dx, toY: to.dy),
      onScrollDevice: (pt, deltaY) => ref
          .read(iosWdaControllerProvider.notifier)
          .scrollAt(pt.dx, pt.dy, deltaY),
    );

    final remoteBar = _buildRemoteControlBar(context, s, cs, wda);

    if (fillHeight) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          controlCard,
          const SizedBox(height: 12),
          Expanded(child: canvasWidget),
          const SizedBox(height: 10),
          remoteBar,
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        controlCard,
        const SizedBox(height: 12),
        SizedBox(height: 440, child: canvasWidget),
        const SizedBox(height: 10),
        remoteBar,
      ],
    );
  }

  Widget _buildRemoteControlBar(
    BuildContext context,
    AppStrings s,
    ColorScheme cs,
    IosWdaState wda,
  ) {
    final enabled = wda.isConnected;
    final notifier = ref.read(iosWdaControllerProvider.notifier);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.7)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _RemoteActionButton(
                icon: Icons.home_rounded,
                label: s.t.iosWdaActionHome,
                onPressed: enabled ? notifier.pressHome : null,
              ),
              _RemoteActionButton(
                icon: Icons.lock_outline_rounded,
                label: s.t.iosWdaActionLock,
                onPressed: enabled ? notifier.lockDevice : null,
              ),
              _RemoteActionButton(
                icon: Icons.lock_open_rounded,
                label: s.t.iosWdaActionUnlock,
                onPressed: enabled ? notifier.unlockDevice : null,
              ),
              _RemoteActionButton(
                icon: Icons.volume_down_rounded,
                label: s.t.iosWdaActionVolDown,
                onPressed: enabled ? notifier.volumeDown : null,
              ),
              _RemoteActionButton(
                icon: Icons.volume_up_rounded,
                label: s.t.iosWdaActionVolUp,
                onPressed: enabled ? notifier.volumeUp : null,
              ),
              _RemoteActionButton(
                icon: Icons.screen_rotation_rounded,
                label: s.t.iosWdaActionRefreshSize,
                onPressed: enabled ? notifier.refreshGeometry : null,
              ),
              _RemoteActionButton(
                icon: Icons.screenshot_rounded,
                label: s.t.iosWdaActionScreenshot,
                onPressed: (enabled && !wda.busyAction)
                    ? () => _captureIosScreenshot(s)
                    : null,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _textInputCtrl,
                  enabled: enabled,
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: s.t.iosWdaTypeHint,
                    border: const OutlineInputBorder(),
                    prefixIcon: const Icon(Icons.keyboard_rounded, size: 17),
                  ),
                  onSubmitted: (_) => _sendQuickText(),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton.tonalIcon(
                onPressed: enabled ? _sendQuickText : null,
                icon: const Icon(Icons.send_rounded, size: 16),
                label: Text(s.t.iosWdaSendTextBtn),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _IosInteractiveCanvas extends StatefulWidget {
  const _IosInteractiveCanvas({
    required this.wda,
    required this.onTapDevice,
    required this.onLongPressDevice,
    required this.onSwipeDevice,
    required this.onScrollDevice,
  });

  final IosWdaState wda;
  final ValueChanged<Offset> onTapDevice;
  final ValueChanged<Offset> onLongPressDevice;
  final void Function(Offset from, Offset to) onSwipeDevice;
  final void Function(Offset at, double deltaY) onScrollDevice;

  @override
  State<_IosInteractiveCanvas> createState() => _IosInteractiveCanvasState();
}

class _IosInteractiveCanvasState extends State<_IosInteractiveCanvas> {
  Offset? _dragStartDevicePt;
  Offset? _dragLatestDevicePt;
  Offset? _tapRippleLocal;
  Timer? _rippleTimer;

  @override
  void dispose() {
    _rippleTimer?.cancel();
    super.dispose();
  }

  void _flashTapIndicator(Offset localPos) {
    _rippleTimer?.cancel();
    setState(() => _tapRippleLocal = localPos);
    _rippleTimer = Timer(const Duration(milliseconds: 280), () {
      if (mounted) setState(() => _tapRippleLocal = null);
    });
  }

  Offset? _mapLocal(Offset localPos, Size canvasSize, WdaDeviceInfo info) {
    return WdaCoordinateMapper.canvasToDevicePoints(
      localOffset: localPos,
      canvasSize: canvasSize,
      contentAspectRatio: info.aspectRatio,
      deviceWidth: info.screenWidth,
      deviceHeight: info.screenHeight,
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final cs = Theme.of(context).colorScheme;
    final info = widget.wda.deviceInfo;
    final frameBytes = widget.wda.latestFrameBytes;

    return Container(
      decoration: BoxDecoration(
        color: cs.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.75)),
      ),
      clipBehavior: Clip.antiAlias,
      child: info == null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.touch_app_outlined,
                      size: 46,
                      color: cs.primary.withValues(alpha: 0.7),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      s.t.iosWdaCanvasEmptyTitle,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 8),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 460),
                      child: Text(
                        s.t.iosWdaCanvasEmptyHint,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12.5,
                          height: 1.55,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            )
          : Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  color: cs.surfaceContainerLow,
                  child: Row(
                    children: [
                      Icon(
                        info.screenWidth > 600
                            ? Icons.tablet_mac_rounded
                            : Icons.phone_iphone_rounded,
                        size: 16,
                        color: cs.primary,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${info.deviceModel}${info.osVersion.isNotEmpty ? " · ${info.osVersion}" : ""} · ${info.screenWidth.round()}×${info.screenHeight.round()} (${info.orientation})',
                        style: AppTypography.mono(
                          context,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Spacer(),
                      if (widget.wda.usbForwarded) ...[
                        _EnvChip(
                          label: s.t.iosWdaUsbForwardedBadge,
                          color: cs.primary,
                        ),
                        const SizedBox(width: 6),
                      ],
                      if (widget.wda.previewTransport !=
                          IosPreviewTransport.none)
                        _EnvChip(
                          label: widget.wda.previewTransport ==
                                  IosPreviewTransport.mjpeg
                              ? s.t.iosWdaTransportMjpeg
                              : s.t.iosWdaTransportPoll,
                          color: Colors.green,
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final canvasSize = Size(
                          constraints.maxWidth,
                          constraints.maxHeight,
                        );
                        return Listener(
                          onPointerSignal: (event) {
                            if (event is PointerScrollEvent) {
                              final pt = _mapLocal(
                                event.localPosition,
                                canvasSize,
                                info,
                              );
                              if (pt != null) {
                                widget.onScrollDevice(
                                  pt,
                                  event.scrollDelta.dy,
                                );
                              }
                            }
                          },
                          child: MouseRegion(
                            cursor: SystemMouseCursors.click,
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTapUp: (details) {
                                final pt = _mapLocal(
                                  details.localPosition,
                                  canvasSize,
                                  info,
                                );
                                if (pt != null) {
                                  _flashTapIndicator(details.localPosition);
                                  widget.onTapDevice(pt);
                                }
                              },
                              onLongPressStart: (details) {
                                final pt = _mapLocal(
                                  details.localPosition,
                                  canvasSize,
                                  info,
                                );
                                if (pt != null) {
                                  _flashTapIndicator(details.localPosition);
                                  widget.onLongPressDevice(pt);
                                }
                              },
                              onPanStart: (details) {
                                _dragStartDevicePt = _mapLocal(
                                  details.localPosition,
                                  canvasSize,
                                  info,
                                );
                                _dragLatestDevicePt = _dragStartDevicePt;
                              },
                              onPanUpdate: (details) {
                                final pt = _mapLocal(
                                  details.localPosition,
                                  canvasSize,
                                  info,
                                );
                                if (pt != null) {
                                  _dragLatestDevicePt = pt;
                                }
                              },
                              onPanEnd: (_) {
                                final from = _dragStartDevicePt;
                                final to = _dragLatestDevicePt;
                                _dragStartDevicePt = null;
                                _dragLatestDevicePt = null;
                                if (from != null &&
                                    to != null &&
                                    (to - from).distance >= 8) {
                                  widget.onSwipeDevice(from, to);
                                }
                              },
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  if (frameBytes != null &&
                                      frameBytes.isNotEmpty)
                                    Image.memory(
                                      frameBytes,
                                      gaplessPlayback: true,
                                      fit: BoxFit.contain,
                                      filterQuality: FilterQuality.medium,
                                    )
                                  else
                                    const Center(
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    ),
                                  if (_tapRippleLocal != null)
                                    Positioned(
                                      left: _tapRippleLocal!.dx - 14,
                                      top: _tapRippleLocal!.dy - 14,
                                      child: IgnorePointer(
                                        child: Container(
                                          width: 28,
                                          height: 28,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: cs.primary
                                                .withValues(alpha: 0.25),
                                            border: Border.all(
                                              color: cs.primary,
                                              width: 2,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 5,
                  ),
                  color: cs.surfaceContainerLow,
                  child: Text(
                    s.t.iosWdaCanvasInteractionHint,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 11,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    this.subtitle,
    required this.icon,
    required this.child,
  });

  final String title;
  final String? subtitle;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.7)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: cs.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(
              subtitle!,
              style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
            ),
          ],
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _EnvChip extends StatelessWidget {
  const _EnvChip({
    required this.label,
    required this.color,
    this.tooltip,
  });

  final String label;
  final Color color;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final child = Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
    if (tooltip != null && tooltip!.isNotEmpty) {
      return Tooltip(message: tooltip!, child: child);
    }
    return child;
  }
}

class _RemoteActionButton extends StatelessWidget {
  const _RemoteActionButton({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      style: OutlinedButton.styleFrom(
        visualDensity: VisualDensity.compact,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      ),
      onPressed: onPressed,
      icon: Icon(icon, size: 15),
      label: Text(label, style: const TextStyle(fontSize: 12)),
    );
  }
}
