import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../app/app_localizations.dart';
import '../../app/providers.dart';

class WirelessConnectDialog extends ConsumerStatefulWidget {
  const WirelessConnectDialog({super.key});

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
    _tabController = TabController(length: 3, vsync: this);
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
          setState(() {
            _qrIsError = false;
            _qrCustomStatus = AppStrings.of(context).isEn
                ? 'Found pairing service ${pairTarget.address}, pairing...'
                : '发现配对服务 ${pairTarget.address}，正在执行 TLS 配对...';
          });
          final pairOut =
              await cli.pairWireless(pairTarget.address, _qrPassword);
          if (!mounted) return;
          final ok = pairOut.toLowerCase().contains('successfully paired');
          if (ok) {
            setState(() {
              _qrPaired = true;
              _qrIsError = false;
              _qrCustomStatus = AppStrings.of(context).isEn
                  ? 'Paired! Waiting for wireless debug connect port...'
                  : '配对成功！正在发现无线调试连接端口...';
            });
          } else {
            setState(() {
              _qrIsError = true;
              _qrCustomStatus = AppStrings.of(context).isEn
                  ? 'Pairing failed: $pairOut'
                  : '配对未成功：$pairOut';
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
          setState(() {
            _qrIsError = false;
            _qrCustomStatus = AppStrings.of(context).isEn
                ? 'Connected: ${resp.isEmpty ? connectTarget.address : resp}'
                : '已连接设备：${resp.isEmpty ? connectTarget.address : resp}';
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
    final isEn = AppStrings.of(context).isEn;
    final raw = _directAddressController.text.trim();
    if (raw.isEmpty) {
      setState(() {
        _directIsError = true;
        _directFeedback = isEn
            ? 'Please enter device IP:Port (e.g. 192.168.1.25:5555)'
            : '请输入设备的 IP:Port（例如 192.168.1.25:5555）';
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
            ? (isEn ? 'Connection request sent' : '已发送连接请求')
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
    final isEn = AppStrings.of(context).isEn;
    final pairAddr = _pairAddrController.text.trim();
    final pairCode = _pairCodeController.text.trim();
    if (pairAddr.isEmpty || pairCode.isEmpty) {
      setState(() {
        _pairIsError = true;
        _pairFeedback = isEn
            ? 'Please enter pairing IP:Port and 6-digit code'
            : '请输入配对 IP:端口 与 6 位配对码';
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
              ? (isEn
                  ? 'Pairing failed. Verify code and port are still valid.'
                  : '配对失败，请确认配对码和端口未过期')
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
          _pairFeedback =
              isEn ? 'Paired & connected: $connResp' : '配对并连接成功：$connResp';
        });
        await Future<void>.delayed(const Duration(milliseconds: 600));
        if (mounted) Navigator.of(context).pop();
      } else {
        setState(() {
          _pairIsError = false;
          _pairFeedback = isEn
              ? 'Paired! If device does not appear automatically, connect via Direct IP tab.'
              : '配对成功！如未自动上线，请在“IP 直连”中输入无线调试主端口连接。';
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
        width: 470,
        height: 360,
        child: Column(
          children: [
            TabBar(
              controller: _tabController,
              tabs: [
                Tab(text: s.wirelessTabQr),
                Tab(text: s.wirelessTabCode),
                Tab(text: s.wirelessTabIp),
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
}
