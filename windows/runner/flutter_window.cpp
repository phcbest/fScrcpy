#include "flutter_window.h"

#include <optional>

#include "flutter/generated_plugin_registrant.h"
#include "single_instance.h"

FlutterWindow::FlutterWindow(const flutter::DartProject& project)
    : project_(project) {}

FlutterWindow::~FlutterWindow() {}

bool FlutterWindow::OnCreate() {
  if (!Win32Window::OnCreate()) {
    return false;
  }

  if (GetHandle() != nullptr) {
    ::SetPropW(GetHandle(), fscrcpy::kSingleInstanceWindowProp,
               reinterpret_cast<HANDLE>(static_cast<ULONG_PTR>(1)));
    const UINT activate_msg =
        ::RegisterWindowMessageW(fscrcpy::kSingleInstanceActivateMsgName);
    if (activate_msg != 0) {
      ::ChangeWindowMessageFilterEx(GetHandle(), activate_msg, MSGFLT_ALLOW,
                                    nullptr);
    }
  }

  RECT frame = GetClientArea();

  // The size here must match the window dimensions to avoid unnecessary surface
  // creation / destruction in the startup path.
  flutter_controller_ = std::make_unique<flutter::FlutterViewController>(
      frame.right - frame.left, frame.bottom - frame.top, project_);
  // Ensure that basic setup of the controller was successful.
  if (!flutter_controller_->engine() || !flutter_controller_->view()) {
    return false;
  }
  RegisterPlugins(flutter_controller_->engine());
  scrcpy_overlay_manager_ = std::make_unique<ScrcpyOverlayManager>(
      GetHandle(), flutter_controller_->engine()->messenger(),
      [this](bool is_dark, COLORREF bg_color) {
        this->ApplyThemeColors(is_dark, bg_color, /*from_app=*/true);
      },
      [this](bool is_dark, COLORREF bg_color) {
        this->RevealMainWindow(is_dark, bg_color);
      });
  HWND view_hwnd = flutter_controller_->view()->GetNativeWindow();
  SetChildContent(view_hwnd);
  if (view_hwnd != nullptr) {
    file_drop_target_ =
        new FileDropTarget(view_hwnd, flutter_controller_->engine()->messenger());
    if (SUCCEEDED(::RegisterDragDrop(view_hwnd, file_drop_target_))) {
      file_drop_hwnd_ = view_hwnd;
    } else {
      file_drop_target_->Detach();
      file_drop_target_->Release();
      file_drop_target_ = nullptr;
    }
  }

  // Keep the window hidden until Flutter finishes presenting its first real
  // themed frame (notified via notifyFirstFrameReady). A 1.5s fallback timer
  // guarantees the window still reveals even if Dart startup hits an edge case.
  ::SetTimer(GetHandle(), kRevealFallbackTimerId, 1500, nullptr);

  // Ensure Flutter schedules its initial frame while the window is hidden.
  flutter_controller_->ForceRedraw();

  return true;
}

void FlutterWindow::RevealMainWindow(bool is_dark, COLORREF bg_color) {
  ApplyThemeColors(is_dark, bg_color, /*from_app=*/true);
  if (window_revealed_) {
    return;
  }
  window_revealed_ = true;
  if (GetHandle() != nullptr) {
    ::KillTimer(GetHandle(), kRevealFallbackTimerId);
  }
  this->Show();
  if (GetHandle() != nullptr) {
    ::SetForegroundWindow(GetHandle());
  }
}

void FlutterWindow::OnDestroy() {
  if (GetHandle() != nullptr) {
    ::RemovePropW(GetHandle(), fscrcpy::kSingleInstanceWindowProp);
    ::KillTimer(GetHandle(), kRevealFallbackTimerId);
  }
  if (file_drop_target_ != nullptr) {
    file_drop_target_->Detach();
    if (file_drop_hwnd_ != nullptr) {
      ::RevokeDragDrop(file_drop_hwnd_);
      file_drop_hwnd_ = nullptr;
    }
    file_drop_target_->Release();
    file_drop_target_ = nullptr;
  }
  scrcpy_overlay_manager_.reset();

  if (flutter_controller_) {
    flutter_controller_ = nullptr;
  }

  Win32Window::OnDestroy();
}

LRESULT
FlutterWindow::MessageHandler(HWND hwnd, UINT const message,
                              WPARAM const wparam,
                              LPARAM const lparam) noexcept {
  if (scrcpy_overlay_manager_ &&
      scrcpy_overlay_manager_->HandleMainWindowMessage(hwnd, message, wparam,
                                                       lparam)) {
    return 0;
  }

  // Give Flutter, including plugins, an opportunity to handle window messages.
  if (flutter_controller_) {
    std::optional<LRESULT> result =
        flutter_controller_->HandleTopLevelWindowProc(hwnd, message, wparam,
                                                      lparam);
    if (result) {
      return *result;
    }
  }

  switch (message) {
    case WM_TIMER:
      if (wparam == kRevealFallbackTimerId) {
        ::KillTimer(hwnd, kRevealFallbackTimerId);
        if (!window_revealed_) {
          window_revealed_ = true;
          this->Show();
        }
        return 0;
      }
      break;
    case WM_FONTCHANGE:
      flutter_controller_->engine()->ReloadSystemFonts();
      break;
  }

  return Win32Window::MessageHandler(hwnd, message, wparam, lparam);
}
