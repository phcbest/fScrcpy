#ifndef RUNNER_SINGLE_INSTANCE_H_
#define RUNNER_SINGLE_INSTANCE_H_

#include <windows.h>

namespace fscrcpy {

#ifdef NDEBUG
constexpr const wchar_t* kSingleInstanceMutexName =
    L"Local\\fScrcpy_SingleInstance_Mutex_v1";
constexpr const wchar_t* kSingleInstanceWindowProp =
    L"fScrcpy_MainWindow_v1";
constexpr const wchar_t* kSingleInstanceActivateMsgName =
    L"fScrcpy_SingleInstance_Activate_v1";
#else
constexpr const wchar_t* kSingleInstanceMutexName =
    L"Local\\fScrcpy_SingleInstance_Mutex_Debug_v1";
constexpr const wchar_t* kSingleInstanceWindowProp =
    L"fScrcpy_MainWindow_Debug_v1";
constexpr const wchar_t* kSingleInstanceActivateMsgName =
    L"fScrcpy_SingleInstance_Activate_Debug_v1";
#endif

// RAII wrapper for the single-instance named mutex.
class SingleInstanceGuard {
 public:
  SingleInstanceGuard() {
    mutex_ = ::CreateMutexW(nullptr, TRUE, kSingleInstanceMutexName);
    if (mutex_ != nullptr && ::GetLastError() == ERROR_ALREADY_EXISTS) {
      already_running_ = true;
    }
  }

  ~SingleInstanceGuard() {
    if (mutex_ != nullptr) {
      if (!already_running_) {
        ::ReleaseMutex(mutex_);
      }
      ::CloseHandle(mutex_);
      mutex_ = nullptr;
    }
  }

  SingleInstanceGuard(const SingleInstanceGuard&) = delete;
  SingleInstanceGuard& operator=(const SingleInstanceGuard&) = delete;

  bool IsAlreadyRunning() const { return already_running_; }

 private:
  HANDLE mutex_ = nullptr;
  bool already_running_ = false;
};

inline BOOL CALLBACK EnumExistingMainWindowProc(HWND hwnd, LPARAM lparam) {
  if (::GetPropW(hwnd, kSingleInstanceWindowProp) != nullptr) {
    *reinterpret_cast<HWND*>(lparam) = hwnd;
    return FALSE;
  }
  return TRUE;
}

inline HWND FindExistingMainWindow() {
  HWND found = nullptr;
  ::EnumWindows(EnumExistingMainWindowProc, reinterpret_cast<LPARAM>(&found));
  return found;
}

inline void ActivateExistingInstance() {
  HWND existing = nullptr;
  // Retry briefly in case the primary instance just acquired the mutex and is
  // still creating its top-level Win32 window.
  for (int attempt = 0; attempt < 20; ++attempt) {
    existing = FindExistingMainWindow();
    if (existing != nullptr) {
      break;
    }
    ::Sleep(40);
  }
  if (existing == nullptr) {
    return;
  }

  DWORD target_pid = 0;
  ::GetWindowThreadProcessId(existing, &target_pid);
  if (target_pid != 0) {
    ::AllowSetForegroundWindow(target_pid);
  }

  const UINT activate_msg =
      ::RegisterWindowMessageW(kSingleInstanceActivateMsgName);
  if (activate_msg != 0) {
    ::PostMessageW(existing, activate_msg, 0, 0);
  }
}

}  // namespace fscrcpy

#endif  // RUNNER_SINGLE_INSTANCE_H_
