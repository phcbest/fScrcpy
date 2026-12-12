#include "scrcpy_overlay_manager.h"

#include <commctrl.h>
#include <dwmapi.h>
#include <flutter/standard_method_codec.h>
#include <shellapi.h>

#include <algorithm>
#include <array>
#include <vector>

#include "resource.h"

namespace {

constexpr wchar_t kToolbarClassName[] = L"FSCRCPY_COMPANION_TOOLBAR";
constexpr UINT_PTR kDiscoveryTimerId = 1;
constexpr UINT_PTR kSyncTimerId = 2;
constexpr int kMaxDiscoveryAttempts = 120;
constexpr UINT kTrayCallbackMsg = WM_APP + 101;
constexpr UINT kTrayIconId = 1;
constexpr UINT kTrayCmdShow = 1001;
constexpr UINT kTrayCmdExit = 1002;
constexpr UINT kTrayCmdHide = 1003;

#ifndef DWMWA_WINDOW_CORNER_PREFERENCE
#define DWMWA_WINDOW_CORNER_PREFERENCE 33
#endif

#ifndef DWMWCP_ROUND
#define DWMWCP_ROUND 2
#endif

struct ToolbarButtonDef {
  const char* action;
  const wchar_t* glyph;
  const wchar_t* tooltip_zh;
  const wchar_t* tooltip_en;
  bool separator_before;
  bool is_danger;
};

constexpr std::array<ToolbarButtonDef, 11> kToolbarButtons = {{
    {"back", L"\xE72B", L"\u8FD4\u56DE", L"Back", false, false},
    {"home", L"\xE80F", L"\u4E3B\u9875", L"Home", false, false},
    {"recent", L"\xE7C4", L"\u6700\u8FD1\u5E94\u7528", L"Recents", false,
     false},
    {"volume_up", L"\xE995", L"\u97F3\u91CF +", L"Volume +", true, false},
    {"volume_down", L"\xE993", L"\u97F3\u91CF -", L"Volume -", false, false},
    {"power", L"\xE7E8", L"\u7535\u6E90 / \u4EAE\u606F\u5C4F",
     L"Power / Wake", false, false},
    {"screenshot", L"\xE722", L"\u4E00\u952E\u622A\u56FE", L"Screenshot", true,
     false},
    {"rotate", L"\xE7AD", L"\u65CB\u8F6C\u5C4F\u5E55", L"Rotate Screen", false,
     false},
    {"toggle_topmost", L"\xE718", L"\u7A97\u53E3\u7F6E\u9876",
     L"Always on Top", false, false},
    {"focus_main", L"\xE8A7", L"\u6253\u5F00 fScrcpy \u4E3B\u7A97\u53E3",
     L"Open fScrcpy", true, false},
    {"stop", L"\xE711", L"\u505C\u6B62\u6295\u5C4F", L"Stop Mirroring", false,
     true},
}};

int ScalePx(int logical_px, UINT dpi) {
  return MulDiv(logical_px, static_cast<int>(dpi), 96);
}

UINT GetWindowDpiSafe(HWND hwnd) {
  HMODULE user32 = ::GetModuleHandleW(L"user32.dll");
  if (user32 != nullptr) {
    using GetDpiForWindowFn = UINT(WINAPI*)(HWND);
    auto fn = reinterpret_cast<GetDpiForWindowFn>(
        ::GetProcAddress(user32, "GetDpiForWindow"));
    if (fn != nullptr && hwnd != nullptr) {
      UINT dpi = fn(hwnd);
      if (dpi >= 96) return dpi;
    }
  }
  HDC dc = ::GetDC(nullptr);
  UINT dpi = dc != nullptr ? static_cast<UINT>(::GetDeviceCaps(dc, LOGPIXELSY))
                           : 96;
  if (dc != nullptr) ::ReleaseDC(nullptr, dc);
  return dpi >= 96 ? dpi : 96;
}

RECT GetVisualWindowRect(HWND hwnd) {
  RECT rect{};
  if (SUCCEEDED(::DwmGetWindowAttribute(hwnd, DWMWA_EXTENDED_FRAME_BOUNDS,
                                        &rect, sizeof(rect)))) {
    if (rect.right > rect.left && rect.bottom > rect.top) {
      return rect;
    }
  }
  ::GetWindowRect(hwnd, &rect);
  return rect;
}

struct FindWindowContext {
  DWORD target_pid;
  HWND best_hwnd;
  LONG best_area;
};

BOOL CALLBACK EnumScrcpyWindowProc(HWND hwnd, LPARAM lparam) {
  auto* ctx = reinterpret_cast<FindWindowContext*>(lparam);
  DWORD pid = 0;
  ::GetWindowThreadProcessId(hwnd, &pid);
  if (pid != ctx->target_pid) return TRUE;
  if (!::IsWindowVisible(hwnd)) return TRUE;
  if (::GetWindow(hwnd, GW_OWNER) != nullptr) return TRUE;

  RECT rc{};
  if (!::GetWindowRect(hwnd, &rc)) return TRUE;
  LONG w = rc.right - rc.left;
  LONG h = rc.bottom - rc.top;
  if (w < 120 || h < 120) return TRUE;

  LONG area = w * h;
  if (area > ctx->best_area) {
    ctx->best_area = area;
    ctx->best_hwnd = hwnd;
  }
  return TRUE;
}

HWND FindMainWindowForPid(DWORD pid) {
  FindWindowContext ctx{pid, nullptr, 0};
  ::EnumWindows(EnumScrcpyWindowProc, reinterpret_cast<LPARAM>(&ctx));
  return ctx.best_hwnd;
}

bool FontExists(HDC dc, const wchar_t* face_name) {
  struct Probe {
    bool found = false;
  } probe;
  LOGFONTW lf{};
  lf.lfCharSet = DEFAULT_CHARSET;
  wcsncpy_s(lf.lfFaceName, face_name, _TRUNCATE);
  ::EnumFontFamiliesExW(
      dc, &lf,
      [](const LOGFONTW*, const TEXTMETRICW*, DWORD, LPARAM lp) -> int {
        reinterpret_cast<Probe*>(lp)->found = true;
        return 0;
      },
      reinterpret_cast<LPARAM>(&probe), 0);
  return probe.found;
}

}  // namespace

