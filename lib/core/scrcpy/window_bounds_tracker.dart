import 'dart:ffi';
import 'dart:io';

/// Captured client-area bounds of an external scrcpy window in screen pixels.
class MirrorWindowBounds {
  const MirrorWindowBounds({
    required this.x,
    required this.y,
    required this.width,
    required this.height,
  });

  final int x;
  final int y;
  final int width;
  final int height;

  bool get isValid =>
      width >= 180 &&
      height >= 180 &&
      x > -10000 &&
      y > -10000 &&
      x < 20000 &&
      y < 20000;

  @override
  bool operator ==(Object other) {
    return other is MirrorWindowBounds &&
        other.x == x &&
        other.y == y &&
        other.width == width &&
        other.height == height;
  }

  @override
  int get hashCode => Object.hash(x, y, width, height);
}

final class _Win32Rect extends Struct {
  @Int32()
  external int left;
  @Int32()
  external int top;
  @Int32()
  external int right;
  @Int32()
  external int bottom;
}

final class _Win32Point extends Struct {
  @Int32()
  external int x;
  @Int32()
  external int y;
}

typedef _EnumWindowsProcNative = Int32 Function(IntPtr hwnd, IntPtr lParam);
typedef _EnumWindowsNative = Int32 Function(
  Pointer<NativeFunction<_EnumWindowsProcNative>> lpEnumFunc,
  IntPtr lParam,
);
typedef _EnumWindowsDart = int Function(
  Pointer<NativeFunction<_EnumWindowsProcNative>> lpEnumFunc,
  int lParam,
);

typedef _GetWindowThreadProcessIdNative = Uint32 Function(
  IntPtr hwnd,
  Pointer<Uint32> lpdwProcessId,
);
typedef _GetWindowThreadProcessIdDart = int Function(
  int hwnd,
  Pointer<Uint32> lpdwProcessId,
);

typedef _IntBoolHwndNative = Int32 Function(IntPtr hwnd);
typedef _IntBoolHwndDart = int Function(int hwnd);

typedef _GetWindowNative = IntPtr Function(IntPtr hwnd, Uint32 uCmd);
typedef _GetWindowDart = int Function(int hwnd, int uCmd);

typedef _GetClientRectNative = Int32 Function(
  IntPtr hwnd,
  Pointer<_Win32Rect> lpRect,
);
typedef _GetClientRectDart = int Function(
  int hwnd,
  Pointer<_Win32Rect> lpRect,
);

typedef _ClientToScreenNative = Int32 Function(
  IntPtr hwnd,
  Pointer<_Win32Point> lpPoint,
);
typedef _ClientToScreenDart = int Function(
  int hwnd,
  Pointer<_Win32Point> lpPoint,
);

typedef _LocalAllocNative = Pointer<Void> Function(
  Uint32 uFlags,
  IntPtr uBytes,
);
typedef _LocalAllocDart = Pointer<Void> Function(int uFlags, int uBytes);

typedef _LocalFreeNative = Pointer<Void> Function(Pointer<Void> hMem);
typedef _LocalFreeDart = Pointer<Void> Function(Pointer<Void> hMem);

/// Reads the live client-area bounds of a managed scrcpy window by PID.
///
/// Uses Win32 `user32.dll` via `dart:ffi` on Windows so client width/height and
/// screen origin align 1:1 with SDL3 `--window-width/height/x/y`.
class WindowBoundsTracker {
  WindowBoundsTracker._();

  static final WindowBoundsTracker instance = WindowBoundsTracker._();

  static const int _gwOwner = 4;
  static const int _lmemZeroInit = 0x0040;

  bool _initialized = false;
  bool _supported = false;

  late final _EnumWindowsDart _enumWindows;
  late final _GetWindowThreadProcessIdDart _getWindowThreadProcessId;
  late final _IntBoolHwndDart _isWindowVisible;
  late final _IntBoolHwndDart _isIconic;
  late final _IntBoolHwndDart _isZoomed;
  late final _GetWindowDart _getWindow;
  late final _GetClientRectDart _getClientRect;
  late final _ClientToScreenDart _clientToScreen;
  late final _LocalAllocDart _localAlloc;
  late final _LocalFreeDart _localFree;

