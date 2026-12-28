import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

/// A physical Apple device (iPhone / iPad) attached over USB and reported by
/// the local `usbmuxd` daemon (`127.0.0.1:27015` on Windows or
/// `/var/run/usbmuxd` on macOS/Linux).
class UsbmuxdDevice {
  const UsbmuxdDevice({
    required this.deviceId,
    required this.udid,
    this.productId = 0,
    this.connectionType = 'USB',
  });

  final int deviceId;
  final String udid;
  final int productId;
  final String connectionType;

  /// Heuristic hint from Apple USB Product IDs (`0x129a`, `0x129f`, `0x12a2`,
  /// `0x12a3`, `0x12a4`, `0x12a5`, `0x12a6`, `0x12a9`, `0x12ab` are iPads).
  bool get looksLikeIpad =>
      productId == 0x129a ||
      productId == 0x129f ||
      (productId >= 0x12a2 && productId <= 0x12a6) ||
      productId == 0x12a9 ||
      productId == 0x12ab;

  String get defaultDisplayName {
    final shortUdid = udid.length > 8 ? udid.substring(0, 8) : udid;
    return looksLikeIpad ? 'iPad ($shortUdid)' : 'iPhone ($shortUdid)';
  }
}

/// Framed event decoded from `usbmuxd` v1 plist stream.
sealed class UsbmuxdEvent {
  const UsbmuxdEvent();
}

class UsbmuxdAttachedEvent extends UsbmuxdEvent {
  const UsbmuxdAttachedEvent(this.device);
  final UsbmuxdDevice device;
}

class UsbmuxdDetachedEvent extends UsbmuxdEvent {
  const UsbmuxdDetachedEvent(this.deviceId);
  final int deviceId;
}

class UsbmuxdResultEvent extends UsbmuxdEvent {
  const UsbmuxdResultEvent(this.number);
  final int number;
}

/// Low-level encoder/decoder for Apple's `usbmuxd` v1 XML-plist wire protocol.
///
/// Header layout (16 bytes, little-endian):
/// - `[0..3]`: total packet length (`16 + payload.length`)
/// - `[4..7]`: protocol version (`1` = plist)
/// - `[8..11]`: message type (`8` = plist)
/// - `[12..15]`: request tag
class UsbmuxdProtocol {
  const UsbmuxdProtocol._();

  static const int headerLength = 16;
  static const int versionPlist = 1;
  static const int messagePlist = 8;

  static int htons(int port) => ((port & 0xFF) << 8) | ((port >> 8) & 0xFF);

  static Uint8List encodePlistPacket(String xmlBody, {int tag = 1}) {
    final payload = utf8.encode(xmlBody);
    final totalLen = headerLength + payload.length;
    final out = Uint8List(totalLen);
    final bd = ByteData.sublistView(out);
    bd.setUint32(0, totalLen, Endian.little);
    bd.setUint32(4, versionPlist, Endian.little);
    bd.setUint32(8, messagePlist, Endian.little);
    bd.setUint32(12, tag, Endian.little);
    out.setRange(headerLength, totalLen, payload);
    return out;
  }

  static String buildListenPlist() => '''<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>BundleID</key><string>dev.fscrcpy.desktop</string>
  <key>ClientVersionString</key><string>fScrcpy</string>
  <key>MessageType</key><string>Listen</string>
  <key>ProgName</key><string>fScrcpy</string>
</dict>
</plist>''';

  static String buildConnectPlist({
    required int deviceId,
    required int remotePort,
  }) {
    final netPort = htons(remotePort);
    return '''<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>BundleID</key><string>dev.fscrcpy.desktop</string>
  <key>ClientVersionString</key><string>fScrcpy</string>
  <key>DeviceID</key><integer>$deviceId</integer>
  <key>MessageType</key><string>Connect</string>
  <key>PortNumber</key><integer>$netPort</integer>
  <key>ProgName</key><string>fScrcpy</string>
</dict>
</plist>''';
  }