struct ScrcpyOverlayManager::CompanionSession {
  ScrcpyOverlayManager* manager = nullptr;
  std::string session_id;
  DWORD pid = 0;
  bool always_on_top = false;
  bool show_toolbar = true;
  bool icon_applied = false;
  int discovery_attempts = 0;

  HWND scrcpy_hwnd = nullptr;
  HWND toolbar_hwnd = nullptr;
  HWND tooltip_hwnd = nullptr;
  HWINEVENTHOOK event_hook = nullptr;

  UINT dpi = 96;
  int hovered_index = -1;
  int pressed_index = -1;
  bool tracking_mouse = false;
  std::vector<RECT> button_rects;
  std::vector<int> separator_ys;
  int toolbar_width = 44;
  int toolbar_height = 420;

  ~CompanionSession() { Cleanup(); }

  void Cleanup() {
    if (event_hook != nullptr) {
      ::UnhookWinEvent(event_hook);
      event_hook = nullptr;
    }
    if (toolbar_hwnd != nullptr) {
      ::KillTimer(toolbar_hwnd, kDiscoveryTimerId);
      ::KillTimer(toolbar_hwnd, kSyncTimerId);
      ::SetWindowLongPtrW(toolbar_hwnd, GWLP_USERDATA, 0);
      ::DestroyWindow(toolbar_hwnd);
      toolbar_hwnd = nullptr;
    }
    tooltip_hwnd = nullptr;
    scrcpy_hwnd = nullptr;
  }

  void ComputeLayout() {
    button_rects.clear();
    separator_ys.clear();

    const int pad_x = ScalePx(5, dpi);
    const int pad_y = ScalePx(6, dpi);
    const int btn_size = ScalePx(34, dpi);
    const int gap = ScalePx(3, dpi);
    const int sep_gap = ScalePx(9, dpi);

    toolbar_width = btn_size + pad_x * 2;
    int y = pad_y;

    for (size_t i = 0; i < kToolbarButtons.size(); ++i) {
      if (kToolbarButtons[i].separator_before) {
        separator_ys.push_back(y + sep_gap / 2);
        y += sep_gap;
      }
      RECT rc{pad_x, y, pad_x + btn_size, y + btn_size};
      button_rects.push_back(rc);
      y += btn_size + gap;
    }
    toolbar_height = y - gap + pad_y;
  }

  void RebuildTooltips() {
    if (toolbar_hwnd == nullptr) return;
    if (tooltip_hwnd == nullptr) {
      tooltip_hwnd = ::CreateWindowExW(
          WS_EX_TOPMOST, TOOLTIPS_CLASSW, nullptr,
          WS_POPUP | TTS_ALWAYSTIP | TTS_NOPREFIX, CW_USEDEFAULT,
          CW_USEDEFAULT, CW_USEDEFAULT, CW_USEDEFAULT, toolbar_hwnd, nullptr,
          ::GetModuleHandleW(nullptr), nullptr);
      if (tooltip_hwnd != nullptr) {
        ::SendMessageW(tooltip_hwnd, TTM_SETDELAYTIME, TTDT_INITIAL, 300);
        ::SendMessageW(tooltip_hwnd, TTM_SETDELAYTIME, TTDT_AUTOPOP, 5000);
      }
    }
    if (tooltip_hwnd == nullptr) return;

    for (UINT i = 0; i < static_cast<UINT>(kToolbarButtons.size()); ++i) {
      TTTOOLINFOW del_ti{};
      del_ti.cbSize = sizeof(del_ti);
      del_ti.hwnd = toolbar_hwnd;
      del_ti.uId = i + 1;
      ::SendMessageW(tooltip_hwnd, TTM_DELTOOLW, 0,
                     reinterpret_cast<LPARAM>(&del_ti));
    }

    const bool use_en = manager != nullptr && manager->is_english_;
    for (size_t i = 0; i < button_rects.size(); ++i) {
      TTTOOLINFOW ti{};
      ti.cbSize = sizeof(ti);
      ti.uFlags = TTF_SUBCLASS;
      ti.hwnd = toolbar_hwnd;
      ti.uId = static_cast<UINT_PTR>(i + 1);
      ti.rect = button_rects[i];
      ti.lpszText = const_cast<LPWSTR>(use_en ? kToolbarButtons[i].tooltip_en
                                              : kToolbarButtons[i].tooltip_zh);
      ::SendMessageW(tooltip_hwnd, TTM_ADDTOOLW, 0,
                     reinterpret_cast<LPARAM>(&ti));
    }
  }

