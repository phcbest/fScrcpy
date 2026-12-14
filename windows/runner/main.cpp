#include <flutter/dart_project.h>
#include <flutter/flutter_view_controller.h>
#include <ole2.h>
#include <windows.h>

#include "flutter_window.h"
#include "single_instance.h"
#include "utils.h"

int APIENTRY wWinMain(_In_ HINSTANCE instance, _In_opt_ HINSTANCE prev,
                      _In_ wchar_t *command_line, _In_ int show_command) {
  // Enforce single desktop instance per build flavor (Release / Debug).
  // When another instance is already running (including hidden in system tray),
  // hand over foreground focus permission, signal it to restore, and exit.
  fscrcpy::SingleInstanceGuard single_instance_guard;
  if (single_instance_guard.IsAlreadyRunning()) {
    fscrcpy::ActivateExistingInstance();
    return EXIT_SUCCESS;
  }

  // Attach to console when present (e.g., 'flutter run') or create a
  // new console when running with a debugger.
  if (!::AttachConsole(ATTACH_PARENT_PROCESS) && ::IsDebuggerPresent()) {
    CreateAndAttachConsole();
  }

  // Initialize OLE (which also initializes STA COM) so plugins and native
  // IDropTarget file drag-and-drop work reliably.
  const HRESULT ole_hr = ::OleInitialize(nullptr);

  flutter::DartProject project(L"data");

  std::vector<std::string> command_line_arguments =
      GetCommandLineArguments();

  project.set_dart_entrypoint_arguments(std::move(command_line_arguments));

  FlutterWindow window(project);
  Win32Window::Size size(1180, 760);
  if (!window.CreateCentered(L"fScrcpy", size)) {
    return EXIT_FAILURE;
  }
  window.SetQuitOnClose(true);

  ::MSG msg;
  while (::GetMessage(&msg, nullptr, 0, 0)) {
    ::TranslateMessage(&msg);
    ::DispatchMessage(&msg);
  }

  if (SUCCEEDED(ole_hr)) {
    ::OleUninitialize();
  }
  return EXIT_SUCCESS;
}
