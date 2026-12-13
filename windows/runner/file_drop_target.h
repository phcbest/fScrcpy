#ifndef RUNNER_FILE_DROP_TARGET_H_
#define RUNNER_FILE_DROP_TARGET_H_

#include <flutter/binary_messenger.h>
#include <flutter/encodable_value.h>
#include <flutter/method_channel.h>
#include <windows.h>
#include <ole2.h>

#include <atomic>
#include <memory>
#include <string>
#include <vector>

// Win32 OLE IDropTarget implementation that bridges OS file drag-and-drop
// events on the Flutter view HWND to Dart over the `fscrcpy/file_drop`
// MethodChannel.
class FileDropTarget final : public IDropTarget {
 public:
  FileDropTarget(HWND hwnd, flutter::BinaryMessenger* messenger);

  // Detaches from the Flutter window and channel before teardown so no late
  // OLE callback can touch a destroyed BinaryMessenger.
  void Detach();

  // IUnknown:
  HRESULT STDMETHODCALLTYPE QueryInterface(REFIID riid,
                                           void** ppv_object) override;
  ULONG STDMETHODCALLTYPE AddRef() override;
  ULONG STDMETHODCALLTYPE Release() override;

  // IDropTarget:
  HRESULT STDMETHODCALLTYPE DragEnter(IDataObject* data_obj,
                                      DWORD key_state,
                                      POINTL pt,
                                      DWORD* effect) override;
  HRESULT STDMETHODCALLTYPE DragOver(DWORD key_state,
                                     POINTL pt,
                                     DWORD* effect) override;
  HRESULT STDMETHODCALLTYPE DragLeave() override;
  HRESULT STDMETHODCALLTYPE Drop(IDataObject* data_obj,
                                 DWORD key_state,
                                 POINTL pt,
                                 DWORD* effect) override;

 private:
  ~FileDropTarget() = default;

  static bool ExtractDropPaths(IDataObject* data_obj,
                               std::vector<std::string>* out_paths);
  static std::string WideToUtf8(const std::wstring& wide);

  void ScreenToLogicalClient(POINTL pt, double* out_x, double* out_y) const;
  void SendEvent(const char* method,
                 const std::vector<std::string>* paths,
                 bool include_position,
                 double x,
                 double y);

  std::atomic<ULONG> ref_count_{1};
  HWND hwnd_ = nullptr;
  std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>> channel_;
  bool has_valid_drop_ = false;
  double last_x_ = -1.0;
  double last_y_ = -1.0;
};

#endif  // RUNNER_FILE_DROP_TARGET_H_
