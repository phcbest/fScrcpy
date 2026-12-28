import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fscrcpy/app/app.dart';
import 'package:fscrcpy/app/providers.dart';
import 'package:fscrcpy/core/adb/adb_socket_client.dart';
import 'package:fscrcpy/core/binary/binary_info.dart';
import 'package:fscrcpy/core/ios/usbmuxd_client.dart';
import 'package:fscrcpy/core/storage/app_settings_store.dart';
import 'package:fscrcpy/features/devices/device_registry_notifier.dart';
import 'package:fscrcpy/features/ios/ios_mirror_notifier.dart';

class _FakeAppSettingsNotifier extends AppSettingsNotifier {
  @override
  Future<AppSettings> build() async =>
      const AppSettings(language: AppLanguage.zh);
}

class _FakeEnvironmentNotifier extends EnvironmentStatusNotifier {
  @override
  Future<EnvironmentStatus> build() async => EnvironmentStatus(
        adb: const BinaryInfo(
          name: 'adb',
          path: 'adb',
          version: '1.0.41',
          rawOutput: 'Android Debug Bridge version 1.0.41',
          source: BinarySource.systemPath,
        ),
        scrcpy: const BinaryInfo.missing(name: 'scrcpy'),
        scrcpyCapability: const ScrcpyCapability.unknown(),
        checkedAt: DateTime(2026),
      );
}

class _FakeDeviceRegistryNotifier extends DeviceRegistryNotifier {
  @override
  DeviceRegistryState build() => const DeviceRegistryState(
        trackerStatus: AdbTrackerStatus.connected,
      );
}

class _FakeIosUsbDevicesNotifier extends IosUsbDevicesNotifier {
  @override
  Map<int, UsbmuxdDevice> build() => const <int, UsbmuxdDevice>{};
}

void main() {
  testWidgets('FScrcpyApp renders empty workbench cleanly', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appSettingsProvider.overrideWith(_FakeAppSettingsNotifier.new),
          environmentStatusProvider.overrideWith(_FakeEnvironmentNotifier.new),
          deviceRegistryProvider.overrideWith(_FakeDeviceRegistryNotifier.new),
          iosUsbDevicesProvider.overrideWith(_FakeIosUsbDevicesNotifier.new),
        ],
        child: const FScrcpyApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('fScrcpy'), findsOneWidget);
    expect(find.text('等待连接 Android 设备'), findsOneWidget);
  });
}
