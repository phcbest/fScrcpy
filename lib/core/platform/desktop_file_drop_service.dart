import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Lifecycle phase of an OS-level desktop file drag-and-drop interaction.
enum DesktopFileDropPhase {
  entered,
  updated,
  exited,
  dropped,
}

/// Payload bridged from the native Windows/macOS/Linux runner over
/// `MethodChannel('fscrcpy/file_drop')`.
class DesktopFileDropEvent {
  const DesktopFileDropEvent({
    required this.phase,
    this.paths = const <String>[],
    this.position,
  });

  final DesktopFileDropPhase phase;

  /// Dragged local filesystem paths.
  ///
  /// On Windows and macOS, paths are populated on both [DesktopFileDropPhase.entered]
  /// and [DesktopFileDropPhase.dropped]. On Linux (GTK3), paths are populated on
  /// [DesktopFileDropPhase.dropped] and empty during hover.
  final List<String> paths;

  /// Cursor location in Flutter logical window coordinates (top-left origin),
  /// when provided by the native runner.
  final Offset? position;
}

/// Singleton bridge listening to the native `fscrcpy/file_drop` channel.
class DesktopFileDropService {
  DesktopFileDropService._internal() {
    _channel.setMethodCallHandler(_handleMethodCall);
  }

  static final DesktopFileDropService instance =
      DesktopFileDropService._internal();

  static const MethodChannel _channel = MethodChannel('fscrcpy/file_drop');

  final StreamController<DesktopFileDropEvent> _controller =
      StreamController<DesktopFileDropEvent>.broadcast();

  Stream<DesktopFileDropEvent> get events => _controller.stream;

  Future<void> _handleMethodCall(MethodCall call) async {
    final args = call.arguments is Map
        ? Map<Object?, Object?>.from(call.arguments as Map)
        : const <Object?, Object?>{};

    final rawPaths = args['paths'];
    final paths = rawPaths is List
        ? rawPaths
            .whereType<String>()
            .map((p) => p.trim())
            .where((p) => p.isNotEmpty)
            .toList(growable: false)
        : const <String>[];

    final x = args['x'];
    final y = args['y'];
    final Offset? position = (x is num && y is num)
        ? Offset(x.toDouble(), y.toDouble())
        : null;

    switch (call.method) {
      case 'onDragEntered':
        _controller.add(
          DesktopFileDropEvent(
            phase: DesktopFileDropPhase.entered,
            paths: paths,
            position: position,
          ),
        );
      case 'onDragUpdated':
        _controller.add(
          DesktopFileDropEvent(
            phase: DesktopFileDropPhase.updated,
            position: position,
          ),
        );
      case 'onDragExited':
        _controller.add(
          const DesktopFileDropEvent(phase: DesktopFileDropPhase.exited),
        );
      case 'onDragDropped':
        _controller.add(
          DesktopFileDropEvent(
            phase: DesktopFileDropPhase.dropped,
            paths: paths,
            position: position,
          ),
        );
    }
  }

  /// Emits a synthetic drag-and-drop event for widget/unit tests.
  @visibleForTesting
  void emitForTesting(DesktopFileDropEvent event) {
    _controller.add(event);
  }
}

/// Drop zone widget that receives OS-level file drag/drop events within its
/// rendered bounds.
class DesktopFileDropZone extends StatefulWidget {
  const DesktopFileDropZone({
    super.key,
    required this.child,
    required this.onFilesDropped,
    this.onDragStateChanged,
    this.enabled = true,
    this.allowNullPosition = true,
    this.service,
  });

  final Widget child;
  final ValueChanged<List<String>> onFilesDropped;
  final void Function(bool hovering, List<String> previewPaths)?
      onDragStateChanged;
  final bool enabled;

  /// Whether a drop event without pointer coordinates falls back to matching
  /// this zone. Set `false` on inactive sibling zones when multiple drop zones
  /// coexist on screen so only one zone handles coordinate-less events.
  final bool allowNullPosition;
  final DesktopFileDropService? service;

  @override
  State<DesktopFileDropZone> createState() => _DesktopFileDropZoneState();
}

class _DesktopFileDropZoneState extends State<DesktopFileDropZone> {
  final GlobalKey _zoneKey = GlobalKey();
  StreamSubscription<DesktopFileDropEvent>? _sub;

  bool _hovering = false;
  List<String> _activeDragPaths = const <String>[];

  DesktopFileDropService get _service =>
      widget.service ?? DesktopFileDropService.instance;

  @override
  void initState() {
    super.initState();
    _sub = _service.events.listen(_onEvent);
  }

  @override
  void didUpdateWidget(covariant DesktopFileDropZone oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.service != widget.service) {
      _sub?.cancel();
      _sub = _service.events.listen(_onEvent);
    }
    if (!widget.enabled && _hovering) {
      _setHovering(false, const <String>[]);
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  bool _containsGlobalPoint(Offset? globalPosition) {
    final renderObject = _zoneKey.currentContext?.findRenderObject();
    if (renderObject is! RenderBox || !renderObject.hasSize) {
      return false;
    }
    // Check if the widget is actually laid out and visible on screen.
    if (renderObject.size.isEmpty) {
      return false;
    }
    if (globalPosition == null) {
      return widget.allowNullPosition;
    }
    final local = renderObject.globalToLocal(globalPosition);
    return local.dx >= 0 &&
        local.dy >= 0 &&
        local.dx <= renderObject.size.width &&
        local.dy <= renderObject.size.height;
  }

  void _setHovering(bool hovering, List<String> paths) {
    if (_hovering == hovering && _listEquals(_activeDragPaths, paths)) {
      return;
    }
    _hovering = hovering;
    _activeDragPaths = paths;
    widget.onDragStateChanged?.call(hovering, paths);
  }

  static bool _listEquals(List<String> a, List<String> b) {
    if (identical(a, b)) return true;
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  void _onEvent(DesktopFileDropEvent event) {
    if (!mounted || !widget.enabled) {
      return;
    }
    switch (event.phase) {
      case DesktopFileDropPhase.entered:
        _activeDragPaths = event.paths;
        final hit = _containsGlobalPoint(event.position);
        _setHovering(hit, hit ? event.paths : const <String>[]);
      case DesktopFileDropPhase.updated:
        final hit = _containsGlobalPoint(event.position);
        _setHovering(hit, hit ? _activeDragPaths : const <String>[]);
      case DesktopFileDropPhase.exited:
        _activeDragPaths = const <String>[];
        _setHovering(false, const <String>[]);
      case DesktopFileDropPhase.dropped:
        final hit = _containsGlobalPoint(event.position);
        _activeDragPaths = const <String>[];
        _setHovering(false, const <String>[]);
        if (hit && event.paths.isNotEmpty) {
          widget.onFilesDropped(event.paths);
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    return KeyedSubtree(
      key: _zoneKey,
      child: widget.child,
    );
  }
}
