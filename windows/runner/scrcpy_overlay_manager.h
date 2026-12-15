#ifndef RUNNER_SCRCPY_OVERLAY_MANAGER_H_
#define RUNNER_SCRCPY_OVERLAY_MANAGER_H_

#include <flutter/binary_messenger.h>
#include <flutter/encodable_value.h>
#include <flutter/method_channel.h>
#include <windows.h>

#include <functional>
#include <memory>
#include <mutex>
#include <string>
#include <unordered_map>
#include <vector>

// Manages per-session Win32 companion floating toolbars and custom app icons
// for external scrcpy windows via Flutter MethodChannel.
class ScrcpyOverlayManager {
 public:
  using MainWindowThemeCallback =
      std::function<void(bool is_dark, COLORREF bg_color)>;

  ScrcpyOverlayManager(HWND main_window, flutter::BinaryMessenger* messenger,
                       MainWindowThemeCallback on_theme_changed = nullptr,
                       MainWindowThemeCallback on_first_frame_ready = nullptr);
  ~ScrcpyOverlayManager();

  ScrcpyOverlayManager(const ScrcpyOverlayManager&) = delete;
  ScrcpyOverlayManager& operator=(const ScrcpyOverlayManager&) = delete;

  void DetachAll();
  bool HandleMainWindowMessage(HWND hwnd, UINT message, WPARAM wparam,
                               LPARAM lparam);

 private:
  struct CompanionSession;
  struct ManagedRecordProcess;
  struct RecordExitPayload {
    std::string record_id;
    DWORD exit_code = 0;
    bool stop_requested = false;
    std::string output_tail;
  };

  void HandleMethodCall(
      const flutter::MethodCall<flutter::EncodableValue>& call,
      std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result);

  void AttachSession(const std::string& session_id, DWORD pid,
                     bool always_on_top, bool is_dark, bool show_toolbar,
                     bool is_recording, bool is_screen_off,
                     bool auto_hide_top_edge);
  void DetachSession(const std::string& session_id);
  void SetTheme(bool is_dark, bool has_bg_color, COLORREF bg_color);
  void SetLocale(bool is_english);
  void SetRecordingState(const std::string& session_id, bool is_recording,
                         const std::string& duration_text);
  void ShowSessionToast(const std::string& session_id,
                        const std::string& message, bool is_error,
                        bool persistent = false, double progress = -1.0);
  bool FocusSession(const std::string& session_id);
  int TileActiveWindows();
  void SetAutoHideTopEdge(const std::string& session_id, bool enabled);
  void ToggleScreenOff(const std::string& session_id);
  void TriggerScreenshotFeedback(const std::string& session_id,
                                 const std::string& phase);

  bool CopyImageToClipboard(const std::string& utf8_path);
  bool StartRecordingProcess(const std::string& record_id,
                             const std::string& executable,
                             const std::vector<std::string>& args,
                             const std::string& working_dir,
                             const std::string& adb_path,
                             const std::string& adb_server_host,
                             int adb_server_port,
                             DWORD* out_pid,
                             std::string* out_error);
  bool StopRecordingProcess(const std::string& record_id);
  void StopAllRecordingProcessesSync();
  void DrainPendingRecordExits();

  void NotifyAction(const std::string& session_id, const std::string& action);
  void NotifyFilesDropped(const std::string& session_id,
                          const std::vector<std::string>& paths);
  void NotifyTrayExitRequested();
  void FocusMainWindow();
  void MinimizeToTray();
  void RestoreFromTray();
  void AddTrayIcon();
  void RemoveTrayIcon();
  void ShowTrayContextMenu();
  void ForceExitApp();

  static void CALLBACK WinEventProc(HWINEVENTHOOK hook, DWORD event, HWND hwnd,
                                    LONG id_object, LONG id_child,
                                    DWORD event_thread, DWORD event_time);
  static LRESULT CALLBACK ToolbarWndProc(HWND hwnd, UINT message, WPARAM wparam,
                                         LPARAM lparam);
  static LRESULT CALLBACK TooltipWndProc(HWND hwnd, UINT message, WPARAM wparam,
                                         LPARAM lparam);
  static LRESULT CALLBACK ToastWndProc(HWND hwnd, UINT message, WPARAM wparam,
                                       LPARAM lparam);
  static LRESULT CALLBACK DropOverlayWndProc(HWND hwnd, UINT message,
                                             WPARAM wparam, LPARAM lparam);

  static ScrcpyOverlayManager* active_instance_;

  HWND main_window_ = nullptr;
  HWINEVENTHOOK foreground_hook_ = nullptr;
  HICON app_icon_big_ = nullptr;
  HICON app_icon_small_ = nullptr;
  bool is_dark_ = false;
  bool has_main_bg_color_ = false;
  COLORREF main_bg_color_ = RGB(248, 250, 252);
  bool is_english_ = false;
  MainWindowThemeCallback on_theme_changed_;
  MainWindowThemeCallback on_first_frame_ready_;
  bool class_registered_ = false;
  bool flash_class_registered_ = false;
  bool peek_class_registered_ = false;
  bool tip_class_registered_ = false;
  bool toast_class_registered_ = false;
  bool drop_overlay_class_registered_ = false;
  bool tray_icon_added_ = false;
  bool hidden_in_tray_ = false;
  UINT taskbar_created_msg_ = 0;
  UINT single_instance_activate_msg_ = 0;

  std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>> channel_;
  std::unordered_map<std::string, std::unique_ptr<CompanionSession>> sessions_;
  std::unordered_map<std::string, std::unique_ptr<ManagedRecordProcess>>
      record_processes_;
  std::mutex record_exit_mutex_;
  std::vector<RecordExitPayload> pending_record_exits_;
};

#endif  // RUNNER_SCRCPY_OVERLAY_MANAGER_H_
