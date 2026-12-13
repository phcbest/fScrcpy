import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'adb_device_parser.dart';
import 'adb_protocol_exception.dart';
import 'adb_server_endpoint.dart';
import 'models/adb_device.dart';

/// Connection status emitted by the persistent `host:track-devices-l` watcher.
enum AdbTrackerStatus {
  connecting,
  connected,
  reconnecting,
  disconnected,
}

/// Snapshot event emitted by [AdbSocketClient.watchDevices].
class AdbTrackerEvent {
  const AdbTrackerEvent({
    required this.status,
    required this.devices,
    this.errorMessage,
  });

  final AdbTrackerStatus status;
  final List<AdbDeviceRaw> devices;
  final String? errorMessage;
}

/// Low-level framed TCP connection to ADB server (default 127.0.0.1:5037).
///
/// Handles arbitrary TCP packet fragmentation and coalescing safely via an
/// internal byte chunk queue so protocol reads never split or drop bytes.
class AdbSocketConnection {
  AdbSocketConnection(this._socket) {
    _subscription = _socket.listen(
      _onData,
      onError: _onError,
      onDone: _onDone,
      cancelOnError: false,
    );
  }

  final Socket _socket;
  late final StreamSubscription<Uint8List> _subscription;

  final Queue<Uint8List> _chunks = Queue<Uint8List>();
  int _headOffset = 0;
  int _bufferedBytes = 0;

  bool _isDone = false;
  bool _isClosed = false;
  Object? _streamError;

  int? _waitingByteCount;
  bool _waitingForEof = false;
  Completer<Uint8List>? _pendingCompleter;
  StreamController<Uint8List>? _rawStreamController;

  static Uint8List encodeCommand(String command) {
    final payload = utf8.encode(command);
    final lengthHex = payload.length.toRadixString(16).padLeft(4, '0');
    final header = ascii.encode(lengthHex);
    final frame = Uint8List(header.length + payload.length);
    frame.setRange(0, header.length, header);
    frame.setRange(header.length, frame.length, payload);
    return frame;
  }

  Future<void> sendCommand(
    String command, {
    Duration timeout = const Duration(seconds: 10),
  }) async {
    if (_isClosed) {
      throw const AdbException('Cannot send command on a closed ADB socket.');
    }
    _socket.add(encodeCommand(command));
    await _socket.flush().timeout(
      timeout,
      onTimeout: () => throw AdbTimeoutException(
        'Timed out flushing ADB command "$command".',
      ),
    );
    await readStatus(timeout: timeout);
  }

  /// Writes raw binary bytes to the underlying ADB socket (used by `sync:`).
  Future<void> writeRaw(
    List<int> bytes, {
    bool flush = false,
    Duration timeout = const Duration(seconds: 15),
  }) async {
    if (_isClosed) {
      throw const AdbException('Cannot write on a closed ADB socket.');
    }
    _socket.add(bytes);
    if (flush) {
      await this.flush(timeout: timeout);
    }
  }

  /// Streams binary chunks directly into the underlying socket using native
  /// Dart VM / OS TCP backpressure (no stop-and-wait flush stalls).
  Future<void> addStream(Stream<List<int>> stream) async {
    if (_isClosed) {
      throw const AdbException('Cannot stream on a closed ADB socket.');
    }
    await _socket.addStream(stream);
  }

  /// Flushes buffered outgoing bytes on the underlying socket.
  Future<void> flush({
    Duration timeout = const Duration(seconds: 20),
  }) async {
    if (_isClosed) {
      throw const AdbException('Cannot flush a closed ADB socket.');
    }
    await _socket.flush().timeout(
      timeout,
      onTimeout: () => throw const AdbTimeoutException(
        'Timed out flushing raw ADB payload.',
      ),
    );
  }

  Future<void> readStatus({
    Duration timeout = const Duration(seconds: 10),
  }) async {
    final statusBytes = await readExact(4, timeout: timeout);
    final status = ascii.decode(statusBytes, allowInvalid: true);
    if (status == 'OKAY') {
      return;
    }
    if (status == 'FAIL') {
      final errBytes = await readHexLengthPrefixed(timeout: timeout);
      final errMsg = utf8.decode(errBytes, allowMalformed: true).trim();
      throw AdbCommandFailedException(
        errMsg.isEmpty ? 'ADB server returned FAIL.' : errMsg,
      );
    }
    throw AdbException('Unexpected ADB protocol status: "$status".');
  }

