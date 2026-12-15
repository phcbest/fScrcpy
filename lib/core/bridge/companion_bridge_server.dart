import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:path/path.dart' as p;

import '../app_version.dart';
import 'companion_bridge_models.dart';

typedef BridgeIncomingRpcHandler = Future<Map<String, dynamic>> Function(
  String clientId,
  String method,
  Map<String, dynamic> params,
);

class _ConnectedClient {
  _ConnectedClient({
    required this.clientId,
    required this.socket,
  });

  final String clientId;
  final WebSocket socket;
  IdeClientSnapshot? snapshot;
}

/// Lightweight loopback-only JSON-RPC 2.0 WebSocket server hosted by fScrcpy.
///
/// Security model:
/// - Listens strictly on `127.0.0.1` with an ephemeral OS-assigned port (`0`).
/// - Rejects browser `Origin` headers to prevent Cross-Site WebSocket Hijacking.
/// - Requires a 256-bit cryptographically random token (`X-FScrcpy-Token`) written
///   to `~/.fscrcpy/bridge.json` for local IDE plugins to discover automatically.
class CompanionBridgeServer {
  CompanionBridgeServer({
    required this.onIncomingRpc,
    required this.onClientsChanged,
    this.discoveryFileProvider,
  });

  final BridgeIncomingRpcHandler onIncomingRpc;
  final void Function(List<IdeClientSnapshot> clients) onClientsChanged;
  final Future<File> Function()? discoveryFileProvider;

  HttpServer? _server;
  BridgeDiscoveryInfo? _discoveryInfo;
  File? _discoveryFile;
  final Map<String, _ConnectedClient> _clients = <String, _ConnectedClient>{};
  final Map<String, Completer<Map<String, dynamic>>> _pendingRequests =
      <String, Completer<Map<String, dynamic>>>{};
  int _clientSeq = 0;
  int _rpcSeq = 0;
  bool _disposed = false;

  BridgeDiscoveryInfo? get discoveryInfo => _discoveryInfo;
  bool get isRunning => _server != null;

  List<IdeClientSnapshot> get connectedClients {
    return List<IdeClientSnapshot>.unmodifiable([
      for (final c in _clients.values)
        if (c.snapshot != null) c.snapshot!,
    ]);
  }

  /// Resolves the canonical cross-platform discovery path: `~/.fscrcpy/bridge.json`.
  static File defaultDiscoveryFile() {
    final env = Platform.environment;
    final home = Platform.isWindows
        ? (env['USERPROFILE'] ?? env['HOME'] ?? Directory.systemTemp.path)
        : (env['HOME'] ?? Directory.systemTemp.path);
    return File(p.join(home, '.fscrcpy', 'bridge.json'));
  }

  static String _generateSecureToken() {
    final rng = Random.secure();
    final bytes = List<int>.generate(32, (_) => rng.nextInt(256));
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  /// Starts the loopback server and writes `~/.fscrcpy/bridge.json`.
  Future<BridgeDiscoveryInfo> start() async {
    if (_server != null && _discoveryInfo != null) {
      return _discoveryInfo!;
    }
    _disposed = false;

    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    _server = server;

    final token = _generateSecureToken();
    final info = BridgeDiscoveryInfo(
      protocolVersion: BridgeDiscoveryInfo.currentProtocolVersion,
      host: '127.0.0.1',
      port: server.port,
      token: token,
      pid: pid,
      executablePath: Platform.resolvedExecutable,
      appVersion: AppVersion.name,
      startedAt: DateTime.now().toUtc(),
    );
    _discoveryInfo = info;

    await _writeDiscoveryFile(info);
    server.listen(
      _handleHttpRequest,
      onError: (_) {},
      cancelOnError: false,
    );
    return info;
  }

  Future<void> _writeDiscoveryFile(BridgeDiscoveryInfo info) async {
    try {
      final file = discoveryFileProvider != null
          ? await discoveryFileProvider!()
          : defaultDiscoveryFile();
      _discoveryFile = file;
      if (!await file.parent.exists()) {
        await file.parent.create(recursive: true);
      }
      const encoder = JsonEncoder.withIndent('  ');
      await file.writeAsString(encoder.convert(info.toJson()), flush: true);
      // Persist launcher hint immediately on start so abrupt exits still allow
      // the Android Studio plugin to locate and auto-launch fScrcpy.
      final hintFile = File(p.join(file.parent.path, 'launcher.json'));
      await hintFile.writeAsString(
        jsonEncode(<String, dynamic>{
          'executablePath': Platform.resolvedExecutable,
          'updatedAt': DateTime.now().toUtc().toIso8601String(),
        }),
        flush: true,
      );
    } catch (_) {
      // Non-fatal: bridge still operates even if discovery file cannot be written.
    }
  }

  Future<void> _cleanupDiscoveryFile() async {
    final file = _discoveryFile;
    if (file == null) return;
    try {
      if (!await file.exists()) return;
      final raw = await file.readAsString();
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic> && decoded['pid'] == pid) {
        // Keep executablePath in a tiny sibling hint so the AS plugin can still
        // auto-launch fScrcpy even when fScrcpy is closed.
        final hintFile = File(p.join(file.parent.path, 'launcher.json'));
        await hintFile.writeAsString(
          jsonEncode(<String, dynamic>{
            'executablePath': Platform.resolvedExecutable,
            'updatedAt': DateTime.now().toUtc().toIso8601String(),
          }),
          flush: true,
        );
        await file.delete();
      }
    } catch (_) {}
  }

