import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'adb_protocol_exception.dart';
import 'adb_socket_client.dart';
import 'device_shortcuts_service.dart';

/// POSIX file mode classification bits used by the ADB `sync:` binary protocol.
const int _sIfmt = 0xF000;
const int _sIfdir = 0x4000;
const int _sIflnk = 0xA000;
const int _sIfreg = 0x8000;

/// Metadata returned by ADB `sync:` `STAT` command.
class AdbSyncStat {
  const AdbSyncStat({
    required this.mode,
    required this.size,
    required this.modifiedAt,
  });

  final int mode;
  final int size;
  final DateTime modifiedAt;

  bool get exists => mode != 0 || size != 0 || modifiedAt.millisecondsSinceEpoch != 0;
  bool get isDirectory => (mode & _sIfmt) == _sIfdir;
  bool get isSymlink => (mode & _sIfmt) == _sIflnk;
  bool get isFile => (mode & _sIfmt) == _sIfreg;
}

/// Directory entry returned by ADB `sync:` `LIST` (`DENT` frames).
class AdbSyncEntry {
  const AdbSyncEntry({
    required this.name,
    required this.fullPath,
    required this.mode,
    required this.size,
    required this.modifiedAt,
  });

  final String name;
  final String fullPath;
  final int mode;
  final int size;
  final DateTime modifiedAt;

  bool get isDirectory => (mode & _sIfmt) == _sIfdir;
  bool get isSymlink => (mode & _sIfmt) == _sIflnk;
  bool get isFile => (mode & _sIfmt) == _sIfreg;
  bool get isHidden => name.startsWith('.');
}

/// Cooperative cancellation token for `RECV` / `SEND` file transfers.
class AdbSyncCancelToken {
  bool _cancelled = false;

  bool get isCancelled => _cancelled;

  void cancel() {
    _cancelled = true;
  }
}

class AdbSyncCancelledException implements Exception {
  const AdbSyncCancelledException();

  @override
  String toString() => 'File transfer cancelled.';
}

/// Pure-Dart implementation of the AOSP ADB `sync:` binary protocol (`STAT`,
/// `LIST`, `RECV`, `SEND`) over the framed ADB TCP channel.
class AdbSyncClient {
  const AdbSyncClient(this._adbClient);

  /// Maximum `DATA` chunk payload size per AOSP `SYNC_DATA_MAX` (64 KiB).
  static const int maxChunkSize = 64 * 1024;

  final AdbSocketClient _adbClient;

  static Uint8List _encodeSyncHeader(String id, int arg) {
    assert(id.length == 4);
    final buf = Uint8List(8);
    final idBytes = ascii.encode(id);
    buf.setRange(0, 4, idBytes);
    final bd = ByteData.sublistView(buf);
    bd.setUint32(4, arg, Endian.little);
    return buf;
  }

  static Uint8List _encodeSyncRequest(String id, String path) {
    final pathBytes = utf8.encode(path);
    final header = _encodeSyncHeader(id, pathBytes.length);
    final frame = Uint8List(8 + pathBytes.length);
    frame.setRange(0, 8, header);
    frame.setRange(8, frame.length, pathBytes);
    return frame;
  }

  static String joinRemotePath(String dir, String name) {
    final cleanDir = dir.trim();
    if (cleanDir.isEmpty || cleanDir == '/') return '/$name';
    return cleanDir.endsWith('/') ? '$cleanDir$name' : '$cleanDir/$name';
  }

  static String parentRemotePath(String path) {
    var clean = path.trim();
    if (clean.isEmpty || clean == '/') return '/';
    while (clean.length > 1 && clean.endsWith('/')) {
      clean = clean.substring(0, clean.length - 1);
    }
    final idx = clean.lastIndexOf('/');
    if (idx <= 0) return '/';
    return clean.substring(0, idx);
  }

  Future<AdbSocketConnection> _openSyncConnection(String serial) async {
    final conn = await _adbClient.openConnection();
    try {
      await conn.sendCommand('host:transport:$serial');
      await conn.sendCommand('sync:');
      return conn;
    } catch (_) {
      await conn.close();
      rethrow;
    }
  }

  Future<void> _sendQuitQuietly(AdbSocketConnection conn) async {
    try {
      await conn.writeRaw(
        _encodeSyncHeader('QUIT', 0),
        flush: true,
        timeout: const Duration(seconds: 2),
      );
    } catch (_) {}
  }

  /// Queries file metadata (`STAT`) on [serial].
  Future<AdbSyncStat> stat(String serial, String remotePath) async {
    final conn = await _openSyncConnection(serial);
    try {
      await conn.writeRaw(
        _encodeSyncRequest('STAT', remotePath),
        flush: true,
      );
      final resp = await conn.readExact(16, timeout: const Duration(seconds: 10));
      final id = ascii.decode(resp.sublist(0, 4), allowInvalid: true);
      if (id != 'STAT') {
        throw AdbException('Unexpected ADB sync STAT response: "$id"');
      }
      final bd = ByteData.sublistView(resp);
      final mode = bd.getUint32(4, Endian.little);
      final size = bd.getUint32(8, Endian.little);
      final mtimeSec = bd.getUint32(12, Endian.little);
      await _sendQuitQuietly(conn);
      return AdbSyncStat(
        mode: mode,
        size: size,
        modifiedAt: DateTime.fromMillisecondsSinceEpoch(mtimeSec * 1000),
      );
    } finally {
      await conn.close();
    }
  }