  Future<Uint8List> readHexLengthPrefixed({Duration? timeout}) async {
    final headerBytes = await readExact(4, timeout: timeout);
    final hexLen = ascii.decode(headerBytes, allowInvalid: true);
    final length = int.tryParse(hexLen, radix: 16);
    if (length == null || length < 0) {
      throw AdbException('Invalid ADB hex length header: "$hexLen".');
    }
    if (length == 0) {
      return Uint8List(0);
    }
    return readExact(length, timeout: timeout);
  }

  Future<Uint8List> readExact(int count, {Duration? timeout}) {
    if (count < 0) {
      throw ArgumentError.value(count, 'count', 'Must be non-negative');
    }
    if (count == 0) {
      return Future<Uint8List>.value(Uint8List(0));
    }
    if (_pendingCompleter != null) {
      throw StateError('Concurrent reads on the same ADB socket are invalid.');
    }
    if (_bufferedBytes >= count) {
      return Future<Uint8List>.value(_takeBytes(count));
    }
    if (_streamError != null) {
      return Future<Uint8List>.error(
        AdbException('ADB socket error while reading.', _streamError),
      );
    }
    if (_isDone) {
      return Future<Uint8List>.error(
        AdbException(
          'ADB socket closed unexpectedly (needed $count bytes, had $_bufferedBytes).',
        ),
      );
    }

    final completer = Completer<Uint8List>();
    _waitingByteCount = count;
    _waitingForEof = false;
    _pendingCompleter = completer;

    if (timeout == null) {
      return completer.future;
    }
    return completer.future.timeout(
      timeout,
      onTimeout: () {
        if (identical(_pendingCompleter, completer)) {
          _clearPending();
        }
        throw AdbTimeoutException('Timed out reading $count bytes from ADB.');
      },
    );
  }

  Future<Uint8List> readToEnd({
    Duration timeout = const Duration(seconds: 15),
  }) {
    if (_pendingCompleter != null) {
      throw StateError('Concurrent reads on the same ADB socket are invalid.');
    }
    if (_streamError != null) {
      return Future<Uint8List>.error(
        AdbException('ADB socket error while reading stream.', _streamError),
      );
    }
    if (_isDone) {
      return Future<Uint8List>.value(_takeBytes(_bufferedBytes));
    }

    final completer = Completer<Uint8List>();
    _waitingByteCount = null;
    _waitingForEof = true;
    _pendingCompleter = completer;

    return completer.future.timeout(
      timeout,
      onTimeout: () {
        if (identical(_pendingCompleter, completer)) {
          _clearPending();
        }
        throw const AdbTimeoutException('Timed out reading ADB response stream.');
      },
    );
  }

  /// Transitions this connection into continuous raw-byte streaming mode after
  /// ADB handshake commands (`host:transport` + `shell:...`) have succeeded.
  Stream<Uint8List> streamRawBytes() {
    if (_pendingCompleter != null || _rawStreamController != null) {
      throw StateError('Connection is already being read.');
    }
    late final StreamController<Uint8List> controller;
    controller = StreamController<Uint8List>(
      onListen: () {
        if (_bufferedBytes > 0) {
          controller.add(_takeBytes(_bufferedBytes));
        }
        if (_streamError != null) {
          controller.addError(
            AdbException('ADB socket error while streaming.', _streamError),
          );
        }
        if (_isDone && !controller.isClosed) {
          unawaited(controller.close());
        }
      },
      onCancel: () {
        _rawStreamController = null;
        unawaited(close());
      },
    );
    _rawStreamController = controller;
    return controller.stream;
  }