  Future<void> _handleHttpRequest(HttpRequest request) async {
    final info = _discoveryInfo;
    if (_disposed || info == null) {
      request.response.statusCode = HttpStatus.serviceUnavailable;
      await request.response.close();
      return;
    }

    // Reject browser cross-origin WebSocket attempts.
    final origin = request.headers.value('origin');
    if (origin != null && origin.trim().isNotEmpty) {
      request.response.statusCode = HttpStatus.forbidden;
      await request.response.close();
      return;
    }

    if (request.uri.path != '/bridge') {
      request.response.statusCode = HttpStatus.notFound;
      await request.response.close();
      return;
    }

    final headerToken = request.headers.value('x-fscrcpy-token')?.trim();
    if (headerToken != info.token) {
      request.response.statusCode = HttpStatus.unauthorized;
      await request.response.close();
      return;
    }

    if (!WebSocketTransformer.isUpgradeRequest(request)) {
      request.response.statusCode = HttpStatus.badRequest;
      await request.response.close();
      return;
    }

    try {
      final socket = await WebSocketTransformer.upgrade(request);
      socket.pingInterval = const Duration(seconds: 20);
      final clientId = 'ide_${++_clientSeq}';
      final client = _ConnectedClient(clientId: clientId, socket: socket);
      _clients[clientId] = client;

      socket.listen(
        (raw) => unawaited(_handleClientMessage(client, raw)),
        onDone: () => _handleClientDisconnected(clientId),
        onError: (_) => _handleClientDisconnected(clientId),
        cancelOnError: true,
      );
    } catch (_) {
      try {
        request.response.statusCode = HttpStatus.internalServerError;
        await request.response.close();
      } catch (_) {}
    }
  }

  Future<void> _handleClientMessage(
    _ConnectedClient client,
    Object? rawMessage,
  ) async {
    if (rawMessage is! String) return;
    Map<String, dynamic> msg;
    try {
      final decoded = jsonDecode(rawMessage);
      if (decoded is! Map<String, dynamic>) return;
      msg = decoded;
    } catch (_) {
      return;
    }

    // 1. Response to a request we previously sent to the IDE (`fScrcpy -> IDE`).
    if (!msg.containsKey('method') && msg.containsKey('id')) {
      final idStr = msg['id']?.toString();
      if (idStr != null) {
        final completer = _pendingRequests.remove(idStr);
        if (completer != null && !completer.isCompleted) {
          if (msg['error'] != null) {
            final errObj = msg['error'];
            final errMsg = errObj is Map
                ? (errObj['message']?.toString() ?? errObj.toString())
                : errObj.toString();
            completer.completeError(StateError(errMsg));
          } else {
            final res = msg['result'];
            completer.complete(
              res is Map<String, dynamic>
                  ? res
                  : <String, dynamic>{'value': res},
            );
          }
        }
      }
      return;
    }

    // 2. Incoming request or notification (`IDE -> fScrcpy`).
    final method = msg['method']?.toString().trim();
    if (method == null || method.isEmpty) return;
    final id = msg['id'];
    final rawParams = msg['params'];
    final params = rawParams is Map<String, dynamic>
        ? rawParams
        : const <String, dynamic>{};

    if (method == 'ide.hello' || method == 'ide.contextChanged') {
      _updateClientSnapshot(client, params);
      if (id != null) {
        _sendJson(client.socket, <String, dynamic>{
          'jsonrpc': '2.0',
          'id': id,
          'result': <String, dynamic>{
            'ok': true,
            'appVersion': AppVersion.name,
            'protocolVersion': BridgeDiscoveryInfo.currentProtocolVersion,
          },
        });
      }
      return;
    }

    if (method == 'ide.ping') {
      if (id != null) {
        _sendJson(client.socket, <String, dynamic>{
          'jsonrpc': '2.0',
          'id': id,
          'result': <String, dynamic>{'pong': true},
        });
      }
      return;
    }

    try {
      final result = await onIncomingRpc(client.clientId, method, params);
      if (id != null) {
        _sendJson(client.socket, <String, dynamic>{
          'jsonrpc': '2.0',
          'id': id,
          'result': result,
        });
      }
    } catch (e) {
      if (id != null) {
        _sendJson(client.socket, <String, dynamic>{
          'jsonrpc': '2.0',
          'id': id,
          'error': <String, dynamic>{
            'code': -32000,
            'message': e.toString(),
          },
        });
      }
    }
  }