  void ApplyCustomIconToScrcpy() {
    if (scrcpy_hwnd == nullptr || icon_applied || manager == nullptr) return;
    if (manager->app_icon_big_ != nullptr) {
      ::SendMessageW(scrcpy_hwnd, WM_SETICON, ICON_BIG,
                     reinterpret_cast<LPARAM>(manager->app_icon_big_));
    }
    if (manager->app_icon_small_ != nullptr) {
      ::SendMessageW(scrcpy_hwnd, WM_SETICON, ICON_SMALL,
                     reinterpret_cast<LPARAM>(manager->app_icon_small_));
    }
    icon_applied = true;
  }

  void ApplyWindowRounding() {
    if (toolbar_hwnd == nullptr) return;
    const DWORD corner_pref = DWMWCP_ROUND;
    HRESULT hr = ::DwmSetWindowAttribute(
        toolbar_hwnd, DWMWA_WINDOW_CORNER_PREFERENCE, &corner_pref,
        sizeof(corner_pref));
    if (FAILED(hr)) {
      int radius = ScalePx(10, dpi);
      HRGN rgn = ::CreateRoundRectRgn(0, 0, toolbar_width + 1,
                                      toolbar_height + 1, radius, radius);
      ::SetWindowRgn(toolbar_hwnd, rgn, TRUE);
    }
  }

  void AttachHookIfNeeded() {
    if (scrcpy_hwnd == nullptr || event_hook != nullptr) return;
    DWORD thread_id = ::GetWindowThreadProcessId(scrcpy_hwnd, nullptr);
    event_hook = ::SetWinEventHook(
        EVENT_SYSTEM_FOREGROUND, EVENT_OBJECT_LOCATIONCHANGE, nullptr,
        &ScrcpyOverlayManager::WinEventProc, pid, thread_id,
        WINEVENT_OUTOFCONTEXT | WINEVENT_SKIPOWNPROCESS);
  }

  void SyncPositionAndVisibility() {
    if (toolbar_hwnd == nullptr) return;

    if (scrcpy_hwnd == nullptr || !::IsWindow(scrcpy_hwnd)) {
      ::ShowWindow(toolbar_hwnd, SW_HIDE);
      return;
    }

    ApplyCustomIconToScrcpy();

    if (!show_toolbar || !::IsWindowVisible(scrcpy_hwnd) ||
        ::IsIconic(scrcpy_hwnd)) {
      ::ShowWindow(toolbar_hwnd, SW_HIDE);
      return;
    }

    UINT next_dpi = GetWindowDpiSafe(scrcpy_hwnd);
    if (next_dpi != dpi) {
      dpi = next_dpi;
      ComputeLayout();
      RebuildTooltips();
      ApplyWindowRounding();
    }

    RECT scrcpy_rc = GetVisualWindowRect(scrcpy_hwnd);
    const int gap = ScalePx(6, dpi);
    int target_x = scrcpy_rc.right + gap;
    int target_y = scrcpy_rc.top;

    HMONITOR monitor =
        ::MonitorFromWindow(scrcpy_hwnd, MONITOR_DEFAULTTONEAREST);
    MONITORINFO mi{};
    mi.cbSize = sizeof(mi);
    if (::GetMonitorInfoW(monitor, &mi)) {
      const RECT& work = mi.rcWork;
      // Flip to the left edge automatically if right side would clip offscreen.
      if (target_x + toolbar_width > work.right) {
        target_x = scrcpy_rc.left - gap - toolbar_width;
      }
      if (target_x < work.left) {
        target_x = work.right - toolbar_width - gap;
      }
      if (target_y + toolbar_height > work.bottom) {
        target_y = work.bottom - toolbar_height;
      }
      if (target_y < work.top) {
        target_y = work.top;
      }
    }

    // Track whether the target scrcpy window is currently topmost.
    LONG_PTR ex_style = ::GetWindowLongPtrW(scrcpy_hwnd, GWL_EXSTYLE);
    bool target_topmost = (ex_style & WS_EX_TOPMOST) != 0;
    if (target_topmost != always_on_top) {
      always_on_top = target_topmost;
      ::InvalidateRect(toolbar_hwnd, nullptr, FALSE);
    }

    HWND insert_after = always_on_top ? HWND_TOPMOST : HWND_NOTOPMOST;
    if (!always_on_top) {
      HWND prev = ::GetWindow(scrcpy_hwnd, GW_HWNDPREV);
      insert_after = (prev != nullptr && prev != toolbar_hwnd) ? prev : HWND_TOP;
    }

    UINT flags = SWP_NOACTIVATE | SWP_SHOWWINDOW;
    ::SetWindowPos(toolbar_hwnd, insert_after, target_x, target_y,
                   toolbar_width, toolbar_height, flags);
  }