  Future<void> close() async {
    if (_isClosed) return;
    _isClosed = true;
    _isDone = true;

    final pending = _pendingCompleter;
    _clearPending();
    if (pending != null && !pending.isCompleted) {
      pending.completeError(const AdbException('ADB socket closed.'));
    }

    final rawStream = _rawStreamController;
    _rawStreamController = null;
    if (rawStream != null && !rawStream.isClosed) {
      unawaited(rawStream.close());
    }

    try {
      await _subscription.cancel();
    } catch (_) {}
    try {
      _socket.destroy();
    } catch (_) {}
  }

  void _onData(Uint8List chunk) {
    if (chunk.isEmpty) return;
    final rawStream = _rawStreamController;
    if (rawStream != null) {
      if (!rawStream.isClosed) {
        rawStream.add(chunk);
      }
      return;
    }
    _chunks.addLast(chunk);
    _bufferedBytes += chunk.length;
    _tryCompletePending();
  }

  void _onError(Object error, StackTrace stackTrace) {
    _streamError = error;
    final rawStream = _rawStreamController;
    if (rawStream != null && !rawStream.isClosed) {
      rawStream.addError(
        AdbException('ADB socket transport error.', error),
        stackTrace,
      );
      unawaited(rawStream.close());
      _rawStreamController = null;
    }
    final pending = _pendingCompleter;
    _clearPending();
    if (pending != null && !pending.isCompleted) {
      pending.completeError(
        AdbException('ADB socket transport error.', error),
        stackTrace,
      );
    }
  }

  void _onDone() {
    _isDone = true;
    final rawStream = _rawStreamController;
    if (rawStream != null) {
      _rawStreamController = null;
      if (!rawStream.isClosed) {
        unawaited(rawStream.close());
      }
      return;
    }
    final pending = _pendingCompleter;
    if (pending == null || pending.isCompleted) {
      return;
    }

    if (_waitingForEof) {
      _clearPending();
      pending.complete(_takeBytes(_bufferedBytes));
      return;
    }

    final needed = _waitingByteCount ?? 0;
    if (_bufferedBytes >= needed) {
      _clearPending();
      pending.complete(_takeBytes(needed));
    } else {
      _clearPending();
      pending.completeError(
        AdbException(
          'ADB socket closed before receiving $needed bytes (got $_bufferedBytes).',
        ),
      );
    }
  }

  void _tryCompletePending() {
    final pending = _pendingCompleter;
    if (pending == null || pending.isCompleted || _waitingForEof) {
      return;
    }
    final needed = _waitingByteCount;
    if (needed != null && _bufferedBytes >= needed) {
      _clearPending();
      pending.complete(_takeBytes(needed));
    }
  }

  void _clearPending() {
    _pendingCompleter = null;
    _waitingByteCount = null;
    _waitingForEof = false;
  }

  Uint8List _takeBytes(int count) {
    if (count == 0) return Uint8List(0);
    final result = Uint8List(count);
    var written = 0;

    while (written < count && _chunks.isNotEmpty) {
      final head = _chunks.first;
      final available = head.length - _headOffset;
      final toCopy = (count - written) < available ? (count - written) : available;

      result.setRange(written, written + toCopy, head, _headOffset);
      written += toCopy;
      _bufferedBytes -= toCopy;
      _headOffset += toCopy;

      if (_headOffset >= head.length) {
        _chunks.removeFirst();
        _headOffset = 0;
      }
    }

    return result;
  }
}

/// High-level ADB client talking directly to an ADB daemon (default 127.0.0.1:5037)
/// with support for custom/environment ports and automatic conflict fallback.
class AdbSocketClient {
  AdbSocketClient({
    this.host = AdbServerEndpoint.defaultHost,
    this.port = AdbServerEndpoint.defaultPort,
    this.adbPathProvider,
    this.endpointProvider,
    this.autoFallbackPortProvider,
    this.onActiveEndpointChanged,
  });

  final String host;
  final int port;
  final String? Function()? adbPathProvider;
  final AdbServerEndpoint Function()? endpointProvider;
  final bool Function()? autoFallbackPortProvider;
  final void Function(AdbServerEndpoint endpoint)? onActiveEndpointChanged;

  Future<void>? _startingServerFuture;
  int? _startingServerPort;
  AdbServerEndpoint? _fallbackBaseEndpoint;
  AdbServerEndpoint? _fallbackEndpoint;
  AdbServerEndpoint? _lastNotifiedEndpoint;

