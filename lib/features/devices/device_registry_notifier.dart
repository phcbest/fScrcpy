import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/adb/adb_device_inspector.dart';
import '../../core/adb/adb_socket_client.dart';
import '../../core/adb/models/adb_device.dart';

/// Immutable UI state for real-time tracked devices and ADB connection health.
class DeviceRegistryState {
  const DeviceRegistryState({
    this.trackerStatus = AdbTrackerStatus.connecting,
    this.devices = const [],
    this.selectedSerial,
    this.errorMessage,
  });

  final AdbTrackerStatus trackerStatus;
  final List<ManagedDevice> devices;
  final String? selectedSerial;
  final String? errorMessage;

  ManagedDevice? get selectedDevice {
    if (devices.isEmpty) return null;
    if (selectedSerial != null) {
      for (final d in devices) {
        if (d.serial == selectedSerial) return d;
      }
    }
    return devices.first;
  }

  /// Groups active ADB transports by normalized hardware [ManagedDevice.deviceUid]
  /// so a single phone connected via multiple links (e.g. USB + Wi-Fi, or
  /// Wi-Fi IP + mDNS TLS) renders cleanly as one expandable device tree.
  List<DeviceGroup> get deviceGroups {
    if (devices.isEmpty) return const <DeviceGroup>[];
    final grouped = <String, List<ManagedDevice>>{};
    final order = <String>[];
    for (final d in devices) {
      final list = grouped.putIfAbsent(d.deviceUid, () {
        order.add(d.deviceUid);
        return <ManagedDevice>[];
      });
      list.add(d);
    }

    int connectionPriority(ManagedDevice d) {
      final readyBias = d.state.isReady ? 0 : 10;
      final kindBias = switch (d.connectionKind) {
        DeviceConnectionKind.usb => 0,
        DeviceConnectionKind.wifiIp => 1,
        DeviceConnectionKind.wifiTls => 2,
      };
      return readyBias + kindBias;
    }

    return order.map((uid) {
      final list = grouped[uid]!;
      list.sort((a, b) => connectionPriority(a).compareTo(connectionPriority(b)));
      return DeviceGroup(
        deviceUid: uid,
        connections: List<ManagedDevice>.unmodifiable(list),
      );
    }).toList(growable: false);
  }

  int get totalPhysicalDeviceCount => deviceGroups.length;

  int get onlinePhysicalDeviceCount =>
      deviceGroups.where((g) => g.hasAnyReady).length;