  void ToggleTopMost() {
    if (scrcpy_hwnd == nullptr || !::IsWindow(scrcpy_hwnd)) return;
    always_on_top = !always_on_top;
    ::SetWindowPos(scrcpy_hwnd, always_on_top ? HWND_TOPMOST : HWND_NOTOPMOST,
                   0, 0, 0, 0, SWP_NOMOVE | SWP_NOSIZE | SWP_NOACTIVATE);
    SyncPositionAndVisibility();
    ::InvalidateRect(toolbar_hwnd, nullptr, FALSE);
  }

  int HitTestButton(int x, int y) const {
    POINT pt{x, y};
    for (size_t i = 0; i < button_rects.size(); ++i) {
      if (::PtInRect(&button_rects[i], pt)) {
        return static_cast<int>(i);
      }
    }
    return -1;
  }

  void Paint(HDC hdc) {
    RECT client{0, 0, toolbar_width, toolbar_height};
    HDC mem_dc = ::CreateCompatibleDC(hdc);
    HBITMAP bmp = ::CreateCompatibleBitmap(hdc, toolbar_width, toolbar_height);
    HGDIOBJ old_bmp = ::SelectObject(mem_dc, bmp);

    const bool dark = manager != nullptr && manager->is_dark_;
    const COLORREF bg_color = dark ? RGB(28, 32, 41) : RGB(248, 250, 252);
    const COLORREF border_color = dark ? RGB(55, 62, 77) : RGB(214, 222, 232);
    const COLORREF sep_color = dark ? RGB(48, 55, 68) : RGB(224, 230, 238);
    const COLORREF icon_color = dark ? RGB(230, 235, 243) : RGB(38, 46, 58);
    const COLORREF hover_bg = dark ? RGB(47, 54, 68) : RGB(232, 238, 246);
    const COLORREF press_bg = dark ? RGB(60, 70, 88) : RGB(218, 227, 240);
    const COLORREF accent_bg = dark ? RGB(37, 99, 235) : RGB(37, 99, 235);
    const COLORREF accent_fg = RGB(255, 255, 255);
    const COLORREF danger_bg = dark ? RGB(185, 28, 28) : RGB(220, 38, 38);

    HBRUSH bg_brush = ::CreateSolidBrush(bg_color);
    ::FillRect(mem_dc, &client, bg_brush);
    ::DeleteObject(bg_brush);

    // Subtle outer border
    HPEN border_pen = ::CreatePen(PS_SOLID, 1, border_color);
    HGDIOBJ old_pen = ::SelectObject(mem_dc, border_pen);
    HGDIOBJ old_brush = ::SelectObject(mem_dc, ::GetStockObject(NULL_BRUSH));
    ::Rectangle(mem_dc, 0, 0, toolbar_width, toolbar_height);
    ::SelectObject(mem_dc, old_brush);
    ::SelectObject(mem_dc, old_pen);
    ::DeleteObject(border_pen);

    // Group dividers
    HPEN sep_pen = ::CreatePen(PS_SOLID, 1, sep_color);
    old_pen = ::SelectObject(mem_dc, sep_pen);
    const int sep_margin = ScalePx(9, dpi);
    for (int sy : separator_ys) {
      ::MoveToEx(mem_dc, sep_margin, sy, nullptr);
      ::LineTo(mem_dc, toolbar_width - sep_margin, sy);
    }
    ::SelectObject(mem_dc, old_pen);
    ::DeleteObject(sep_pen);

    const wchar_t* icon_font_name =
        FontExists(mem_dc, L"Segoe Fluent Icons") ? L"Segoe Fluent Icons"
                                                  : L"Segoe MDL2 Assets";
    HFONT icon_font = ::CreateFontW(
        -ScalePx(15, dpi), 0, 0, 0, FW_NORMAL, FALSE, FALSE, FALSE,
        DEFAULT_CHARSET, OUT_DEFAULT_PRECIS, CLIP_DEFAULT_PRECIS,
        CLEARTYPE_QUALITY, DEFAULT_PITCH | FF_DONTCARE, icon_font_name);
    HGDIOBJ old_font = ::SelectObject(mem_dc, icon_font);
    ::SetBkMode(mem_dc, TRANSPARENT);

    const int btn_radius = ScalePx(8, dpi);
    for (size_t i = 0; i < button_rects.size(); ++i) {
      const auto& def = kToolbarButtons[i];
      RECT rc = button_rects[i];
      const int idx = static_cast<int>(i);
      const bool is_hovered = (idx == hovered_index);
      const bool is_pressed = (idx == pressed_index);
      const bool is_active_pin =
          (std::string(def.action) == "toggle_topmost" && always_on_top);

      COLORREF fg = icon_color;
      bool draw_pill = false;
      COLORREF pill_color = hover_bg;

      if (is_active_pin) {
        draw_pill = true;
        pill_color = accent_bg;
        fg = accent_fg;
      } else if (def.is_danger && (is_hovered || is_pressed)) {
        draw_pill = true;
        pill_color = danger_bg;
        fg = accent_fg;
      } else if (is_pressed) {
        draw_pill = true;
        pill_color = press_bg;
      } else if (is_hovered) {
        draw_pill = true;
        pill_color = hover_bg;
      }

      if (draw_pill) {
        HBRUSH pill_brush = ::CreateSolidBrush(pill_color);
        HPEN pill_pen = ::CreatePen(PS_SOLID, 1, pill_color);
        HGDIOBJ prev_b = ::SelectObject(mem_dc, pill_brush);
        HGDIOBJ prev_p = ::SelectObject(mem_dc, pill_pen);
        ::RoundRect(mem_dc, rc.left, rc.top, rc.right, rc.bottom, btn_radius,
                    btn_radius);
        ::SelectObject(mem_dc, prev_b);
        ::SelectObject(mem_dc, prev_p);
        ::DeleteObject(pill_brush);
        ::DeleteObject(pill_pen);
      }

      ::SetTextColor(mem_dc, fg);
      ::DrawTextW(mem_dc, def.glyph, -1, &rc,
                  DT_CENTER | DT_VCENTER | DT_SINGLELINE);
    }

    ::SelectObject(mem_dc, old_font);
    ::DeleteObject(icon_font);

    ::BitBlt(hdc, 0, 0, toolbar_width, toolbar_height, mem_dc, 0, 0, SRCCOPY);
    ::SelectObject(mem_dc, old_bmp);
    ::DeleteObject(bmp);
    ::DeleteDC(mem_dc);
  }
};

