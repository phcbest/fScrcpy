import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:fscrcpy/core/adb/adb_server_endpoint.dart';
import 'package:fscrcpy/core/adb/adb_socket_client.dart';
import 'package:fscrcpy/core/storage/app_settings_store.dart';

void main() {
  group('AdbServerEndpoint', () {
    test('defaults to 127.0.0.1:5037 when unset', () {
      final ep = AdbServerEndpoint.resolve(environment: const {});
      expect(ep.host, '127.0.0.1');
      expect(ep.port, 5037);
      expect(ep.source, AdbEndpointSource.defaultPort);
      expect(ep.isLoopback, isTrue);
      expect(ep.displayLabel, '5037');
      expect(ep.toAdbCliPrefixArgs(), ['-P', '5037']);
    });

    test('inherits ANDROID_ADB_SERVER_PORT and ANDROID_ADB_SERVER_ADDRESS', () {
      final ep = AdbServerEndpoint.resolve(
        environment: const {
          'ANDROID_ADB_SERVER_ADDRESS': '10.0.0.8',
          'ANDROID_ADB_SERVER_PORT': '15037',
        },
      );
      expect(ep.host, '10.0.0.8');
      expect(ep.port, 15037);
      expect(ep.source, AdbEndpointSource.environment);
      expect(ep.isLoopback, isFalse);
      expect(ep.displayLabel, '10.0.0.8:15037');
      expect(ep.toAdbCliPrefixArgs(), ['-H', '10.0.0.8', '-P', '15037']);
    });

    test('custom config takes precedence over environment variables', () {
      final ep = AdbServerEndpoint.resolve(
        customHost: '127.0.0.1',
        customPort: 5039,
        environment: const {
          'ANDROID_ADB_SERVER_ADDRESS': '192.168.1.99',
          'ANDROID_ADB_SERVER_PORT': '5044',
        },
      );
      expect(ep.host, '127.0.0.1');
      expect(ep.port, 5039);
      expect(ep.source, AdbEndpointSource.custom);

      final childEnv = ep.buildProcessEnvironment(
        baseEnvironment: const {
          'ANDROID_ADB_SERVER_ADDRESS': '192.168.1.99',
          'ANDROID_ADB_SERVER_PORT': '5044',
        },
        adbExecutablePath: '/usr/bin/adb',
      );
      expect(childEnv['ADB'], '/usr/bin/adb');
      expect(childEnv['ANDROID_ADB_SERVER_PORT'], '5039');
      expect(childEnv.containsKey('ANDROID_ADB_SERVER_ADDRESS'), isFalse);
    });

    test('rejects invalid port numbers cleanly', () {
      expect(AdbServerEndpoint.parsePort('0'), isNull);
      expect(AdbServerEndpoint.parsePort('65536'), isNull);
      expect(AdbServerEndpoint.parsePort('-1'), isNull);
      expect(AdbServerEndpoint.parsePort('abc'), isNull);
      expect(AdbServerEndpoint.parsePort('5038'), 5038);
    });
  });

  group('AppSettings ADB server persistence', () {
    test('serializes and deserializes custom host, port, and fallback flag', () {
      const original = AppSettings(
        adbServerHost: '10.1.2.3',
        adbServerPort: 5041,
        autoFallbackAdbPort: false,
      );
      final restored = AppSettings.fromJson(original.toJson());
      expect(restored.adbServerHost, '10.1.2.3');
      expect(restored.adbServerPort, 5041);
      expect(restored.autoFallbackAdbPort, isFalse);
    });
  });

  group('AdbSocketClient.probeServerVersion', () {
    test('reads protocol version from a non-5037 loopback server', () async {
      final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(server.close);

      server.listen((socket) async {
        await socket.first;
        // OKAY + 4-hex length "0004" + version hex "0029" (41)
        socket.add(ascii.encode('OKAY00040029'));
        await socket.flush();
        await socket.close();
      });

      final client = AdbSocketClient();
      final version = await client.probeServerVersion(
        AdbServerEndpoint(
          host: '127.0.0.1',
          port: server.port,
          source: AdbEndpointSource.custom,
        ),
        autoStartServer: false,
      );
      expect(version, 41);
    });
  });
}
