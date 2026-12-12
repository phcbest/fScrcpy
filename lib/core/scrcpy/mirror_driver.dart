/// Lifecycle state of an active or finished mirroring session.
enum MirrorSessionState {
  starting,
  running,
  stopping,
  stopped,
  failed,
}

/// Request contract for launching a mirroring session on a target device.
///
/// Sprint 2 will extend this with strongly-typed scrcpy video/audio/display options.
class MirrorSessionRequest {
  const MirrorSessionRequest({
    required this.sessionId,
    required this.deviceSerial,
    required this.deviceDisplayName,
    this.extraArgs = const [],
    this.scrcpyExecutablePath,
    this.adbExecutablePath,
  });

  final String sessionId;
  final String deviceSerial;
  final String deviceDisplayName;
  final List<String> extraArgs;
  final String? scrcpyExecutablePath;
  final String? adbExecutablePath;
}

/// Stream event emitted by a [MirrorSessionDriver] implementation.
class MirrorSessionEvent {
  const MirrorSessionEvent({
    required this.sessionId,
    required this.state,
    this.message,
    this.pid,
    this.exitCode,
  });

  final String sessionId;
  final MirrorSessionState state;
  final String? message;
  final int? pid;
  final int? exitCode;
}

/// Extensible driver abstraction decoupling mirroring UI from the underlying engine.
///
/// Route A implements this via the official `scrcpy` CLI process driver;
/// future Route B support can plug in a native Texture-based driver without UI rewrites.
abstract interface class MirrorSessionDriver {
  Stream<MirrorSessionEvent> start(MirrorSessionRequest request);
  Future<void> stop(String sessionId);
  Future<void> stopAll();
}