  DeviceRegistryState copyWith({
    AdbTrackerStatus? trackerStatus,
    List<ManagedDevice>? devices,
    String? selectedSerial,
    bool clearSelectedSerial = false,
    String? errorMessage,
    bool clearErrorMessage = false,
  }) {
    return DeviceRegistryState(
      trackerStatus: trackerStatus ?? this.trackerStatus,
      devices: devices ?? this.devices,
      selectedSerial:
          clearSelectedSerial ? null : (selectedSerial ?? this.selectedSerial),
      errorMessage:
          clearErrorMessage ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

/// Manages live `host:track-devices-l` snapshots, single-RTT detail inspection,
/// and cross-transport device identity normalization (`ro.serialno`).
class DeviceRegistryNotifier extends Notifier<DeviceRegistryState> {
  StreamSubscription<AdbTrackerEvent>? _trackerSub;
  final Set<String> _inspectingSerials = <String>{};
  final Set<String> _dismissedOfflineSerials = <String>{};
  int _generation = 0;

  @override
  DeviceRegistryState build() {
    ref.onDispose(() {
      _generation++;
      unawaited(_trackerSub?.cancel());
      _trackerSub = null;
      _inspectingSerials.clear();
      _dismissedOfflineSerials.clear();
    });

    // Re-apply saved aliases immediately when user renames a device.
    ref.listen(appSettingsProvider, (_, next) {
      final aliases = next.asData?.value.deviceAliases;
      if (aliases == null) return;
      _syncAliases(aliases);
    });

    // Restart tracker when the resolved adb binary path changes.
    ref.listen(environmentStatusProvider, (previous, next) {
      final prevPath = previous?.asData?.value.adb.path;
      final nextPath = next.asData?.value.adb.path;
      if (prevPath != nextPath) {
        _startTracking();
      }
    });

    // Restart tracker immediately when user changes ADB Server host or port.
    ref.listen(configuredAdbEndpointProvider, (previous, next) {
      if (previous != next) {
        ref.read(adbSocketClientProvider).resetEndpointFallback();
        _startTracking();
      }
    });

    Future<void>.microtask(_startTracking);
    return const DeviceRegistryState();
  }

  void selectDevice(String serial) {
    if (state.selectedSerial == serial) return;
    state = state.copyWith(selectedSerial: serial);
  }

  void reconnectTracker() {
    _startTracking();
  }

  Future<void> refreshDeviceDetails(String serial) async {
    final target = _findBySerial(serial);
    if (target == null || !target.state.isReady) return;
    await _inspectSerial(serial, force: true);
  }

  Future<String> connectWireless(String address) async {
    final client = ref.read(adbSocketClientProvider);
    return client.connectWireless(address);
  }

  Future<String> disconnectWireless(String address) async {
    final client = ref.read(adbSocketClientProvider);
    return client.disconnectWireless(address);
  }

  /// Removes an offline/unavailable device from the sidebar.
  ///
  /// For Wi-Fi transports, also sends `adb disconnect` so the stale entry is
  /// purged from the ADB server rather than merely hidden locally.
  Future<void> removeOfflineDevice(ManagedDevice device) async {
    final serial = device.serial;
    _dismissedOfflineSerials.add(serial);

    final remaining = state.devices
        .where((d) => d.serial != serial)
        .toList(growable: false);
    String? nextSelected = state.selectedSerial;
    if (nextSelected == serial) {
      nextSelected = remaining.isEmpty ? null : remaining.first.serial;
    }
    state = state.copyWith(
      devices: List<ManagedDevice>.unmodifiable(remaining),
      selectedSerial: nextSelected,
      clearSelectedSerial: nextSelected == null,
    );

    if (device.transportType == DeviceTransportType.wifi) {
      try {
        await disconnectWireless(serial);
      } catch (_) {
        // Entry is already dismissed locally even if adb already purged it.
      }
    }
  }

  void _startTracking() {
    _generation++;
    final currentGen = _generation;
    unawaited(_trackerSub?.cancel());
    _inspectingSerials.clear();

    final client = ref.read(adbSocketClientProvider);
    _trackerSub = client.watchDevices().listen((event) {
      if (currentGen != _generation) return;
      _handleTrackerEvent(event, currentGen);
    });
  }

  void _handleTrackerEvent(AdbTrackerEvent event, int generation) {
    if (event.status != AdbTrackerStatus.connected) {
      state = state.copyWith(
        trackerStatus: event.status,
        errorMessage: event.errorMessage,
        clearErrorMessage: event.errorMessage == null,
      );
      return;
    }

    final aliases =
        ref.read(appSettingsProvider).asData?.value.deviceAliases ?? const {};
    final existingBySerial = <String, ManagedDevice>{
      for (final device in state.devices) device.serial: device,
    };

    final nextDevices = <ManagedDevice>[];
    final toInspect = <String>[];
    final reportedSerials = <String>{
      for (final raw in event.devices) raw.serial,
    };
    _dismissedOfflineSerials.removeWhere(
      (serial) => !reportedSerials.contains(serial),
    );

    for (final raw in event.devices) {
      if (raw.state.isReady) {
        _dismissedOfflineSerials.remove(raw.serial);
      } else if (_dismissedOfflineSerials.contains(raw.serial)) {
        continue;
      }

      final prev = existingBySerial[raw.serial];
      final wasReady = prev?.state.isReady ?? false;
      final nowReady = raw.state.isReady;

      if (prev != null && wasReady && nowReady && prev.details != null) {
        final alias = aliases[prev.deviceUid];
        nextDevices.add(
          prev.copyWith(
            raw: raw,
            alias: alias,
            clearAlias: alias == null,
          ),
        );
      } else {
        final uid = prev?.deviceUid ?? raw.serial;
        final alias = aliases[uid];
        final shouldInspect = nowReady && !_inspectingSerials.contains(raw.serial);
        if (shouldInspect) {
          toInspect.add(raw.serial);
        }
        nextDevices.add(
          ManagedDevice(
            deviceUid: uid,
            raw: raw,
            alias: alias,
            details: nowReady ? prev?.details : null,
            isLoadingDetails:
                nowReady && (shouldInspect || _inspectingSerials.contains(raw.serial)),
          ),
        );
      }
    }

    String? nextSelected = state.selectedSerial;
    final hasSelected =
        nextSelected != null && nextDevices.any((d) => d.serial == nextSelected);
    if (!hasSelected) {
      nextSelected = nextDevices.isEmpty ? null : nextDevices.first.serial;
    }

    state = state.copyWith(
      trackerStatus: AdbTrackerStatus.connected,
      devices: List<ManagedDevice>.unmodifiable(nextDevices),
      selectedSerial: nextSelected,
      clearSelectedSerial: nextSelected == null,
      clearErrorMessage: true,
    );

    for (final serial in toInspect) {
      unawaited(_inspectSerial(serial, expectedGeneration: generation));
    }
  }

  Future<void> _inspectSerial(
    String serial, {
    bool force = false,
    int? expectedGeneration,
  }) async {
    final gen = expectedGeneration ?? _generation;
    if (!force && _inspectingSerials.contains(serial)) return;

    _inspectingSerials.add(serial);
    _updateDevice(
      serial,
      (d) => d.copyWith(isLoadingDetails: true, clearDetailsError: true),
    );

    try {
      final inspector = AdbDeviceInspector(ref.read(adbSocketClientProvider));
      final details = await inspector.inspect(serial);
      if (gen != _generation) return;

      final normalizedUid =
          (details.serialNo != null && details.serialNo!.trim().isNotEmpty)
              ? details.serialNo!.trim()
              : serial;
      final aliases =
          ref.read(appSettingsProvider).asData?.value.deviceAliases ?? const {};
      final alias = aliases[normalizedUid];

      _updateDevice(
        serial,
        (d) => d.copyWith(
          deviceUid: normalizedUid,
          alias: alias,
          clearAlias: alias == null,
          details: details,
          isLoadingDetails: false,
          clearDetailsError: true,
        ),
      );
    } catch (e) {
      if (gen != _generation) return;
      _updateDevice(
        serial,
        (d) => d.copyWith(
          isLoadingDetails: false,
          detailsError: e.toString(),
        ),
      );
    } finally {
      _inspectingSerials.remove(serial);
    }
  }

  void _syncAliases(Map<String, String> aliases) {
    if (state.devices.isEmpty) return;
    final updated = state.devices.map((device) {
      final alias = aliases[device.deviceUid];
      return device.copyWith(
        alias: alias,
        clearAlias: alias == null,
      );
    }).toList(growable: false);

    state = state.copyWith(devices: List<ManagedDevice>.unmodifiable(updated));
  }

  void _updateDevice(
    String serial,
    ManagedDevice Function(ManagedDevice current) transform,
  ) {
    final index = state.devices.indexWhere((d) => d.serial == serial);
    if (index < 0) return;

    final next = List<ManagedDevice>.of(state.devices);
    next[index] = transform(next[index]);
    state = state.copyWith(devices: List<ManagedDevice>.unmodifiable(next));
  }

  ManagedDevice? _findBySerial(String serial) {
    for (final d in state.devices) {
      if (d.serial == serial) return d;
    }
    return null;
  }
}
