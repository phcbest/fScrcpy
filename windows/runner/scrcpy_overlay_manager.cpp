#include "scrcpy_overlay_manager.h"

#include "single_instance.h"

#include <commctrl.h>
#include <dwmapi.h>
#include <flutter/standard_method_codec.h>
#include <imm.h>
#include <objbase.h>
#include <ole2.h>
#include <shellapi.h>
#include <wincodec.h>

#include <algorithm>
#include <array>
#include <atomic>
#include <cstring>
#include <cwchar>
#include <thread>
#include <vector>

#include "resource.h"

namespace {

constexpr wchar_t kToolbarClassName[] = L"FSCRCPY_COMPANION_TOOLBAR";
constexpr wchar_t kFlashClassName[] = L"FSCRCPY_SHUTTER_FLASH";
constexpr wchar_t kPeekClassName[] = L"FSCRCPY_DOCK_PEEK";
constexpr wchar_t kTipClassName[] = L"FSCRCPY_TOOLBAR_TIP";
constexpr wchar_t kToastClassName[] = L"FSCRCPY_TOOLBAR_TOAST";
constexpr wchar_t kDropOverlayClassName[] = L"FSCRCPY_DROP_OVERLAY";
constexpr UINT_PTR kDiscoveryTimerId = 1;
constexpr UINT_PTR kSyncTimerId = 2;
constexpr UINT_PTR kPulseTimerId = 3;
constexpr UINT_PTR kFlashTimerId = 4;
constexpr UINT_PTR kDockPollTimerId = 6;
constexpr UINT_PTR kDockAnimTimerId = 7;
constexpr UINT_PTR kTipTimerId = 8;
constexpr UINT_PTR kToastTimerId = 9;
constexpr UINT_PTR kDragPollTimerId = 10;
constexpr UINT_PTR kToastAnimTimerId = 11;
constexpr int kMaxDiscoveryAttempts = 120;
constexpr UINT kTrayCallbackMsg = WM_APP + 101;
constexpr UINT kRecordExitedMsg = WM_APP + 102;
constexpr UINT kTrayIconId = 1;
constexpr UINT kTrayCmdShow = 1001;
constexpr WPARAM kImcSetConversionMode = 0x0002;
constexpr WPARAM kImcSetOpenStatus = 0x0006;

// Switches the host Windows IME associated with a scrcpy window to English /
// alphanumeric mode so external Chinese IMEs (Microsoft Pinyin, Sogou, WeChat
// IME, etc.) do not hijack keystrokes away from the mirrored Android device.
void SuppressHostImeForWindow(HWND target_hwnd) {
  if (target_hwnd == nullptr || !::IsWindow(target_hwnd)) return;
  HWND ime_hwnd = ::ImmGetDefaultIMEWnd(target_hwnd);
  if (ime_hwnd == nullptr || !::IsWindow(ime_hwnd)) return;
  DWORD_PTR result = 0;
  ::SendMessageTimeoutW(ime_hwnd, WM_IME_CONTROL, kImcSetOpenStatus, 0,
                        SMTO_ABORTIFHUNG | SMTO_NORMAL, 80, &result);
  ::SendMessageTimeoutW(ime_hwnd, WM_IME_CONTROL, kImcSetConversionMode,
                        IME_CMODE_ALPHANUMERIC,
                        SMTO_ABORTIFHUNG | SMTO_NORMAL, 80, &result);
}
constexpr UINT kTrayCmdExit = 1002;
constexpr UINT kTrayCmdHide = 1003;

#ifndef DWMWA_CLOAKED
#define DWMWA_CLOAKED 14
#endif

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

constexpr std::array<ToolbarButtonDef, 14> kToolbarButtons = {{
    {"back", L"\xE72B",
     L"\u8FD4\u56DE\uFF08\u9F20\u6807\u53F3\u952E / Alt+B\uFF09",
     L"Back (Right-Click / Alt+B)", false, false},
    {"home", L"\xE80F",
     L"\u4E3B\u9875\uFF08\u9F20\u6807\u4E2D\u952E / Alt+H\uFF09",
     L"Home (Middle-Click / Alt+H)", false, false},
    {"recent", L"\xE7C4",
     L"\u591A\u4EFB\u52A1\uFF08Shift+\u53F3\u952E / \u4FA7\u952E4 / Alt+S\uFF09",
     L"Recents (Shift+Right / Side 4 / Alt+S)", false, false},
    {"notifications", L"\xEA8F",
     L"\u4E0B\u62C9\u901A\u77E5\u680F\uFF08Shift+\u4E2D\u952E / \u4FA7\u952E5 / Alt+N\uFF09",
     L"Expand Notifications (Shift+Middle / Side 5 / Alt+N)", false, false},
    {"volume_up", L"\xE710", L"\u97F3\u91CF + (Alt+\u2191)",
     L"Volume + (Alt+Up)", true, false},
    {"volume_down", L"\xE738", L"\u97F3\u91CF - (Alt+\u2193)",
     L"Volume - (Alt+Down)", false, false},
    {"power", L"\xE7E8", L"\u7535\u6E90 / \u4EAE\u606F\u5C4F (Alt+P)",
     L"Power / Wake (Alt+P)", false, false},
    {"toggle_screen_off", L"\xE708",
     L"\u7184\u5C4F\u6295\u5C4F\uFF08Alt+O \u7184\u5C4F / Alt+Shift+O \u4EAE\u5C4F\uFF09",
     L"Turn Phone Screen Off (Alt+O / Alt+Shift+O)", false, false},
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

bool IsWindowCloaked(HWND hwnd) {
  DWORD cloaked = 0;
  HRESULT hr = ::DwmGetWindowAttribute(hwnd, DWMWA_CLOAKED, &cloaked,
                                       sizeof(cloaked));
  return SUCCEEDED(hr) && cloaked != 0;
}

bool IsToolbarAreaCoveredAbove(HWND scrcpy_hwnd, const RECT& toolbar_rc,
                               HWND self_toolbar, HWND self_flash,
                               HWND self_peek, HWND self_tooltip,
                               HWND self_drop) {
  const LONG tb_w = toolbar_rc.right - toolbar_rc.left;
  const LONG tb_h = toolbar_rc.bottom - toolbar_rc.top;
  const LONG tb_area = tb_w * tb_h;
  if (tb_area <= 0) return false;

  for (HWND upper = ::GetWindow(scrcpy_hwnd, GW_HWNDPREV); upper != nullptr;
       upper = ::GetWindow(upper, GW_HWNDPREV)) {
    if (upper == self_toolbar || upper == self_flash || upper == self_peek ||
        upper == self_tooltip || upper == self_drop) {
      continue;
    }
    if (!::IsWindowVisible(upper) || ::IsIconic(upper) ||
        IsWindowCloaked(upper)) {
      continue;
    }
    const LONG_PTR ex = ::GetWindowLongPtrW(upper, GWL_EXSTYLE);
    // Ignore click-through overlays, tooltips, and invisible helper tool windows.
    if ((ex & WS_EX_TRANSPARENT) != 0 || (ex & WS_EX_TOOLWINDOW) != 0) {
      continue;
    }

    RECT upper_rc = GetVisualWindowRect(upper);
    RECT inter{};
    if (::IntersectRect(&inter, &toolbar_rc, &upper_rc)) {
      const LONG inter_area =
          (inter.right - inter.left) * (inter.bottom - inter.top);
      if (inter_area * 100 >= tb_area * 40) {
        return true;
      }
    }
  }
  return false;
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

const wchar_t* CachedUiFontName(HDC dc) {
  static const wchar_t* cached = nullptr;
  if (cached == nullptr) {
    cached = (dc != nullptr && FontExists(dc, L"Microsoft YaHei UI"))
                 ? L"Microsoft YaHei UI"
                 : L"Segoe UI";
  }
  return cached;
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

std::string WideToUtf8(const std::wstring& wide) {
  if (wide.empty()) return std::string();
  const int needed = ::WideCharToMultiByte(
      CP_UTF8, 0, wide.data(), static_cast<int>(wide.size()), nullptr, 0,
      nullptr, nullptr);
  if (needed <= 0) return std::string();
  std::string out(static_cast<size_t>(needed), '\0');
  ::WideCharToMultiByte(CP_UTF8, 0, wide.data(), static_cast<int>(wide.size()),
                        out.data(), needed, nullptr, nullptr);
  return out;
}

bool HasApkExtension(const std::wstring& path) {
  if (path.size() < 4) return false;
  return ::_wcsicmp(path.c_str() + path.size() - 4, L".apk") == 0;
}

std::wstring GetWideBaseName(const std::wstring& path) {
  const size_t pos = path.find_last_of(L"\\/");
  if (pos == std::wstring::npos || pos + 1 >= path.size()) {
    return path;
  }
  return path.substr(pos + 1);
}

bool ExtractWideDropPaths(IDataObject* data_obj,
                          std::vector<std::wstring>* out_paths) {
  if (data_obj == nullptr || out_paths == nullptr) return false;
  FORMATETC format = {CF_HDROP, nullptr, DVASPECT_CONTENT, -1, TYMED_HGLOBAL};
  STGMEDIUM medium{};
  if (FAILED(data_obj->GetData(&format, &medium))) {
    return false;
  }
  bool ok = false;
  if (medium.tymed == TYMED_HGLOBAL && medium.hGlobal != nullptr) {
    auto* hdrop = static_cast<HDROP>(::GlobalLock(medium.hGlobal));
    if (hdrop != nullptr) {
      const UINT count = ::DragQueryFileW(hdrop, 0xFFFFFFFF, nullptr, 0);
      out_paths->reserve(count);
      for (UINT i = 0; i < count; ++i) {
        const UINT len = ::DragQueryFileW(hdrop, i, nullptr, 0);
        if (len == 0) continue;
        std::wstring buf(static_cast<size_t>(len) + 1, L'\0');
        const UINT copied = ::DragQueryFileW(hdrop, i, buf.data(), len + 1);
        if (copied > 0) {
          buf.resize(copied);
          out_paths->push_back(std::move(buf));
        }
      }
      ::GlobalUnlock(medium.hGlobal);
      ok = true;
    }
  }
  ::ReleaseStgMedium(&medium);
  return ok;
}

bool IsPointCoveredAboveScrcpy(HWND scrcpy_hwnd, POINT pt, HWND self_toolbar,
                               HWND self_flash, HWND self_peek,
                               HWND self_tooltip, HWND self_toast,
                               HWND self_drop) {
  for (HWND upper = ::GetWindow(scrcpy_hwnd, GW_HWNDPREV); upper != nullptr;
       upper = ::GetWindow(upper, GW_HWNDPREV)) {
    if (upper == self_toolbar || upper == self_flash || upper == self_peek ||
        upper == self_tooltip || upper == self_toast || upper == self_drop) {
      continue;
    }
    if (!::IsWindowVisible(upper) || ::IsIconic(upper) ||
        IsWindowCloaked(upper)) {
      continue;
    }
    const LONG_PTR ex = ::GetWindowLongPtrW(upper, GWL_EXSTYLE);
    if ((ex & WS_EX_TRANSPARENT) != 0 || (ex & WS_EX_TOOLWINDOW) != 0) {
      continue;
    }
    wchar_t cls[64] = {};
    if (::GetClassNameW(upper, cls, 64) > 0 &&
        ::_wcsicmp(cls, L"SysDragImage") == 0) {
      continue;
    }
    RECT rc = GetVisualWindowRect(upper);
    if (::PtInRect(&rc, pt)) {
      return true;
    }
  }
  return false;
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

bool HasEnvPrefixCaseInsensitive(const std::wstring& item,
                                 const wchar_t* prefix) {
  const size_t prefix_len = std::wcslen(prefix);
  if (item.size() < prefix_len) return false;
  return ::_wcsnicmp(item.c_str(), prefix, prefix_len) == 0;
}

std::vector<wchar_t> BuildEnvironmentWithAdb(
    const std::wstring& adb_path,
    const std::wstring& adb_server_host,
    int adb_server_port) {
  std::vector<std::wstring> entries;
  LPWCH env_block = ::GetEnvironmentStringsW();
  if (env_block != nullptr) {
    const wchar_t* cur = env_block;
    while (*cur != L'\0') {
      std::wstring item(cur);
      cur += item.size() + 1;
      const bool drop_adb =
          !adb_path.empty() && HasEnvPrefixCaseInsensitive(item, L"ADB=");
      const bool drop_port =
          adb_server_port > 0 &&
          HasEnvPrefixCaseInsensitive(item, L"ANDROID_ADB_SERVER_PORT=");
      const bool drop_host =
          HasEnvPrefixCaseInsensitive(item, L"ANDROID_ADB_SERVER_ADDRESS=");
      if (!drop_adb && !drop_port && !drop_host) {
        entries.push_back(std::move(item));
      }
    }
    ::FreeEnvironmentStringsW(env_block);
  }
  if (!adb_path.empty()) {
    entries.push_back(L"ADB=" + adb_path);
  }
  if (adb_server_port > 0) {
    entries.push_back(L"ANDROID_ADB_SERVER_PORT=" +
                      std::to_wstring(adb_server_port));
  }
  if (!adb_server_host.empty() &&
      ::_wcsicmp(adb_server_host.c_str(), L"127.0.0.1") != 0 &&
      ::_wcsicmp(adb_server_host.c_str(), L"localhost") != 0 &&
      ::_wcsicmp(adb_server_host.c_str(), L"::1") != 0) {
    entries.push_back(L"ANDROID_ADB_SERVER_ADDRESS=" + adb_server_host);
  }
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

std::mutex& ConsoleCtrlMutex() {
  static std::mutex m;
  return m;
}

bool SendCtrlCToPid(DWORD pid) {
  std::lock_guard<std::mutex> lock(ConsoleCtrlMutex());
  ::FreeConsole();
  if (!::AttachConsole(pid)) {
    return false;
  }
  ::SetConsoleCtrlHandler(nullptr, TRUE);
  BOOL sent = ::GenerateConsoleCtrlEvent(CTRL_C_EVENT, 0);
  ::Sleep(60);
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
  bool auto_hide_top_edge = true;
  bool rec_pulse_on = true;
  bool icon_applied = false;
  int discovery_attempts = 0;

  int flash_step = 0;

  // Custom theme-aware floating tooltip bubble state.
  bool tip_visible = false;
  int tip_index = -1;
  int tip_width = 0;
  int tip_height = 0;
  std::wstring tip_text;
  std::wstring recording_duration;

  // Lightweight floating HUD toast shown near the scrcpy window (useful when
  // the main control center is hidden in system tray).
  bool toast_visible = false;
  bool toast_is_error = false;
  bool toast_persistent = false;
  double toast_progress = -1.0;
  int toast_anim_step = 0;
  int toast_width = 0;
  int toast_height = 0;
  std::wstring toast_text;

  // Classic QQ-style top-edge auto-hide state machine.
  enum class TopDockState { kNormal, kDockedExpanded, kAutoHidden };
  TopDockState dock_state = TopDockState::kNormal;
  bool dock_forced_topmost = false;
  bool hidden_while_foreground = false;
  DWORD hover_leave_tick = 0;
  int docked_x = 0;
  int docked_y = 0;
  int hidden_y = 0;
  int docked_w = 0;
  int docked_h = 0;
  int docked_vis_left = 0;
  int docked_vis_w = 0;
  int docked_work_top = 0;
  int anim_start_y = 0;
  int anim_target_y = 0;
  int anim_step = 0;
  bool anim_hiding = false;
  bool anim_active = false;

  HWND scrcpy_hwnd = nullptr;
  HWND toolbar_hwnd = nullptr;
  HWND flash_hwnd = nullptr;
  HWND peek_bar_hwnd = nullptr;
  HWND tooltip_hwnd = nullptr;
  HWND toast_hwnd = nullptr;
  HWND drop_overlay_hwnd = nullptr;
  HWINEVENTHOOK event_hook = nullptr;

  // Native OLE drag-and-drop overlay state for dropping APKs/files onto the
  // external scrcpy window with real-time visual feedback.
  class SessionDropTarget final : public IDropTarget {
   public:
    explicit SessionDropTarget(CompanionSession* session) : session_(session) {}
    void Detach() { session_ = nullptr; }

    HRESULT STDMETHODCALLTYPE QueryInterface(REFIID riid,
                                             void** ppv_object) override {
      if (ppv_object == nullptr) return E_POINTER;
      if (::IsEqualIID(riid, IID_IUnknown) ||
          ::IsEqualIID(riid, IID_IDropTarget)) {
        *ppv_object = static_cast<IDropTarget*>(this);
        AddRef();
        return S_OK;
      }
      *ppv_object = nullptr;
      return E_NOINTERFACE;
    }

    ULONG STDMETHODCALLTYPE AddRef() override { return ++ref_count_; }

    ULONG STDMETHODCALLTYPE Release() override {
      const ULONG remaining = --ref_count_;
      if (remaining == 0) {
        delete this;
      }
      return remaining;
    }

    HRESULT STDMETHODCALLTYPE DragEnter(IDataObject* data_obj,
                                        DWORD /*key_state*/,
                                        POINTL /*pt*/,
                                        DWORD* effect) override {
      if (effect == nullptr) return E_INVALIDARG;
      std::vector<std::wstring> paths;
      if (session_ == nullptr || data_obj == nullptr ||
          !ExtractWideDropPaths(data_obj, &paths) || paths.empty()) {
        if (session_ != nullptr) {
          session_->OnNonFileDragRejected();
        }
        *effect = DROPEFFECT_NONE;
        return S_OK;
      }
      session_->OnFileDragEntered(paths);
      *effect = DROPEFFECT_COPY;
      return S_OK;
    }

    HRESULT STDMETHODCALLTYPE DragOver(DWORD /*key_state*/,
                                       POINTL /*pt*/,
                                       DWORD* effect) override {
      if (effect == nullptr) return E_INVALIDARG;
      *effect = (session_ != nullptr && session_->drop_drag_active)
                    ? DROPEFFECT_COPY
                    : DROPEFFECT_NONE;
      return S_OK;
    }

    HRESULT STDMETHODCALLTYPE DragLeave() override {
      if (session_ != nullptr) {
        session_->HideDropOverlay(/*reset_suppression=*/false);
      }
      return S_OK;
    }

    HRESULT STDMETHODCALLTYPE Drop(IDataObject* data_obj,
                                   DWORD /*key_state*/,
                                   POINTL /*pt*/,
                                   DWORD* effect) override {
      if (effect == nullptr) return E_INVALIDARG;
      std::vector<std::wstring> wide_paths;
      if (session_ == nullptr || data_obj == nullptr ||
          !ExtractWideDropPaths(data_obj, &wide_paths) || wide_paths.empty()) {
        if (session_ != nullptr) {
          session_->HideDropOverlay(/*reset_suppression=*/true);
        }
        *effect = DROPEFFECT_NONE;
        return S_OK;
      }
      std::vector<std::string> utf8_paths;
      utf8_paths.reserve(wide_paths.size());
      for (const auto& wp : wide_paths) {
        std::string u8 = WideToUtf8(wp);
        if (!u8.empty()) {
          utf8_paths.push_back(std::move(u8));
        }
      }
      auto* mgr = session_->manager;
      const std::string sid = session_->session_id;
      session_->HideDropOverlay(/*reset_suppression=*/true);
      if (mgr != nullptr && !utf8_paths.empty()) {
        mgr->NotifyFilesDropped(sid, utf8_paths);
      }
      *effect = DROPEFFECT_COPY;
      return S_OK;
    }

   private:
    ~SessionDropTarget() = default;
    std::atomic<ULONG> ref_count_{1};
    CompanionSession* session_ = nullptr;
  };

  SessionDropTarget* drop_target = nullptr;
  bool prev_mouse_btn_down = false;
  bool mouse_down_outside_scrcpy = false;
  bool drop_armed = false;
  bool drop_drag_active = false;
  bool drop_probe_suppressed = false;
  DWORD drop_cursor_entered_tick = 0;
  int drop_overlay_w = 0;
  int drop_overlay_h = 0;
  COLORREF drop_accent_color = RGB(37, 99, 235);
  std::wstring drop_glyph;
  std::wstring drop_title;
  std::wstring drop_subtitle;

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
    if (peek_bar_hwnd != nullptr) {
      ::DestroyWindow(peek_bar_hwnd);
      peek_bar_hwnd = nullptr;
    }
    if (tooltip_hwnd != nullptr) {
      ::SetWindowLongPtrW(tooltip_hwnd, GWLP_USERDATA, 0);
      ::DestroyWindow(tooltip_hwnd);
      tooltip_hwnd = nullptr;
    }
    if (toast_hwnd != nullptr) {
      ::SetWindowLongPtrW(toast_hwnd, GWLP_USERDATA, 0);
      ::DestroyWindow(toast_hwnd);
      toast_hwnd = nullptr;
    }
    if (drop_target != nullptr) {
      drop_target->Detach();
      if (drop_overlay_hwnd != nullptr && ::IsWindow(drop_overlay_hwnd)) {
        ::RevokeDragDrop(drop_overlay_hwnd);
      }
      drop_target->Release();
      drop_target = nullptr;
    }
    if (drop_overlay_hwnd != nullptr) {
      ::SetWindowLongPtrW(drop_overlay_hwnd, GWLP_USERDATA, 0);
      ::DestroyWindow(drop_overlay_hwnd);
      drop_overlay_hwnd = nullptr;
    }
    if (toolbar_hwnd != nullptr) {
      ::KillTimer(toolbar_hwnd, kDiscoveryTimerId);
      ::KillTimer(toolbar_hwnd, kSyncTimerId);
      ::KillTimer(toolbar_hwnd, kPulseTimerId);
      ::KillTimer(toolbar_hwnd, kFlashTimerId);
      ::KillTimer(toolbar_hwnd, kDockPollTimerId);
      ::KillTimer(toolbar_hwnd, kDockAnimTimerId);
      ::KillTimer(toolbar_hwnd, kTipTimerId);
      ::KillTimer(toolbar_hwnd, kToastTimerId);
      ::KillTimer(toolbar_hwnd, kDragPollTimerId);
      ::KillTimer(toolbar_hwnd, kToastAnimTimerId);
      ::SetWindowLongPtrW(toolbar_hwnd, GWLP_USERDATA, 0);
      ::DestroyWindow(toolbar_hwnd);
      toolbar_hwnd = nullptr;
    }
    tip_visible = false;
    toast_visible = false;
    drop_armed = false;
    drop_drag_active = false;
    drop_probe_suppressed = false;
    scrcpy_hwnd = nullptr;
  }

  void ComputeLayout() {
    button_rects.clear();
    separator_ys.clear();

    const int pad_x = ScalePx(5, dpi);
    const int pad_y = ScalePx(5, dpi);
    const int btn_size = ScalePx(30, dpi);
    const int gap = ScalePx(2, dpi);
    const int sep_gap = ScalePx(7, dpi);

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

  std::wstring GetTooltipTextForIndex(int index) const {
    if (index < 0 || index >= static_cast<int>(kToolbarButtons.size())) {
      return std::wstring();
    }
    const bool use_en = manager != nullptr && manager->is_english_;
    const auto& def = kToolbarButtons[static_cast<size_t>(index)];
    const std::string action = def.action;
    if (action == "record" && is_recording) {
      if (!recording_duration.empty()) {
        return use_en
                   ? (L"Recording " + recording_duration +
                      L" - Click to Stop & Save")
                   : (L"\u6B63\u5728\u5F55\u5C4F " + recording_duration +
                      L" \u00B7 \u70B9\u51FB\u505C\u6B62\u5E76\u4FDD\u5B58");
      }
      return use_en
                 ? L"Recording... Click to Stop & Save"
                 : L"\u6B63\u5728\u5F55\u5C4F \u00B7 \u70B9\u51FB\u505C\u6B62\u5E76\u4FDD\u5B58";
    }
    if (action == "toggle_topmost" && always_on_top) {
      return use_en
                 ? L"Pinned on Top - Click to Unpin"
                 : L"\u5DF2\u7F6E\u9876 \u00B7 \u70B9\u51FB\u53D6\u6D88\u7F6E\u9876";
    }
    if (action == "toggle_screen_off" && is_screen_off) {
      return use_en
                 ? L"Phone Screen Off - Click to Wake Screen"
                 : L"\u624B\u673A\u5DF2\u7184\u5C4F \u00B7 \u70B9\u51FB\u70B9\u4EAE\u5C4F\u5E55";
    }
    return use_en ? def.tooltip_en : def.tooltip_zh;
  }

  void HideCustomTooltip() {
    if (toolbar_hwnd != nullptr) {
      ::KillTimer(toolbar_hwnd, kTipTimerId);
    }
    tip_visible = false;
    tip_index = -1;
    if (tooltip_hwnd != nullptr && ::IsWindow(tooltip_hwnd)) {
      ::ShowWindow(tooltip_hwnd, SW_HIDE);
    }
  }

  void ShowCustomTooltipForIndex(int index) {
    if (toolbar_hwnd == nullptr || !::IsWindowVisible(toolbar_hwnd) ||
        manager == nullptr || !manager->tip_class_registered_) {
      return;
    }
    if (index < 0 || index >= static_cast<int>(button_rects.size())) {
      HideCustomTooltip();
      return;
    }

    const std::wstring text = GetTooltipTextForIndex(index);
    if (text.empty()) {
      HideCustomTooltip();
      return;
    }

    HDC screen_dc = ::GetDC(nullptr);
    const wchar_t* font_name =
        (screen_dc != nullptr && FontExists(screen_dc, L"Microsoft YaHei UI"))
            ? L"Microsoft YaHei UI"
            : L"Segoe UI";
    HFONT tip_font = ::CreateFontW(
        -ScalePx(12, dpi), 0, 0, 0, FW_MEDIUM, FALSE, FALSE, FALSE,
        DEFAULT_CHARSET, OUT_DEFAULT_PRECIS, CLIP_DEFAULT_PRECIS,
        CLEARTYPE_QUALITY, DEFAULT_PITCH | FF_DONTCARE, font_name);

    SIZE text_sz{80, 16};
    if (screen_dc != nullptr) {
      HGDIOBJ old_f = ::SelectObject(screen_dc, tip_font);
      ::GetTextExtentPoint32W(screen_dc, text.c_str(),
                              static_cast<int>(text.size()), &text_sz);
      ::SelectObject(screen_dc, old_f);
      ::ReleaseDC(nullptr, screen_dc);
    }
    ::DeleteObject(tip_font);

    const int pad_x = ScalePx(10, dpi);
    const int pad_y = ScalePx(6, dpi);
    tip_width = text_sz.cx + pad_x * 2;
    tip_height = text_sz.cy + pad_y * 2;
    tip_text = text;
    tip_index = index;

    RECT tb_rc{};
    if (!::GetWindowRect(toolbar_hwnd, &tb_rc)) return;
    const RECT& btn_rc = button_rects[static_cast<size_t>(index)];
    const int btn_mid_y = tb_rc.top + (btn_rc.top + btn_rc.bottom) / 2;
    const int gap = ScalePx(8, dpi);

    int tip_x = tb_rc.right + gap;
    int tip_y = btn_mid_y - tip_height / 2;

    HMONITOR monitor =
        ::MonitorFromWindow(toolbar_hwnd, MONITOR_DEFAULTTONEAREST);
    MONITORINFO mi{};
    mi.cbSize = sizeof(mi);
    if (::GetMonitorInfoW(monitor, &mi)) {
      const RECT& work = mi.rcWork;
      if (tip_x + tip_width > work.right - 4) {
        tip_x = tb_rc.left - gap - tip_width;
      }
      if (tip_x < work.left + 4) {
        tip_x = work.left + 4;
      }
      if (tip_y + tip_height > work.bottom - 4) {
        tip_y = work.bottom - tip_height - 4;
      }
      if (tip_y < work.top + 4) {
        tip_y = work.top + 4;
      }
    }

    if (tooltip_hwnd == nullptr || !::IsWindow(tooltip_hwnd)) {
      tooltip_hwnd = ::CreateWindowExW(
          WS_EX_TOPMOST | WS_EX_TRANSPARENT | WS_EX_TOOLWINDOW |
              WS_EX_NOACTIVATE,
          kTipClassName, nullptr, WS_POPUP, tip_x, tip_y, tip_width, tip_height,
          nullptr, nullptr, ::GetModuleHandleW(nullptr), this);
      if (tooltip_hwnd == nullptr) return;
    }

    const DWORD corner_pref = DWMWCP_ROUND;
    HRESULT hr = ::DwmSetWindowAttribute(
        tooltip_hwnd, DWMWA_WINDOW_CORNER_PREFERENCE, &corner_pref,
        sizeof(corner_pref));
    if (FAILED(hr)) {
      const int r = ScalePx(8, dpi);
      HRGN rgn = ::CreateRoundRectRgn(0, 0, tip_width + 1, tip_height + 1, r, r);
      ::SetWindowRgn(tooltip_hwnd, rgn, TRUE);
    }

    tip_visible = true;
    ::SetWindowPos(tooltip_hwnd, HWND_TOPMOST, tip_x, tip_y, tip_width,
                   tip_height, SWP_NOACTIVATE | SWP_SHOWWINDOW);
    ::ShowWindow(tooltip_hwnd, SW_SHOWNOACTIVATE);
    ::InvalidateRect(tooltip_hwnd, nullptr, FALSE);
    ::UpdateWindow(tooltip_hwnd);
  }

  void PaintTooltip(HDC hdc) const {
    if (tip_width <= 0 || tip_height <= 0) return;

    HDC mem_dc = ::CreateCompatibleDC(hdc);
    HBITMAP bmp = ::CreateCompatibleBitmap(hdc, tip_width, tip_height);
    HGDIOBJ old_bmp = ::SelectObject(mem_dc, bmp);

    const bool dark = manager != nullptr && manager->is_dark_;
    const COLORREF bg_color = dark ? RGB(20, 24, 32) : RGB(255, 255, 255);
    const COLORREF border_color = dark ? RGB(64, 74, 92) : RGB(203, 213, 225);
    const COLORREF fg_color = dark ? RGB(241, 245, 249) : RGB(30, 41, 59);

    RECT client{0, 0, tip_width, tip_height};
    HBRUSH bg_brush = ::CreateSolidBrush(bg_color);
    ::FillRect(mem_dc, &client, bg_brush);
    ::DeleteObject(bg_brush);

    HPEN border_pen = ::CreatePen(PS_SOLID, 1, border_color);
    HGDIOBJ old_pen = ::SelectObject(mem_dc, border_pen);
    HGDIOBJ old_brush = ::SelectObject(mem_dc, ::GetStockObject(NULL_BRUSH));
    ::Rectangle(mem_dc, 0, 0, tip_width, tip_height);
    ::SelectObject(mem_dc, old_brush);
    ::SelectObject(mem_dc, old_pen);
    ::DeleteObject(border_pen);

    const wchar_t* font_name =
        FontExists(mem_dc, L"Microsoft YaHei UI") ? L"Microsoft YaHei UI"
                                                  : L"Segoe UI";
    HFONT tip_font = ::CreateFontW(
        -ScalePx(12, dpi), 0, 0, 0, FW_MEDIUM, FALSE, FALSE, FALSE,
        DEFAULT_CHARSET, OUT_DEFAULT_PRECIS, CLIP_DEFAULT_PRECIS,
        CLEARTYPE_QUALITY, DEFAULT_PITCH | FF_DONTCARE, font_name);
    HGDIOBJ old_font = ::SelectObject(mem_dc, tip_font);
    ::SetBkMode(mem_dc, TRANSPARENT);
    ::SetTextColor(mem_dc, fg_color);
    ::DrawTextW(mem_dc, tip_text.c_str(), static_cast<int>(tip_text.size()),
                &client, DT_CENTER | DT_VCENTER | DT_SINGLELINE | DT_NOPREFIX);
    ::SelectObject(mem_dc, old_font);
    ::DeleteObject(tip_font);

    ::BitBlt(hdc, 0, 0, tip_width, tip_height, mem_dc, 0, 0, SRCCOPY);
    ::SelectObject(mem_dc, old_bmp);
    ::DeleteObject(bmp);
    ::DeleteDC(mem_dc);
  }

  void RebuildTooltips() {
    if (tip_visible && hovered_index >= 0) {
      ShowCustomTooltipForIndex(hovered_index);
    }
  }

  void HideToast() {
    if (toolbar_hwnd != nullptr) {
      ::KillTimer(toolbar_hwnd, kToastTimerId);
      ::KillTimer(toolbar_hwnd, kToastAnimTimerId);
    }
    toast_visible = false;
    toast_persistent = false;
    toast_progress = -1.0;
    if (toast_hwnd != nullptr && ::IsWindow(toast_hwnd)) {
      ::ShowWindow(toast_hwnd, SW_HIDE);
    }
  }

  void ShowToast(const std::string& utf8_message, bool is_error,
                 bool persistent = false, double progress = -1.0) {
    if (toolbar_hwnd == nullptr || manager == nullptr ||
        !manager->toast_class_registered_) {
      return;
    }
    if (!RebindScrcpyWindowIfNeeded() || !::IsWindowVisible(scrcpy_hwnd) ||
        ::IsIconic(scrcpy_hwnd)) {
      return;
    }
    const std::wstring text = Utf8ToWide(utf8_message);
    if (text.empty()) return;

    HDC screen_dc = ::GetDC(nullptr);
    const wchar_t* font_name = CachedUiFontName(screen_dc);
    HFONT font = ::CreateFontW(
        -ScalePx(12, dpi), 0, 0, 0, FW_MEDIUM, FALSE, FALSE, FALSE,
        DEFAULT_CHARSET, OUT_DEFAULT_PRECIS, CLIP_DEFAULT_PRECIS,
        CLEARTYPE_QUALITY, DEFAULT_PITCH | FF_DONTCARE, font_name);
    SIZE text_sz{120, 18};
    if (screen_dc != nullptr) {
      HGDIOBJ old_f = ::SelectObject(screen_dc, font);
      ::GetTextExtentPoint32W(screen_dc, text.c_str(),
                              static_cast<int>(text.size()), &text_sz);
      ::SelectObject(screen_dc, old_f);
      ::ReleaseDC(nullptr, screen_dc);
    }
    ::DeleteObject(font);

    const bool show_progress_bar = (persistent || progress >= 0.0);
    const int pad_left = ScalePx(14, dpi);
    const int pad_right = ScalePx(14, dpi);
    const int pad_y = ScalePx(8, dpi);
    const int progress_extra = show_progress_bar ? ScalePx(5, dpi) : 0;
    const int prev_w = toast_width;
    const int prev_h = toast_height;
    const int next_w = (std::min)(
        ScalePx(400, dpi),
        (std::max)(ScalePx(180, dpi),
                   static_cast<int>(text_sz.cx) + pad_left + pad_right));
    // During active progress updates, keep width monotonic (avoid horizontal
    // jitter as percentage digits change width from 9% -> 10% -> 100%).
    toast_width =
        (toast_visible && show_progress_bar && prev_w > next_w) ? prev_w
                                                                : next_w;
    toast_height = static_cast<int>(text_sz.cy) + pad_y * 2 + progress_extra;
    toast_text = text;
    toast_is_error = is_error;
    toast_persistent = persistent;
    toast_progress = progress;

    RECT vis_rc = GetVisualWindowRect(scrcpy_hwnd);
    int tx = vis_rc.left + ((vis_rc.right - vis_rc.left) - toast_width) / 2;
    int ty = vis_rc.bottom - toast_height - ScalePx(18, dpi);

    HMONITOR monitor =
        ::MonitorFromWindow(scrcpy_hwnd, MONITOR_DEFAULTTONEAREST);
    MONITORINFO mi{};
    mi.cbSize = sizeof(mi);
    if (::GetMonitorInfoW(monitor, &mi)) {
      const RECT& work = mi.rcWork;
      if (tx + toast_width > work.right - 8) tx = work.right - toast_width - 8;
      if (tx < work.left + 8) tx = work.left + 8;
      if (ty + toast_height > work.bottom - 8) {
        ty = work.bottom - toast_height - 8;
      }
      if (ty < work.top + 8) ty = work.top + 8;
    }

    const bool created_now =
        (toast_hwnd == nullptr || !::IsWindow(toast_hwnd));
    if (created_now) {
      toast_hwnd = ::CreateWindowExW(
          WS_EX_TOPMOST | WS_EX_TRANSPARENT | WS_EX_TOOLWINDOW |
              WS_EX_NOACTIVATE,
          kToastClassName, nullptr, WS_POPUP, tx, ty, toast_width, toast_height,
          nullptr, nullptr, ::GetModuleHandleW(nullptr), this);
      if (toast_hwnd == nullptr) return;
    }

    const bool size_changed =
        created_now || prev_w != toast_width || prev_h != toast_height;
    if (size_changed) {
      const DWORD corner_pref = DWMWCP_ROUND;
      HRESULT hr = ::DwmSetWindowAttribute(
          toast_hwnd, DWMWA_WINDOW_CORNER_PREFERENCE, &corner_pref,
          sizeof(corner_pref));
      if (FAILED(hr)) {
        const int r = ScalePx(8, dpi);
        HRGN rgn = ::CreateRoundRectRgn(0, 0, toast_width + 1, toast_height + 1,
                                        r, r);
        ::SetWindowRgn(toast_hwnd, rgn, TRUE);
      }
    }

    const bool was_visible = toast_visible;
    toast_visible = true;
    RECT cur_rc{};
    const bool need_move =
        !was_visible || size_changed || !::GetWindowRect(toast_hwnd, &cur_rc) ||
        cur_rc.left != tx || cur_rc.top != ty;
    if (need_move) {
      ::SetWindowPos(toast_hwnd, HWND_TOPMOST, tx, ty, toast_width,
                     toast_height, SWP_NOACTIVATE | SWP_SHOWWINDOW);
      if (!was_visible) {
        ::ShowWindow(toast_hwnd, SW_SHOWNOACTIVATE);
      }
    }
    ::InvalidateRect(toast_hwnd, nullptr, FALSE);

    if (persistent) {
      ::KillTimer(toolbar_hwnd, kToastTimerId);
      if (progress < 0.0) {
        ::SetTimer(toolbar_hwnd, kToastAnimTimerId, 70, nullptr);
      } else {
        ::KillTimer(toolbar_hwnd, kToastAnimTimerId);
      }
    } else {
      ::KillTimer(toolbar_hwnd, kToastAnimTimerId);
      ::SetTimer(toolbar_hwnd, kToastTimerId, is_error ? 4500 : 3200, nullptr);
    }
  }

  void PaintToast(HDC hdc) const {
    if (toast_width <= 0 || toast_height <= 0) return;

    HDC mem_dc = ::CreateCompatibleDC(hdc);
    HBITMAP bmp = ::CreateCompatibleBitmap(hdc, toast_width, toast_height);
    HGDIOBJ old_bmp = ::SelectObject(mem_dc, bmp);

    const bool dark = manager != nullptr && manager->is_dark_;
    const COLORREF bg_color = dark ? RGB(20, 25, 34) : RGB(255, 255, 255);
    const COLORREF border_color = dark ? RGB(64, 74, 92) : RGB(203, 213, 225);
    const COLORREF fg_color = dark ? RGB(241, 245, 249) : RGB(30, 41, 59);
    const bool show_progress_bar = (toast_persistent || toast_progress >= 0.0);
    const COLORREF accent =
        toast_is_error
            ? RGB(239, 68, 68)
            : (show_progress_bar ? RGB(37, 99, 235) : RGB(16, 185, 129));

    RECT client{0, 0, toast_width, toast_height};
    HBRUSH bg_brush = ::CreateSolidBrush(bg_color);
    ::FillRect(mem_dc, &client, bg_brush);
    ::DeleteObject(bg_brush);

    // Left status accent stripe
    const int bar_w = (std::max)(3, ScalePx(4, dpi));
    RECT accent_rc{0, 0, bar_w, toast_height};
    HBRUSH acc_brush = ::CreateSolidBrush(accent);
    ::FillRect(mem_dc, &accent_rc, acc_brush);
    ::DeleteObject(acc_brush);

    HPEN border_pen = ::CreatePen(PS_SOLID, 1, border_color);
    HGDIOBJ old_pen = ::SelectObject(mem_dc, border_pen);
    HGDIOBJ old_brush = ::SelectObject(mem_dc, ::GetStockObject(NULL_BRUSH));
    ::Rectangle(mem_dc, 0, 0, toast_width, toast_height);
    ::SelectObject(mem_dc, old_brush);
    ::SelectObject(mem_dc, old_pen);
    ::DeleteObject(border_pen);

    const int prog_h = show_progress_bar ? (std::max)(3, ScalePx(3, dpi)) : 0;
    if (show_progress_bar) {
      const COLORREF track_color =
          dark ? RGB(45, 55, 72) : RGB(226, 232, 240);
      RECT track_rc{bar_w, toast_height - prog_h - 1, toast_width - 1,
                    toast_height - 1};
      HBRUSH track_brush = ::CreateSolidBrush(track_color);
      ::FillRect(mem_dc, &track_rc, track_brush);
      ::DeleteObject(track_brush);

      const int avail_w =
          (std::max)(1, static_cast<int>(track_rc.right - track_rc.left));
      RECT fill_rc = track_rc;
      if (toast_progress >= 0.0) {
        const double clamped =
            (std::min)(1.0, (std::max)(0.0, toast_progress));
        fill_rc.right =
            track_rc.left + static_cast<int>(avail_w * clamped);
      } else {
        const int seg_w = (std::max)(ScalePx(42, dpi), avail_w / 3);
        const int span = avail_w + seg_w;
        const int pos = (toast_anim_step * ScalePx(10, dpi)) % span;
        fill_rc.left = (std::max)(track_rc.left, track_rc.left + pos - seg_w);
        fill_rc.right = (std::min)(track_rc.right, track_rc.left + pos);
      }
      if (fill_rc.right > fill_rc.left) {
        HBRUSH fill_brush = ::CreateSolidBrush(accent);
        ::FillRect(mem_dc, &fill_rc, fill_brush);
        ::DeleteObject(fill_brush);
      }
    }

    const wchar_t* font_name = CachedUiFontName(mem_dc);
    HFONT font = ::CreateFontW(
        -ScalePx(12, dpi), 0, 0, 0, FW_MEDIUM, FALSE, FALSE, FALSE,
        DEFAULT_CHARSET, OUT_DEFAULT_PRECIS, CLIP_DEFAULT_PRECIS,
        CLEARTYPE_QUALITY, DEFAULT_PITCH | FF_DONTCARE, font_name);
    HGDIOBJ old_font = ::SelectObject(mem_dc, font);
    ::SetBkMode(mem_dc, TRANSPARENT);
    ::SetTextColor(mem_dc, fg_color);
    RECT text_rc{ScalePx(11, dpi), 0, toast_width - ScalePx(8, dpi),
                 toast_height - prog_h};
    ::DrawTextW(mem_dc, toast_text.c_str(), static_cast<int>(toast_text.size()),
                &text_rc,
                DT_LEFT | DT_VCENTER | DT_SINGLELINE | DT_END_ELLIPSIS |
                    DT_NOPREFIX);
    ::SelectObject(mem_dc, old_font);
    ::DeleteObject(font);

    ::BitBlt(hdc, 0, 0, toast_width, toast_height, mem_dc, 0, 0, SRCCOPY);
    ::SelectObject(mem_dc, old_bmp);
    ::DeleteObject(bmp);
    ::DeleteDC(mem_dc);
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
          WS_EX_LAYERED | WS_EX_TRANSPARENT | WS_EX_TOPMOST |
              WS_EX_TOOLWINDOW | WS_EX_NOACTIVATE,
          kFlashClassName, nullptr, WS_POPUP, top_left.x, top_left.y, width,
          height, nullptr, nullptr, ::GetModuleHandleW(nullptr), nullptr);
      if (flash_hwnd == nullptr) return;
    }

    flash_step = 0;
    ::SetLayeredWindowAttributes(flash_hwnd, 0, 195, LWA_ALPHA);
    ::SetWindowPos(flash_hwnd, HWND_TOPMOST, top_left.x, top_left.y, width,
                   height, SWP_NOACTIVATE | SWP_SHOWWINDOW);
    ::ShowWindow(flash_hwnd, SW_SHOWNOACTIVATE);
    ::SetTimer(toolbar_hwnd, kFlashTimerId, 18, nullptr);
  }

  void StepShutterFlash() {
    static constexpr std::array<BYTE, 8> kAlphas = {
        160, 122, 86, 56, 32, 14, 0, 0};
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
    if (phase == "start") {
      StartShutterFlash();
    }
  }

  void ShowPeekIndicator() {
    if (manager == nullptr || !manager->peek_class_registered_) return;
    if (docked_vis_w <= 24) return;
    const int bar_h = (std::max)(3, ScalePx(4, dpi));
    const int margin = ScalePx(12, dpi);
    const int bar_w = (std::max)(36, docked_vis_w - margin * 2);
    const int bar_x = docked_vis_left + (docked_vis_w - bar_w) / 2;
    const int bar_y = docked_work_top;

    if (peek_bar_hwnd == nullptr || !::IsWindow(peek_bar_hwnd)) {
      peek_bar_hwnd = ::CreateWindowExW(
          WS_EX_LAYERED | WS_EX_TRANSPARENT | WS_EX_TOPMOST |
              WS_EX_TOOLWINDOW | WS_EX_NOACTIVATE,
          kPeekClassName, nullptr, WS_POPUP, bar_x, bar_y, bar_w, bar_h,
          nullptr, nullptr, ::GetModuleHandleW(nullptr), nullptr);
      if (peek_bar_hwnd == nullptr) return;
      ::SetLayeredWindowAttributes(peek_bar_hwnd, 0, 215, LWA_ALPHA);
    }

    const int r = ScalePx(3, dpi);
    HRGN rgn = ::CreateRoundRectRgn(0, 0, bar_w + 1, bar_h + 1, r, r);
    ::SetWindowRgn(peek_bar_hwnd, rgn, TRUE);
    ::SetWindowPos(peek_bar_hwnd, HWND_TOPMOST, bar_x, bar_y, bar_w, bar_h,
                   SWP_NOACTIVATE | SWP_SHOWWINDOW);
    ::ShowWindow(peek_bar_hwnd, SW_SHOWNOACTIVATE);
  }

  void HidePeekIndicator() {
    if (peek_bar_hwnd != nullptr && ::IsWindow(peek_bar_hwnd)) {
      ::ShowWindow(peek_bar_hwnd, SW_HIDE);
    }
  }

  void ReleaseDockTopmostIfTemporary() {
    if (!dock_forced_topmost) return;
    dock_forced_topmost = false;
    if (!always_on_top && scrcpy_hwnd != nullptr && ::IsWindow(scrcpy_hwnd)) {
      ::SetWindowPos(scrcpy_hwnd, HWND_NOTOPMOST, 0, 0, 0, 0,
                     SWP_NOMOVE | SWP_NOSIZE | SWP_NOACTIVATE);
    }
  }

  void StartDockSlide(bool hiding) {
    if (toolbar_hwnd == nullptr || scrcpy_hwnd == nullptr ||
        !::IsWindow(scrcpy_hwnd)) {
      return;
    }
    RECT win_rc{};
    if (!::GetWindowRect(scrcpy_hwnd, &win_rc)) return;

    if (hiding) {
      HideCustomTooltip();
      ::ShowWindow(toolbar_hwnd, SW_HIDE);
    } else {
      HidePeekIndicator();
    }

    anim_hiding = hiding;
    anim_active = true;
    anim_step = 0;
    anim_start_y = win_rc.top;
    anim_target_y = hiding ? hidden_y : docked_y;
    ::SetTimer(toolbar_hwnd, kDockAnimTimerId, 16, nullptr);
  }

  void StepDockSlide() {
    static constexpr int kTotalSteps = 8;
    if (!anim_active || scrcpy_hwnd == nullptr || !::IsWindow(scrcpy_hwnd)) {
      anim_active = false;
      if (toolbar_hwnd != nullptr) {
        ::KillTimer(toolbar_hwnd, kDockAnimTimerId);
      }
      return;
    }

    anim_step++;
    const double t =
        static_cast<double>(anim_step) / static_cast<double>(kTotalSteps);
    const double inv = 1.0 - t;
    const double eased = 1.0 - inv * inv * inv;
    const int cur_y =
        anim_step >= kTotalSteps
            ? anim_target_y
            : anim_start_y +
                  static_cast<int>((anim_target_y - anim_start_y) * eased);

    ::SetWindowPos(scrcpy_hwnd, HWND_TOPMOST, docked_x, cur_y, 0, 0,
                   SWP_NOSIZE | SWP_NOACTIVATE);

    if (anim_step >= kTotalSteps) {
      anim_active = false;
      if (toolbar_hwnd != nullptr) {
        ::KillTimer(toolbar_hwnd, kDockAnimTimerId);
      }
      if (anim_hiding) {
        dock_state = TopDockState::kAutoHidden;
        hidden_while_foreground = (::GetForegroundWindow() == scrcpy_hwnd);
        ShowPeekIndicator();
      } else {
        dock_state = TopDockState::kDockedExpanded;
        hover_leave_tick = 0;
        SyncPositionAndVisibility();
      }
    }
  }

  void SetAutoHideEnabled(bool enabled) {
    auto_hide_top_edge = enabled;
    if (!enabled) {
      if (toolbar_hwnd != nullptr) {
        ::KillTimer(toolbar_hwnd, kDockAnimTimerId);
      }
      anim_active = false;
      HidePeekIndicator();
      if (dock_state == TopDockState::kAutoHidden && scrcpy_hwnd != nullptr &&
          ::IsWindow(scrcpy_hwnd)) {
        ::SetWindowPos(scrcpy_hwnd, always_on_top ? HWND_TOPMOST : HWND_TOP,
                       docked_x, docked_y, 0, 0, SWP_NOSIZE | SWP_NOACTIVATE);
      }
      dock_state = TopDockState::kNormal;
      hover_leave_tick = 0;
      ReleaseDockTopmostIfTemporary();
      SyncPositionAndVisibility();
    }
  }

  void TickTopDock() {
    if (!auto_hide_top_edge || anim_active || toolbar_hwnd == nullptr) return;
    if (!RebindScrcpyWindowIfNeeded() || !::IsWindowVisible(scrcpy_hwnd) ||
        ::IsIconic(scrcpy_hwnd) || ::IsZoomed(scrcpy_hwnd)) {
      HidePeekIndicator();
      return;
    }

    // Never interfere while the user is holding the left mouse button
    // (dragging, resizing, or swiping on the phone).
    const bool lbutton_down = (::GetAsyncKeyState(VK_LBUTTON) & 0x8000) != 0;
    if (lbutton_down) {
      hover_leave_tick = 0;
      return;
    }

    RECT win_rc{};
    if (!::GetWindowRect(scrcpy_hwnd, &win_rc)) return;
    RECT vis_rc = GetVisualWindowRect(scrcpy_hwnd);

    HMONITOR monitor =
        ::MonitorFromWindow(scrcpy_hwnd, MONITOR_DEFAULTTONEAREST);
    MONITORINFO mi{};
    mi.cbSize = sizeof(mi);
    if (!::GetMonitorInfoW(monitor, &mi)) return;
    const RECT& work = mi.rcWork;

    auto refresh_dock_geometry = [&]() {
      docked_x = win_rc.left;
      docked_w = win_rc.right - win_rc.left;
      docked_h = win_rc.bottom - win_rc.top;
      docked_vis_left = vis_rc.left;
      docked_vis_w = vis_rc.right - vis_rc.left;
      docked_work_top = work.top;
      const int top_shadow = vis_rc.top - win_rc.top;
      const int bottom_shadow = win_rc.bottom - vis_rc.bottom;
      docked_y = work.top - top_shadow;
      hidden_y = work.top - docked_h + bottom_shadow + ScalePx(4, dpi);
    };

    if (dock_state == TopDockState::kNormal) {
      if (vis_rc.top <= work.top + ScalePx(6, dpi)) {
        refresh_dock_geometry();
        if (!always_on_top && !dock_forced_topmost) {
          dock_forced_topmost = true;
          ::SetWindowPos(scrcpy_hwnd, HWND_TOPMOST, 0, 0, 0, 0,
                         SWP_NOMOVE | SWP_NOSIZE | SWP_NOACTIVATE);
        }
        dock_state = TopDockState::kDockedExpanded;
        hover_leave_tick = 0;
        SyncPositionAndVisibility();
      }
      return;
    }

    if (dock_state == TopDockState::kDockedExpanded) {
      // If user dragged the window downward away from the top edge, undock.
      if (vis_rc.top > work.top + ScalePx(22, dpi)) {
        dock_state = TopDockState::kNormal;
        hover_leave_tick = 0;
        HidePeekIndicator();
        ReleaseDockTopmostIfTemporary();
        SyncPositionAndVisibility();
        return;
      }

      refresh_dock_geometry();

      POINT pt{};
      ::GetCursorPos(&pt);
      const int pad = ScalePx(12, dpi);
      RECT hot_rc{vis_rc.left - pad, work.top - 4, vis_rc.right + pad,
                  vis_rc.bottom + pad};
      bool inside = (::PtInRect(&hot_rc, pt) != FALSE);
      if (!inside && ::IsWindowVisible(toolbar_hwnd)) {
        RECT tb_rc{};
        if (::GetWindowRect(toolbar_hwnd, &tb_rc)) {
          RECT tb_hot{tb_rc.left - pad, tb_rc.top - pad, tb_rc.right + pad,
                      tb_rc.bottom + pad};
          inside = (::PtInRect(&tb_hot, pt) != FALSE);
        }
      }

      if (inside) {
        hover_leave_tick = 0;
      } else {
        const DWORD now = ::GetTickCount();
        if (hover_leave_tick == 0) {
          hover_leave_tick = now;
        } else if (static_cast<DWORD>(now - hover_leave_tick) >= 320) {
          StartDockSlide(true);
        }
      }
      return;
    }

    if (dock_state == TopDockState::kAutoHidden) {
      POINT pt{};
      ::GetCursorPos(&pt);
      const int trigger_h = ScalePx(9, dpi);
      const int trigger_x_pad = ScalePx(10, dpi);
      const bool hit_top_strip =
          pt.y >= docked_work_top - 2 && pt.y <= docked_work_top + trigger_h &&
          pt.x >= docked_vis_left - trigger_x_pad &&
          pt.x <= docked_vis_left + docked_vis_w + trigger_x_pad;

      const bool fg_now = (::GetForegroundWindow() == scrcpy_hwnd);
      const bool refocused = (!hidden_while_foreground && fg_now);
      if (!fg_now) {
        hidden_while_foreground = false;
      }

      if (hit_top_strip || refocused) {
        StartDockSlide(false);
      }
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
      HideCustomTooltip();
      ::ShowWindow(toolbar_hwnd, SW_HIDE);
      return;
    }

    ApplyCustomIconToScrcpy();

    if (!show_toolbar || !::IsWindowVisible(scrcpy_hwnd) ||
        ::IsIconic(scrcpy_hwnd) ||
        dock_state == TopDockState::kAutoHidden ||
        (anim_active && anim_hiding)) {
      HideCustomTooltip();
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

    // Track whether the target scrcpy window is currently topmost (ignore our
    // temporary top-dock elevation so the Pin button reflects user choice).
    if (!dock_forced_topmost) {
      const LONG_PTR ex_style = ::GetWindowLongPtrW(scrcpy_hwnd, GWL_EXSTYLE);
      const bool target_topmost = (ex_style & WS_EX_TOPMOST) != 0;
      if (target_topmost != always_on_top) {
        always_on_top = target_topmost;
        RebuildTooltips();
        ::InvalidateRect(toolbar_hwnd, nullptr, FALSE);
      }
    }

    const bool effective_topmost = always_on_top || dock_forced_topmost;
    const RECT target_rc{target_x, target_y, target_x + toolbar_width,
                         target_y + toolbar_height};
    const HWND fg = ::GetForegroundWindow();
    const bool scrcpy_is_foreground = (fg == scrcpy_hwnd);

    // Windows Foreground Lock prevents a background process (fScrcpy when main
    // window is unfocused/minimized/in tray) from raising a non-topmost window
    // above an active foreground window (scrcpy/IDE). Keep the toolbar in the
    // TOPMOST band whenever visible, and automatically hide it if a real upper
    // window covers the toolbar area while scrcpy is not pinned/foreground.
    const bool covered =
        !effective_topmost && !scrcpy_is_foreground &&
        IsToolbarAreaCoveredAbove(scrcpy_hwnd, target_rc, toolbar_hwnd,
                                  flash_hwnd, peek_bar_hwnd, tooltip_hwnd,
                                  drop_overlay_hwnd);
    if (covered) {
      HideCustomTooltip();
      if (::IsWindowVisible(toolbar_hwnd)) {
        ::ShowWindow(toolbar_hwnd, SW_HIDE);
      }
      return;
    }

    const bool toolbar_is_visible = ::IsWindowVisible(toolbar_hwnd) != FALSE;
    const bool toolbar_is_topmost =
        (::GetWindowLongPtrW(toolbar_hwnd, GWL_EXSTYLE) & WS_EX_TOPMOST) != 0;

    RECT cur_rc{};
    const bool same_rect =
        toolbar_is_visible && ::GetWindowRect(toolbar_hwnd, &cur_rc) &&
        cur_rc.left == target_x && cur_rc.top == target_y &&
        (cur_rc.right - cur_rc.left) == toolbar_width &&
        (cur_rc.bottom - cur_rc.top) == toolbar_height;

    if (same_rect && toolbar_is_topmost) {
      return;
    }

    UINT flags = SWP_NOACTIVATE | SWP_SHOWWINDOW;
    ::SetWindowPos(toolbar_hwnd, HWND_TOPMOST, target_x, target_y,
                   toolbar_width, toolbar_height, flags);
    if (!toolbar_is_visible) {
      ::ShowWindow(toolbar_hwnd, SW_SHOWNOACTIVATE);
    }
  }

  void ToggleTopMost() {
    if (!RebindScrcpyWindowIfNeeded()) return;
    always_on_top = !always_on_top;
    if (always_on_top) {
      dock_forced_topmost = false;
    } else if (dock_state != TopDockState::kNormal) {
      dock_forced_topmost = true;
    }
    const bool effective_topmost = always_on_top || dock_forced_topmost;
    ::SetWindowPos(scrcpy_hwnd, effective_topmost ? HWND_TOPMOST : HWND_NOTOPMOST,
                   0, 0, 0, 0, SWP_NOMOVE | SWP_NOSIZE | SWP_NOACTIVATE);
    RebuildTooltips();
    SyncPositionAndVisibility();
    ::InvalidateRect(toolbar_hwnd, nullptr, FALSE);
    const bool en = manager != nullptr && manager->is_english_;
    ShowToast(always_on_top
                  ? (en ? "Window pinned on top" : "\xE7\xAA\x97\xE5\x8F\xA3\xE5\xB7\xB2\xE7\xBD\xAE\xE9\xA1\xB6")
                  : (en ? "Window unpinned" : "\xE5\xB7\xB2\xE5\x8F\x96\xE6\xB6\x88\xE7\xAA\x97\xE5\x8F\xA3\xE7\xBD\xAE\xE9\xA1\xB6"),
              false);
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

      COLORREF fg = icon_color;
      bool draw_pill = false;
      COLORREF pill_color = hover_bg;
      const wchar_t* glyph_to_draw = def.glyph;

      if (is_active_record) {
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

  bool GetScrcpyClientScreenRect(RECT* out_rc) const {
    if (out_rc == nullptr || scrcpy_hwnd == nullptr ||
        !::IsWindow(scrcpy_hwnd)) {
      return false;
    }
    RECT client{};
    if (!::GetClientRect(scrcpy_hwnd, &client)) return false;
    POINT tl{client.left, client.top};
    POINT br{client.right, client.bottom};
    if (!::ClientToScreen(scrcpy_hwnd, &tl) ||
        !::ClientToScreen(scrcpy_hwnd, &br)) {
      return false;
    }
    if (br.x - tl.x < 40 || br.y - tl.y < 40) return false;
    out_rc->left = tl.x;
    out_rc->top = tl.y;
    out_rc->right = br.x;
    out_rc->bottom = br.y;
    return true;
  }

  bool EnsureDropOverlayWindow() {
    if (drop_overlay_hwnd != nullptr && ::IsWindow(drop_overlay_hwnd)) {
      return true;
    }
    if (manager == nullptr || !manager->drop_overlay_class_registered_) {
      return false;
    }
    drop_overlay_hwnd = ::CreateWindowExW(
        WS_EX_TOPMOST | WS_EX_TOOLWINDOW | WS_EX_NOACTIVATE | WS_EX_LAYERED,
        kDropOverlayClassName, nullptr, WS_POPUP, 0, 0, 100, 100, nullptr,
        nullptr, ::GetModuleHandleW(nullptr), this);
    if (drop_overlay_hwnd == nullptr) return false;

    drop_target = new SessionDropTarget(this);
    if (FAILED(::RegisterDragDrop(drop_overlay_hwnd, drop_target))) {
      drop_target->Detach();
      drop_target->Release();
      drop_target = nullptr;
      ::SetWindowLongPtrW(drop_overlay_hwnd, GWLP_USERDATA, 0);
      ::DestroyWindow(drop_overlay_hwnd);
      drop_overlay_hwnd = nullptr;
      return false;
    }
    return true;
  }

  void HideDropOverlay(bool reset_suppression) {
    drop_armed = false;
    drop_drag_active = false;
    drop_cursor_entered_tick = 0;
    if (reset_suppression) {
      drop_probe_suppressed = false;
    }
    if (drop_overlay_hwnd != nullptr && ::IsWindow(drop_overlay_hwnd)) {
      ::ShowWindow(drop_overlay_hwnd, SW_HIDE);
    }
  }

  void OnNonFileDragRejected() {
    drop_probe_suppressed = true;
    HideDropOverlay(/*reset_suppression=*/false);
  }

  void OnFileDragEntered(const std::vector<std::wstring>& paths) {
    const bool en = manager != nullptr && manager->is_english_;
    int apk_count = 0;
    int file_count = 0;
    int dir_count = 0;
    std::wstring first_apk;
    std::wstring first_file;

    int dir_probes = 0;
    for (const auto& path : paths) {
      if (HasApkExtension(path)) {
        apk_count++;
        if (first_apk.empty()) first_apk = GetWideBaseName(path);
      } else {
        DWORD attrs = INVALID_FILE_ATTRIBUTES;
        if (dir_probes < 24) {
          attrs = ::GetFileAttributesW(path.c_str());
          dir_probes++;
        }
        if (attrs != INVALID_FILE_ATTRIBUTES &&
            (attrs & FILE_ATTRIBUTE_DIRECTORY) != 0) {
          dir_count++;
        } else {
          file_count++;
          if (first_file.empty()) first_file = GetWideBaseName(path);
        }
      }
    }

    if (apk_count > 0 && file_count > 0) {
      drop_accent_color = RGB(99, 102, 241);
      drop_glyph = L"\xE945";
      drop_title =
          en ? (L"Install " + std::to_wstring(apk_count) + L" APK + Send " +
                std::to_wstring(file_count) + L" File(s)")
             : (L"\u677E\u624B\u5B89\u88C5 " + std::to_wstring(apk_count) +
                L" \u4E2A APK \u5E76\u4F20\u8F93 " +
                std::to_wstring(file_count) + L" \u4E2A\u6587\u4EF6");
      drop_subtitle =
          en ? L"APKs install via ADB · files push to /sdcard/Download"
             : L"APK \u81EA\u52A8\u5B89\u88C5 \u00B7 \u666E\u901A\u6587\u4EF6\u63A8\u9001\u81F3 /sdcard/Download";
    } else if (apk_count > 0) {
      drop_accent_color = RGB(37, 99, 235);
      drop_glyph = L"\xE896";
      if (apk_count == 1) {
        drop_title =
            en ? (L"Drop to Install " + first_apk)
               : (L"\u677E\u624B\u5B89\u88C5 " + first_apk);
      } else {
        drop_title =
            en ? (L"Drop to Install " + std::to_wstring(apk_count) + L" APKs")
               : (L"\u677E\u624B\u5B89\u88C5 " + std::to_wstring(apk_count) +
                  L" \u4E2A APK");
      }
      drop_subtitle =
          en ? L"Auto overwrite & downgrade (-r -d) on this device"
             : L"\u81EA\u52A8\u8986\u5199\u5B89\u88C5\u5230\u5F53\u524D\u6295\u5C4F\u8BBE\u5907 (-r -d)";
    } else if (file_count > 0) {
      drop_accent_color = RGB(16, 185, 129);
      drop_glyph = L"\xE898";
      if (file_count == 1) {
        drop_title =
            en ? (L"Drop to Send " + first_file)
               : (L"\u677E\u624B\u4F20\u8F93 " + first_file);
      } else {
        drop_title =
            en ? (L"Drop to Send " + std::to_wstring(file_count) + L" Files")
               : (L"\u677E\u624B\u4F20\u8F93 " + std::to_wstring(file_count) +
                  L" \u4E2A\u6587\u4EF6");
      }
      drop_subtitle =
          en ? L"Fast ADB sync push to /sdcard/Download"
             : L"\u901A\u8FC7 ADB \u9AD8\u901F\u63A8\u9001\u81F3 /sdcard/Download";
    } else if (dir_count > 0) {
      drop_accent_color = RGB(37, 99, 235);
      drop_glyph = L"\xE8B7";
      drop_title =
          en ? (L"Drop to Scan " + std::to_wstring(dir_count) +
                L" Folder(s) for APKs")
             : (L"\u677E\u624B\u626B\u63CF " + std::to_wstring(dir_count) +
                L" \u4E2A\u6587\u4EF6\u5939\u4E2D\u7684 APK");
      drop_subtitle =
          en ? L"Installs .apk files found inside dropped folder(s)"
             : L"\u81EA\u52A8\u53D1\u73B0\u5E76\u5B89\u88C5\u6587\u4EF6\u5939\u5185\u7684 .apk";
    } else {
      drop_accent_color = RGB(220, 38, 38);
      drop_glyph = L"\xE711";
      drop_title = en ? L"Unsupported Drop" : L"\u4E0D\u652F\u6301\u7684\u6587\u4EF6";
      drop_subtitle =
          en ? L"Drop .apk or regular files"
             : L"\u8BF7\u62D6\u5165 .apk \u6216\u666E\u901A\u6587\u4EF6";
    }

    drop_drag_active = true;
    drop_armed = true;

    RECT client_rc{};
    if (drop_overlay_hwnd != nullptr && GetScrcpyClientScreenRect(&client_rc)) {
      drop_overlay_w = client_rc.right - client_rc.left;
      drop_overlay_h = client_rc.bottom - client_rc.top;
      ::SetLayeredWindowAttributes(drop_overlay_hwnd, 0, 228, LWA_ALPHA);
      ::SetWindowPos(drop_overlay_hwnd, HWND_TOPMOST, client_rc.left,
                     client_rc.top, drop_overlay_w, drop_overlay_h,
                     SWP_NOACTIVATE | SWP_SHOWWINDOW);
      ::InvalidateRect(drop_overlay_hwnd, nullptr, FALSE);
      ::UpdateWindow(drop_overlay_hwnd);
    }
  }

  void TickDragOverlay() {
    const bool btn_down = ((::GetAsyncKeyState(VK_LBUTTON) & 0x8000) != 0) ||
                          ((::GetAsyncKeyState(VK_RBUTTON) & 0x8000) != 0);
    if (!btn_down) {
      prev_mouse_btn_down = false;
      mouse_down_outside_scrcpy = false;
      drop_probe_suppressed = false;
      if (drop_armed || drop_drag_active) {
        HideDropOverlay(/*reset_suppression=*/true);
      }
      return;
    }

    if (!RebindScrcpyWindowIfNeeded() || !::IsWindowVisible(scrcpy_hwnd) ||
        ::IsIconic(scrcpy_hwnd) || dock_state == TopDockState::kAutoHidden) {
      prev_mouse_btn_down = true;
      if (drop_armed || drop_drag_active) {
        HideDropOverlay(/*reset_suppression=*/false);
      }
      return;
    }

    RECT client_rc{};
    if (!GetScrcpyClientScreenRect(&client_rc)) {
      prev_mouse_btn_down = true;
      if (drop_armed || drop_drag_active) {
        HideDropOverlay(/*reset_suppression=*/false);
      }
      return;
    }

    POINT cursor{};
    const bool has_cursor = (::GetCursorPos(&cursor) != FALSE);

    if (!prev_mouse_btn_down) {
      prev_mouse_btn_down = true;
      RECT win_rc = GetVisualWindowRect(scrcpy_hwnd);
      bool started_in_scrcpy =
          has_cursor && (::PtInRect(&win_rc, cursor) != FALSE);
      if (!started_in_scrcpy && has_cursor && toolbar_hwnd != nullptr &&
          ::IsWindowVisible(toolbar_hwnd)) {
        RECT tb_rc{};
        if (::GetWindowRect(toolbar_hwnd, &tb_rc) &&
            ::PtInRect(&tb_rc, cursor)) {
          started_in_scrcpy = true;
        }
      }
      mouse_down_outside_scrcpy = !started_in_scrcpy;
    }

    if (drop_drag_active) {
      const int w = client_rc.right - client_rc.left;
      const int h = client_rc.bottom - client_rc.top;
      if (drop_overlay_hwnd != nullptr &&
          (w != drop_overlay_w || h != drop_overlay_h)) {
        drop_overlay_w = w;
        drop_overlay_h = h;
        ::SetWindowPos(drop_overlay_hwnd, HWND_TOPMOST, client_rc.left,
                       client_rc.top, w, h, SWP_NOACTIVATE);
        ::InvalidateRect(drop_overlay_hwnd, nullptr, FALSE);
      }
      return;
    }

    if (!mouse_down_outside_scrcpy || drop_probe_suppressed) {
      return;
    }

    GUITHREADINFO gti{};
    gti.cbSize = sizeof(gti);
    const bool has_gti = (::GetGUIThreadInfo(0, &gti) != FALSE);
    if (has_gti &&
        (gti.flags & (GUI_INMOVESIZE | GUI_INMENUMODE | GUI_POPUPMENUMODE)) !=
            0) {
      if (drop_armed) {
        HideDropOverlay(/*reset_suppression=*/false);
      }
      return;
    }

    const bool cursor_in_scrcpy =
        has_cursor && (::PtInRect(&client_rc, cursor) != FALSE);

    if (drop_armed) {
      if (cursor_in_scrcpy) {
        const DWORD now = ::GetTickCount();
        if (drop_cursor_entered_tick == 0) {
          drop_cursor_entered_tick = now;
        } else if (static_cast<DWORD>(now - drop_cursor_entered_tick) >= 350) {
          drop_probe_suppressed = true;
          HideDropOverlay(/*reset_suppression=*/false);
        }
      } else {
        drop_cursor_entered_tick = 0;
      }
      return;
    }

    HWND drag_img = ::FindWindowW(L"SysDragImage", nullptr);
    const bool has_sys_drag_image =
        (drag_img != nullptr && ::IsWindowVisible(drag_img));

    bool has_ext_capture = false;
    if (has_gti && gti.hwndCapture != nullptr) {
      DWORD cap_pid = 0;
      ::GetWindowThreadProcessId(gti.hwndCapture, &cap_pid);
      has_ext_capture =
          (cap_pid != 0 && cap_pid != pid && cap_pid != ::GetCurrentProcessId());
    }

    if (!has_sys_drag_image && !has_ext_capture && !cursor_in_scrcpy) {
      return;
    }

    if (cursor_in_scrcpy &&
        IsPointCoveredAboveScrcpy(scrcpy_hwnd, cursor, toolbar_hwnd, flash_hwnd,
                                  peek_bar_hwnd, tooltip_hwnd, toast_hwnd,
                                  drop_overlay_hwnd)) {
      return;
    }

    if (!EnsureDropOverlayWindow()) return;

    drop_overlay_w = client_rc.right - client_rc.left;
    drop_overlay_h = client_rc.bottom - client_rc.top;
    drop_armed = true;
    drop_cursor_entered_tick = cursor_in_scrcpy ? ::GetTickCount() : 0;

    ::SetLayeredWindowAttributes(drop_overlay_hwnd, 0, 1, LWA_ALPHA);
    ::SetWindowPos(drop_overlay_hwnd, HWND_TOPMOST, client_rc.left,
                   client_rc.top, drop_overlay_w, drop_overlay_h,
                   SWP_NOACTIVATE | SWP_SHOWWINDOW);
    ::ShowWindow(drop_overlay_hwnd, SW_SHOWNOACTIVATE);
  }

  void PaintDropOverlay(HDC hdc) const {
    if (!drop_drag_active || drop_overlay_w <= 0 || drop_overlay_h <= 0) {
      return;
    }

    HDC mem_dc = ::CreateCompatibleDC(hdc);
    HBITMAP bmp =
        ::CreateCompatibleBitmap(hdc, drop_overlay_w, drop_overlay_h);
    HGDIOBJ old_bmp = ::SelectObject(mem_dc, bmp);

    const bool dark = manager != nullptr && manager->is_dark_;
    const COLORREF scrim_bg = dark ? RGB(15, 23, 42) : RGB(241, 245, 249);
    const COLORREF card_bg = dark ? RGB(24, 32, 48) : RGB(255, 255, 255);
    const COLORREF title_fg = dark ? RGB(248, 250, 252) : RGB(15, 23, 42);
    const COLORREF sub_fg = dark ? RGB(148, 163, 184) : RGB(71, 85, 105);

    RECT full_rc{0, 0, drop_overlay_w, drop_overlay_h};
    HBRUSH scrim_brush = ::CreateSolidBrush(scrim_bg);
    ::FillRect(mem_dc, &full_rc, scrim_brush);
    ::DeleteObject(scrim_brush);

    // Outer dashed accent frame inset from client edges
    const int inset = ScalePx(12, dpi);
    const int frame_r = ScalePx(14, dpi);
    if (drop_overlay_w > inset * 2 + 20 && drop_overlay_h > inset * 2 + 20) {
      LOGBRUSH lb{};
      lb.lbStyle = BS_SOLID;
      lb.lbColor = drop_accent_color;
      HPEN dash_pen = ::ExtCreatePen(
          PS_GEOMETRIC | PS_DASH | PS_ENDCAP_ROUND,
          (std::max)(2, ScalePx(2, dpi)), &lb, 0, nullptr);
      HGDIOBJ old_pen = ::SelectObject(mem_dc, dash_pen);
      HGDIOBJ old_brush = ::SelectObject(mem_dc, ::GetStockObject(NULL_BRUSH));
      ::SetBkMode(mem_dc, TRANSPARENT);
      ::RoundRect(mem_dc, inset, inset, drop_overlay_w - inset,
                  drop_overlay_h - inset, frame_r, frame_r);
      ::SelectObject(mem_dc, old_brush);
      ::SelectObject(mem_dc, old_pen);
      ::DeleteObject(dash_pen);
    }

    // Centered visual callout card scaled safely for portrait or landscape
    const int card_w = (std::min)(
        ScalePx(330, dpi), (std::max)(ScalePx(170, dpi), drop_overlay_w - ScalePx(36, dpi)));
    const int card_h = (std::min)(
        ScalePx(156, dpi), (std::max)(ScalePx(116, dpi), drop_overlay_h - ScalePx(36, dpi)));
    const int card_x = (drop_overlay_w - card_w) / 2;
    const int card_y = (drop_overlay_h - card_h) / 2;
    const int card_r = ScalePx(14, dpi);

    HBRUSH card_brush = ::CreateSolidBrush(card_bg);
    HPEN card_pen = ::CreatePen(PS_SOLID, (std::max)(1, ScalePx(2, dpi)),
                                drop_accent_color);
    HGDIOBJ old_brush = ::SelectObject(mem_dc, card_brush);
    HGDIOBJ old_pen = ::SelectObject(mem_dc, card_pen);
    ::RoundRect(mem_dc, card_x, card_y, card_x + card_w, card_y + card_h,
                card_r, card_r);
    ::SelectObject(mem_dc, old_brush);
    ::SelectObject(mem_dc, old_pen);
    ::DeleteObject(card_brush);
    ::DeleteObject(card_pen);

    // Accent icon badge circle
    const int badge_d = ScalePx(44, dpi);
    const int badge_x = card_x + (card_w - badge_d) / 2;
    const int badge_y = card_y + ScalePx(16, dpi);
    HBRUSH badge_brush = ::CreateSolidBrush(drop_accent_color);
    HPEN badge_pen = ::CreatePen(PS_SOLID, 1, drop_accent_color);
    old_brush = ::SelectObject(mem_dc, badge_brush);
    old_pen = ::SelectObject(mem_dc, badge_pen);
    ::Ellipse(mem_dc, badge_x, badge_y, badge_x + badge_d, badge_y + badge_d);
    ::SelectObject(mem_dc, old_brush);
    ::SelectObject(mem_dc, old_pen);
    ::DeleteObject(badge_brush);
    ::DeleteObject(badge_pen);

    const wchar_t* icon_font_name =
        FontExists(mem_dc, L"Segoe Fluent Icons") ? L"Segoe Fluent Icons"
                                                  : L"Segoe MDL2 Assets";
    HFONT icon_font = ::CreateFontW(
        -ScalePx(21, dpi), 0, 0, 0, FW_NORMAL, FALSE, FALSE, FALSE,
        DEFAULT_CHARSET, OUT_DEFAULT_PRECIS, CLIP_DEFAULT_PRECIS,
        CLEARTYPE_QUALITY, DEFAULT_PITCH | FF_DONTCARE, icon_font_name);
    HGDIOBJ old_font = ::SelectObject(mem_dc, icon_font);
    ::SetBkMode(mem_dc, TRANSPARENT);
    ::SetTextColor(mem_dc, RGB(255, 255, 255));
    RECT badge_rc{badge_x, badge_y, badge_x + badge_d, badge_y + badge_d};
    const wchar_t* glyph = drop_glyph.empty() ? L"\xE896" : drop_glyph.c_str();
    ::DrawTextW(mem_dc, glyph, -1, &badge_rc,
                DT_CENTER | DT_VCENTER | DT_SINGLELINE);
    ::SelectObject(mem_dc, old_font);
    ::DeleteObject(icon_font);

    const wchar_t* text_font_name =
        FontExists(mem_dc, L"Microsoft YaHei UI") ? L"Microsoft YaHei UI"
                                                  : L"Segoe UI";
    HFONT title_font = ::CreateFontW(
        -ScalePx(14, dpi), 0, 0, 0, FW_BOLD, FALSE, FALSE, FALSE,
        DEFAULT_CHARSET, OUT_DEFAULT_PRECIS, CLIP_DEFAULT_PRECIS,
        CLEARTYPE_QUALITY, DEFAULT_PITCH | FF_DONTCARE, text_font_name);
    old_font = ::SelectObject(mem_dc, title_font);
    ::SetTextColor(mem_dc, title_fg);
    const int text_pad = ScalePx(14, dpi);
    RECT title_rc{card_x + text_pad, badge_y + badge_d + ScalePx(12, dpi),
                  card_x + card_w - text_pad,
                  badge_y + badge_d + ScalePx(36, dpi)};
    ::DrawTextW(mem_dc, drop_title.c_str(),
                static_cast<int>(drop_title.size()), &title_rc,
                DT_CENTER | DT_VCENTER | DT_SINGLELINE | DT_END_ELLIPSIS |
                    DT_NOPREFIX);
    ::SelectObject(mem_dc, old_font);
    ::DeleteObject(title_font);

    HFONT sub_font = ::CreateFontW(
        -ScalePx(11, dpi), 0, 0, 0, FW_NORMAL, FALSE, FALSE, FALSE,
        DEFAULT_CHARSET, OUT_DEFAULT_PRECIS, CLIP_DEFAULT_PRECIS,
        CLEARTYPE_QUALITY, DEFAULT_PITCH | FF_DONTCARE, text_font_name);
    old_font = ::SelectObject(mem_dc, sub_font);
    ::SetTextColor(mem_dc, sub_fg);
    RECT sub_rc{card_x + text_pad, title_rc.bottom + ScalePx(4, dpi),
                card_x + card_w - text_pad, card_y + card_h - ScalePx(10, dpi)};
    ::DrawTextW(mem_dc, drop_subtitle.c_str(),
                static_cast<int>(drop_subtitle.size()), &sub_rc,
                DT_CENTER | DT_WORDBREAK | DT_NOPREFIX);
    ::SelectObject(mem_dc, old_font);
    ::DeleteObject(sub_font);

    ::BitBlt(hdc, 0, 0, drop_overlay_w, drop_overlay_h, mem_dc, 0, 0, SRCCOPY);
    ::SelectObject(mem_dc, old_bmp);
    ::DeleteObject(bmp);
    ::DeleteDC(mem_dc);
  }
};

ScrcpyOverlayManager* ScrcpyOverlayManager::active_instance_ = nullptr;

ScrcpyOverlayManager::ScrcpyOverlayManager(
    HWND main_window, flutter::BinaryMessenger* messenger,
    MainWindowThemeCallback on_theme_changed,
    MainWindowThemeCallback on_first_frame_ready)
    : main_window_(main_window),
      on_theme_changed_(std::move(on_theme_changed)),
      on_first_frame_ready_(std::move(on_first_frame_ready)) {
  active_instance_ = this;
  taskbar_created_msg_ = ::RegisterWindowMessageW(L"TaskbarCreated");
  single_instance_activate_msg_ =
      ::RegisterWindowMessageW(fscrcpy::kSingleInstanceActivateMsgName);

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

  WNDCLASSEXW peek_wc{};
  peek_wc.cbSize = sizeof(peek_wc);
  peek_wc.lpfnWndProc = ::DefWindowProcW;
  peek_wc.hInstance = instance;
  HBRUSH peek_brush = ::CreateSolidBrush(RGB(16, 185, 129));
  peek_wc.hbrBackground = peek_brush;
  peek_wc.lpszClassName = kPeekClassName;
  if (::RegisterClassExW(&peek_wc) != 0) {
    peek_class_registered_ = true;
  } else {
    ::DeleteObject(peek_brush);
    if (::GetLastError() == ERROR_CLASS_ALREADY_EXISTS) {
      peek_class_registered_ = true;
    }
  }

  WNDCLASSEXW tip_wc{};
  tip_wc.cbSize = sizeof(tip_wc);
  tip_wc.lpfnWndProc = &ScrcpyOverlayManager::TooltipWndProc;
  tip_wc.hInstance = instance;
  tip_wc.lpszClassName = kTipClassName;
  if (::RegisterClassExW(&tip_wc) != 0 ||
      ::GetLastError() == ERROR_CLASS_ALREADY_EXISTS) {
    tip_class_registered_ = true;
  }

  WNDCLASSEXW toast_wc{};
  toast_wc.cbSize = sizeof(toast_wc);
  toast_wc.lpfnWndProc = &ScrcpyOverlayManager::ToastWndProc;
  toast_wc.hInstance = instance;
  toast_wc.lpszClassName = kToastClassName;
  if (::RegisterClassExW(&toast_wc) != 0 ||
      ::GetLastError() == ERROR_CLASS_ALREADY_EXISTS) {
    toast_class_registered_ = true;
  }

  WNDCLASSEXW drop_wc{};
  drop_wc.cbSize = sizeof(drop_wc);
  drop_wc.style = CS_HREDRAW | CS_VREDRAW;
  drop_wc.lpfnWndProc = &ScrcpyOverlayManager::DropOverlayWndProc;
  drop_wc.hInstance = instance;
  drop_wc.lpszClassName = kDropOverlayClassName;
  if (::RegisterClassExW(&drop_wc) != 0 ||
      ::GetLastError() == ERROR_CLASS_ALREADY_EXISTS) {
    drop_overlay_class_registered_ = true;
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

  // Global foreground-change hook so companion toolbars update with zero delay
  // when switching between scrcpy, IDE, browser, or minimizing fScrcpy.
  foreground_hook_ = ::SetWinEventHook(
      EVENT_SYSTEM_FOREGROUND, EVENT_SYSTEM_FOREGROUND, nullptr,
      &ScrcpyOverlayManager::WinEventProc, 0, 0, WINEVENT_OUTOFCONTEXT);
}

ScrcpyOverlayManager::~ScrcpyOverlayManager() {
  if (foreground_hook_ != nullptr) {
    ::UnhookWinEvent(foreground_hook_);
    foreground_hook_ = nullptr;
  }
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
    bool auto_hide_top_edge = true;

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
    auto it_dock = args->find(flutter::EncodableValue("autoHideOnTopEdge"));
    if (it_dock != args->end()) {
      if (const auto* b = std::get_if<bool>(&it_dock->second)) {
        auto_hide_top_edge = *b;
      }
    }

    if (session_id.empty() || pid == 0) {
      result->Error("INVALID_ARGS", "sessionId and pid are required");
      return;
    }

    AttachSession(session_id, pid, always_on_top, is_dark, show_toolbar,
                  is_recording, is_screen_off, auto_hide_top_edge);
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
          COLORREF bg_color = *b ? RGB(18, 20, 23) : RGB(248, 250, 252);
          bool has_bg = false;
          auto it_bg = args->find(flutter::EncodableValue("bgColor"));
          if (it_bg != args->end()) {
            uint64_t argb = 0;
            if (const auto* v64 = std::get_if<int64_t>(&it_bg->second)) {
              argb = static_cast<uint64_t>(*v64);
              has_bg = true;
            } else if (const auto* v32 = std::get_if<int32_t>(&it_bg->second)) {
              argb = static_cast<uint64_t>(static_cast<uint32_t>(*v32));
              has_bg = true;
            }
            if (has_bg) {
              bg_color = RGB(static_cast<BYTE>((argb >> 16) & 0xFF),
                             static_cast<BYTE>((argb >> 8) & 0xFF),
                             static_cast<BYTE>(argb & 0xFF));
            }
          }
          SetTheme(*b, has_bg, bg_color);
        }
      }
    }
    result->Success();
    return;
  }

  if (method == "notifyFirstFrameReady") {
    bool is_dark = is_dark_;
    COLORREF bg_color =
        is_dark ? RGB(18, 20, 23) : RGB(248, 250, 252);
    bool has_bg = false;
    if (args != nullptr) {
      auto it_dark = args->find(flutter::EncodableValue("isDark"));
      if (it_dark != args->end()) {
        if (const auto* b = std::get_if<bool>(&it_dark->second)) {
          is_dark = *b;
          bg_color = is_dark ? RGB(18, 20, 23) : RGB(248, 250, 252);
        }
      }
      auto it_bg = args->find(flutter::EncodableValue("bgColor"));
      if (it_bg != args->end()) {
        uint64_t argb = 0;
        if (const auto* v64 = std::get_if<int64_t>(&it_bg->second)) {
          argb = static_cast<uint64_t>(*v64);
          has_bg = true;
        } else if (const auto* v32 = std::get_if<int32_t>(&it_bg->second)) {
          argb = static_cast<uint64_t>(static_cast<uint32_t>(*v32));
          has_bg = true;
        }
        if (has_bg) {
          bg_color = RGB(static_cast<BYTE>((argb >> 16) & 0xFF),
                         static_cast<BYTE>((argb >> 8) & 0xFF),
                         static_cast<BYTE>(argb & 0xFF));
        }
      }
    }
    SetTheme(is_dark, has_bg, bg_color);
    if (on_first_frame_ready_) {
      on_first_frame_ready_(is_dark, bg_color);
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
      std::string duration_text;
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
      auto it_dur = args->find(flutter::EncodableValue("duration"));
      if (it_dur != args->end()) {
        if (const auto* s = std::get_if<std::string>(&it_dur->second)) {
          duration_text = *s;
        }
      }
      if (!session_id.empty()) {
        SetRecordingState(session_id, is_recording, duration_text);
      }
    }
    result->Success();
    return;
  }

  if (method == "showSessionToast") {
    if (args != nullptr) {
      std::string session_id;
      std::string message;
      bool is_error = false;
      bool persistent = false;
      double progress = -1.0;
      auto it_id = args->find(flutter::EncodableValue("sessionId"));
      if (it_id != args->end()) {
        if (const auto* s = std::get_if<std::string>(&it_id->second)) {
          session_id = *s;
        }
      }
      auto it_msg = args->find(flutter::EncodableValue("message"));
      if (it_msg != args->end()) {
        if (const auto* s = std::get_if<std::string>(&it_msg->second)) {
          message = *s;
        }
      }
      auto it_err = args->find(flutter::EncodableValue("isError"));
      if (it_err != args->end()) {
        if (const auto* b = std::get_if<bool>(&it_err->second)) {
          is_error = *b;
        }
      }
      auto it_pers = args->find(flutter::EncodableValue("persistent"));
      if (it_pers != args->end()) {
        if (const auto* b = std::get_if<bool>(&it_pers->second)) {
          persistent = *b;
        }
      }
      auto it_prog = args->find(flutter::EncodableValue("progress"));
      if (it_prog != args->end()) {
        if (const auto* d = std::get_if<double>(&it_prog->second)) {
          progress = *d;
        } else if (const auto* iv = std::get_if<int32_t>(&it_prog->second)) {
          progress = static_cast<double>(*iv);
        }
      }
      if (!session_id.empty() && !message.empty()) {
        ShowSessionToast(session_id, message, is_error, persistent, progress);
      }
    }
    result->Success();
    return;
  }

  if (method == "focusSession") {
    bool focused = false;
    if (args != nullptr) {
      auto it_id = args->find(flutter::EncodableValue("sessionId"));
      if (it_id != args->end()) {
        if (const auto* s = std::get_if<std::string>(&it_id->second)) {
          if (!s->empty()) {
            focused = FocusSession(*s);
          }
        }
      }
    }
    result->Success(flutter::EncodableValue(focused));
    return;
  }

  if (method == "tileActiveWindows") {
    const int tiled = TileActiveWindows();
    result->Success(flutter::EncodableValue(tiled));
    return;
  }

  if (method == "setAutoHideTopEdge") {
    if (args != nullptr) {
      std::string session_id;
      bool enabled = true;
      auto it_id = args->find(flutter::EncodableValue("sessionId"));
      if (it_id != args->end()) {
        if (const auto* s = std::get_if<std::string>(&it_id->second)) {
          session_id = *s;
        }
      }
      auto it_en = args->find(flutter::EncodableValue("enabled"));
      if (it_en != args->end()) {
        if (const auto* b = std::get_if<bool>(&it_en->second)) {
          enabled = *b;
        }
      }
      if (!session_id.empty()) {
        SetAutoHideTopEdge(session_id, enabled);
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
    std::string adb_server_host;
    int adb_server_port = 0;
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
    read_str("adbServerHost", &adb_server_host);

    auto it_port = args->find(flutter::EncodableValue("adbServerPort"));
    if (it_port != args->end()) {
      if (const auto* p32 = std::get_if<int32_t>(&it_port->second)) {
        adb_server_port = *p32;
      } else if (const auto* p64 = std::get_if<int64_t>(&it_port->second)) {
        adb_server_port = static_cast<int>(*p64);
      }
    }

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
                               adb_path, adb_server_host, adb_server_port,
                               &pid, &err)) {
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
                                         bool is_screen_off,
                                         bool auto_hide_top_edge) {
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
  session->auto_hide_top_edge = auto_hide_top_edge;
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
  // Classic QQ-style top-edge auto-hide hover/leave monitor.
  ::SetTimer(hwnd, kDockPollTimerId, 80, nullptr);
  // External OLE drag-and-drop overlay probe for APK/file drops on scrcpy.
  ::SetTimer(hwnd, kDragPollTimerId, 40, nullptr);

  sessions_[session_id] = std::move(session);
}

void ScrcpyOverlayManager::DetachSession(const std::string& session_id) {
  sessions_.erase(session_id);
}

void ScrcpyOverlayManager::SetTheme(bool is_dark, bool has_bg_color,
                                    COLORREF bg_color) {
  const COLORREF effective_bg =
      has_bg_color ? bg_color
                   : (is_dark ? RGB(18, 20, 23) : RGB(248, 250, 252));
  const bool dark_changed = (is_dark_ != is_dark);
  const bool bg_changed =
      (!has_main_bg_color_ || main_bg_color_ != effective_bg);

  is_dark_ = is_dark;
  has_main_bg_color_ = true;
  main_bg_color_ = effective_bg;

  if ((dark_changed || bg_changed) && on_theme_changed_) {
    on_theme_changed_(is_dark_, effective_bg);
  }

  if (!dark_changed) return;
  for (const auto& kv : sessions_) {
    if (kv.second->toolbar_hwnd != nullptr) {
      ::InvalidateRect(kv.second->toolbar_hwnd, nullptr, FALSE);
    }
    if (kv.second->tip_visible && kv.second->tooltip_hwnd != nullptr) {
      ::InvalidateRect(kv.second->tooltip_hwnd, nullptr, FALSE);
    }
    if (kv.second->toast_visible && kv.second->toast_hwnd != nullptr) {
      ::InvalidateRect(kv.second->toast_hwnd, nullptr, FALSE);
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

void ScrcpyOverlayManager::SetRecordingState(
    const std::string& session_id, bool is_recording,
    const std::string& duration_text) {
  auto it = sessions_.find(session_id);
  if (it == sessions_.end()) return;
  auto* s = it->second.get();
  const bool state_changed = (s->is_recording != is_recording);
  const std::wstring wide_dur = is_recording ? Utf8ToWide(duration_text)
                                             : std::wstring();
  const bool dur_changed = (s->recording_duration != wide_dur);
  if (!state_changed && !dur_changed) return;

  s->is_recording = is_recording;
  s->recording_duration = wide_dur;
  if (state_changed) {
    s->UpdateRecordingPulseTimer();
    if (s->toolbar_hwnd != nullptr) {
      ::InvalidateRect(s->toolbar_hwnd, nullptr, FALSE);
    }
  }
  s->RebuildTooltips();
}

void ScrcpyOverlayManager::ShowSessionToast(const std::string& session_id,
                                            const std::string& message,
                                            bool is_error, bool persistent,
                                            double progress) {
  auto it = sessions_.find(session_id);
  if (it == sessions_.end()) return;
  it->second->ShowToast(message, is_error, persistent, progress);
}

bool ScrcpyOverlayManager::FocusSession(const std::string& session_id) {
  auto it = sessions_.find(session_id);
  if (it == sessions_.end()) return false;
  auto* s = it->second.get();
  if (!s->RebindScrcpyWindowIfNeeded() || s->scrcpy_hwnd == nullptr ||
      !::IsWindow(s->scrcpy_hwnd)) {
    return false;
  }

  // If docked/hidden at top screen edge, restore onto the monitor work area.
  if (s->dock_state != CompanionSession::TopDockState::kNormal) {
    if (s->toolbar_hwnd != nullptr) {
      ::KillTimer(s->toolbar_hwnd, kDockAnimTimerId);
    }
    s->anim_active = false;
    s->HidePeekIndicator();
    s->dock_state = CompanionSession::TopDockState::kNormal;
    s->hover_leave_tick = 0;
    s->ReleaseDockTopmostIfTemporary();

    RECT wr{};
    if (::GetWindowRect(s->scrcpy_hwnd, &wr)) {
      HMONITOR mon =
          ::MonitorFromWindow(s->scrcpy_hwnd, MONITOR_DEFAULTTONEAREST);
      MONITORINFO mi{};
      mi.cbSize = sizeof(mi);
      if (::GetMonitorInfoW(mon, &mi) && wr.top < mi.rcWork.top) {
        const int w = wr.right - wr.left;
        const int h = wr.bottom - wr.top;
        ::SetWindowPos(s->scrcpy_hwnd, nullptr, wr.left, mi.rcWork.top + 16, w,
                       h, SWP_NOZORDER | SWP_NOACTIVATE);
      }
    }
  }

  if (::IsIconic(s->scrcpy_hwnd)) {
    ::ShowWindow(s->scrcpy_hwnd, SW_RESTORE);
  } else {
    ::ShowWindow(s->scrcpy_hwnd, SW_SHOW);
  }

  ::BringWindowToTop(s->scrcpy_hwnd);
  if (!::SetForegroundWindow(s->scrcpy_hwnd)) {
    const LONG_PTR ex_style =
        ::GetWindowLongPtrW(s->scrcpy_hwnd, GWL_EXSTYLE);
    const bool was_topmost = (ex_style & WS_EX_TOPMOST) != 0;
    if (!was_topmost) {
      ::SetWindowPos(s->scrcpy_hwnd, HWND_TOPMOST, 0, 0, 0, 0,
                     SWP_NOMOVE | SWP_NOSIZE | SWP_SHOWWINDOW);
      ::SetWindowPos(s->scrcpy_hwnd, HWND_NOTOPMOST, 0, 0, 0, 0,
                     SWP_NOMOVE | SWP_NOSIZE | SWP_SHOWWINDOW);
    }
    ::SetForegroundWindow(s->scrcpy_hwnd);
  }

  SuppressHostImeForWindow(s->scrcpy_hwnd);
  s->SyncPositionAndVisibility();
  return true;
}

int ScrcpyOverlayManager::TileActiveWindows() {
  std::vector<CompanionSession*> active;
  for (const auto& kv : sessions_) {
    auto* s = kv.second.get();
    if (s->RebindScrcpyWindowIfNeeded() && ::IsWindowVisible(s->scrcpy_hwnd)) {
      active.push_back(s);
    }
  }
  if (active.empty()) return 0;

  std::sort(active.begin(), active.end(),
            [](const CompanionSession* a, const CompanionSession* b) {
              return a->session_id < b->session_id;
            });

  // Undock & un-minimize all participating sessions first.
  for (auto* s : active) {
    if (s->toolbar_hwnd != nullptr) {
      ::KillTimer(s->toolbar_hwnd, kDockAnimTimerId);
    }
    s->anim_active = false;
    s->HidePeekIndicator();
    s->dock_state = CompanionSession::TopDockState::kNormal;
    s->hover_leave_tick = 0;
    s->ReleaseDockTopmostIfTemporary();
    if (::IsIconic(s->scrcpy_hwnd)) {
      ::ShowWindow(s->scrcpy_hwnd, SW_RESTORE);
    }
  }

  HMONITOR monitor =
      ::MonitorFromWindow(active.front()->scrcpy_hwnd, MONITOR_DEFAULTTONEAREST);
  MONITORINFO mi{};
  mi.cbSize = sizeof(mi);
  if (!::GetMonitorInfoW(monitor, &mi)) return 0;
  const RECT& work = mi.rcWork;
  const int work_w = work.right - work.left;
  const int work_h = work.bottom - work.top;
  if (work_w <= 200 || work_h <= 200) return 0;

  const UINT ref_dpi = GetWindowDpiSafe(active.front()->scrcpy_hwnd);
  const int outer_pad = ScalePx(20, ref_dpi);
  const int slot_gap = ScalePx(14, ref_dpi);
  const int tb_gap = ScalePx(6, ref_dpi);

  struct TileSlot {
    CompanionSession* session;
    double aspect;
    int tb_reserve;
    int win_w;
    int win_h;
  };
  std::vector<TileSlot> slots;
  slots.reserve(active.size());

  for (auto* s : active) {
    RECT rc{};
    double aspect = 0.48;
    if (::GetWindowRect(s->scrcpy_hwnd, &rc)) {
      const int cw = rc.right - rc.left;
      const int ch = rc.bottom - rc.top;
      if (cw > 80 && ch > 80) {
        aspect = static_cast<double>(cw) / static_cast<double>(ch);
        if (aspect < 0.36) aspect = 0.36;
        if (aspect > 2.2) aspect = 2.2;
      }
    }
    const int reserve = s->show_toolbar ? (s->toolbar_width + tb_gap) : 0;
    slots.push_back(TileSlot{s, aspect, reserve, 0, 0});
  }

  int target_h = static_cast<int>(work_h * 0.82);
  if (target_h > work_h - outer_pad * 2) target_h = work_h - outer_pad * 2;
  if (target_h < 320) target_h = 320;

  int total_fixed = slot_gap * static_cast<int>(slots.size() - 1);
  double aspect_sum = 0.0;
  for (const auto& sl : slots) {
    total_fixed += sl.tb_reserve;
    aspect_sum += sl.aspect;
  }

  const int avail_w = work_w - outer_pad * 2 - total_fixed;
  if (avail_w > 120 && aspect_sum > 0.01) {
    const int max_h_for_width = static_cast<int>(avail_w / aspect_sum);
    if (max_h_for_width < target_h) {
      target_h = (std::max)(280, max_h_for_width);
    }
  }

  int total_row_w = slot_gap * static_cast<int>(slots.size() - 1);
  for (auto& sl : slots) {
    sl.win_h = target_h;
    sl.win_w = (std::max)(180, static_cast<int>(target_h * sl.aspect));
    total_row_w += sl.win_w + sl.tb_reserve;
  }

  int cur_x = work.left + (std::max)(outer_pad, (work_w - total_row_w) / 2);
  const int cur_y = work.top + (std::max)(outer_pad, (work_h - target_h) / 2);

  for (auto& sl : slots) {
    HWND z_after = sl.session->always_on_top ? HWND_TOPMOST : HWND_TOP;
    ::SetWindowPos(sl.session->scrcpy_hwnd, z_after, cur_x, cur_y, sl.win_w,
                   sl.win_h, SWP_NOACTIVATE | SWP_SHOWWINDOW);
    sl.session->SyncPositionAndVisibility();
    cur_x += sl.win_w + sl.tb_reserve + slot_gap;
  }

  return static_cast<int>(slots.size());
}

void ScrcpyOverlayManager::SetAutoHideTopEdge(const std::string& session_id,
                                              bool enabled) {
  auto it = sessions_.find(session_id);
  if (it == sessions_.end()) return;
  it->second->SetAutoHideEnabled(enabled);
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
    const std::string& adb_path, const std::string& adb_server_host,
    int adb_server_port, DWORD* out_pid, std::string* out_error) {
  if (record_processes_.find(record_id) != record_processes_.end()) {
    if (out_error != nullptr) *out_error = "Recording ID already active";
    return false;
  }

  const std::wstring wide_exe = Utf8ToWide(executable);
  const std::wstring wide_cwd = Utf8ToWide(working_dir);
  const std::wstring wide_adb = Utf8ToWide(adb_path);
  const std::wstring wide_adb_host = Utf8ToWide(adb_server_host);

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
  // IMPORTANT: Do NOT set CREATE_NEW_PROCESS_GROUP here!
  // On Windows, CREATE_NEW_PROCESS_GROUP implicitly disables CTRL_C_EVENT in
  // the child process, causing scrcpy to ignore graceful Ctrl+C shutdown and
  // leave MP4 files corrupted without a moov trailer. CREATE_NO_WINDOW alone
  // gives scrcpy its own hidden console with CTRL_C_EVENT enabled.
  DWORD creation_flags = CREATE_NO_WINDOW;
  if (!wide_adb.empty() || adb_server_port > 0 || !wide_adb_host.empty()) {
    env_block = BuildEnvironmentWithAdb(wide_adb, wide_adb_host, adb_server_port);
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
  const DWORD pid = proc->pid;

  // Run graceful Ctrl+C delivery on a background worker with retries so:
  // 1) UI thread never stalls on AttachConsole/Sleep;
  // 2) Stopping during the first 1-2s (while scrcpy is pushing server and
  //    hasn't registered SetConsoleCtrlHandler yet) retries until caught;
  // 3) scrcpy cleanly runs av_write_trailer() to finalize the MP4 moov atom.
  HANDLE dup = nullptr;
  if (proc->process_handle != nullptr &&
      ::DuplicateHandle(::GetCurrentProcess(), proc->process_handle,
                        ::GetCurrentProcess(), &dup,
                        PROCESS_TERMINATE | SYNCHRONIZE, FALSE, 0)) {
    std::thread([pid, dup]() {
      bool exited = (::WaitForSingleObject(dup, 0) == WAIT_OBJECT_0);
      for (int attempt = 0; attempt < 8 && !exited; ++attempt) {
        SendCtrlCToPid(pid);
        if (::WaitForSingleObject(dup, 350) == WAIT_OBJECT_0) {
          exited = true;
          break;
        }
      }
      if (!exited && ::WaitForSingleObject(dup, 2500) == WAIT_TIMEOUT) {
        ::TerminateProcess(dup, 1);
      }
      ::CloseHandle(dup);
    }).detach();
    return true;
  }

  if (!SendCtrlCToPid(pid) && proc->process_handle != nullptr) {
    ::TerminateProcess(proc->process_handle, 1);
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

void ScrcpyOverlayManager::NotifyFilesDropped(
    const std::string& session_id, const std::vector<std::string>& paths) {
  if (!channel_ || paths.empty()) return;
  flutter::EncodableList list;
  list.reserve(paths.size());
  for (const auto& p : paths) {
    list.emplace_back(p);
  }
  flutter::EncodableMap payload;
  payload[flutter::EncodableValue("sessionId")] =
      flutter::EncodableValue(session_id);
  payload[flutter::EncodableValue("paths")] =
      flutter::EncodableValue(std::move(list));
  channel_->InvokeMethod(
      "onSessionFilesDropped",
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
  ::BringWindowToTop(main_window_);
  if (!::SetForegroundWindow(main_window_)) {
    // Fallback when Windows foreground lock resists normal activation:
    // briefly pulse topmost without changing size or position.
    const LONG_PTR ex_style = ::GetWindowLongPtrW(main_window_, GWL_EXSTYLE);
    const bool was_topmost = (ex_style & WS_EX_TOPMOST) != 0;
    if (!was_topmost) {
      ::SetWindowPos(main_window_, HWND_TOPMOST, 0, 0, 0, 0,
                     SWP_NOMOVE | SWP_NOSIZE | SWP_SHOWWINDOW);
      ::SetWindowPos(main_window_, HWND_NOTOPMOST, 0, 0, 0, 0,
                     SWP_NOMOVE | SWP_NOSIZE | SWP_SHOWWINDOW);
    }
    ::SetForegroundWindow(main_window_);
  }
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

  if (single_instance_activate_msg_ != 0 &&
      message == single_instance_activate_msg_) {
    RestoreFromTray();
    return true;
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
  if (mgr == nullptr) return;

  if (event == EVENT_SYSTEM_FOREGROUND) {
    for (const auto& kv : mgr->sessions_) {
      auto* s = kv.second.get();
      if (hwnd != nullptr && s->scrcpy_hwnd == hwnd) {
        SuppressHostImeForWindow(hwnd);
      }
      s->SyncPositionAndVisibility();
    }
    return;
  }

  if (id_object != OBJID_WINDOW || hwnd == nullptr) return;

  for (const auto& kv : mgr->sessions_) {
    auto* s = kv.second.get();
    if (s->scrcpy_hwnd != hwnd) continue;

    if (event == EVENT_OBJECT_DESTROY) {
      s->scrcpy_hwnd = nullptr;
      s->HidePeekIndicator();
      s->HideCustomTooltip();
      s->HideToast();
      s->HideDropOverlay(/*reset_suppression=*/true);
      if (s->toolbar_hwnd != nullptr) {
        ::ShowWindow(s->toolbar_hwnd, SW_HIDE);
      }
    } else if (event == EVENT_OBJECT_LOCATIONCHANGE ||
               event == EVENT_OBJECT_SHOW ||
               event == EVENT_OBJECT_HIDE ||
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
            if (::GetForegroundWindow() == found) {
              SuppressHostImeForWindow(found);
            }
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
      if (wparam == kDockPollTimerId) {
        s->TickTopDock();
        return 0;
      }
      if (wparam == kDockAnimTimerId) {
        s->StepDockSlide();
        return 0;
      }
      if (wparam == kTipTimerId) {
        ::KillTimer(hwnd, kTipTimerId);
        if (s->hovered_index >= 0) {
          s->ShowCustomTooltipForIndex(s->hovered_index);
        }
        return 0;
      }
      if (wparam == kToastTimerId) {
        s->HideToast();
        return 0;
      }
      if (wparam == kDragPollTimerId) {
        s->TickDragOverlay();
        return 0;
      }
      if (wparam == kToastAnimTimerId) {
        if (s->toast_visible && s->toast_persistent && s->toast_progress < 0.0 &&
            s->toast_hwnd != nullptr && ::IsWindow(s->toast_hwnd)) {
          s->toast_anim_step++;
          ::InvalidateRect(s->toast_hwnd, nullptr, FALSE);
        } else {
          ::KillTimer(hwnd, kToastAnimTimerId);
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
        if (hit < 0) {
          s->HideCustomTooltip();
        } else if (s->tip_visible) {
          // Already showing a tooltip: switch immediately with zero delay.
          s->ShowCustomTooltipForIndex(hit);
        } else {
          ::SetTimer(hwnd, kTipTimerId, 180, nullptr);
        }
      }
      return 0;
    }

    case WM_MOUSELEAVE:
      s->tracking_mouse = false;
      s->HideCustomTooltip();
      if (s->hovered_index != -1 || s->pressed_index != -1) {
        s->hovered_index = -1;
        s->pressed_index = -1;
        ::InvalidateRect(hwnd, nullptr, FALSE);
      }
      return 0;

    case WM_LBUTTONDOWN: {
      s->HideCustomTooltip();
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

LRESULT CALLBACK ScrcpyOverlayManager::TooltipWndProc(HWND hwnd, UINT message,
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
    case WM_ERASEBKGND:
      return 1;
    case WM_PAINT: {
      PAINTSTRUCT ps{};
      HDC hdc = ::BeginPaint(hwnd, &ps);
      s->PaintTooltip(hdc);
      ::EndPaint(hwnd, &ps);
      return 0;
    }
    default:
      break;
  }
  return ::DefWindowProcW(hwnd, message, wparam, lparam);
}

LRESULT CALLBACK ScrcpyOverlayManager::ToastWndProc(HWND hwnd, UINT message,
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
    case WM_ERASEBKGND:
      return 1;
    case WM_PAINT: {
      PAINTSTRUCT ps{};
      HDC hdc = ::BeginPaint(hwnd, &ps);
      s->PaintToast(hdc);
      ::EndPaint(hwnd, &ps);
      return 0;
    }
    default:
      break;
  }
  return ::DefWindowProcW(hwnd, message, wparam, lparam);
}

LRESULT CALLBACK ScrcpyOverlayManager::DropOverlayWndProc(HWND hwnd,
                                                          UINT message,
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
    case WM_ERASEBKGND:
      return 1;
    case WM_PAINT: {
      PAINTSTRUCT ps{};
      HDC hdc = ::BeginPaint(hwnd, &ps);
      s->PaintDropOverlay(hdc);
      ::EndPaint(hwnd, &ps);
      return 0;
    }
    default:
      break;
  }
  return ::DefWindowProcW(hwnd, message, wparam, lparam);
}
