import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:fscrcpy/core/adb/adb_socket_client.dart';
import 'package:fscrcpy/core/adb/adb_sync_client.dart';
import 'package:path/path.dart' as p;

Uint8List _le32(int value) {
  final b = Uint8List(4);
  ByteData.sublistView(b).setUint32(0, value, Endian.little);
  return b;
}

class _ByteReader {
  _ByteReader(Socket socket) {
    socket.listen(
      (chunk) {
        _buf.add(chunk);
        _drain();
      },
      onDone: () {
        _done = true;
        _drain();
      },
    );
  }

  final BytesBuilder _buf = BytesBuilder();
  bool _done = false;
  int _needed = 0;
  Completer<Uint8List>? _waiter;

  Future<Uint8List> readExact(int count) {
    if (_buf.length >= count) {
      return Future<Uint8List>.value(_take(count));
    }
    final c = Completer<Uint8List>();
    _needed = count;
    _waiter = c;
    return c.future;
  }

  Uint8List _take(int count) {
    final all = _buf.takeBytes();
    final out = Uint8List.fromList(all.sublist(0, count));
    if (all.length > count) {
      _buf.add(all.sublist(count));
    }
    return out;
  }

  void _drain() {
    final c = _waiter;
    if (c == null) return;
    if (_buf.length >= _needed) {
      final n = _needed;
      _waiter = null;
      _needed = 0;
      c.complete(_take(n));
    } else if (_done) {
      _waiter = null;
      c.completeError(StateError('EOF'));
    }
  }
}

void main() {
  group('AdbSyncClient binary protocol E2E', () {
    late Directory tempDir;
    late ServerSocket server;
    late AdbSyncClient syncClient;
    final remoteFiles = <String, Uint8List>{};

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('fscrcpy_sync_test_');
      remoteFiles.clear();
      remoteFiles['/sdcard/hello.txt'] = Uint8List.fromList(
        utf8.encode('Hello from Android ADB sync!'),
      );

      server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((socket) async {
        final reader = _ByteReader(socket);
        try {
          // 1. Read `host:transport:<serial>`
          final len1 = int.parse(ascii.decode(await reader.readExact(4)), radix: 16);
          await reader.readExact(len1);
          socket.add(ascii.encode('OKAY'));

          // 2. Read `sync:`
          final len2 = int.parse(ascii.decode(await reader.readExact(4)), radix: 16);
          await reader.readExact(len2);
          socket.add(ascii.encode('OKAY'));
          await socket.flush();

          // 3. Handle sync binary subcommands
          while (true) {
            final cmdId = ascii.decode(await reader.readExact(4));
            final arg = ByteData.sublistView(await reader.readExact(4))
                .getUint32(0, Endian.little);
            if (cmdId == 'QUIT') break;

            if (cmdId == 'STAT') {
              final path = utf8.decode(await reader.readExact(arg));
              final data = remoteFiles[path];
              socket.add(ascii.encode('STAT'));
              socket.add(_le32(data != null ? 0x81A4 : 0));
              socket.add(_le32(data?.length ?? 0));
              socket.add(_le32(data != null ? 1700000000 : 0));
              await socket.flush();
            } else if (cmdId == 'LIST') {
              await reader.readExact(arg);
              // Emit 1 directory + 1 file + DONE
              final dirName = utf8.encode('Download');
              socket.add(ascii.encode('DENT'));
              socket.add(_le32(0x41ED)); // directory
              socket.add(_le32(0));
              socket.add(_le32(1700000000));
              socket.add(_le32(dirName.length));
              socket.add(dirName);

              final fileName = utf8.encode('hello.txt');
              socket.add(ascii.encode('DENT'));
              socket.add(_le32(0x81A4)); // regular file
              socket.add(_le32(remoteFiles['/sdcard/hello.txt']!.length));
              socket.add(_le32(1700000001));
              socket.add(_le32(fileName.length));
              socket.add(fileName);

              socket.add(ascii.encode('DONE'));
              socket.add(Uint8List(16));
              await socket.flush();
            } else if (cmdId == 'RECV') {
              final path = utf8.decode(await reader.readExact(arg));
              final data = remoteFiles[path]!;
              socket.add(ascii.encode('DATA'));
              socket.add(_le32(data.length));
              socket.add(data);
              socket.add(ascii.encode('DONE'));
              socket.add(_le32(0));
              await socket.flush();
            } else if (cmdId == 'SEND') {
              final spec = utf8.decode(await reader.readExact(arg));
              final remotePath = spec.split(',').first;
              final received = BytesBuilder();
              while (true) {
                final subId = ascii.decode(await reader.readExact(4));
                final subArg = ByteData.sublistView(await reader.readExact(4))
                    .getUint32(0, Endian.little);
                if (subId == 'DONE') break;
                if (subId == 'DATA') {
                  received.add(await reader.readExact(subArg));
                }
              }
              remoteFiles[remotePath] = received.takeBytes();
              socket.add(ascii.encode('OKAY'));
              socket.add(_le32(0));
              await socket.flush();
            }
          }
        } catch (_) {
        } finally {
          await socket.close();
        }
      });

      final adbClient = AdbSocketClient(
        host: '127.0.0.1',
        port: server.port,
      );
      syncClient = AdbSyncClient(adbClient);
    });

    tearDown(() async {
      await server.close();
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('LIST parses directories and files cleanly', () async {
      final list = await syncClient.listDirectory('mock-serial', '/sdcard');
      expect(list.length, 2);
      expect(list[0].name, 'Download');
      expect(list[0].isDirectory, isTrue);
      expect(list[0].fullPath, '/sdcard/Download');
      expect(list[1].name, 'hello.txt');
      expect(list[1].isFile, isTrue);
      expect(list[1].size, greaterThan(0));
    });

    test('RECV downloads remote file with accurate byte progress', () async {
      final outPath = p.join(tempDir.path, 'pulled.txt');
      final progressEvents = <int>[];
      final bytes = await syncClient.pullFile(
        serial: 'mock-serial',
        remotePath: '/sdcard/hello.txt',
        localPath: outPath,
        onProgress: (rx, total) => progressEvents.add(rx),
      );
      expect(bytes, utf8.encode('Hello from Android ADB sync!').length);
      expect(await File(outPath).readAsString(), 'Hello from Android ADB sync!');
      expect(progressEvents.last, bytes);
    });

    test('SEND uploads multi-chunk (>64KB) file accurately', () async {
      final bigData = Uint8List.fromList(
        List<int>.generate(100 * 1024, (i) => i % 251),
      );
      final localFile = File(p.join(tempDir.path, 'big.bin'))
        ..writeAsBytesSync(bigData);

      var lastSent = 0;
      final totalSent = await syncClient.pushFile(
        serial: 'mock-serial',
        localPath: localFile.path,
        remotePath: '/sdcard/big.bin',
        onProgress: (sent, total) => lastSent = sent,
      );
      expect(totalSent, bigData.length);
      expect(lastSent, bigData.length);
      expect(remoteFiles['/sdcard/big.bin'], equals(bigData));
    });
  });
}