  /// Parses an XML plist payload emitted by `usbmuxd` into a typed event.
  static UsbmuxdEvent? parsePlistPayload(String xml) {
    final msgType = _extractStringValue(xml, 'MessageType');
    if (msgType == 'Result') {
      final num = _extractIntValue(xml, 'Number') ?? -1;
      return UsbmuxdResultEvent(num);
    }
    if (msgType == 'Attached') {
      final deviceId = _extractIntValue(xml, 'DeviceID');
      final serial = _extractStringValue(xml, 'SerialNumber');
      if (deviceId == null || serial == null || serial.isEmpty) return null;
      final productId = _extractIntValue(xml, 'ProductID') ?? 0;
      final connType = _extractStringValue(xml, 'ConnectionType') ?? 'USB';
      if (connType.toLowerCase() != 'usb') {
        // Ignore network bonjour duplicates reported by newer Apple usbmuxd.
        return null;
      }
      return UsbmuxdAttachedEvent(
        UsbmuxdDevice(
          deviceId: deviceId,
          udid: serial,
          productId: productId,
          connectionType: connType,
        ),
      );
    }
    if (msgType == 'Detached') {
      final deviceId = _extractIntValue(xml, 'DeviceID');
      if (deviceId == null) return null;
      return UsbmuxdDetachedEvent(deviceId);
    }
    return null;
  }

  static String? _extractStringValue(String xml, String key) {
    final m = RegExp(
      '<key>${RegExp.escape(key)}</key>\\s*<string>([^<]*)</string>',
    ).firstMatch(xml);
    return m?.group(1)?.trim();
  }

  static int? _extractIntValue(String xml, String key) {
    final m = RegExp(
      '<key>${RegExp.escape(key)}</key>\\s*<integer>(-?\\d+)</integer>',
    ).firstMatch(xml);
    final raw = m?.group(1);
    return raw == null ? null : int.tryParse(raw);
  }
}

/// Incremental binary frame extractor for `usbmuxd` packet streams.
class UsbmuxdFrameDecoder {
  final BytesBuilder _buf = BytesBuilder(copy: false);

  /// Feeds raw socket bytes and returns all complete XML plist payloads found.
  List<String> addChunk(List<int> chunk) {
    _buf.add(chunk);
    var bytes = _buf.takeBytes();
    final out = <String>[];
    var offset = 0;

    while (bytes.length - offset >= UsbmuxdProtocol.headerLength) {
      final bd = ByteData.sublistView(bytes, offset);
      final packetLen = bd.getUint32(0, Endian.little);
      if (packetLen < UsbmuxdProtocol.headerLength || packetLen > 1024 * 1024) {
        // Corrupt stream; reset buffer cleanly.
        return out;
      }
      if (bytes.length - offset < packetLen) {
        break;
      }
      final payload = Uint8List.sublistView(
        bytes,
        offset + UsbmuxdProtocol.headerLength,
        offset + packetLen,
      );
      out.add(utf8.decode(payload, allowMalformed: true));
      offset += packetLen;
    }

    if (offset < bytes.length) {
      _buf.add(Uint8List.sublistView(bytes, offset));
    }
    return out;
  }
}

/// Pure-Dart client speaking directly to the host OS `usbmuxd` daemon for:
/// 1. Zero-polling real-time USB iPhone / iPad plug/unplug discovery (`Listen`).
/// 2. Direct USB TCP tunneling (`Connect`) for WebDriverAgent (`8100` / `9100`)
///    with zero external `iproxy` / `pymobiledevice3` / `go-ios` dependency.
class UsbmuxdClient {
  const UsbmuxdClient({
    this.windowsHost = '127.0.0.1',
    this.windowsPort = 27015,
    this.unixSocketPath = '/var/run/usbmuxd',
  });

  final String windowsHost;
  final int windowsPort;
  final String unixSocketPath;

  Future<Socket> openSocket({
    Duration timeout = const Duration(seconds: 2),
  }) async {
    if (Platform.isWindows) {
      return Socket.connect(windowsHost, windowsPort, timeout: timeout);
    }
    return Socket.connect(
      InternetAddress(unixSocketPath, type: InternetAddressType.unix),
      0,
      timeout: timeout,
    );
  }