  /// Configured endpoint before any runtime conflict fallback.
  AdbServerEndpoint get configuredEndpoint =>
      endpointProvider?.call() ?? AdbServerEndpoint(host: host, port: port);

  /// Active endpoint currently in use (reflecting any active conflict fallback).
  AdbServerEndpoint get activeEndpoint {
    final configured = configuredEndpoint;
    if (_fallbackEndpoint != null && _fallbackBaseEndpoint == configured) {
      return _fallbackEndpoint!;
    }
    return configured;
  }

  /// Clears any cached fallback port (e.g. after user updates endpoint config).
  void resetEndpointFallback() {
    _fallbackBaseEndpoint = null;
    _fallbackEndpoint = null;
    _notifyActiveEndpoint(configuredEndpoint);
  }

  void _notifyActiveEndpoint(AdbServerEndpoint endpoint) {
    if (_lastNotifiedEndpoint == endpoint) return;
    _lastNotifiedEndpoint = endpoint;
    onActiveEndpointChanged?.call(endpoint);
  }

  Future<AdbSocketConnection> openConnection({
    bool autoStartServer = true,
    Duration timeout = const Duration(seconds: 5),
    AdbServerEndpoint? endpointOverride,
  }) async {
    final target = endpointOverride ?? activeEndpoint;
    try {
      final socket = await Socket.connect(
        target.host,
        target.port,
        timeout: timeout,
      );
      try {
        socket.setOption(SocketOption.tcpNoDelay, true);
      } catch (_) {}
      return AdbSocketConnection(socket);
    } on SocketException catch (e) {
      if (!autoStartServer || !target.isLoopback) {
        throw AdbServerUnavailableException(
          'Unable to connect to ADB server at ${target.address}.',
          e,
        );
      }
      await _ensureServerStarted(target);
      try {
        final socket = await Socket.connect(
          target.host,
          target.port,
          timeout: timeout,
        );
        try {
          socket.setOption(SocketOption.tcpNoDelay, true);
        } catch (_) {}
        return AdbSocketConnection(socket);
      } on SocketException catch (retryError) {
        throw AdbServerUnavailableException(
          'ADB server is still unreachable at ${target.address} after start-server.',
          retryError,
        );
      }
    }
  }

  Future<void> _ensureServerStarted(AdbServerEndpoint target) {
    final existing = _startingServerFuture;
    if (existing != null && _startingServerPort == target.port) {
      return existing;
    }

    _startingServerPort = target.port;
    final future = _startAdbServerImpl(target).whenComplete(() {
      if (_startingServerPort == target.port) {
        _startingServerFuture = null;
        _startingServerPort = null;
      }
    });
    _startingServerFuture = future;
    return future;
  }

  Future<void> _startAdbServerImpl(AdbServerEndpoint target) async {
    if (!target.isLoopback) {
      throw AdbServerUnavailableException(
        'Cannot auto-start remote ADB server at ${target.address}.',
      );
    }
    final adbPath = adbPathProvider?.call();
    if (adbPath == null || adbPath.isEmpty) {
      throw const AdbServerUnavailableException(
        'ADB server is not running and no adb executable path is configured.',
      );
    }
    try {
      final result = await Process.run(
        adbPath,
        [...target.toAdbCliPrefixArgs(), 'start-server'],
        environment: target.buildProcessEnvironment(adbExecutablePath: adbPath),
        stdoutEncoding: const Utf8Codec(allowMalformed: true),
        stderrEncoding: const Utf8Codec(allowMalformed: true),
      ).timeout(const Duration(seconds: 10));

      if (result.exitCode != 0) {
        throw AdbServerUnavailableException(
          'adb -P ${target.port} start-server failed (exit ${result.exitCode}): ${result.stderr}',
        );
      }
    } on TimeoutException {
      throw AdbTimeoutException(
        'Timed out waiting for adb -P ${target.port} start-server.',
      );
    } on ProcessException catch (e) {
      throw AdbServerUnavailableException(
        'Failed to launch adb start-server on port ${target.port}.',
        e,
      );
    }
  }