ScrcpyOverlayManager* ScrcpyOverlayManager::active_instance_ = nullptr;

ScrcpyOverlayManager::ScrcpyOverlayManager(HWND main_window,
                                           flutter::BinaryMessenger* messenger)
    : main_window_(main_window) {
  active_instance_ = this;
  taskbar_created_msg_ = ::RegisterWindowMessageW(L"TaskbarCreated");

  INITCOMMONCONTROLSEX icc{};
  icc.dwSize = sizeof(icc);
  icc.dwICC = ICC_WIN95_CLASSES;
  ::InitCommonControlsEx(&icc);

  HINSTANCE instance = ::GetModuleHandleW(nullptr);
  app_icon_big_ = reinterpret_cast<HICON>(::LoadImageW(
      instance, MAKEINTRESOURCEW(IDI_APP_ICON), IMAGE_ICON, 32, 32,
      LR_DEFAULTCOLOR));
  app_icon_small_ = reinterpret_cast<HICON>(::LoadImageW(
      instance, MAKEINTRESOURCEW(IDI_APP_ICON), IMAGE_ICON, 16, 16,
      LR_DEFAULTCOLOR));

  WNDCLASSEXW wc{};
  wc.cbSize = sizeof(wc);
  wc.style = CS_HREDRAW | CS_VREDRAW;
  wc.lpfnWndProc = &ScrcpyOverlayManager::ToolbarWndProc;
  wc.hInstance = instance;
  wc.hCursor = ::LoadCursorW(nullptr, IDC_HAND);
  wc.lpszClassName = kToolbarClassName;
  if (::RegisterClassExW(&wc) != 0 ||
      ::GetLastError() == ERROR_CLASS_ALREADY_EXISTS) {
    class_registered_ = true;
  }

  channel_ = std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
      messenger, "fscrcpy/mirror_overlay",
      &flutter::StandardMethodCodec::GetInstance());

  channel_->SetMethodCallHandler(
      [this](const auto& call, auto result) {
        this->HandleMethodCall(call, std::move(result));
      });

  // Keep the system tray icon resident for the lifetime of the application.
  AddTrayIcon();
}

ScrcpyOverlayManager::~ScrcpyOverlayManager() {
  RemoveTrayIcon();
  DetachAll();
  if (app_icon_big_ != nullptr) {
    ::DestroyIcon(app_icon_big_);
    app_icon_big_ = nullptr;
  }
  if (app_icon_small_ != nullptr) {
    ::DestroyIcon(app_icon_small_);
    app_icon_small_ = nullptr;
  }
  if (active_instance_ == this) {
    active_instance_ = nullptr;
  }
}

void ScrcpyOverlayManager::DetachAll() { sessions_.clear(); }