  /// Opens a persistent `Listen` stream emitting live USB attach/detach events.
  Stream<UsbmuxdEvent> watchDevices() {
    final controller = StreamController<UsbmuxdEvent>();
    Socket? socket;
    StreamSubscription<Uint8List>? sub;

    Future<void> run() async {
      try {
        socket = await openSocket();
        socket!.add(
          UsbmuxdProtocol.encodePlistPacket(
            UsbmuxdProtocol.buildListenPlist(),
            tag: 1,
          ),
        );
        await socket!.flush();

        final decoder = UsbmuxdFrameDecoder();
        sub = socket!.listen(
          (chunk) {
            if (controller.isClosed) return;
            for (final xml in decoder.addChunk(chunk)) {
              final ev = UsbmuxdProtocol.parsePlistPayload(xml);
              if (ev != null && !controller.isClosed) {
                controller.add(ev);
              }
            }
          },
          onError: (Object err, StackTrace st) {
            if (!controller.isClosed) {
              controller.addError(err, st);
              unawaited(controller.close());
            }
          },
          onDone: () {
            if (!controller.isClosed) {
              unawaited(controller.close());
            }
          },
        );
      } catch (e, st) {
        if (!controller.isClosed) {
          controller.addError(e, st);
          unawaited(controller.close());
        }
      }
    }

    controller.onCancel = () async {
      await sub?.cancel();
      socket?.destroy();
    };

    unawaited(run());
    return controller.stream;
  }

  /// Opens a raw tunneled socket to [remotePort] on USB device [deviceId].
  Future<({Socket socket, Uint8List initialBytes})> connectToDevicePort({
    required int deviceId,
    required int remotePort,
    Duration timeout = const Duration(seconds: 4),
  }) async {
    final socket = await openSocket(timeout: timeout);
    socket.add(
      UsbmuxdProtocol.encodePlistPacket(
        UsbmuxdProtocol.buildConnectPlist(
          deviceId: deviceId,
          remotePort: remotePort,
        ),
        tag: 2,
      ),
    );
    await socket.flush();

    final completer = Completer<({Socket socket, Uint8List initialBytes})>();
    final buf = BytesBuilder(copy: false);
    late final StreamSubscription<Uint8List> sub;

    sub = socket.listen(
      (chunk) {
        buf.add(chunk);
        final bytes = buf.toBytes();
        if (bytes.length < UsbmuxdProtocol.headerLength) return;
        final packetLen =
            ByteData.sublistView(bytes).getUint32(0, Endian.little);
        if (bytes.length < packetLen) return;

        final xml = utf8.decode(
          Uint8List.sublistView(bytes, UsbmuxdProtocol.headerLength, packetLen),
          allowMalformed: true,
        );
        final ev = UsbmuxdProtocol.parsePlistPayload(xml);
        final trailing = bytes.length > packetLen
            ? Uint8List.fromList(bytes.sublist(packetLen))
            : Uint8List(0);

        if (!completer.isCompleted) {
          if (ev is UsbmuxdResultEvent && ev.number == 0) {
            // Pause stream before caller attaches its own listener!
            sub.pause();
            completer.complete((socket: socket, initialBytes: trailing));
          } else {
            final code = ev is UsbmuxdResultEvent ? ev.number : -1;
            socket.destroy();
            completer.completeError(
              SocketException('usbmuxd Connect failed (code=$code)'),
            );
          }
        }
      },
      onError: (Object err, StackTrace st) {
        if (!completer.isCompleted) {
          socket.destroy();
          completer.completeError(err, st);
        }
      },
      onDone: () {
        if (!completer.isCompleted) {
          socket.destroy();
          completer.completeError(
            const SocketException('usbmuxd closed before Connect reply'),
          );
        }
      },
    );

    try {
      final result = await completer.future.timeout(timeout);
      // Note: Dart Socket is single-subscription; caller uses UsbmuxdTunnelProxy
      // which pipes via a dedicated helper below. Wait — let's close sub safely
      // only if cancelled. Actually to avoid single-subscription error, expose
      // pipeClientSocket directly!
      unawaited(sub.cancel());
      return result;
    } catch (_) {
      await sub.cancel();
      socket.destroy();
      rethrow;
    }
  }