  void _updateClientSnapshot(
    _ConnectedClient client,
    Map<String, dynamic> params,
  ) {
    final prev = client.snapshot;
    final rawProjects = params['projects'];
    final projects = <IdeProjectInfo>[];
    if (rawProjects is List) {
      for (final item in rawProjects) {
        if (item is Map<String, dynamic>) {
          projects.add(IdeProjectInfo.fromJson(item));
        }
      }
    }
    final adbRaw = params['adbPath']?.toString().trim();
    final nextSnapshot = IdeClientSnapshot(
      clientId: client.clientId,
      ideName: params['ideName']?.toString().trim().isNotEmpty == true
          ? params['ideName'].toString().trim()
          : (prev?.ideName ?? 'Android Studio'),
      ideVersion: params['ideVersion']?.toString().trim().isNotEmpty == true
          ? params['ideVersion'].toString().trim()
          : (prev?.ideVersion ?? ''),
      adbPath: (adbRaw != null && adbRaw.isNotEmpty) ? adbRaw : prev?.adbPath,
      projects: rawProjects is List
          ? List<IdeProjectInfo>.unmodifiable(projects)
          : (prev?.projects ?? const <IdeProjectInfo>[]),
      connectedAt: prev?.connectedAt ?? DateTime.now(),
    );
    client.snapshot = nextSnapshot;
    onClientsChanged(connectedClients);
  }

  void _handleClientDisconnected(String clientId) {
    final removed = _clients.remove(clientId);
    if (removed != null) {
      onClientsChanged(connectedClients);
    }
  }

  /// Sends a JSON-RPC 2.0 request to a connected IDE client (auto-selecting the
  /// client that owns [preferredPackageName], or the newest connected client).
  Future<Map<String, dynamic>> sendRequestToIde(
    String method,
    Map<String, dynamic> params, {
    String? preferredPackageName,
    Duration timeout = const Duration(seconds: 6),
  }) async {
    final client = _selectTargetClient(preferredPackageName);
    if (client == null) {
      throw StateError('No Android Studio Companion plugin is connected.');
    }

    final reqId = 'fsc_${++_rpcSeq}';
    final completer = Completer<Map<String, dynamic>>();
    _pendingRequests[reqId] = completer;

    _sendJson(client.socket, <String, dynamic>{
      'jsonrpc': '2.0',
      'id': reqId,
      'method': method,
      'params': params,
    });

    try {
      return await completer.future.timeout(timeout);
    } on TimeoutException {
      _pendingRequests.remove(reqId);
      throw TimeoutException('Android Studio plugin timed out on $method.');
    }
  }

  /// Broadcasts a one-way notification to all connected IDE clients.
  void broadcastNotification(String method, Map<String, dynamic> params) {
    for (final client in _clients.values) {
      _sendJson(client.socket, <String, dynamic>{
        'jsonrpc': '2.0',
        'method': method,
        'params': params,
      });
    }
  }

  _ConnectedClient? _selectTargetClient(String? preferredPackageName) {
    if (_clients.isEmpty) return null;
    final pkg = preferredPackageName?.trim();
    if (pkg != null && pkg.isNotEmpty) {
      for (final c in _clients.values) {
        final snap = c.snapshot;
        if (snap == null) continue;
        for (final proj in snap.projects) {
          if (proj.applicationIds.contains(pkg)) {
            return c;
          }
        }
      }
    }
    // Prefer client with a focused project, else latest connected.
    for (final c in _clients.values) {
      if (c.snapshot?.projects.any((p) => p.focused) == true) {
        return c;
      }
    }
    return _clients.values.last;
  }

  void _sendJson(WebSocket socket, Map<String, dynamic> payload) {
    try {
      socket.add(jsonEncode(payload));
    } catch (_) {}
  }

  Future<void> stop() async {
    _disposed = true;
    for (final completer in _pendingRequests.values) {
      if (!completer.isCompleted) {
        completer.completeError(StateError('Bridge server stopped.'));
      }
    }
    _pendingRequests.clear();

    final sockets = _clients.values.map((c) => c.socket).toList();
    _clients.clear();
    for (final s in sockets) {
      try {
        await s.close();
      } catch (_) {}
    }

    final srv = _server;
    _server = null;
    if (srv != null) {
      try {
        await srv.close(force: true);
      } catch (_) {}
    }
    await _cleanupDiscoveryFile();
    onClientsChanged(const <IdeClientSnapshot>[]);
  }
}