  /// Lists directory entries (`LIST` -> `DENT*` -> `DONE`) on [serial].
  ///
  /// [onProgress] (optional) is invoked periodically with the number of
  /// entries received so far, allowing callers to surface live feedback for
  /// very large directories.
  Future<List<AdbSyncEntry>> listDirectory(
    String serial,
    String remoteDir, {
    void Function(int receivedCount)? onProgress,
  }) async {
    final normalizedDir = remoteDir.trim().isEmpty ? '/' : remoteDir.trim();
    final conn = await _openSyncConnection(serial);
    try {
      await conn.writeRaw(
        _encodeSyncRequest('LIST', normalizedDir),
        flush: true,
      );
      final entries = <AdbSyncEntry>[];
      while (true) {
        final idBytes =
            await conn.readExact(4, timeout: const Duration(seconds: 15));
        final id = ascii.decode(idBytes, allowInvalid: true);
        if (id == 'DONE') {
          // Consume remaining 16 bytes of the 20-byte DENT/DONE frame.
          await conn.readExact(16, timeout: const Duration(seconds: 5));
          break;
        }
        if (id == 'FAIL') {
          final lenBytes =
              await conn.readExact(4, timeout: const Duration(seconds: 5));
          final errLen = ByteData.sublistView(lenBytes).getUint32(0, Endian.little);
          final errBytes = errLen > 0
              ? await conn.readExact(errLen, timeout: const Duration(seconds: 5))
              : Uint8List(0);
          throw AdbCommandFailedException(
            utf8.decode(errBytes, allowMalformed: true).trim(),
          );
        }
        if (id != 'DENT') {
          throw AdbException('Unexpected ADB sync LIST frame: "$id"');
        }
        final meta =
            await conn.readExact(16, timeout: const Duration(seconds: 10));
        final bd = ByteData.sublistView(meta);
        final mode = bd.getUint32(0, Endian.little);
        final size = bd.getUint32(4, Endian.little);
        final mtimeSec = bd.getUint32(8, Endian.little);
        final nameLen = bd.getUint32(12, Endian.little);
        final nameBytes = nameLen > 0
            ? await conn.readExact(nameLen, timeout: const Duration(seconds: 10))
            : Uint8List(0);
        final name = utf8.decode(nameBytes, allowMalformed: true);
        if (name == '.' || name == '..' || name.isEmpty) continue;
        entries.add(
          AdbSyncEntry(
            name: name,
            fullPath: joinRemotePath(normalizedDir, name),
            mode: mode,
            size: size,
            modifiedAt: DateTime.fromMillisecondsSinceEpoch(mtimeSec * 1000),
          ),
        );
        if (onProgress != null && (entries.length & 0x3F) == 0) {
          onProgress(entries.length);
        }
      }
      onProgress?.call(entries.length);
      await _sendQuitQuietly(conn);
      return entries;
    } finally {
      await conn.close();
    }
  }

  /// Downloads [remotePath] to [localPath] using ADB `sync:` `RECV` with byte
  /// progress reporting and cooperative cancellation.
  Future<int> pullFile({
    required String serial,
    required String remotePath,
    required String localPath,
    void Function(int transferredBytes, int totalBytes)? onProgress,
    AdbSyncCancelToken? cancelToken,
  }) async {
    int totalBytes = 0;
    try {
      final st = await stat(serial, remotePath);
      if (st.exists && st.size > 0) {
        totalBytes = st.size;
      }
    } catch (_) {}

    final destFile = File(localPath);
    final partFile = File('$localPath.fscrcpy_part');
    if (!await destFile.parent.exists()) {
      await destFile.parent.create(recursive: true);
    }

    final conn = await _openSyncConnection(serial);
    IOSink? sink;
    var transferred = 0;
    try {
      await conn.writeRaw(
        _encodeSyncRequest('RECV', remotePath),
        flush: true,
      );
      sink = partFile.openWrite();
      onProgress?.call(0, totalBytes);

      while (true) {
        if (cancelToken?.isCancelled ?? false) {
          throw const AdbSyncCancelledException();
        }
        final header =
            await conn.readExact(8, timeout: const Duration(seconds: 20));
        final id = ascii.decode(header.sublist(0, 4), allowInvalid: true);
        final arg = ByteData.sublistView(header).getUint32(4, Endian.little);
        if (id == 'DONE') {
          break;
        }
        if (id == 'FAIL') {
          final errBytes = arg > 0
              ? await conn.readExact(arg, timeout: const Duration(seconds: 5))
              : Uint8List(0);
          throw AdbCommandFailedException(
            utf8.decode(errBytes, allowMalformed: true).trim(),
          );
        }
        if (id != 'DATA') {
          throw AdbException('Unexpected ADB sync RECV frame: "$id"');
        }
        if (arg > 0) {
          final chunk =
              await conn.readExact(arg, timeout: const Duration(seconds: 20));
          sink.add(chunk);
          transferred += chunk.length;
          onProgress?.call(transferred, totalBytes);
        }
      }

      await sink.flush();
      await sink.close();
      sink = null;
      if (await destFile.exists()) {
        await destFile.delete();
      }
      await partFile.rename(destFile.path);
      await _sendQuitQuietly(conn);
      return transferred;
    } catch (_) {
      await sink?.close();
      sink = null;
      if (await partFile.exists()) {
        try {
          await partFile.delete();
        } catch (_) {}
      }
      rethrow;
    } finally {
      await sink?.close();
      await conn.close();
    }
  }