  /// Probes [endpoint] with `host:version` to verify a valid ADB server responds.
  Future<int> probeServerVersion(
    AdbServerEndpoint endpoint, {
    bool autoStartServer = false,
    Duration timeout = const Duration(seconds: 4),
  }) async {
    final conn = await openConnection(
      autoStartServer: autoStartServer,
      timeout: timeout,
      endpointOverride: endpoint,
    );
    try {
      await conn.sendCommand('host:version', timeout: timeout);
      final bytes = await conn.readHexLengthPrefixed(timeout: timeout);
      final hex = ascii.decode(bytes, allowInvalid: true).trim();
      final version = int.tryParse(hex, radix: 16) ?? 0;
      if (version <= 0) {
        throw AdbException(
          'Unexpected host:version response from ${endpoint.address}: "$hex"',
        );
      }
      return version;
    } finally {
      await conn.close();
    }
  }

  Future<bool> _isLocalPortAvailable(int candidatePort) async {
    ServerSocket? probe;
    try {
      probe = await ServerSocket.bind(
        InternetAddress.loopbackIPv4,
        candidatePort,
      );
      return true;
    } on SocketException {
      return false;
    } finally {
      await probe?.close();
    }
  }

  Future<AdbServerEndpoint?> _tryAutoFallbackEndpoint(
    AdbServerEndpoint base,
  ) async {
    if (!base.isLoopback) return null;
    if (!(autoFallbackPortProvider?.call() ?? false)) return null;

    for (final candidatePort in AdbServerEndpoint.fallbackPortCandidates) {
      if (candidatePort == base.port) continue;
      final candidate = AdbServerEndpoint(
        host: base.host,
        port: candidatePort,
        source: AdbEndpointSource.fallback,
      );

      // 1) Reuse if a healthy ADB server is already listening on this port.
      try {
        await probeServerVersion(
          candidate,
          autoStartServer: false,
          timeout: const Duration(milliseconds: 600),
        );
        _fallbackBaseEndpoint = base;
        _fallbackEndpoint = candidate;
        _notifyActiveEndpoint(candidate);
        return candidate;
      } catch (_) {
        // Not an active ADB server yet.
      }

      // 2) If port is completely free, spin up an isolated ADB server on it.
      if (!await _isLocalPortAvailable(candidatePort)) {
        continue;
      }
      try {
        await probeServerVersion(
          candidate,
          autoStartServer: true,
          timeout: const Duration(seconds: 4),
        );
        _fallbackBaseEndpoint = base;
        _fallbackEndpoint = candidate;
        _notifyActiveEndpoint(candidate);
        return candidate;
      } catch (_) {
        // Try next candidate port.
      }
    }
    return null;
  }

  /// Queries ADB server protocol version via `host:version`.
  Future<int> getServerVersion() async {
    return probeServerVersion(activeEndpoint, autoStartServer: true);
  }

  /// Connects to a wireless ADB endpoint (`host:port`) via 5037 protocol.
  Future<String> connectWireless(String address) async {
    final normalized = address.trim();
    if (normalized.isEmpty) {
      throw const AdbException('Wireless address cannot be empty.');
    }
    final conn = await openConnection();
    try {
      await conn.sendCommand(
        'host:connect:$normalized',
        timeout: const Duration(seconds: 12),
      );
      final bytes = await conn.readHexLengthPrefixed(
        timeout: const Duration(seconds: 12),
      );
      return utf8.decode(bytes, allowMalformed: true).trim();
    } finally {
      await conn.close();
    }
  }

  /// Disconnects a wireless ADB endpoint (`host:port`) via 5037 protocol.
  Future<String> disconnectWireless(String address) async {
    final normalized = address.trim();
    final conn = await openConnection();
    try {
      await conn.sendCommand('host:disconnect:$normalized');
      final bytes = await conn.readHexLengthPrefixed(
        timeout: const Duration(seconds: 5),
      );
      return utf8.decode(bytes, allowMalformed: true).trim();
    } finally {
      await conn.close();
    }
  }