void ScrcpyOverlayManager::HandleMethodCall(
    const flutter::MethodCall<flutter::EncodableValue>& call,
    std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result) {
  const auto& method = call.method_name();
  const auto* args =
      std::get_if<flutter::EncodableMap>(call.arguments());

  if (method == "attachSession") {
    if (args == nullptr) {
      result->Error("INVALID_ARGS", "Expected map arguments");
      return;
    }
    std::string session_id;
    DWORD pid = 0;
    bool always_on_top = false;
    bool is_dark = is_dark_;
    bool show_toolbar = true;

    auto it_id = args->find(flutter::EncodableValue("sessionId"));
    if (it_id != args->end()) {
      if (const auto* s = std::get_if<std::string>(&it_id->second)) {
        session_id = *s;
      }
    }
    auto it_pid = args->find(flutter::EncodableValue("pid"));
    if (it_pid != args->end()) {
      if (const auto* v = std::get_if<int32_t>(&it_pid->second)) {
        pid = static_cast<DWORD>(*v);
      } else if (const auto* v64 = std::get_if<int64_t>(&it_pid->second)) {
        pid = static_cast<DWORD>(*v64);
      }
    }
    auto it_top = args->find(flutter::EncodableValue("alwaysOnTop"));
    if (it_top != args->end()) {
      if (const auto* b = std::get_if<bool>(&it_top->second)) {
        always_on_top = *b;
      }
    }
    auto it_dark = args->find(flutter::EncodableValue("isDark"));
    if (it_dark != args->end()) {
      if (const auto* b = std::get_if<bool>(&it_dark->second)) {
        is_dark = *b;
      }
    }
    auto it_show = args->find(flutter::EncodableValue("showToolbar"));
    if (it_show != args->end()) {
      if (const auto* b = std::get_if<bool>(&it_show->second)) {
        show_toolbar = *b;
      }
    }

    if (session_id.empty() || pid == 0) {
      result->Error("INVALID_ARGS", "sessionId and pid are required");
      return;
    }

    AttachSession(session_id, pid, always_on_top, is_dark, show_toolbar);
    result->Success();
    return;
  }

  if (method == "detachSession") {
    if (args != nullptr) {
      auto it_id = args->find(flutter::EncodableValue("sessionId"));
      if (it_id != args->end()) {
        if (const auto* s = std::get_if<std::string>(&it_id->second)) {
          DetachSession(*s);
        }
      }
    }
    result->Success();
    return;
  }

  if (method == "detachAll") {
    DetachAll();
    result->Success();
    return;
  }

  if (method == "setTheme") {
    if (args != nullptr) {
      auto it_dark = args->find(flutter::EncodableValue("isDark"));
      if (it_dark != args->end()) {
        if (const auto* b = std::get_if<bool>(&it_dark->second)) {
          SetTheme(*b);
        }
      }
    }
    result->Success();
    return;
  }

  if (method == "setLocale") {
    if (args != nullptr) {
      auto it_en = args->find(flutter::EncodableValue("isEn"));
      if (it_en != args->end()) {
        if (const auto* b = std::get_if<bool>(&it_en->second)) {
          SetLocale(*b);
        }
      }
    }
    result->Success();
    return;
  }

  if (method == "minimizeToTray") {
    MinimizeToTray();
    result->Success();
    return;
  }

  if (method == "restoreFromTray") {
    RestoreFromTray();
    result->Success();
    return;
  }

  if (method == "forceExitApp") {
    ForceExitApp();
    result->Success();
    return;
  }

  result->NotImplemented();
}

void ScrcpyOverlayManager::AttachSession(const std::string& session_id,
                                         DWORD pid, bool always_on_top,
                                         bool is_dark, bool show_toolbar) {
  if (!class_registered_) return;
  is_dark_ = is_dark;
  sessions_.erase(session_id);

  auto session = std::make_unique<CompanionSession>();
  session->manager = this;
  session->session_id = session_id;
  session->pid = pid;
  session->always_on_top = always_on_top;
  session->show_toolbar = show_toolbar;
  session->dpi = GetWindowDpiSafe(main_window_);
  session->ComputeLayout();

  HWND hwnd = ::CreateWindowExW(
      WS_EX_TOOLWINDOW | WS_EX_NOACTIVATE, kToolbarClassName, L"fScrcpy Tools",
      WS_POPUP, 0, 0, session->toolbar_width, session->toolbar_height, nullptr,
      nullptr, ::GetModuleHandleW(nullptr), session.get());
  if (hwnd == nullptr) return;

  session->toolbar_hwnd = hwnd;
  session->ApplyWindowRounding();
  session->RebuildTooltips();

  // Poll briefly until scrcpy finishes pushing server and creates its SDL window.
  ::SetTimer(hwnd, kDiscoveryTimerId, 120, nullptr);
  // Low-frequency fallback sync for DPI changes or missed shell events.
  ::SetTimer(hwnd, kSyncTimerId, 450, nullptr);

  sessions_[session_id] = std::move(session);
}

void ScrcpyOverlayManager::DetachSession(const std::string& session_id) {
  sessions_.erase(session_id);
}

void ScrcpyOverlayManager::SetTheme(bool is_dark) {
  if (is_dark_ == is_dark) return;
  is_dark_ = is_dark;
  for (const auto& kv : sessions_) {
    if (kv.second->toolbar_hwnd != nullptr) {
      ::InvalidateRect(kv.second->toolbar_hwnd, nullptr, FALSE);
    }
  }
}

void ScrcpyOverlayManager::SetLocale(bool is_english) {
  if (is_english_ == is_english) return;
  is_english_ = is_english;
  for (const auto& kv : sessions_) {
    kv.second->RebuildTooltips();
  }
}

void ScrcpyOverlayManager::NotifyAction(const std::string& session_id,
                                        const std::string& action) {
  if (!channel_) return;
  flutter::EncodableMap payload;
  payload[flutter::EncodableValue("sessionId")] =
      flutter::EncodableValue(session_id);
  payload[flutter::EncodableValue("action")] = flutter::EncodableValue(action);
  channel_->InvokeMethod(
      "onToolbarAction",
      std::make_unique<flutter::EncodableValue>(std::move(payload)));
}

void ScrcpyOverlayManager::NotifyTrayExitRequested() {
  if (!channel_) return;
  channel_->InvokeMethod("onTrayExitRequested", nullptr);
}

void ScrcpyOverlayManager::FocusMainWindow() { RestoreFromTray(); }

