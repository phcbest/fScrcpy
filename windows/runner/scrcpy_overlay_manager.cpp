#include "scrcpy_overlay_manager.h"

#include <commctrl.h>
#include <dwmapi.h>
#include <flutter/standard_method_codec.h>
#include <objbase.h>
#include <shellapi.h>
#include <wincodec.h>

#include <algorithm>
#include <array>
#include <atomic>
#include <cstring>
#include <thread>
#include <vector>

#include "resource.h"

namespace {

constexpr wchar_t kToolbarClassName[] = L"FSCRCPY_COMPANION_TOOLBAR";
constexpr wchar_t kFlashClassName[] = L"FSCRCPY_SHUTTER_FLASH";
constexpr UINT_PTR kDiscoveryTimerId = 1;
constexpr UINT_PTR kSyncTimerId = 2;
constexpr UINT_PTR kPulseTimerId = 3;
constexpr UINT_PTR kFlashTimerId = 4;
constexpr UINT_PTR kScreenshotBadgeTimerId = 5;
constexpr int kMaxDiscoveryAttempts = 120;
constexpr UINT kTrayCallbackMsg = WM_APP + 101;
constexpr UINT kRecordExitedMsg = WM_APP + 102;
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

constexpr std::array<ToolbarButtonDef, 13> kToolbarButtons = {{
    {"back", L"\xE72B", L"\u8FD4\u56DE", L"Back", false, false},
    {"home", L"\xE80F", L"\u4E3B\u9875", L"Home", false, false},
    {"recent", L"\xE7C4", L"\u6700\u8FD1\u5E94\u7528", L"Recents", false,
     false},
    {"volume_up", L"\xE710", L"\u97F3\u91CF +", L"Volume +", true, false},
    {"volume_down", L"\xE738", L"\u97F3\u91CF -", L"Volume -", false, false},
    {"power", L"\xE7E8", L"\u7535\u6E90 / \u4EAE\u606F\u5C4F",
     L"Power / Wake", false, false},
    {"toggle_screen_off", L"\xE708",
     L"\u7184\u5C4F\u6295\u5C4F\uFF08\u4EC5\u5173\u624B\u673A\u5C4F\u5E55\uFF09",
     L"Turn Phone Screen Off (Keep Mirroring)", false, false},
    {"screenshot", L"\xE722", L"\u4E00\u952E\u622A\u56FE", L"Screenshot", true,
     false},
    {"record", L"\xE714", L"\u5F00\u59CB\u5F55\u5C4F",
     L"Start Recording", false, false},
    {"rotate", L"\xE7AD", L"\u65CB\u8F6C\u5C4F\u5E55", L"Rotate Screen", false,
     false},
    {"toggle_topmost", L"\xE718", L"\u7A97\u53E3\u7F6E\u9876",
     L"Pin Always on Top", false, false},
    {"focus_main", L"\xE770", L"\u8FD4\u56DE fScrcpy \u63A7\u5236\u4E2D\u5FC3",
     L"Open fScrcpy Control Center", true, false},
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

template <typename T>
class ComPtr {
 public:
  ComPtr() = default;
  ~ComPtr() { Reset(); }
  ComPtr(const ComPtr&) = delete;
  ComPtr& operator=(const ComPtr&) = delete;

  T** Put() {
    Reset();
    return &ptr_;
  }
  T* Get() const { return ptr_; }
  T* operator->() const { return ptr_; }
  explicit operator bool() const { return ptr_ != nullptr; }

  void Reset() {
    if (ptr_ != nullptr) {
      ptr_->Release();
      ptr_ = nullptr;
    }
  }

 private:
  T* ptr_ = nullptr;
};

std::wstring Utf8ToWide(const std::string& utf8) {
  if (utf8.empty()) return std::wstring();
  int needed = ::MultiByteToWideChar(
      CP_UTF8, 0, utf8.data(), static_cast<int>(utf8.size()), nullptr, 0);
  if (needed <= 0) return std::wstring();
  std::wstring out(static_cast<size_t>(needed), L'\0');
  ::MultiByteToWideChar(CP_UTF8, 0, utf8.data(), static_cast<int>(utf8.size()),
                        out.data(), needed);
  return out;
}

std::wstring QuoteWin32Arg(const std::wstring& arg) {
  if (!arg.empty() &&
      arg.find_first_of(L" \t\n\v\"") == std::wstring::npos) {
    return arg;
  }
  std::wstring out;
  out.push_back(L'"');
  for (auto it = arg.begin();; ++it) {
    size_t backslashes = 0;
    while (it != arg.end() && *it == L'\\') {
      ++it;
      ++backslashes;
    }
    if (it == arg.end()) {
      out.append(backslashes * 2, L'\\');
      break;
    }
    if (*it == L'"') {
      out.append(backslashes * 2 + 1, L'\\');
      out.push_back(L'"');
    } else {
      out.append(backslashes, L'\\');
      out.push_back(*it);
    }
  }
  out.push_back(L'"');
  return out;
}

std::vector<wchar_t> BuildEnvironmentWithAdb(const std::wstring& adb_path) {
  std::vector<std::wstring> entries;
  LPWCH env_block = ::GetEnvironmentStringsW();
  if (env_block != nullptr) {
    const wchar_t* cur = env_block;
    while (*cur != L'\0') {
      std::wstring item(cur);
      cur += item.size() + 1;
      bool is_adb = item.size() >= 4 &&
                    (item[0] == L'A' || item[0] == L'a') &&
                    (item[1] == L'D' || item[1] == L'd') &&
                    (item[2] == L'B' || item[2] == L'b') &&
                    item[3] == L'=';
      if (!is_adb) {
        entries.push_back(std::move(item));
      }
    }
    ::FreeEnvironmentStringsW(env_block);
  }
  entries.push_back(L"ADB=" + adb_path);
  std::sort(entries.begin(), entries.end(),
            [](const std::wstring& a, const std::wstring& b) {
              return ::_wcsicmp(a.c_str(), b.c_str()) < 0;
            });

  std::vector<wchar_t> block;
  for (const auto& entry : entries) {
    block.insert(block.end(), entry.begin(), entry.end());
    block.push_back(L'\0');
  }
  block.push_back(L'\0');
  return block;
}

bool SendCtrlCToPid(DWORD pid) {
  ::FreeConsole();
  if (!::AttachConsole(pid)) {
    return false;
  }
  ::SetConsoleCtrlHandler(nullptr, TRUE);
  BOOL sent = ::GenerateConsoleCtrlEvent(CTRL_C_EVENT, 0);
  if (!sent) {
    sent = ::GenerateConsoleCtrlEvent(CTRL_BREAK_EVENT, pid);
  }
  ::Sleep(40);
  ::FreeConsole();
  ::SetConsoleCtrlHandler(nullptr, FALSE);
  return sent != FALSE;
}

void SendScrcpyScreenPowerShortcut(HWND scrcpy_hwnd, bool turn_off) {
  if (scrcpy_hwnd == nullptr || !::IsWindow(scrcpy_hwnd)) return;
  if (::IsIconic(scrcpy_hwnd)) {
    ::ShowWindow(scrcpy_hwnd, SW_RESTORE);
  }
  ::BringWindowToTop(scrcpy_hwnd);
  ::SetForegroundWindow(scrcpy_hwnd);

  auto make_key = [](WORD vk, bool key_up) -> INPUT {
    INPUT in{};
    in.type = INPUT_KEYBOARD;
    in.ki.wVk = vk;
    in.ki.wScan = static_cast<WORD>(::MapVirtualKeyW(vk, MAPVK_VK_TO_VSC));
    in.ki.dwFlags = key_up ? KEYEVENTF_KEYUP : 0;
    return in;
  };

  // scrcpy built-in shortcuts: Alt+O turns physical display off while keeping
  // mirroring alive; Alt+Shift+O turns physical display back on.
  std::vector<INPUT> inputs;
  inputs.push_back(make_key(VK_LMENU, false));
  if (!turn_off) {
    inputs.push_back(make_key(VK_LSHIFT, false));
  }
  inputs.push_back(make_key('O', false));
  inputs.push_back(make_key('O', true));
  if (!turn_off) {
    inputs.push_back(make_key(VK_LSHIFT, true));
  }
  inputs.push_back(make_key(VK_LMENU, true));

  ::SendInput(static_cast<UINT>(inputs.size()), inputs.data(), sizeof(INPUT));
}

}  // namespace

struct ScrcpyOverlayManager::ManagedRecordProcess {
  std::string record_id;
  HANDLE process_handle = nullptr;
  DWORD pid = 0;
  std::atomic<bool> stop_requested{false};
  std::thread watcher_thread;

  ~ManagedRecordProcess() {
    if (watcher_thread.joinable()) {
      watcher_thread.join();
    }
    if (process_handle != nullptr) {
      ::CloseHandle(process_handle);
      process_handle = nullptr;
    }
  }
};

struct ScrcpyOverlayManager::CompanionSession {
  ScrcpyOverlayManager* manager = nullptr;
  std::string session_id;
  DWORD pid = 0;
  bool always_on_top = false;
  bool show_toolbar = true;
  bool is_recording = false;
  bool is_screen_off = false;
  bool rec_pulse_on = true;
  bool icon_applied = false;
  int discovery_attempts = 0;

  enum class ScreenshotFeedbackState { kIdle, kCapturing, kSuccess, kError };
  ScreenshotFeedbackState screenshot_state = ScreenshotFeedbackState::kIdle;
  int flash_step = 0;

  HWND scrcpy_hwnd = nullptr;
  HWND toolbar_hwnd = nullptr;
  HWND flash_hwnd = nullptr;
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
    if (flash_hwnd != nullptr) {
      ::DestroyWindow(flash_hwnd);
      flash_hwnd = nullptr;
    }
    if (toolbar_hwnd != nullptr) {
      ::KillTimer(toolbar_hwnd, kDiscoveryTimerId);
      ::KillTimer(toolbar_hwnd, kSyncTimerId);
      ::KillTimer(toolbar_hwnd, kPulseTimerId);
      ::KillTimer(toolbar_hwnd, kFlashTimerId);
      ::KillTimer(toolbar_hwnd, kScreenshotBadgeTimerId);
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
    const int btn_size = ScalePx(32, dpi);
    const int gap = ScalePx(3, dpi);
    const int sep_gap = ScalePx(8, dpi);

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
      const wchar_t* tip = use_en ? kToolbarButtons[i].tooltip_en
                                  : kToolbarButtons[i].tooltip_zh;
      const std::string action = kToolbarButtons[i].action;
      if (action == "record" && is_recording) {
        tip = use_en
                  ? L"Recording... Click to Stop & Save"
                  : L"\u6B63\u5728\u5F55\u5C4F \u00B7 \u70B9\u51FB\u505C\u6B62\u5E76\u4FDD\u5B58";
      } else if (action == "toggle_topmost" && always_on_top) {
        tip = use_en
                  ? L"Pinned on Top - Click to Unpin"
                  : L"\u5DF2\u7F6E\u9876 \u00B7 \u70B9\u51FB\u53D6\u6D88\u7F6E\u9876";
      } else if (action == "toggle_screen_off" && is_screen_off) {
        tip = use_en
                  ? L"Phone Screen Off - Click to Wake Screen"
                  : L"\u624B\u673A\u5DF2\u7184\u5C4F \u00B7 \u70B9\u51FB\u70B9\u4EAE\u5C4F\u5E55";
      }
      ti.lpszText = const_cast<LPWSTR>(tip);
      ::SendMessageW(tooltip_hwnd, TTM_ADDTOOLW, 0,
                     reinterpret_cast<LPARAM>(&ti));
    }
  }

  void UpdateRecordingPulseTimer() {
    if (toolbar_hwnd == nullptr) return;
    if (is_recording) {
      rec_pulse_on = true;
      ::SetTimer(toolbar_hwnd, kPulseTimerId, 550, nullptr);
    } else {
      ::KillTimer(toolbar_hwnd, kPulseTimerId);
      rec_pulse_on = false;
    }
  }

  void StartShutterFlash() {
    if (toolbar_hwnd == nullptr || manager == nullptr ||
        !manager->flash_class_registered_) {
      return;
    }
    if (!RebindScrcpyWindowIfNeeded() || !::IsWindowVisible(scrcpy_hwnd) ||
        ::IsIconic(scrcpy_hwnd)) {
      return;
    }

    RECT client_rc{};
    if (!::GetClientRect(scrcpy_hwnd, &client_rc)) return;
    POINT top_left{client_rc.left, client_rc.top};
    POINT bottom_right{client_rc.right, client_rc.bottom};
    ::ClientToScreen(scrcpy_hwnd, &top_left);
    ::ClientToScreen(scrcpy_hwnd, &bottom_right);
    const int width = bottom_right.x - top_left.x;
    const int height = bottom_right.y - top_left.y;
    if (width <= 0 || height <= 0) return;

    if (flash_hwnd == nullptr || !::IsWindow(flash_hwnd)) {
      flash_hwnd = ::CreateWindowExW(
          WS_EX_LAYERED | WS_EX_TRANSPARENT | WS_EX_TOOLWINDOW |
              WS_EX_NOACTIVATE,
          kFlashClassName, nullptr, WS_POPUP, top_left.x, top_left.y, width,
          height, nullptr, nullptr, ::GetModuleHandleW(nullptr), nullptr);
      if (flash_hwnd == nullptr) return;
    }

    flash_step = 0;
    ::SetLayeredWindowAttributes(flash_hwnd, 0, 175, LWA_ALPHA);
    HWND insert_after = always_on_top ? HWND_TOPMOST : HWND_TOP;
    ::SetWindowPos(flash_hwnd, insert_after, top_left.x, top_left.y, width,
                   height, SWP_NOACTIVATE | SWP_SHOWWINDOW);
    ::ShowWindow(flash_hwnd, SW_SHOWNOACTIVATE);
    ::SetTimer(toolbar_hwnd, kFlashTimerId, 20, nullptr);
  }

  void StepShutterFlash() {
    static constexpr std::array<BYTE, 8> kAlphas = {150, 118, 86, 58,
                                                    36,  20,  9,  0};
    if (flash_hwnd == nullptr || !::IsWindow(flash_hwnd) ||
        flash_step >= static_cast<int>(kAlphas.size())) {
      if (toolbar_hwnd != nullptr) {
        ::KillTimer(toolbar_hwnd, kFlashTimerId);
      }
      if (flash_hwnd != nullptr && ::IsWindow(flash_hwnd)) {
        ::ShowWindow(flash_hwnd, SW_HIDE);
      }
      return;
    }
    const BYTE alpha = kAlphas[static_cast<size_t>(flash_step)];
    flash_step++;
    if (alpha == 0) {
      ::ShowWindow(flash_hwnd, SW_HIDE);
      if (toolbar_hwnd != nullptr) {
        ::KillTimer(toolbar_hwnd, kFlashTimerId);
      }
    } else {
      ::SetLayeredWindowAttributes(flash_hwnd, 0, alpha, LWA_ALPHA);
    }
  }

  void SetScreenshotFeedback(const std::string& phase) {
    if (toolbar_hwnd == nullptr) return;
    if (phase == "start") {
      screenshot_state = ScreenshotFeedbackState::kCapturing;
      StartShutterFlash();
      ::SetTimer(toolbar_hwnd, kScreenshotBadgeTimerId, 8000, nullptr);
    } else if (phase == "success") {
      if (screenshot_state == ScreenshotFeedbackState::kIdle) {
        StartShutterFlash();
      }
      screenshot_state = ScreenshotFeedbackState::kSuccess;
      ::SetTimer(toolbar_hwnd, kScreenshotBadgeTimerId, 1200, nullptr);
    } else if (phase == "error") {
      screenshot_state = ScreenshotFeedbackState::kError;
      ::SetTimer(toolbar_hwnd, kScreenshotBadgeTimerId, 1200, nullptr);
    } else {
      screenshot_state = ScreenshotFeedbackState::kIdle;
      ::KillTimer(toolbar_hwnd, kScreenshotBadgeTimerId);
    }
    ::InvalidateRect(toolbar_hwnd, nullptr, FALSE);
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
    if (scrcpy_hwnd == nullptr) return;
    if (event_hook != nullptr) {
      ::UnhookWinEvent(event_hook);
      event_hook = nullptr;
    }
    DWORD thread_id = ::GetWindowThreadProcessId(scrcpy_hwnd, nullptr);
    event_hook = ::SetWinEventHook(
        EVENT_SYSTEM_FOREGROUND, EVENT_OBJECT_LOCATIONCHANGE, nullptr,
        &ScrcpyOverlayManager::WinEventProc, pid, thread_id,
        WINEVENT_OUTOFCONTEXT | WINEVENT_SKIPOWNPROCESS);
  }

  bool RebindScrcpyWindowIfNeeded() {
    if (scrcpy_hwnd != nullptr && ::IsWindow(scrcpy_hwnd)) {
      return true;
    }
    HWND found = FindMainWindowForPid(pid);
    if (found == nullptr) {
      scrcpy_hwnd = nullptr;
      return false;
    }
    scrcpy_hwnd = found;
    icon_applied = false;
    ApplyCustomIconToScrcpy();
    AttachHookIfNeeded();
    return true;
  }

  void SyncPositionAndVisibility() {
    if (toolbar_hwnd == nullptr) return;

    if (!RebindScrcpyWindowIfNeeded()) {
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
    const LONG_PTR ex_style = ::GetWindowLongPtrW(scrcpy_hwnd, GWL_EXSTYLE);
    const bool target_topmost = (ex_style & WS_EX_TOPMOST) != 0;
    if (target_topmost != always_on_top) {
      always_on_top = target_topmost;
      RebuildTooltips();
      ::InvalidateRect(toolbar_hwnd, nullptr, FALSE);
    }

    const bool toolbar_is_visible = ::IsWindowVisible(toolbar_hwnd) != FALSE;
    const bool toolbar_is_topmost =
        (::GetWindowLongPtrW(toolbar_hwnd, GWL_EXSTYLE) & WS_EX_TOPMOST) != 0;

    // When unpinning from topmost, explicitly clear WS_EX_TOPMOST first;
    // passing a regular HWND to SetWindowPos does not strip topmost status.
    if (!always_on_top && toolbar_is_topmost) {
      ::SetWindowPos(toolbar_hwnd, HWND_NOTOPMOST, 0, 0, 0, 0,
                     SWP_NOMOVE | SWP_NOSIZE | SWP_NOACTIVATE);
    }

    HWND insert_after = HWND_TOPMOST;
    if (!always_on_top) {
      if (::GetForegroundWindow() == scrcpy_hwnd) {
        // When scrcpy is active, keep the companion toolbar at the top of the
        // non-topmost band so hidden/IME/tooltip windows can never bury it.
        insert_after = HWND_TOP;
      } else {
        // Find the first visible, non-topmost window immediately above scrcpy.
        HWND prev = ::GetWindow(scrcpy_hwnd, GW_HWNDPREV);
        while (prev != nullptr &&
               (prev == toolbar_hwnd || !::IsWindowVisible(prev) ||
                (::GetWindowLongPtrW(prev, GWL_EXSTYLE) & WS_EX_TOPMOST) !=
                    0)) {
          prev = ::GetWindow(prev, GW_HWNDPREV);
        }
        insert_after = (prev != nullptr) ? prev : HWND_TOP;
      }
    }

    // Skip redundant SetWindowPos calls if geometry, visibility, and Z-order
    // are already aligned to avoid DWM flicker.
    RECT cur_rc{};
    const bool same_rect =
        toolbar_is_visible && ::GetWindowRect(toolbar_hwnd, &cur_rc) &&
        cur_rc.left == target_x && cur_rc.top == target_y &&
        (cur_rc.right - cur_rc.left) == toolbar_width &&
        (cur_rc.bottom - cur_rc.top) == toolbar_height;
    const bool z_ok =
        always_on_top
            ? (toolbar_is_topmost &&
               ::GetWindow(toolbar_hwnd, GW_HWNDNEXT) == scrcpy_hwnd)
            : (!toolbar_is_topmost &&
               ::GetWindow(toolbar_hwnd, GW_HWNDNEXT) == scrcpy_hwnd);
    if (same_rect && z_ok) {
      return;
    }

    UINT flags = SWP_NOACTIVATE | SWP_SHOWWINDOW;
    ::SetWindowPos(toolbar_hwnd, insert_after, target_x, target_y,
                   toolbar_width, toolbar_height, flags);
    if (!toolbar_is_visible) {
      ::ShowWindow(toolbar_hwnd, SW_SHOWNOACTIVATE);
    }
  }

  void ToggleTopMost() {
    if (!RebindScrcpyWindowIfNeeded()) return;
    always_on_top = !always_on_top;
    ::SetWindowPos(scrcpy_hwnd, always_on_top ? HWND_TOPMOST : HWND_NOTOPMOST,
                   0, 0, 0, 0, SWP_NOMOVE | SWP_NOSIZE | SWP_NOACTIVATE);
    if (!always_on_top && toolbar_hwnd != nullptr) {
      ::SetWindowPos(toolbar_hwnd, HWND_NOTOPMOST, 0, 0, 0, 0,
                     SWP_NOMOVE | SWP_NOSIZE | SWP_NOACTIVATE);
    }
    RebuildTooltips();
    SyncPositionAndVisibility();
    ::InvalidateRect(toolbar_hwnd, nullptr, FALSE);
  }

  void ToggleScreenOff() {
    if (!RebindScrcpyWindowIfNeeded()) return;
    is_screen_off = !is_screen_off;
    SendScrcpyScreenPowerShortcut(scrcpy_hwnd, is_screen_off);
    RebuildTooltips();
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
    const COLORREF rocker_bg = dark ? RGB(36, 42, 54) : RGB(239, 243, 249);
    const COLORREF rocker_border = dark ? RGB(54, 62, 78) : RGB(218, 226, 236);
    const COLORREF accent_bg = dark ? RGB(37, 99, 235) : RGB(37, 99, 235);
    const COLORREF accent_fg = RGB(255, 255, 255);
    const COLORREF screen_off_bg = dark ? RGB(99, 102, 241) : RGB(79, 70, 229);
    const COLORREF success_bg = dark ? RGB(16, 185, 129) : RGB(5, 150, 105);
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

    // Top status accent strip: crimson when recording, cobalt when pinned.
    if (is_recording || always_on_top) {
      const COLORREF strip_color =
          is_recording ? (rec_pulse_on ? RGB(239, 68, 68) : RGB(185, 28, 28))
                       : accent_bg;
      const int strip_h = (std::max)(2, ScalePx(3, dpi));
      RECT strip_rc{1, 1, toolbar_width - 1, 1 + strip_h};
      HBRUSH strip_brush = ::CreateSolidBrush(strip_color);
      ::FillRect(mem_dc, &strip_rc, strip_brush);
      ::DeleteObject(strip_brush);
    }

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

    // Draw a subtle unified volume-rocker capsule behind volume_up & volume_down.
    int vol_up_idx = -1;
    int vol_down_idx = -1;
    for (size_t i = 0; i < button_rects.size(); ++i) {
      if (std::string(kToolbarButtons[i].action) == "volume_up") {
        vol_up_idx = static_cast<int>(i);
      } else if (std::string(kToolbarButtons[i].action) == "volume_down") {
        vol_down_idx = static_cast<int>(i);
      }
    }
    if (vol_up_idx >= 0 && vol_down_idx >= 0) {
      const RECT& r_up = button_rects[static_cast<size_t>(vol_up_idx)];
      const RECT& r_down = button_rects[static_cast<size_t>(vol_down_idx)];
      HBRUSH rocker_brush = ::CreateSolidBrush(rocker_bg);
      HPEN rocker_pen = ::CreatePen(PS_SOLID, 1, rocker_border);
      HGDIOBJ prev_b = ::SelectObject(mem_dc, rocker_brush);
      HGDIOBJ prev_p = ::SelectObject(mem_dc, rocker_pen);
      ::RoundRect(mem_dc, r_up.left, r_up.top, r_down.right, r_down.bottom,
                  btn_radius, btn_radius);
      ::SelectObject(mem_dc, prev_b);
      ::SelectObject(mem_dc, prev_p);
      ::DeleteObject(rocker_brush);
      ::DeleteObject(rocker_pen);

      // Subtle hairline divider between volume + and volume -
      const int mid_y = (r_up.bottom + r_down.top) / 2;
      const int inset = ScalePx(7, dpi);
      HPEN mid_pen = ::CreatePen(PS_SOLID, 1, rocker_border);
      prev_p = ::SelectObject(mem_dc, mid_pen);
      ::MoveToEx(mem_dc, r_up.left + inset, mid_y, nullptr);
      ::LineTo(mem_dc, r_up.right - inset, mid_y);
      ::SelectObject(mem_dc, prev_p);
      ::DeleteObject(mid_pen);
    }

    for (size_t i = 0; i < button_rects.size(); ++i) {
      const auto& def = kToolbarButtons[i];
      RECT rc = button_rects[i];
      const int idx = static_cast<int>(i);
      const bool is_hovered = (idx == hovered_index);
      const bool is_pressed = (idx == pressed_index);
      const bool is_vol_up = (std::string(def.action) == "volume_up");
      const bool is_vol_down = (std::string(def.action) == "volume_down");
      const bool is_active_pin =
          (std::string(def.action) == "toggle_topmost" && always_on_top);
      const bool is_active_screen_off =
          (std::string(def.action) == "toggle_screen_off" && is_screen_off);
      const bool is_active_record =
          (std::string(def.action) == "record" && is_recording);
      const bool is_screenshot_btn = (std::string(def.action) == "screenshot");

      COLORREF fg = icon_color;
      bool draw_pill = false;
      COLORREF pill_color = hover_bg;
      const wchar_t* glyph_to_draw = def.glyph;

      if (is_screenshot_btn &&
          screenshot_state != ScreenshotFeedbackState::kIdle) {
        draw_pill = true;
        fg = accent_fg;
        if (screenshot_state == ScreenshotFeedbackState::kSuccess) {
          pill_color = success_bg;
          glyph_to_draw = L"\xE73E";
        } else if (screenshot_state == ScreenshotFeedbackState::kError) {
          pill_color = danger_bg;
          glyph_to_draw = L"\xE783";
        } else {
          pill_color = accent_bg;
        }
      } else if (is_active_record) {
        draw_pill = true;
        pill_color = rec_pulse_on ? RGB(220, 38, 38) : RGB(175, 25, 25);
        fg = accent_fg;
        glyph_to_draw = L"\xE71A";
      } else if (is_active_screen_off) {
        draw_pill = true;
        pill_color = screen_off_bg;
        fg = accent_fg;
        glyph_to_draw = L"\xE706";
      } else if (is_active_pin) {
        draw_pill = true;
        pill_color = accent_bg;
        fg = accent_fg;
        glyph_to_draw = L"\xE840";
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
        RECT pill_rc = rc;
        if (is_vol_up || is_vol_down) {
          const int pad = ScalePx(2, dpi);
          pill_rc.left += pad;
          pill_rc.right -= pad;
          pill_rc.top += pad;
          pill_rc.bottom -= pad;
        }
        HBRUSH pill_brush = ::CreateSolidBrush(pill_color);
        HPEN pill_pen = ::CreatePen(PS_SOLID, 1, pill_color);
        HGDIOBJ prev_b = ::SelectObject(mem_dc, pill_brush);
        HGDIOBJ prev_p = ::SelectObject(mem_dc, pill_pen);
        ::RoundRect(mem_dc, pill_rc.left, pill_rc.top, pill_rc.right,
                    pill_rc.bottom, btn_radius, btn_radius);
        ::SelectObject(mem_dc, prev_b);
        ::SelectObject(mem_dc, prev_p);
        ::DeleteObject(pill_brush);
        ::DeleteObject(pill_pen);
      }

      ::SetTextColor(mem_dc, fg);
      ::DrawTextW(mem_dc, glyph_to_draw, -1, &rc,
                  DT_CENTER | DT_VCENTER | DT_SINGLELINE);

      // Corner state badge dot for active recording, screen-off, or pinned.
      if (is_active_record || is_active_screen_off || is_active_pin) {
        const int dot_d = (std::max)(4, ScalePx(5, dpi));
        const int margin = ScalePx(4, dpi);
        const COLORREF dot_color =
            is_active_record
                ? (rec_pulse_on ? RGB(255, 255, 255) : RGB(254, 202, 202))
                : (is_active_screen_off ? RGB(224, 231, 255)
                                        : RGB(191, 219, 254));
        HBRUSH dot_brush = ::CreateSolidBrush(dot_color);
        HPEN dot_pen = ::CreatePen(PS_SOLID, 1, dot_color);
        HGDIOBJ prev_b = ::SelectObject(mem_dc, dot_brush);
        HGDIOBJ prev_p = ::SelectObject(mem_dc, dot_pen);
        ::Ellipse(mem_dc, rc.right - margin - dot_d, rc.top + margin,
                  rc.right - margin, rc.top + margin + dot_d);
        ::SelectObject(mem_dc, prev_b);
        ::SelectObject(mem_dc, prev_p);
        ::DeleteObject(dot_brush);
        ::DeleteObject(dot_pen);
      }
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

  WNDCLASSEXW flash_wc{};
  flash_wc.cbSize = sizeof(flash_wc);
  flash_wc.lpfnWndProc = ::DefWindowProcW;
  flash_wc.hInstance = instance;
  flash_wc.hbrBackground = static_cast<HBRUSH>(::GetStockObject(WHITE_BRUSH));
  flash_wc.lpszClassName = kFlashClassName;
  if (::RegisterClassExW(&flash_wc) != 0 ||
      ::GetLastError() == ERROR_CLASS_ALREADY_EXISTS) {
    flash_class_registered_ = true;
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
  StopAllRecordingProcessesSync();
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
    bool is_recording = false;
    bool is_screen_off = false;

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
    auto it_rec = args->find(flutter::EncodableValue("isRecording"));
    if (it_rec != args->end()) {
      if (const auto* b = std::get_if<bool>(&it_rec->second)) {
        is_recording = *b;
      }
    }
    auto it_soff = args->find(flutter::EncodableValue("isScreenOff"));
    if (it_soff != args->end()) {
      if (const auto* b = std::get_if<bool>(&it_soff->second)) {
        is_screen_off = *b;
      }
    }

    if (session_id.empty() || pid == 0) {
      result->Error("INVALID_ARGS", "sessionId and pid are required");
      return;
    }

    AttachSession(session_id, pid, always_on_top, is_dark, show_toolbar,
                  is_recording, is_screen_off);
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

  if (method == "setRecordingState") {
    if (args != nullptr) {
      std::string session_id;
      bool is_recording = false;
      auto it_id = args->find(flutter::EncodableValue("sessionId"));
      if (it_id != args->end()) {
        if (const auto* s = std::get_if<std::string>(&it_id->second)) {
          session_id = *s;
        }
      }
      auto it_rec = args->find(flutter::EncodableValue("isRecording"));
      if (it_rec != args->end()) {
        if (const auto* b = std::get_if<bool>(&it_rec->second)) {
          is_recording = *b;
        }
      }
      if (!session_id.empty()) {
        SetRecordingState(session_id, is_recording);
      }
    }
    result->Success();
    return;
  }

  if (method == "toggleScreenOff") {
    if (args != nullptr) {
      auto it_id = args->find(flutter::EncodableValue("sessionId"));
      if (it_id != args->end()) {
        if (const auto* s = std::get_if<std::string>(&it_id->second)) {
          ToggleScreenOff(*s);
        }
      }
    }
    result->Success();
    return;
  }

  if (method == "triggerScreenshotFeedback") {
    if (args != nullptr) {
      std::string session_id;
      std::string phase;
      auto it_id = args->find(flutter::EncodableValue("sessionId"));
      if (it_id != args->end()) {
        if (const auto* s = std::get_if<std::string>(&it_id->second)) {
          session_id = *s;
        }
      }
      auto it_phase = args->find(flutter::EncodableValue("phase"));
      if (it_phase != args->end()) {
        if (const auto* s = std::get_if<std::string>(&it_phase->second)) {
          phase = *s;
        }
      }
      if (!session_id.empty() && !phase.empty()) {
        TriggerScreenshotFeedback(session_id, phase);
      }
    }
    result->Success();
    return;
  }

  if (method == "copyImageToClipboard") {
    if (args == nullptr) {
      result->Success(flutter::EncodableValue(false));
      return;
    }
    std::string path;
    auto it_path = args->find(flutter::EncodableValue("path"));
    if (it_path != args->end()) {
      if (const auto* s = std::get_if<std::string>(&it_path->second)) {
        path = *s;
      }
    }
    bool ok = !path.empty() && CopyImageToClipboard(path);
    result->Success(flutter::EncodableValue(ok));
    return;
  }

  if (method == "startRecordingProcess") {
    if (args == nullptr) {
      result->Error("INVALID_ARGS", "Expected map arguments");
      return;
    }
    std::string record_id;
    std::string executable;
    std::string working_dir;
    std::string adb_path;
    std::vector<std::string> proc_args;

    auto read_str = [&](const char* key, std::string* dst) {
      auto it = args->find(flutter::EncodableValue(key));
      if (it != args->end()) {
        if (const auto* s = std::get_if<std::string>(&it->second)) {
          *dst = *s;
        }
      }
    };
    read_str("recordId", &record_id);
    read_str("executable", &executable);
    read_str("workingDir", &working_dir);
    read_str("adbPath", &adb_path);

    auto it_args = args->find(flutter::EncodableValue("args"));
    if (it_args != args->end()) {
      if (const auto* list =
              std::get_if<flutter::EncodableList>(&it_args->second)) {
        for (const auto& item : *list) {
          if (const auto* s = std::get_if<std::string>(&item)) {
            proc_args.push_back(*s);
          }
        }
      }
    }

    if (record_id.empty() || executable.empty()) {
      result->Error("INVALID_ARGS", "recordId and executable are required");
      return;
    }

    DWORD pid = 0;
    std::string err;
    if (!StartRecordingProcess(record_id, executable, proc_args, working_dir,
                               adb_path, &pid, &err)) {
      result->Error("START_FAILED", err);
      return;
    }
    result->Success(flutter::EncodableValue(static_cast<int64_t>(pid)));
    return;
  }

  if (method == "stopRecordingProcess") {
    if (args != nullptr) {
      auto it_id = args->find(flutter::EncodableValue("recordId"));
      if (it_id != args->end()) {
        if (const auto* s = std::get_if<std::string>(&it_id->second)) {
          bool ok = StopRecordingProcess(*s);
          result->Success(flutter::EncodableValue(ok));
          return;
        }
      }
    }
    result->Success(flutter::EncodableValue(false));
    return;
  }

  result->NotImplemented();
}

void ScrcpyOverlayManager::AttachSession(const std::string& session_id,
                                         DWORD pid, bool always_on_top,
                                         bool is_dark, bool show_toolbar,
                                         bool is_recording,
                                         bool is_screen_off) {
  if (!class_registered_) return;
  is_dark_ = is_dark;
  sessions_.erase(session_id);

  auto session = std::make_unique<CompanionSession>();
  session->manager = this;
  session->session_id = session_id;
  session->pid = pid;
  session->always_on_top = always_on_top;
  session->show_toolbar = show_toolbar;
  session->is_recording = is_recording;
  session->is_screen_off = is_screen_off;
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
  session->UpdateRecordingPulseTimer();

  // Poll briefly until scrcpy finishes pushing server and creates its SDL window.
  ::SetTimer(hwnd, kDiscoveryTimerId, 120, nullptr);
  // Periodic guard sync for DPI changes, missed shell events, or recreated HWNDs.
  ::SetTimer(hwnd, kSyncTimerId, 250, nullptr);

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

void ScrcpyOverlayManager::SetRecordingState(const std::string& session_id,
                                             bool is_recording) {
  auto it = sessions_.find(session_id);
  if (it == sessions_.end()) return;
  if (it->second->is_recording == is_recording) return;
  it->second->is_recording = is_recording;
  it->second->UpdateRecordingPulseTimer();
  it->second->RebuildTooltips();
  if (it->second->toolbar_hwnd != nullptr) {
    ::InvalidateRect(it->second->toolbar_hwnd, nullptr, FALSE);
  }
}

void ScrcpyOverlayManager::ToggleScreenOff(const std::string& session_id) {
  auto it = sessions_.find(session_id);
  if (it == sessions_.end()) return;
  it->second->ToggleScreenOff();
}

void ScrcpyOverlayManager::TriggerScreenshotFeedback(
    const std::string& session_id, const std::string& phase) {
  auto it = sessions_.find(session_id);
  if (it == sessions_.end()) return;
  it->second->SetScreenshotFeedback(phase);
}

bool ScrcpyOverlayManager::CopyImageToClipboard(const std::string& utf8_path) {
  const std::wstring wide_path = Utf8ToWide(utf8_path);
  if (wide_path.empty()) return false;

  // Read raw PNG bytes so apps supporting lossless PNG clipboard format can
  // preserve alpha/original encoding alongside CF_DIB compatibility.
  std::vector<BYTE> raw_png;
  HANDLE hfile = ::CreateFileW(wide_path.c_str(), GENERIC_READ, FILE_SHARE_READ,
                               nullptr, OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL,
                               nullptr);
  if (hfile == INVALID_HANDLE_VALUE) return false;
  LARGE_INTEGER file_size{};
  if (::GetFileSizeEx(hfile, &file_size) && file_size.QuadPart > 0 &&
      file_size.QuadPart <= 64 * 1024 * 1024) {
    raw_png.resize(static_cast<size_t>(file_size.QuadPart));
    DWORD bytes_read = 0;
    if (!::ReadFile(hfile, raw_png.data(), static_cast<DWORD>(raw_png.size()),
                    &bytes_read, nullptr) ||
        bytes_read != raw_png.size()) {
      raw_png.clear();
    }
  }
  ::CloseHandle(hfile);
  if (raw_png.empty()) return false;

  // Decode PNG via WIC into 32bpp BGRA for universal Windows CF_DIB support.
  const HRESULT co_hr = ::CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);
  const bool need_uninit = (co_hr == S_OK);

  std::vector<BYTE> dib_pixels;
  UINT width = 0;
  UINT height = 0;
  bool decoded = false;
  {
    ComPtr<IWICImagingFactory> factory;
    HRESULT hr = ::CoCreateInstance(CLSID_WICImagingFactory, nullptr,
                                    CLSCTX_INPROC_SERVER,
                                    IID_PPV_ARGS(factory.Put()));
    ComPtr<IWICBitmapDecoder> decoder;
    if (SUCCEEDED(hr) && factory) {
      hr = factory->CreateDecoderFromFilename(
          wide_path.c_str(), nullptr, GENERIC_READ,
          WICDecodeMetadataCacheOnLoad, decoder.Put());
    }
    ComPtr<IWICBitmapFrameDecode> frame;
    if (SUCCEEDED(hr) && decoder) {
      hr = decoder->GetFrame(0, frame.Put());
    }
    if (SUCCEEDED(hr) && frame) {
      hr = frame->GetSize(&width, &height);
    }
    ComPtr<IWICFormatConverter> converter;
    if (SUCCEEDED(hr) && width > 0 && height > 0 && width <= 16384 &&
        height <= 16384) {
      hr = factory->CreateFormatConverter(converter.Put());
      if (SUCCEEDED(hr) && converter) {
        hr = converter->Initialize(frame.Get(), GUID_WICPixelFormat32bppBGRA,
                                   WICBitmapDitherTypeNone, nullptr, 0.0,
                                   WICBitmapPaletteTypeCustom);
      }
      if (SUCCEEDED(hr)) {
        const UINT stride = width * 4;
        const size_t total = static_cast<size_t>(stride) * height;
        std::vector<BYTE> top_down(total);
        hr = converter->CopyPixels(nullptr, stride, static_cast<UINT>(total),
                                   top_down.data());
        if (SUCCEEDED(hr)) {
          // Flip to bottom-up rows for maximum CF_DIB compatibility.
          dib_pixels.resize(total);
          for (UINT y = 0; y < height; ++y) {
            const BYTE* src_row = top_down.data() + static_cast<size_t>(y) * stride;
            BYTE* dst_row =
                dib_pixels.data() + static_cast<size_t>(height - 1 - y) * stride;
            std::memcpy(dst_row, src_row, stride);
          }
          decoded = true;
        }
      }
    }
  }
  if (need_uninit) {
    ::CoUninitialize();
  }

  if (!::OpenClipboard(main_window_)) {
    return false;
  }
  ::EmptyClipboard();

  bool any_set = false;
  if (decoded && !dib_pixels.empty()) {
    const size_t dib_size = sizeof(BITMAPINFOHEADER) + dib_pixels.size();
    HGLOBAL h_dib = ::GlobalAlloc(GMEM_MOVEABLE, dib_size);
    if (h_dib != nullptr) {
      void* ptr = ::GlobalLock(h_dib);
      if (ptr != nullptr) {
        auto* header = reinterpret_cast<BITMAPINFOHEADER*>(ptr);
        std::memset(header, 0, sizeof(BITMAPINFOHEADER));
        header->biSize = sizeof(BITMAPINFOHEADER);
        header->biWidth = static_cast<LONG>(width);
        header->biHeight = static_cast<LONG>(height);
        header->biPlanes = 1;
        header->biBitCount = 32;
        header->biCompression = BI_RGB;
        header->biSizeImage = static_cast<DWORD>(dib_pixels.size());
        std::memcpy(reinterpret_cast<BYTE*>(ptr) + sizeof(BITMAPINFOHEADER),
                    dib_pixels.data(), dib_pixels.size());
        ::GlobalUnlock(h_dib);
        if (::SetClipboardData(CF_DIB, h_dib) != nullptr) {
          any_set = true;
        } else {
          ::GlobalFree(h_dib);
        }
      } else {
        ::GlobalFree(h_dib);
      }
    }
  }

  const UINT png_fmt = ::RegisterClipboardFormatW(L"PNG");
  if (png_fmt != 0) {
    HGLOBAL h_png = ::GlobalAlloc(GMEM_MOVEABLE, raw_png.size());
    if (h_png != nullptr) {
      void* ptr = ::GlobalLock(h_png);
      if (ptr != nullptr) {
        std::memcpy(ptr, raw_png.data(), raw_png.size());
        ::GlobalUnlock(h_png);
        if (::SetClipboardData(png_fmt, h_png) != nullptr) {
          any_set = true;
        } else {
          ::GlobalFree(h_png);
        }
      } else {
        ::GlobalFree(h_png);
      }
    }
  }

  ::CloseClipboard();
  return any_set;
}

bool ScrcpyOverlayManager::StartRecordingProcess(
    const std::string& record_id, const std::string& executable,
    const std::vector<std::string>& args, const std::string& working_dir,
    const std::string& adb_path, DWORD* out_pid, std::string* out_error) {
  if (record_processes_.find(record_id) != record_processes_.end()) {
    if (out_error != nullptr) *out_error = "Recording ID already active";
    return false;
  }

  const std::wstring wide_exe = Utf8ToWide(executable);
  const std::wstring wide_cwd = Utf8ToWide(working_dir);
  const std::wstring wide_adb = Utf8ToWide(adb_path);

  std::wstring cmdline = QuoteWin32Arg(wide_exe);
  for (const auto& arg : args) {
    cmdline.push_back(L' ');
    cmdline += QuoteWin32Arg(Utf8ToWide(arg));
  }
  std::vector<wchar_t> cmdline_buf(cmdline.begin(), cmdline.end());
  cmdline_buf.push_back(L'\0');

  SECURITY_ATTRIBUTES sa{};
  sa.nLength = sizeof(sa);
  sa.bInheritHandle = TRUE;
  HANDLE pipe_read = nullptr;
  HANDLE pipe_write = nullptr;
  if (!::CreatePipe(&pipe_read, &pipe_write, &sa, 0)) {
    if (out_error != nullptr) *out_error = "Failed to create output pipe";
    return false;
  }
  ::SetHandleInformation(pipe_read, HANDLE_FLAG_INHERIT, 0);

  STARTUPINFOW si{};
  si.cb = sizeof(si);
  si.dwFlags = STARTF_USESTDHANDLES | STARTF_USESHOWWINDOW;
  si.wShowWindow = SW_HIDE;
  si.hStdInput = nullptr;
  si.hStdOutput = pipe_write;
  si.hStdError = pipe_write;

  std::vector<wchar_t> env_block;
  LPVOID env_ptr = nullptr;
  DWORD creation_flags = CREATE_NO_WINDOW | CREATE_NEW_PROCESS_GROUP;
  if (!wide_adb.empty()) {
    env_block = BuildEnvironmentWithAdb(wide_adb);
    env_ptr = env_block.data();
    creation_flags |= CREATE_UNICODE_ENVIRONMENT;
  }

  PROCESS_INFORMATION pi{};
  BOOL ok = ::CreateProcessW(
      wide_exe.c_str(), cmdline_buf.data(), nullptr, nullptr, TRUE,
      creation_flags, env_ptr,
      wide_cwd.empty() ? nullptr : wide_cwd.c_str(), &si, &pi);

  ::CloseHandle(pipe_write);
  if (!ok) {
    const DWORD err = ::GetLastError();
    ::CloseHandle(pipe_read);
    if (out_error != nullptr) {
      *out_error = "CreateProcessW failed (err=" + std::to_string(err) + ")";
    }
    return false;
  }

  ::CloseHandle(pi.hThread);

  auto proc = std::make_unique<ManagedRecordProcess>();
  proc->record_id = record_id;
  proc->process_handle = pi.hProcess;
  proc->pid = pi.dwProcessId;
  ManagedRecordProcess* proc_raw = proc.get();
  HWND notify_hwnd = main_window_;

  proc->watcher_thread = std::thread([this, proc_raw, pipe_read, notify_hwnd]() {
    std::string output;
    auto drain_pipe = [&]() {
      char buf[512];
      DWORD available = 0;
      while (::PeekNamedPipe(pipe_read, nullptr, 0, nullptr, &available,
                             nullptr) &&
             available > 0) {
        const DWORD to_read =
            available < sizeof(buf) ? available : static_cast<DWORD>(sizeof(buf));
        DWORD bytes_read = 0;
        if (!::ReadFile(pipe_read, buf, to_read, &bytes_read, nullptr) ||
            bytes_read == 0) {
          break;
        }
        output.append(buf, bytes_read);
        if (output.size() > 4096) {
          output.erase(0, output.size() - 4096);
        }
      }
    };

    // Poll process exit while draining stdout/stderr via PeekNamedPipe so a
    // long-lived child process (e.g. adb server) inheriting pipe_write can
    // never cause watcher_thread to block forever after scrcpy exits.
    while (::WaitForSingleObject(proc_raw->process_handle, 80) ==
           WAIT_TIMEOUT) {
      drain_pipe();
    }
    drain_pipe();
    ::CloseHandle(pipe_read);

    DWORD exit_code = 0;
    ::GetExitCodeProcess(proc_raw->process_handle, &exit_code);

    {
      std::lock_guard<std::mutex> lock(record_exit_mutex_);
      pending_record_exits_.push_back(RecordExitPayload{
          proc_raw->record_id,
          exit_code,
          proc_raw->stop_requested.load(),
          std::move(output),
      });
    }
    if (notify_hwnd != nullptr && ::IsWindow(notify_hwnd)) {
      ::PostMessageW(notify_hwnd, kRecordExitedMsg, 0, 0);
    }
  });

  if (out_pid != nullptr) *out_pid = pi.dwProcessId;
  record_processes_[record_id] = std::move(proc);
  return true;
}

bool ScrcpyOverlayManager::StopRecordingProcess(const std::string& record_id) {
  auto it = record_processes_.find(record_id);
  if (it == record_processes_.end()) return false;

  ManagedRecordProcess* proc = it->second.get();
  proc->stop_requested.store(true);

  const bool sent = SendCtrlCToPid(proc->pid);
  if (!sent && proc->process_handle != nullptr) {
    ::TerminateProcess(proc->process_handle, 1);
    return true;
  }

  // Fallback watchdog: if scrcpy hangs > 6s after Ctrl+C, terminate cleanly.
  HANDLE dup = nullptr;
  if (proc->process_handle != nullptr &&
      ::DuplicateHandle(::GetCurrentProcess(), proc->process_handle,
                        ::GetCurrentProcess(), &dup,
                        PROCESS_TERMINATE | SYNCHRONIZE, FALSE, 0)) {
    std::thread([dup]() {
      if (::WaitForSingleObject(dup, 6000) == WAIT_TIMEOUT) {
        ::TerminateProcess(dup, 1);
      }
      ::CloseHandle(dup);
    }).detach();
  }
  return true;
}

void ScrcpyOverlayManager::StopAllRecordingProcessesSync() {
  for (const auto& kv : record_processes_) {
    ManagedRecordProcess* proc = kv.second.get();
    proc->stop_requested.store(true);
    if (!SendCtrlCToPid(proc->pid) && proc->process_handle != nullptr) {
      ::TerminateProcess(proc->process_handle, 1);
    }
  }
  for (const auto& kv : record_processes_) {
    ManagedRecordProcess* proc = kv.second.get();
    if (proc->process_handle != nullptr &&
        ::WaitForSingleObject(proc->process_handle, 4000) == WAIT_TIMEOUT) {
      ::TerminateProcess(proc->process_handle, 1);
    }
  }
  record_processes_.clear();
  std::lock_guard<std::mutex> lock(record_exit_mutex_);
  pending_record_exits_.clear();
}

void ScrcpyOverlayManager::DrainPendingRecordExits() {
  std::vector<RecordExitPayload> exits;
  {
    std::lock_guard<std::mutex> lock(record_exit_mutex_);
    exits.swap(pending_record_exits_);
  }

  for (auto& item : exits) {
    record_processes_.erase(item.record_id);
    if (channel_) {
      flutter::EncodableMap payload;
      payload[flutter::EncodableValue("recordId")] =
          flutter::EncodableValue(item.record_id);
      payload[flutter::EncodableValue("exitCode")] =
          flutter::EncodableValue(static_cast<int32_t>(item.exit_code));
      payload[flutter::EncodableValue("stopRequested")] =
          flutter::EncodableValue(item.stop_requested);
      payload[flutter::EncodableValue("output")] =
          flutter::EncodableValue(item.output_tail);
      channel_->InvokeMethod(
          "onRecordingProcessExited",
          std::make_unique<flutter::EncodableValue>(std::move(payload)));
    }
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
  StopAllRecordingProcessesSync();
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

  if (message == kRecordExitedMsg) {
    DrainPendingRecordExits();
    return true;
  }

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
               event == EVENT_OBJECT_SHOW ||
               event == EVENT_OBJECT_HIDE ||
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
        s->SyncPositionAndVisibility();
        return 0;
      }
      if (wparam == kPulseTimerId) {
        if (s->is_recording) {
          s->rec_pulse_on = !s->rec_pulse_on;
          ::InvalidateRect(hwnd, nullptr, FALSE);
        } else {
          ::KillTimer(hwnd, kPulseTimerId);
        }
        return 0;
      }
      if (wparam == kFlashTimerId) {
        s->StepShutterFlash();
        return 0;
      }
      if (wparam == kScreenshotBadgeTimerId) {
        ::KillTimer(hwnd, kScreenshotBadgeTimerId);
        s->screenshot_state =
            CompanionSession::ScreenshotFeedbackState::kIdle;
        ::InvalidateRect(hwnd, nullptr, FALSE);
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
        } else if (action == "toggle_screen_off") {
          s->ToggleScreenOff();
        } else if (action == "screenshot") {
          s->SetScreenshotFeedback("start");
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
