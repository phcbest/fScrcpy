import 'adb_device_parser.dart';
import 'adb_socket_client.dart';
import 'models/adb_device.dart';

/// Fetches normalized device identity (`ro.serialno`) and hardware details
/// using a single batched ADB shell round-trip.
class AdbDeviceInspector {
  const AdbDeviceInspector(this._client);

  final AdbSocketClient _client;

  Future<DeviceDetails> inspect(String serial) async {
    final output = await _client.shell(
      serial,
      AdbDeviceParser.batchedInspectCommand,
      timeout: const Duration(seconds: 8),
    );
    return AdbDeviceParser.parseBatchedDetails(output);
  }
}