void ScrcpyOverlayManager::AddTrayIcon() {
  if (tray_icon_added_ || main_window_ == nullptr || !::IsWindow(main_window_)) {
    return;
  }
  NOTIFYICONDATAW nid{};
  nid.cbSize = sizeof(nid);
  nid.hWnd = main_window_;
  nid.uID = kTrayIconId;
  nid.uFlags = NIF_MESSAGE | NIF_ICON | NIF_TIP;
  nid.uCallbackMessage = kTrayCallbackMsg;
  nid.hIcon = app_icon_small_ != nullptr ? app_icon_small_ : app_icon_big_;
  wcsncpy_s(nid.szTip, L"fScrcpy", _TRUNCATE);
  if (::Shell_NotifyIconW(NIM_ADD, &nid)) {
    tray_icon_added_ = true;
  }
}

void ScrcpyOverlayManager::RemoveTrayIcon() {
  if (!tray_icon_added_ || main_window_ == nullptr) return;
  NOTIFYICONDATAW nid{};
  nid.cbSize = sizeof(nid);
  nid.hWnd = main_window_;
  nid.uID = kTrayIconId;
  ::Shell_NotifyIconW(NIM_DELETE, &nid);
  tray_icon_added_ = false;
}

void ScrcpyOverlayManager::MinimizeToTray() {
  if (main_window_ == nullptr || !::IsWindow(main_window_)) return;
  AddTrayIcon();
  hidden_in_tray_ = true;
  ::ShowWindow(main_window_, SW_HIDE);
}

void ScrcpyOverlayManager::RestoreFromTray() {
  if (main_window_ == nullptr || !::IsWindow(main_window_)) return;
  hidden_in_tray_ = false;
  if (::IsIconic(main_window_)) {
    ::ShowWindow(main_window_, SW_RESTORE);
  } else {
    ::ShowWindow(main_window_, SW_SHOW);
  }
  ::SetForegroundWindow(main_window_);
}

void ScrcpyOverlayManager::ShowTrayContextMenu() {
  if (main_window_ == nullptr || !::IsWindow(main_window_)) return;
  HMENU menu = ::CreatePopupMenu();
  if (menu == nullptr) return;

  const bool is_visible = !hidden_in_tray_ &&
                          ::IsWindowVisible(main_window_) &&
                          !::IsIconic(main_window_);

  ::AppendMenuW(menu, MF_STRING, kTrayCmdShow,
                is_english_ ? L"Show fScrcpy"
                            : L"\u6253\u5F00 fScrcpy \u4E3B\u7A97\u53E3");
  if (is_visible) {
    ::AppendMenuW(menu, MF_STRING, kTrayCmdHide,
                  is_english_ ? L"Minimize to Tray"
                              : L"\u6700\u5C0F\u5316\u5230\u6258\u76D8");
  }
  ::AppendMenuW(menu, MF_SEPARATOR, 0, nullptr);
  ::AppendMenuW(menu, MF_STRING, kTrayCmdExit,
                is_english_ ? L"Exit fScrcpy" : L"\u5F7B\u5E95\u9000\u51FA");
  ::SetMenuDefaultItem(menu, kTrayCmdShow, FALSE);

  POINT pt{};
  ::GetCursorPos(&pt);
  ::SetForegroundWindow(main_window_);
  UINT cmd = static_cast<UINT>(::TrackPopupMenu(
      menu, TPM_RIGHTBUTTON | TPM_NONOTIFY | TPM_RETURNCMD, pt.x, pt.y, 0,
      main_window_, nullptr));
  ::PostMessageW(main_window_, WM_NULL, 0, 0);
  ::DestroyMenu(menu);

  if (cmd == kTrayCmdShow) {
    RestoreFromTray();
  } else if (cmd == kTrayCmdHide) {
    MinimizeToTray();
  } else if (cmd == kTrayCmdExit) {
    NotifyTrayExitRequested();
  }
}

void ScrcpyOverlayManager::ForceExitApp() {
  RemoveTrayIcon();
  DetachAll();
  if (main_window_ != nullptr && ::IsWindow(main_window_)) {
    ::DestroyWindow(main_window_);
  }
}

bool ScrcpyOverlayManager::HandleMainWindowMessage(HWND hwnd, UINT message,
                                                   WPARAM wparam,
                                                   LPARAM lparam) {
  if (hwnd != main_window_) return false;

  if (taskbar_created_msg_ != 0 && message == taskbar_created_msg_) {
    tray_icon_added_ = false;
    AddTrayIcon();
    return false;
  }

  if (message == kTrayCallbackMsg && wparam == kTrayIconId) {
    const UINT evt = LOWORD(lparam);
    if (evt == WM_LBUTTONUP || evt == WM_LBUTTONDBLCLK) {
      RestoreFromTray();
      return true;
    }
    if (evt == WM_RBUTTONUP || evt == WM_CONTEXTMENU) {
      ShowTrayContextMenu();
      return true;
    }
  }

  return false;
}