  /// Executes a non-interactive shell command on [serial] over 5037 TCP.
  Future<String> shell(
    String serial,
    String command, {
    Duration timeout = const Duration(seconds: 10),
  }) async {
    final conn = await openConnection();
    try {
      await conn.sendCommand('host:transport:$serial', timeout: timeout);
      await conn.sendCommand('shell:$command', timeout: timeout);
      final bytes = await conn.readToEnd(timeout: timeout);
      return utf8.decode(bytes, allowMalformed: true);
    } finally {
      await conn.close();
    }
  }

  /// Executes a raw binary command via ADB `exec:` (preserves exact bytes such as PNG).
  Future<Uint8List> execRaw(
    String serial,
    String command, {
    Duration timeout = const Duration(seconds: 15),
  }) async {
    final conn = await openConnection();
    try {
      await conn.sendCommand('host:transport:$serial', timeout: timeout);
      await conn.sendCommand('exec:$command', timeout: timeout);
      return await conn.readToEnd(timeout: timeout);
    } finally {
      await conn.close();
    }
  }

  /// Executes an ADB `exec:` command while streaming [localFilePath] directly
  /// into its stdin via native OS-backpressured `Socket.addStream` (zero
  /// stop-and-wait flush stalls) to saturate USB/Wi-Fi bandwidth, then reads
  /// stdout to EOF.
  ///
  /// Used for zero-subprocess, zero-temp-copy APK streaming installs via
  /// `cmd package install -r -d -S <size>` and `install-write`.
  Future<String> execWithFileInput({
    required String serial,
    required String command,
    required String localFilePath,
    void Function(int sentBytes, int totalBytes)? onProgress,
    void Function()? onUploadComplete,
    Duration handshakeTimeout = const Duration(seconds: 10),
    Duration responseTimeout = const Duration(minutes: 3),
  }) async {
    final file = File(localFilePath);
    if (!await file.exists()) {
      throw AdbException('Local file does not exist: $localFilePath');
    }
    final totalBytes = await file.length();

    final conn = await openConnection(timeout: handshakeTimeout);
    try {
      await conn.sendCommand('host:transport:$serial', timeout: handshakeTimeout);
      await conn.sendCommand('exec:$command', timeout: handshakeTimeout);

      onProgress?.call(0, totalBytes);

      var sent = 0;
      var writeAbortedEarly = false;

      Stream<List<int>> meteredFileStream() async* {
        await for (final chunk in file.openRead(0, totalBytes)) {
          if (chunk.isEmpty) continue;
          final remaining = totalBytes - sent;
          if (remaining <= 0) break;
          final slice = chunk.length <= remaining
              ? chunk
              : chunk.sublist(0, remaining);
          sent += slice.length;
          yield slice;
          onProgress?.call(sent, totalBytes);
        }
      }

      try {
        await conn.addStream(meteredFileStream());
      } on SocketException {
        // Remote command may have rejected early (e.g. insufficient storage)
        // and printed a diagnostic message before closing stdin.
        writeAbortedEarly = true;
      }

      if (!writeAbortedEarly) {
        await conn.flush(timeout: const Duration(seconds: 30));
        onUploadComplete?.call();
      }

      final outBytes = await conn.readToEnd(timeout: responseTimeout);
      return utf8.decode(outBytes, allowMalformed: true).trim();
    } finally {
      await conn.close();
    }
  }