  /// Bridges an already-accepted local TCP [client] socket straight to
  /// [remotePort] on USB device [deviceId] over `usbmuxd` (handles the
  /// single-subscription handshake seamlessly!).
  Future<void> bridgeSocketToDevicePort({
    required Socket client,
    required int deviceId,
    required int remotePort,
    Duration timeout = const Duration(seconds: 4),
  }) async {
    Socket? remote;
    try {
      remote = await openSocket(timeout: timeout);
      remote.add(
        UsbmuxdProtocol.encodePlistPacket(
          UsbmuxdProtocol.buildConnectPlist(
            deviceId: deviceId,
            remotePort: remotePort,
          ),
          tag: 2,
        ),
      );
      await remote.flush();

      var handshakeDone = false;
      final pendingHeader = BytesBuilder(copy: false);
      StreamSubscription<Uint8List>? clientSub;

      void closeBoth() {
        unawaited(clientSub?.cancel());
        try {
          client.destroy();
        } catch (_) {}
        try {
          remote?.destroy();
        } catch (_) {}
      }

      remote.listen(
        (chunk) {
          if (!handshakeDone) {
            pendingHeader.add(chunk);
            final bytes = pendingHeader.toBytes();
            if (bytes.length < UsbmuxdProtocol.headerLength) return;
            final packetLen =
                ByteData.sublistView(bytes).getUint32(0, Endian.little);
            if (bytes.length < packetLen) return;

            final xml = utf8.decode(
              Uint8List.sublistView(
                bytes,
                UsbmuxdProtocol.headerLength,
                packetLen,
              ),
              allowMalformed: true,
            );
            final ev = UsbmuxdProtocol.parsePlistPayload(xml);
            if (ev is! UsbmuxdResultEvent || ev.number != 0) {
              closeBoth();
              return;
            }
            handshakeDone = true;
            if (bytes.length > packetLen) {
              client.add(Uint8List.sublistView(bytes, packetLen));
            }
            // Start forwarding local -> remote once USB tunnel is open.
            clientSub = client.listen(
              (data) {
                try {
                  remote?.add(data);
                } catch (_) {
                  closeBoth();
                }
              },
              onDone: closeBoth,
              onError: (_) => closeBoth(),
            );
            return;
          }
          try {
            client.add(chunk);
          } catch (_) {
            closeBoth();
          }
        },
        onDone: closeBoth,
        onError: (_) => closeBoth(),
      );
    } catch (_) {
      try {
        client.destroy();
      } catch (_) {}
      try {
        remote?.destroy();
      } catch (_) {}
    }
  }
}

/// Pure-Dart loopback TCP proxy (`127.0.0.1:<localPort>` -> iOS USB port)
/// backed directly by [UsbmuxdClient]. Zero external binaries required!
class UsbmuxdLoopbackProxy {
  UsbmuxdLoopbackProxy({UsbmuxdClient? client})
      : _client = client ?? const UsbmuxdClient();

  final UsbmuxdClient _client;
  final List<ServerSocket> _servers = <ServerSocket>[];

  bool get isActive => _servers.isNotEmpty;

  Future<void> start({
    required int deviceId,
    required List<int> ports,
  }) async {
    await stopAll();
    for (final port in ports.toSet()) {
      final server = await ServerSocket.bind(
        InternetAddress.loopbackIPv4,
        port,
        shared: true,
      );
      _servers.add(server);
      server.listen((clientSocket) {
        unawaited(
          _client.bridgeSocketToDevicePort(
            client: clientSocket,
            deviceId: deviceId,
            remotePort: port,
          ),
        );
      });
    }
  }

  Future<void> stopAll() async {
    final copy = List<ServerSocket>.of(_servers);
    _servers.clear();
    for (final s in copy) {
      try {
        await s.close();
      } catch (_) {}
    }
  }
}