void CALLBACK ScrcpyOverlayManager::WinEventProc(HWINEVENTHOOK hook,
                                                 DWORD event, HWND hwnd,
                                                 LONG id_object, LONG id_child,
                                                 DWORD event_thread,
                                                 DWORD event_time) {
  auto* mgr = active_instance_;
  if (mgr == nullptr || id_object != OBJID_WINDOW || hwnd == nullptr) return;

  for (const auto& kv : mgr->sessions_) {
    auto* s = kv.second.get();
    if (s->scrcpy_hwnd != hwnd) continue;

    if (event == EVENT_OBJECT_DESTROY) {
      s->scrcpy_hwnd = nullptr;
      if (s->toolbar_hwnd != nullptr) {
        ::ShowWindow(s->toolbar_hwnd, SW_HIDE);
      }
    } else if (event == EVENT_OBJECT_LOCATIONCHANGE ||
               event == EVENT_SYSTEM_FOREGROUND ||
               event == EVENT_SYSTEM_MINIMIZESTART ||
               event == EVENT_SYSTEM_MINIMIZEEND) {
      s->SyncPositionAndVisibility();
    }
    break;
  }
}

LRESULT CALLBACK ScrcpyOverlayManager::ToolbarWndProc(HWND hwnd, UINT message,
                                                      WPARAM wparam,
                                                      LPARAM lparam) {
  if (message == WM_NCCREATE) {
    auto* cs = reinterpret_cast<CREATESTRUCTW*>(lparam);
    ::SetWindowLongPtrW(hwnd, GWLP_USERDATA,
                        reinterpret_cast<LONG_PTR>(cs->lpCreateParams));
    return TRUE;
  }

  auto* s = reinterpret_cast<CompanionSession*>(
      ::GetWindowLongPtrW(hwnd, GWLP_USERDATA));
  if (s == nullptr) {
    return ::DefWindowProcW(hwnd, message, wparam, lparam);
  }

  switch (message) {
    case WM_MOUSEACTIVATE:
      return MA_NOACTIVATE;

    case WM_TIMER: {
      if (wparam == kDiscoveryTimerId) {
        if (s->scrcpy_hwnd == nullptr || !::IsWindow(s->scrcpy_hwnd)) {
          s->discovery_attempts++;
          HWND found = FindMainWindowForPid(s->pid);
          if (found != nullptr) {
            s->scrcpy_hwnd = found;
            s->ApplyCustomIconToScrcpy();
            s->AttachHookIfNeeded();
            s->SyncPositionAndVisibility();
            ::KillTimer(hwnd, kDiscoveryTimerId);
          } else if (s->discovery_attempts >= kMaxDiscoveryAttempts) {
            ::KillTimer(hwnd, kDiscoveryTimerId);
          }
        } else {
          ::KillTimer(hwnd, kDiscoveryTimerId);
        }
        return 0;
      }
      if (wparam == kSyncTimerId) {
        if (s->scrcpy_hwnd != nullptr) {
          s->SyncPositionAndVisibility();
        }
        return 0;
      }
      break;
    }

    case WM_MOUSEMOVE: {
      if (!s->tracking_mouse) {
        TRACKMOUSEEVENT tme{};
        tme.cbSize = sizeof(tme);
        tme.dwFlags = TME_LEAVE;
        tme.hwndTrack = hwnd;
        ::TrackMouseEvent(&tme);
        s->tracking_mouse = true;
      }
      int x = static_cast<short>(LOWORD(lparam));
      int y = static_cast<short>(HIWORD(lparam));
      int hit = s->HitTestButton(x, y);
      if (hit != s->hovered_index) {
        s->hovered_index = hit;
        ::InvalidateRect(hwnd, nullptr, FALSE);
      }
      return 0;
    }

    case WM_MOUSELEAVE:
      s->tracking_mouse = false;
      if (s->hovered_index != -1 || s->pressed_index != -1) {
        s->hovered_index = -1;
        s->pressed_index = -1;
        ::InvalidateRect(hwnd, nullptr, FALSE);
      }
      return 0;

    case WM_LBUTTONDOWN: {
      int x = static_cast<short>(LOWORD(lparam));
      int y = static_cast<short>(HIWORD(lparam));
      s->pressed_index = s->HitTestButton(x, y);
      ::InvalidateRect(hwnd, nullptr, FALSE);
      return 0;
    }

    case WM_LBUTTONUP: {
      int x = static_cast<short>(LOWORD(lparam));
      int y = static_cast<short>(HIWORD(lparam));
      int hit = s->HitTestButton(x, y);
      int was_pressed = s->pressed_index;
      s->pressed_index = -1;
      ::InvalidateRect(hwnd, nullptr, FALSE);

      if (hit >= 0 && hit == was_pressed &&
          hit < static_cast<int>(kToolbarButtons.size())) {
        const std::string action = kToolbarButtons[hit].action;
        if (action == "toggle_topmost") {
          s->ToggleTopMost();
        } else if (action == "focus_main") {
          if (s->manager != nullptr) {
            s->manager->FocusMainWindow();
          }
        }
        if (s->manager != nullptr) {
          s->manager->NotifyAction(s->session_id, action);
        }
      }
      return 0;
    }

    case WM_ERASEBKGND:
      return 1;

    case WM_PAINT: {
      PAINTSTRUCT ps{};
      HDC hdc = ::BeginPaint(hwnd, &ps);
      s->Paint(hdc);
      ::EndPaint(hwnd, &ps);
      return 0;
    }
  }

  return ::DefWindowProcW(hwnd, message, wparam, lparam);
}
