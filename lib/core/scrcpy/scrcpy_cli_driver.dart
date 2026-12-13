import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import '../adb/adb_server_endpoint.dart';
import 'mirror_driver.dart';

/// Route A [MirrorSessionDriver] orchestrating the official `scrcpy` binary.
///
/// Injects the exact resolved `ADB` environment variable into child processes
/// so `scrcpy` and `fScrcpy` always share the same ADB server version.
class ScrcpyCliDriver implements MirrorSessionDriver {
  ScrcpyCliDriver({
    required this.scrcpyPathProvider,
    required this.adbPathProvider,
    this.adbEndpointProvider,
  });

  final String? Function() scrcpyPathProvider;
  final String? Function() adbPathProvider;
  final AdbServerEndpoint Function()? adbEndpointProvider;

  final Map<String, Process> _processes = <String, Process>{};
  final Set<String> _stoppingSessions = <String>{};

  @override
  Stream<MirrorSessionEvent> start(MirrorSessionRequest request) {
    final controller = StreamController<MirrorSessionEvent>();

    Future<void> launch() async {
      final scrcpyPath = request.scrcpyExecutablePath ?? scrcpyPathProvider();
      if (scrcpyPath == null || scrcpyPath.isEmpty) {
        if (!controller.isClosed) {
          controller.add(
            MirrorSessionEvent(
              sessionId: request.sessionId,
              state: MirrorSessionState.failed,
              message: '未配置 scrcpy 可执行文件，请在环境设置中下载或导入运行时。',
            ),
          );
          await controller.close();
        }
        return;
      }

      if (!controller.isClosed) {
        controller.add(
          MirrorSessionEvent(
            sessionId: request.sessionId,
            state: MirrorSessionState.starting,
            message: '正在启动 scrcpy (${request.extraArgs.join(' ')})...',
          ),
        );
      }

      final adbPath = request.adbExecutablePath ?? adbPathProvider();
      final endpoint =
          adbEndpointProvider?.call() ?? const AdbServerEndpoint();
      final env = endpoint.buildProcessEnvironment(
        adbExecutablePath: adbPath,
      );

      final workingDir = File(scrcpyPath).parent.path;
      Process process;
      try {
        process = await Process.start(
          scrcpyPath,
          request.extraArgs,
          workingDirectory: p.isAbsolute(workingDir) ? workingDir : null,
          environment: env,
          runInShell: false,
        );
      } catch (e) {
        if (!controller.isClosed) {
          controller.add(
            MirrorSessionEvent(
              sessionId: request.sessionId,
              state: MirrorSessionState.failed,
              message: '无法启动 scrcpy 进程: $e',
            ),
          );
          await controller.close();
        }
        return;
      }

      _processes[request.sessionId] = process;

      if (!controller.isClosed) {
        controller.add(
          MirrorSessionEvent(
            sessionId: request.sessionId,
            state: MirrorSessionState.running,
            pid: process.pid,
            message: 'scrcpy 已启动 (PID ${process.pid})',
          ),
        );
      }

      final stdoutSub = process.stdout
          .transform(const Utf8Decoder(allowMalformed: true))
          .transform(const LineSplitter())
          .listen((line) {
        if (!controller.isClosed && line.trim().isNotEmpty) {
          controller.add(
            MirrorSessionEvent(
              sessionId: request.sessionId,
              state: MirrorSessionState.running,
              pid: process.pid,
              message: line,
            ),
          );
        }
      });

      final stderrSub = process.stderr
          .transform(const Utf8Decoder(allowMalformed: true))
          .transform(const LineSplitter())
          .listen((line) {
        if (!controller.isClosed && line.trim().isNotEmpty) {
          controller.add(
            MirrorSessionEvent(
              sessionId: request.sessionId,
              state: MirrorSessionState.running,
              pid: process.pid,
              message: '[stderr] $line',
            ),
          );
        }
      });

      final exitCode = await process.exitCode;
      await stdoutSub.cancel();
      await stderrSub.cancel();
      _processes.remove(request.sessionId);
      final wasUserStopped = _stoppingSessions.remove(request.sessionId);

      if (!controller.isClosed) {
        final normalExit = exitCode == 0 || wasUserStopped;
        controller.add(
          MirrorSessionEvent(
            sessionId: request.sessionId,
            state: normalExit
                ? MirrorSessionState.stopped
                : MirrorSessionState.failed,
            exitCode: exitCode,
            message: normalExit
                ? '投屏会话已结束'
                : 'scrcpy 异常退出 (exitCode=$exitCode)',
          ),
        );
        await controller.close();
      }
    }

    unawaited(launch());
    return controller.stream;
  }

  @override
  Future<void> stop(String sessionId) async {
    final process = _processes[sessionId];
    if (process == null) return;
    _stoppingSessions.add(sessionId);
    process.kill(ProcessSignal.sigterm);
    try {
      await process.exitCode.timeout(const Duration(seconds: 2));
    } on TimeoutException {
      process.kill(ProcessSignal.sigkill);
    }
  }

  @override
  Future<void> stopAll() async {
    final ids = _processes.keys.toList(growable: false);
    await Future.wait(ids.map(stop));
  }
}
