#ifndef RUNNER_SCRCPY_OVERLAY_MANAGER_H_
#define RUNNER_SCRCPY_OVERLAY_MANAGER_H_

#include <flutter/binary_messenger.h>
#include <flutter/encodable_value.h>
#include <flutter/method_channel.h>
#include <windows.h>

#include <memory>
#include <mutex>
#include <string>
#include <unordered_map>
#include <vector>

// Manages per-session Win32 companion floating toolbars and custom app icons
// for external scrcpy windows via Flutter MethodChannel.
class ScrcpyOverlayManager {
 public:
  ScrcpyOverlayManager(HWND main_window, flutter::BinaryMessenger* messenger);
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
  void SetTheme(bool is_dark);
  void SetLocale(bool is_english);
  void SetRecordingState(const std::string& session_id, bool is_recording);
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
                             DWORD* out_pid,
                             std::string* out_error);
  bool StopRecordingProcess(const std::string& record_id);
  void StopAllRecordingProcessesSync();
  void DrainPendingRecordExits();

  void NotifyAction(const std::string& session_id, const std::string& action);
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

  static ScrcpyOverlayManager* active_instance_;

  HWND main_window_ = nullptr;
  HWINEVENTHOOK foreground_hook_ = nullptr;
  HICON app_icon_big_ = nullptr;
  HICON app_icon_small_ = nullptr;
  bool is_dark_ = false;
  bool is_english_ = false;
  bool class_registered_ = false;
  bool flash_class_registered_ = false;
  bool peek_class_registered_ = false;
  bool tip_class_registered_ = false;
  bool tray_icon_added_ = false;
  bool hidden_in_tray_ = false;
  UINT taskbar_created_msg_ = 0;

  std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>> channel_;
  std::unordered_map<std::string, std::unique_ptr<CompanionSession>> sessions_;
  std::unordered_map<std::string, std::unique_ptr<ManagedRecordProcess>>
      record_processes_;
  std::mutex record_exit_mutex_;
  std::vector<RecordExitPayload> pending_record_exits_;
};

#endif  // RUNNER_SCRCPY_OVERLAY_MANAGER_H_