  /// Opens a live streaming shell command over 5037 TCP and emits decoded lines.
  ///
  /// Cancelling the returned subscription immediately closes the underlying TCP
  /// socket so long-running device commands (such as `logcat`) exit cleanly.
  Stream<String> watchShellLines(
    String serial,
    String command, {
    Duration connectTimeout = const Duration(seconds: 8),
  }) {
    late final StreamController<String> controller;
    AdbSocketConnection? activeConn;
    StreamSubscription<String>? lineSub;
    var cancelled = false;

    Future<void> start() async {
      try {
        final conn = await openConnection(
          autoStartServer: false,
          timeout: connectTimeout,
        );
        if (cancelled) {
          await conn.close();
          return;
        }
        activeConn = conn;
        await conn.sendCommand('host:transport:$serial', timeout: connectTimeout);
        await conn.sendCommand('shell:$command', timeout: connectTimeout);
        if (cancelled) {
          await conn.close();
          return;
        }

        final lines = conn
            .streamRawBytes()
            .cast<List<int>>()
            .transform(const Utf8Decoder(allowMalformed: true))
            .transform(const LineSplitter());
        lineSub = lines.listen(
          (line) {
            if (!controller.isClosed) {
              controller.add(line);
            }
          },
          onError: (Object error, StackTrace stackTrace) {
            if (!controller.isClosed) {
              controller.addError(error, stackTrace);
            }
          },
          onDone: () {
            if (!controller.isClosed) {
              unawaited(controller.close());
            }
          },
        );
      } catch (e, st) {
        if (!cancelled && !controller.isClosed) {
          controller.addError(e, st);
          unawaited(controller.close());
        }
        final conn = activeConn;
        activeConn = null;
        if (conn != null) {
          await conn.close();
        }
      }
    }

    controller = StreamController<String>(
      onListen: () {
        unawaited(start());
      },
      onCancel: () async {
        cancelled = true;
        await lineSub?.cancel();
        lineSub = null;
        final conn = activeConn;
        activeConn = null;
        if (conn != null) {
          await conn.close();
        }
      },
    );

    return controller.stream;
  }

  /// Opens a persistent `host:track-devices-l` stream with automatic backoff reconnect.
  Stream<AdbTrackerEvent> watchDevices() {
    late final StreamController<AdbTrackerEvent> controller;
    var cancelled = false;
    AdbSocketConnection? activeConnection;

    Future<void> runLoop() async {
      var retryDelay = const Duration(seconds: 1);

      while (!cancelled) {
        if (!controller.isClosed) {
          controller.add(
            AdbTrackerEvent(
              status: retryDelay.inSeconds == 1
                  ? AdbTrackerStatus.connecting
                  : AdbTrackerStatus.reconnecting,
              devices: const [],
            ),
          );
        }

        var handshakeSucceeded = false;
        final attemptEndpoint = activeEndpoint;
        try {
          final conn = await openConnection(
            autoStartServer: true,
            endpointOverride: attemptEndpoint,
          );
          if (cancelled) {
            await conn.close();
            break;
          }
          activeConnection = conn;

          await conn.sendCommand('host:track-devices-l');
          handshakeSucceeded = true;
          _notifyActiveEndpoint(attemptEndpoint);
          retryDelay = const Duration(seconds: 1);

          while (!cancelled) {
            final payloadBytes = await conn.readHexLengthPrefixed();
            final payload = utf8.decode(payloadBytes, allowMalformed: true);
            final devices = AdbDeviceParser.parseTrackDevicesLong(payload);

            if (!controller.isClosed) {
              controller.add(
                AdbTrackerEvent(
                  status: AdbTrackerStatus.connected,
                  devices: devices,
                ),
              );
            }
          }
        } catch (e) {
          if (cancelled) break;
          if (!handshakeSucceeded) {
            final fallback = await _tryAutoFallbackEndpoint(configuredEndpoint);
            if (fallback != null && !cancelled) {
              retryDelay = const Duration(seconds: 1);
              continue;
            }
          }
          if (!controller.isClosed) {
            controller.add(
              AdbTrackerEvent(
                status: AdbTrackerStatus.reconnecting,
                devices: const [],
                errorMessage: e.toString(),
              ),
            );
          }
          await Future<void>.delayed(retryDelay);
          final nextSeconds = (retryDelay.inSeconds * 2).clamp(1, 8);
          retryDelay = Duration(seconds: nextSeconds);
        } finally {
          final conn = activeConnection;
          activeConnection = null;
          if (conn != null) {
            await conn.close();
          }
        }
      }

      if (!controller.isClosed) {
        await controller.close();
      }
    }

    controller = StreamController<AdbTrackerEvent>(
      onListen: () {
        unawaited(runLoop());
      },
      onCancel: () async {
        cancelled = true;
        final conn = activeConnection;
        activeConnection = null;
        if (conn != null) {
          await conn.close();
        }
      },
    );

    return controller.stream;
  }
}
