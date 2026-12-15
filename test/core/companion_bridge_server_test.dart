import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:fscrcpy/core/bridge/companion_bridge_models.dart';
import 'package:fscrcpy/core/bridge/companion_bridge_server.dart';
import 'package:path/path.dart' as p;

void main() {
  group('CompanionBridgeServer E2E JSON-RPC over loopback WebSocket', () {
    test('rejects invalid token and browser Origin header, accepts valid IDE handshake & bidirectional RPC',
        () async {
      final tmp = await Directory.systemTemp.createTemp('fscrcpy_bridge_test_');
      final discoveryFile = File(p.join(tmp.path, 'bridge.json'));
      var latestClients = <IdeClientSnapshot>[];
      String? incomingMethod;
      Map<String, dynamic>? incomingParams;

      final server = CompanionBridgeServer(
        discoveryFileProvider: () async => discoveryFile,
        onClientsChanged: (clients) => latestClients = clients,
        onIncomingRpc: (clientId, method, params) async {
          incomingMethod = method;
          incomingParams = params;
          return <String, dynamic>{'ok': true, 'echo': method};
        },
      );

      try {
        final info = await server.start();
        expect(info.port, greaterThan(0));
        expect(await discoveryFile.exists(), isTrue);

        // 1. Reject missing/wrong token
        await expectLater(
          WebSocket.connect(
            info.wsUrl,
            headers: const {'X-FScrcpy-Token': 'wrong-token'},
          ),
          throwsA(isA<WebSocketException>()),
        );

        // 2. Reject browser Cross-Site WebSocket Hijacking (Origin header set)
        await expectLater(
          WebSocket.connect(
            info.wsUrl,
            headers: {
              'X-FScrcpy-Token': info.token,
              'Origin': 'https://evil.example.com',
            },
          ),
          throwsA(isA<WebSocketException>()),
        );

        // 3. Connect with valid token
        final socket = await WebSocket.connect(
          info.wsUrl,
          headers: {'X-FScrcpy-Token': info.token},
        );
        final responses = <Map<String, dynamic>>[];
        final sub = socket.listen((raw) {
          final msg = jsonDecode(raw as String) as Map<String, dynamic>;
          if (msg['method'] == 'ide.openSymbol') {
            // Mock IDE answering a server-initiated PSI jump request.
            socket.add(
              jsonEncode(<String, dynamic>{
                'jsonrpc': '2.0',
                'id': msg['id'],
                'result': <String, dynamic>{
                  'ok': true,
                  'projectName': 'ShopApp',
                  'filePath': '/repo/ShopApp/MainActivity.kt',
                  'lineNumber': 42,
                },
              }),
            );
          } else {
            responses.add(msg);
          }
        });

        // 4. Send ide.hello with 2 open Android Studio projects
        socket.add(
          jsonEncode(<String, dynamic>{
            'jsonrpc': '2.0',
            'id': 'h1',
            'method': 'ide.hello',
            'params': <String, dynamic>{
              'ideName': 'Android Studio',
              'ideVersion': '2026.2.1',
              'adbPath': r'C:\Android\Sdk\platform-tools\adb.exe',
              'projects': [
                <String, dynamic>{
                  'projectId': 'p1',
                  'name': 'ShopApp',
                  'basePath': r'D:\code\ShopApp',
                  'applicationIds': ['com.example.shop'],
                  'activeVariant': 'debug',
                  'gitBranch': 'feat/cart',
                  'gitCommit': 'abc1234',
                  'focused': true,
                },
                <String, dynamic>{
                  'projectId': 'p2',
                  'name': 'CoreSdk',
                  'basePath': r'D:\code\CoreSdk',
                  'applicationIds': ['com.example.sdk.demo'],
                  'focused': false,
                },
              ],
            },
          }),
        );

        await Future<void>.delayed(const Duration(milliseconds: 120));
        expect(latestClients, hasLength(1));
        expect(latestClients.first.ideVersion, '2026.2.1');
        expect(latestClients.first.focusedProject?.name, 'ShopApp');
        expect(latestClients.first.focusedProject?.gitBranch, 'feat/cart');
        expect(responses.any((r) => r['id'] == 'h1' && r['result']['ok'] == true), isTrue);

        // 5. IDE -> fScrcpy RPC
        socket.add(
          jsonEncode(<String, dynamic>{
            'jsonrpc': '2.0',
            'id': 'r1',
            'method': 'fscrcpy.launchMirror',
            'params': <String, dynamic>{'serial': '9defb867'},
          }),
        );
        await Future<void>.delayed(const Duration(milliseconds: 100));
        expect(incomingMethod, 'fscrcpy.launchMirror');
        expect(incomingParams?['serial'], '9defb867');
        expect(responses.any((r) => r['id'] == 'r1' && r['result']['ok'] == true), isTrue);

        // 6. fScrcpy -> IDE RPC (PSI jump)
        final ideRes = await server.sendRequestToIde(
          'ide.openSymbol',
          const <String, dynamic>{
            'className': 'com.example.shop.MainActivity',
            'lineNumber': 42,
          },
          preferredPackageName: 'com.example.shop',
        );
        expect(ideRes['ok'], isTrue);
        expect(ideRes['projectName'], 'ShopApp');
        expect(ideRes['lineNumber'], 42);

        await sub.cancel();
        await socket.close();
        await server.stop();

        // bridge.json cleaned up on shutdown while launcher.json hint stays
        expect(await discoveryFile.exists(), isFalse);
        expect(await File(p.join(tmp.path, 'launcher.json')).exists(), isTrue);
      } finally {
        await server.stop();
        if (await tmp.exists()) {
          await tmp.delete(recursive: true);
        }
      }
    });
  });

  group('CrashStackFrameRef', () {
    test('extracts non-framework frames before framework frames', () {
      final frames = CrashStackFrameRef.extractTopFrames(const [
        'at android.app.ActivityThread.main(ActivityThread.java:8100)',
        'at com.example.shop.CartActivity\$1.onClick(CartActivity.kt:77)',
      ]);
      expect(frames, hasLength(2));
      expect(frames.first.className, 'com.example.shop.CartActivity');
      expect(frames.first.fileName, 'CartActivity.kt');
      expect(frames.first.lineNumber, 77);
      expect(frames.last.isLikelyFrameworkFrame, isTrue);
    });
  });
}
