import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../app/app_localizations.dart';
import '../../app/providers.dart';
import '../../core/ios/airplay_receiver_driver.dart';
import '../../core/ios/ios_runtime_resolver.dart';
import '../../core/storage/app_settings_store.dart';
import '../ios/ios_mirror_notifier.dart';

class WirelessConnectDialog extends ConsumerStatefulWidget {
  const WirelessConnectDialog({
    super.key,
    this.initialTab = 0,
    this.onOpenIosPanel,
  });

  final int initialTab;
  final VoidCallback? onOpenIosPanel;

  @override
  ConsumerState<WirelessConnectDialog> createState() =>
      _WirelessConnectDialogState();
}

class _WirelessConnectDialogState extends ConsumerState<WirelessConnectDialog>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  // Direct TCP/IP connect controllers
  final _directAddressController = TextEditingController();
  bool _directConnecting = false;
  String? _directFeedback;
  bool _directIsError = false;

  // Pairing code controllers
  final _pairAddrController = TextEditingController();
  final _pairCodeController = TextEditingController();
  final _connectAddrController = TextEditingController();
  bool _pairingBusy = false;
  String? _pairFeedback;
  bool _pairIsError = false;

  // QR auto-pairing state (Android 11+)
  late String _qrServiceName;
  late String _qrPassword;
  Timer? _mdnsTimer;
  bool _qrPairingInFlight = false;
  bool _qrPaired = false;
  String? _qrCustomStatus;
  bool _qrIsError = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 4,
      vsync: this,
      initialIndex: widget.initialTab.clamp(0, 3),
    );
    _regenerateQrCredentials();
    _startMdnsPolling();
  }

  @override
  void dispose() {
    _mdnsTimer?.cancel();
    _tabController.dispose();
    _directAddressController.dispose();
    _pairAddrController.dispose();
    _pairCodeController.dispose();
    _connectAddrController.dispose();
    super.dispose();
  }

  String get _qrPayload => 'WIFI:T:ADB;S:$_qrServiceName;P:$_qrPassword;;';

  void _regenerateQrCredentials() {
    final rng = Random.secure();
    String randomToken(int length) {
      const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
      return List<String>.generate(
        length,
        (_) => chars[rng.nextInt(chars.length)],
      ).join();
    }

    _qrServiceName = 'fscrcpy-${randomToken(6)}';
    _qrPassword = randomToken(8);
    _qrPaired = false;
    _qrIsError = false;
    _qrCustomStatus = null;
  }

  void _startMdnsPolling() {
    _mdnsTimer?.cancel();
    _mdnsTimer = Timer.periodic(
      const Duration(milliseconds: 1500),
      (_) => _pollMdnsForQrPairing(),
    );
  }

  Future<void> _pollMdnsForQrPairing() async {
    if (!mounted || _qrPairingInFlight || _tabController.index != 0) return;

    _qrPairingInFlight = true;
    try {
      final cli = ref.read(adbCliRunnerProvider);
      final services = await cli.listMdnsServices();
      if (!mounted) return;

      if (!_qrPaired) {
        final pairTarget = services
            .where((s) => s.isPairing && s.serviceName == _qrServiceName)
            .firstOrNull;
        if (pairTarget != null) {
          final s = AppStrings.of(context);
          setState(() {
            _qrIsError = false;
            _qrCustomStatus =
                s.t.wirelessFoundPairingService(pairTarget.address);
          });
          final pairOut =
              await cli.pairWireless(pairTarget.address, _qrPassword);
          if (!mounted) return;
          final ok = pairOut.toLowerCase().contains('successfully paired');
          if (ok) {
            setState(() {
              _qrPaired = true;
              _qrIsError = false;
              _qrCustomStatus = s.t.wirelessPairedWaitingConnect;
            });
          } else {
            setState(() {
              _qrIsError = true;
              _qrCustomStatus = s.t.wirelessPairingFailed(pairOut);
            });
          }
        }
      } else {
        // After pairing succeeds, try connecting to the advertised connect service.
        final connectTarget = services.where((s) => s.isConnect).firstOrNull;
        if (connectTarget != null) {
          final resp = await ref
              .read(deviceRegistryProvider.notifier)
              .connectWireless(connectTarget.address);
          if (!mounted) return;
          final s = AppStrings.of(context);
          setState(() {
            _qrIsError = false;
            _qrCustomStatus = s.t.wirelessConnectedTarget(
              resp.isEmpty ? connectTarget.address : resp,
            );
          });
          _mdnsTimer?.cancel();
          await Future<void>.delayed(const Duration(milliseconds: 700));
          if (mounted) Navigator.of(context).pop();
        }
      }
    } catch (_) {
      // Ignore transient polling failures while waiting for mDNS advertisement.
    } finally {
      _qrPairingInFlight = false;
    }
  }

  Future<void> _submitDirectConnect() async {
    final s = AppStrings.of(context);
    final raw = _directAddressController.text.trim();
    if (raw.isEmpty) {
      setState(() {
        _directIsError = true;
        _directFeedback = s.t.wirelessEnterIpPort;
      });
      return;
    }

    final address = raw.contains(':') ? raw : '$raw:5555';
    setState(() {
      _directConnecting = true;
      _directFeedback = null;
      _directIsError = false;
    });

    try {
      final response = await ref
          .read(deviceRegistryProvider.notifier)
          .connectWireless(address);
      if (!mounted) return;
      final lower = response.toLowerCase();
      final failed = lower.contains('failed') ||
          lower.contains('unable') ||
          lower.contains('cannot');
      setState(() {
        _directIsError = failed;
        _directFeedback = response.isEmpty
            ? s.t.wirelessConnectionRequestSent
            : response;
      });
      if (!failed) {
        await Future<void>.delayed(const Duration(milliseconds: 600));
        if (mounted) Navigator.of(context).pop();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _directIsError = true;
        _directFeedback = e.toString();
      });
    } finally {
      if (mounted) setState(() => _directConnecting = false);
    }
  }

  Future<void> _submitCodePair() async {
    final s = AppStrings.of(context);
    final pairAddr = _pairAddrController.text.trim();
    final pairCode = _pairCodeController.text.trim();
    if (pairAddr.isEmpty || pairCode.isEmpty) {
      setState(() {
        _pairIsError = true;
        _pairFeedback = s.t.wirelessEnterPairIpAndCode;
      });
      return;
    }

    setState(() {
      _pairingBusy = true;
      _pairFeedback = null;
      _pairIsError = false;
    });

    try {
      final cli = ref.read(adbCliRunnerProvider);
      final pairOut = await cli.pairWireless(pairAddr, pairCode);
      if (!mounted) return;
      final paired = pairOut.toLowerCase().contains('successfully paired');
      if (!paired) {
        setState(() {
          _pairIsError = true;
          _pairFeedback = pairOut.isEmpty
              ? s.t.wirelessPairFailedVerify
              : pairOut;
        });
        return;
      }

      final connectAddr = _connectAddrController.text.trim();
      if (connectAddr.isNotEmpty) {
        final connResp = await ref
            .read(deviceRegistryProvider.notifier)
            .connectWireless(connectAddr);
        if (!mounted) return;
        setState(() {
          _pairIsError = false;
          _pairFeedback = s.t.wirelessPairedAndConnected(connResp);
        });
        await Future<void>.delayed(const Duration(milliseconds: 600));
        if (mounted) Navigator.of(context).pop();
      } else {
        setState(() {
          _pairIsError = false;
          _pairFeedback = s.t.wirelessPairedManualConnectHint;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _pairIsError = true;
        _pairFeedback = e.toString();
      });
    } finally {
      if (mounted) setState(() => _pairingBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    return AlertDialog(
      title: Row(
        children: [
          const Icon(Icons.wifi_tethering_rounded),
          const SizedBox(width: 10),
          Text(s.wirelessDialogTitle),
        ],
      ),
      content: SizedBox(
        width: 520,
        height: 380,
        child: Column(
          children: [
            TabBar(
              controller: _tabController,
              isScrollable: true,
              tabAlignment: TabAlignment.center,
              tabs: [
                Tab(text: s.wirelessTabQr),
                Tab(text: s.wirelessTabCode),
                Tab(text: s.wirelessTabIp),
                Tab(text: s.t.iosTabAirPlay),
              ],
            ),
            const SizedBox(height: 14),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  // Tab 1: QR Pairing
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: colorScheme.outlineVariant),
                        ),
                        child: QrImageView(
                          data: _qrPayload,
                          version: QrVersions.auto,
                          size: 165,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        _qrCustomStatus ?? s.qrWaitingHint,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          color: _qrIsError
                              ? colorScheme.error
                              : colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextButton.icon(
                        onPressed: () {
                          setState(_regenerateQrCredentials);
                        },
                        icon: const Icon(Icons.refresh_rounded, size: 16),
                        label: Text(s.refreshQrBtn),
                      ),
                    ],
                  ),
                  // Tab 2: Pairing Code
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextField(
                        controller: _pairAddrController,
                        enabled: !_pairingBusy,
                        decoration: InputDecoration(
                          labelText: s.pairAddrLabel,
                          hintText: s.pairAddrHint,
                          border: const OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _pairCodeController,
                        enabled: !_pairingBusy,
                        decoration: InputDecoration(
                          labelText: s.pairCodeLabel,
                          hintText: s.pairCodeHint,
                          border: const OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _connectAddrController,
                        enabled: !_pairingBusy,
                        decoration: InputDecoration(
                          labelText: s.connectPortLabel,
                          hintText: s.connectPortHint,
                          border: const OutlineInputBorder(),
                          isDense: true,
                        ),
                        onSubmitted: (_) => _submitCodePair(),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: _pairingBusy ? null : _submitCodePair,
                          child: _pairingBusy
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : Text(s.runPairBtn),
                        ),
                      ),
                      if (_pairFeedback != null) ...[
                        const SizedBox(height: 10),
                        Text(
                          _pairFeedback!,
                          style: TextStyle(
                            fontSize: 12,
                            color:
                                _pairIsError ? colorScheme.error : Colors.green,
                          ),
                        ),
                      ],
                    ],
                  ),
                  // Tab 3: Direct IP Connect
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.directIpDesc,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: _directAddressController,
                        enabled: !_directConnecting,
                        decoration: InputDecoration(
                          labelText: s.deviceAddrLabel,
                          hintText: '192.168.1.25:5555',
                          border: const OutlineInputBorder(),
                          isDense: true,
                        ),
                        onSubmitted: (_) => _submitDirectConnect(),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed:
                              _directConnecting ? null : _submitDirectConnect,
                          child: _directConnecting
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : Text(s.connectNowBtn),
                        ),
                      ),
                      if (_directFeedback != null) ...[
                        const SizedBox(height: 10),
                        Text(
                          _directFeedback!,
                          style: TextStyle(
                            fontSize: 12,
                            color: _directIsError
                                ? colorScheme.error
                                : Colors.green,
                          ),
                        ),
                      ],
                    ],
                  ),
                  // Tab 4: Apple iPhone / iPad AirPlay 2
                  _buildAppleAirPlayTab(context, s, colorScheme),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(s.close),
        ),
      ],
    );
  }

  Widget _buildAppleAirPlayTab(
    BuildContext context,
    AppStrings s,
    ColorScheme cs,
  ) {
    final settings =
        ref.watch(appSettingsProvider).value ?? const AppSettings();
    final cfg = settings.iosMirrorConfig;
    final env = ref.watch(iosEnvironmentProvider).value;
    final airPlay = ref.watch(iosAirPlayProvider);
    final installer = ref.watch(uxPlayInstallerProvider);

    final uxReady = env?.uxPlay.isAvailable ?? false;
    final bonjourMissing =
        env != null && env.bonjourStatus == IosBonjourStatus.missing;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: cs.surfaceContainerLow,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.7)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.tablet_mac_rounded,
                      size: 18,
                      color: airPlay.isActive ? Colors.green : cs.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        s.t.iosAirPlayCardTitle,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: (airPlay.isActive ? Colors.green : cs.outline)
                            .withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        airPlay.status == AirPlayReceiverState.mirroring
                            ? s.t.iosAirPlayStatusMirroring
                            : (airPlay.isActive
                                ? s.t.iosAirPlayStatusListening
                                : s.t.iosAirPlayStatusStopped),
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: airPlay.isActive
                              ? Colors.green.shade700
                              : cs.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  s.t.iosAirPlayGuideSteps(cfg.normalizedReceiverName),
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.5,
                    color: cs.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          if (airPlay.activePin != null && airPlay.activePin!.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: cs.primaryContainer.withValues(alpha: 0.65),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                s.t.iosActivePinBanner(airPlay.activePin!),
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: cs.onPrimaryContainer,
                ),
              ),
            ),
          ],
          if (bonjourMissing) ...[
            const SizedBox(height: 10),
            Text(
              s.t.iosEnvBonjourMissing,
              style: TextStyle(fontSize: 12, color: cs.error),
            ),
          ],
          if (installer.isBusy) ...[
            const SizedBox(height: 10),
            LinearProgressIndicator(value: installer.fraction),
            const SizedBox(height: 4),
            Text(
              installer.message,
              style: TextStyle(fontSize: 11.5, color: cs.onSurfaceVariant),
            ),
          ] else if (installer.errorMessage != null) ...[
            const SizedBox(height: 8),
            Text(
              installer.errorMessage!,
              style: TextStyle(fontSize: 11.5, color: cs.error),
            ),
          ],
          if (airPlay.errorMessage != null) ...[
            const SizedBox(height: 8),
            Text(
              airPlay.errorMessage!,
              style: TextStyle(fontSize: 11.5, color: cs.error),
            ),
          ],
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (!uxReady && (Platform.isWindows || Platform.isMacOS))
                FilledButton.icon(
                  onPressed: installer.isBusy
                      ? null
                      : () async {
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
                )
              else
                FilledButton.icon(
                  style: airPlay.isActive
                      ? FilledButton.styleFrom(
                          backgroundColor: cs.error,
                          foregroundColor: cs.onError,
                        )
                      : null,
                  onPressed: () async {
                    if (airPlay.isActive) {
                      await ref
                          .read(iosAirPlayProvider.notifier)
                          .stopReceiver();
                    } else {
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
              if (widget.onOpenIosPanel != null)
                OutlinedButton.icon(
                  onPressed: () {
                    Navigator.of(context).pop();
                    widget.onOpenIosPanel!();
                  },
                  icon: const Icon(Icons.touch_app_rounded, size: 16),
                  label: Text(s.t.iosOpenIosPanel),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