  /// Uploads [localPath] to [remotePath] using ADB `sync:` `SEND` in 64 KiB
  /// chunks with real-time byte progress and cooperative cancellation.
  Future<int> pushFile({
    required String serial,
    required String localPath,
    required String remotePath,
    int mode = 0x81A4, // S_IFREG | 0644 (33188)
    void Function(int transferredBytes, int totalBytes)? onProgress,
    AdbSyncCancelToken? cancelToken,
  }) async {
    final srcFile = File(localPath);
    if (!await srcFile.exists()) {
      throw AdbException('Local file does not exist: $localPath');
    }
    final statInfo = await srcFile.stat();
    final totalBytes = statInfo.size;
    final mtimeSec = statInfo.modified.millisecondsSinceEpoch ~/ 1000;

    final conn = await _openSyncConnection(serial);
    var sent = 0;
    try {
      await conn.writeRaw(
        _encodeSyncRequest('SEND', '$remotePath,$mode'),
        flush: true,
      );
      onProgress?.call(0, totalBytes);

      Stream<Uint8List> syncFrameStream() async* {
        await for (final rawChunk in srcFile.openRead()) {
          if (cancelToken?.isCancelled ?? false) {
            throw const AdbSyncCancelledException();
          }
          var offset = 0;
          while (offset < rawChunk.length) {
            if (cancelToken?.isCancelled ?? false) {
              throw const AdbSyncCancelledException();
            }
            final remaining = rawChunk.length - offset;
            final pieceLen =
                remaining > maxChunkSize ? maxChunkSize : remaining;
            final frame = Uint8List(8 + pieceLen);
            frame[0] = 0x44; // 'D'
            frame[1] = 0x41; // 'A'
            frame[2] = 0x54; // 'T'
            frame[3] = 0x41; // 'A'
            ByteData.sublistView(frame).setUint32(4, pieceLen, Endian.little);
            frame.setRange(8, 8 + pieceLen, rawChunk, offset);
            offset += pieceLen;
            sent += pieceLen;
            yield frame;
            onProgress?.call(sent, totalBytes);
          }
        }
      }

      await conn.addStream(syncFrameStream());
      await conn.writeRaw(_encodeSyncHeader('DONE', mtimeSec), flush: true);
      final resp =
          await conn.readExact(8, timeout: const Duration(seconds: 20));
      final id = ascii.decode(resp.sublist(0, 4), allowInvalid: true);
      final arg = ByteData.sublistView(resp).getUint32(4, Endian.little);
      if (id == 'FAIL') {
        final errBytes = arg > 0
            ? await conn.readExact(arg, timeout: const Duration(seconds: 5))
            : Uint8List(0);
        throw AdbCommandFailedException(
          utf8.decode(errBytes, allowMalformed: true).trim(),
        );
      }
      if (id != 'OKAY') {
        throw AdbException('Unexpected ADB sync SEND response: "$id"');
      }
      await _sendQuitQuietly(conn);
      return sent;
    } finally {
      await conn.close();
    }
  }

  /// Creates a directory on [serial] (`mkdir -p`).
  Future<void> createDirectory(String serial, String remotePath) async {
    final q = DeviceShortcutsService.shellSingleQuote(remotePath);
    await _adbClient.shell(serial, 'mkdir -p $q');
  }

  /// Renames or moves a remote file/directory (`mv`).
  Future<void> renamePath(
    String serial,
    String oldPath,
    String newPath,
  ) async {
    final qOld = DeviceShortcutsService.shellSingleQuote(oldPath);
    final qNew = DeviceShortcutsService.shellSingleQuote(newPath);
    final out = await _adbClient.shell(serial, 'mv $qOld $qNew');
    if (out.toLowerCase().contains('failed') ||
        out.toLowerCase().contains('permission denied')) {
      throw AdbCommandFailedException(out.trim());
    }
  }

  /// Deletes a remote file or directory recursively (`rm -rf`).
  Future<void> deletePath(String serial, String remotePath) async {
    final trimmed = remotePath.trim();
    if (trimmed.isEmpty || trimmed == '/' || trimmed == '/sdcard') {
      throw ArgumentError('Refusing to delete protected root path: $remotePath');
    }
    final q = DeviceShortcutsService.shellSingleQuote(trimmed);
    await _adbClient.shell(serial, 'rm -rf $q');
  }
}
