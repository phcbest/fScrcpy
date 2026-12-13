#ifndef RUNNER_FLUTTER_WINDOW_H_
#define RUNNER_FLUTTER_WINDOW_H_

#include <flutter/dart_project.h>
#include <flutter/flutter_view_controller.h>

#include <memory>

#include "file_drop_target.h"
#include "scrcpy_overlay_manager.h"
#include "win32_window.h"

// A window that does nothing but host a Flutter view.
class FlutterWindow : public Win32Window {
 public:
  // Creates a new FlutterWindow hosting a Flutter view running |project|.
  explicit FlutterWindow(const flutter::DartProject& project);
  virtual ~FlutterWindow();

 protected:
  // Win32Window:
  bool OnCreate() override;
  void OnDestroy() override;
  LRESULT MessageHandler(HWND window, UINT const message, WPARAM const wparam,
                         LPARAM const lparam) noexcept override;

 private:
  static constexpr UINT_PTR kRevealFallbackTimerId = 0x5F01;

  void RevealMainWindow(bool is_dark, COLORREF bg_color);

  // The project to run.
  flutter::DartProject project_;

  // The Flutter instance hosted by this window.
  std::unique_ptr<flutter::FlutterViewController> flutter_controller_;

  // Native companion toolbar & custom icon bridge for external scrcpy windows.
  std::unique_ptr<ScrcpyOverlayManager> scrcpy_overlay_manager_;

  // Native OLE IDropTarget for OS-level file drag-and-drop into Flutter.
  FileDropTarget* file_drop_target_ = nullptr;
  HWND file_drop_hwnd_ = nullptr;

  bool window_revealed_ = false;
};

#endif  // RUNNER_FLUTTER_WINDOW_H_