  void _ensureInitialized() {
    if (_initialized) return;
    _initialized = true;
    if (!Platform.isWindows) {
      _supported = false;
      return;
    }

    try {
      final user32 = DynamicLibrary.open('user32.dll');
      final kernel32 = DynamicLibrary.open('kernel32.dll');

      _enumWindows = user32
          .lookupFunction<_EnumWindowsNative, _EnumWindowsDart>('EnumWindows');
      _getWindowThreadProcessId = user32.lookupFunction<
          _GetWindowThreadProcessIdNative,
          _GetWindowThreadProcessIdDart>('GetWindowThreadProcessId');
      _isWindowVisible =
          user32.lookupFunction<_IntBoolHwndNative, _IntBoolHwndDart>(
        'IsWindowVisible',
      );
      _isIconic = user32.lookupFunction<_IntBoolHwndNative, _IntBoolHwndDart>(
        'IsIconic',
      );
      _isZoomed = user32.lookupFunction<_IntBoolHwndNative, _IntBoolHwndDart>(
        'IsZoomed',
      );
      _getWindow = user32
          .lookupFunction<_GetWindowNative, _GetWindowDart>('GetWindow');
      _getClientRect =
          user32.lookupFunction<_GetClientRectNative, _GetClientRectDart>(
        'GetClientRect',
      );
      _clientToScreen =
          user32.lookupFunction<_ClientToScreenNative, _ClientToScreenDart>(
        'ClientToScreen',
      );
      _localAlloc = kernel32
          .lookupFunction<_LocalAllocNative, _LocalAllocDart>('LocalAlloc');
      _localFree = kernel32
          .lookupFunction<_LocalFreeNative, _LocalFreeDart>('LocalFree');
      _supported = true;
    } catch (_) {
      _supported = false;
    }
  }

  /// Queries the main visible top-level window client bounds for [pid].
  /// Returns `null` if unsupported, not yet created, minimized, or maximized.
  MirrorWindowBounds? queryWindowBoundsForPid(int pid) {
    _ensureInitialized();
    if (!_supported || pid <= 0) return null;

    final pidPtr = _localAlloc(_lmemZeroInit, sizeOf<Uint32>()).cast<Uint32>();
    final rectPtr =
        _localAlloc(_lmemZeroInit, sizeOf<_Win32Rect>()).cast<_Win32Rect>();
    final pointPtr =
        _localAlloc(_lmemZeroInit, sizeOf<_Win32Point>()).cast<_Win32Point>();

    if (pidPtr == nullptr || rectPtr == nullptr || pointPtr == nullptr) {
      if (pidPtr != nullptr) _localFree(pidPtr.cast());
      if (rectPtr != nullptr) _localFree(rectPtr.cast());
      if (pointPtr != nullptr) _localFree(pointPtr.cast());
      return null;
    }

    MirrorWindowBounds? bestBounds;
    int bestArea = 0;

    late final NativeCallable<_EnumWindowsProcNative> callback;
    callback = NativeCallable<_EnumWindowsProcNative>.isolateLocal(
      (int hwnd, int lParam) {
        pidPtr.value = 0;
        _getWindowThreadProcessId(hwnd, pidPtr);
        if (pidPtr.value != pid) return 1;

        if (_isWindowVisible(hwnd) == 0) return 1;
        if (_getWindow(hwnd, _gwOwner) != 0) return 1;
        if (_isIconic(hwnd) != 0 || _isZoomed(hwnd) != 0) return 1;

        if (_getClientRect(hwnd, rectPtr) == 0) return 1;
        final width = rectPtr.ref.right - rectPtr.ref.left;
        final height = rectPtr.ref.bottom - rectPtr.ref.top;
        if (width < 180 || height < 180) return 1;

        pointPtr.ref.x = 0;
        pointPtr.ref.y = 0;
        if (_clientToScreen(hwnd, pointPtr) == 0) return 1;

        final area = width * height;
        if (area > bestArea) {
          final candidate = MirrorWindowBounds(
            x: pointPtr.ref.x,
            y: pointPtr.ref.y,
            width: width,
            height: height,
          );
          if (candidate.isValid) {
            bestArea = area;
            bestBounds = candidate;
          }
        }
        return 1;
      },
      exceptionalReturn: 0,
    );

    try {
      _enumWindows(callback.nativeFunction, 0);
      return bestBounds;
    } finally {
      callback.close();
      _localFree(pidPtr.cast());
      _localFree(rectPtr.cast());
      _localFree(pointPtr.cast());
    }
  }
}
