#include "file_drop_target.h"

#include <flutter/standard_method_codec.h>
#include <flutter_windows.h>
#include <shellapi.h>

#include <cmath>
#include <utility>

namespace {

constexpr const char kFileDropChannelName[] = "fscrcpy/file_drop";
constexpr double kMoveEmitThresholdPx = 2.0;

}  // namespace

FileDropTarget::FileDropTarget(HWND hwnd, flutter::BinaryMessenger* messenger)
    : hwnd_(hwnd) {
  if (messenger != nullptr) {
    channel_ = std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
        messenger, kFileDropChannelName,
        &flutter::StandardMethodCodec::GetInstance());
  }
}

void FileDropTarget::Detach() {
  has_valid_drop_ = false;
  hwnd_ = nullptr;
  channel_.reset();
}

HRESULT STDMETHODCALLTYPE FileDropTarget::QueryInterface(REFIID riid,
                                                         void** ppv_object) {
  if (ppv_object == nullptr) {
    return E_POINTER;
  }
  if (::IsEqualIID(riid, IID_IUnknown) || ::IsEqualIID(riid, IID_IDropTarget)) {
    *ppv_object = static_cast<IDropTarget*>(this);
    AddRef();
    return S_OK;
  }
  *ppv_object = nullptr;
  return E_NOINTERFACE;
}

ULONG STDMETHODCALLTYPE FileDropTarget::AddRef() {
  return ++ref_count_;
}

ULONG STDMETHODCALLTYPE FileDropTarget::Release() {
  const ULONG remaining = --ref_count_;
  if (remaining == 0) {
    delete this;
  }
  return remaining;
}

HRESULT STDMETHODCALLTYPE FileDropTarget::DragEnter(IDataObject* data_obj,
                                                    DWORD /*key_state*/,
                                                    POINTL pt,
                                                    DWORD* effect) {
  if (effect == nullptr) {
    return E_INVALIDARG;
  }
  std::vector<std::string> paths;
  if (!hwnd_ || !channel_ || data_obj == nullptr ||
      !ExtractDropPaths(data_obj, &paths) || paths.empty()) {
    has_valid_drop_ = false;
    *effect = DROPEFFECT_NONE;
    return S_OK;
  }

  has_valid_drop_ = true;
  double x = 0.0;
  double y = 0.0;
  ScreenToLogicalClient(pt, &x, &y);
  last_x_ = x;
  last_y_ = y;

  SendEvent("onDragEntered", &paths, /*include_position=*/true, x, y);
  *effect = DROPEFFECT_COPY;
  return S_OK;
}

HRESULT STDMETHODCALLTYPE FileDropTarget::DragOver(DWORD /*key_state*/,
                                                   POINTL pt,
                                                   DWORD* effect) {
  if (effect == nullptr) {
    return E_INVALIDARG;
  }
  if (!has_valid_drop_ || !hwnd_ || !channel_) {
    *effect = DROPEFFECT_NONE;
    return S_OK;
  }

  double x = 0.0;
  double y = 0.0;
  ScreenToLogicalClient(pt, &x, &y);
  if (std::fabs(x - last_x_) >= kMoveEmitThresholdPx ||
      std::fabs(y - last_y_) >= kMoveEmitThresholdPx) {
    last_x_ = x;
    last_y_ = y;
    SendEvent("onDragUpdated", nullptr, /*include_position=*/true, x, y);
  }

  *effect = DROPEFFECT_COPY;
  return S_OK;
}

HRESULT STDMETHODCALLTYPE FileDropTarget::DragLeave() {
  if (has_valid_drop_) {
    has_valid_drop_ = false;
    SendEvent("onDragExited", nullptr, /*include_position=*/false, 0.0, 0.0);
  }
  return S_OK;
}

HRESULT STDMETHODCALLTYPE FileDropTarget::Drop(IDataObject* data_obj,
                                               DWORD /*key_state*/,
                                               POINTL pt,
                                               DWORD* effect) {
  if (effect == nullptr) {
    return E_INVALIDARG;
  }
  const bool was_valid = has_valid_drop_;
  has_valid_drop_ = false;

  std::vector<std::string> paths;
  if (!hwnd_ || !channel_ || data_obj == nullptr ||
      !ExtractDropPaths(data_obj, &paths) || paths.empty()) {
    if (was_valid) {
      SendEvent("onDragExited", nullptr, /*include_position=*/false, 0.0, 0.0);
    }
    *effect = DROPEFFECT_NONE;
    return S_OK;
  }

  double x = 0.0;
  double y = 0.0;
  ScreenToLogicalClient(pt, &x, &y);
  SendEvent("onDragDropped", &paths, /*include_position=*/true, x, y);
  *effect = DROPEFFECT_COPY;
  return S_OK;
}

bool FileDropTarget::ExtractDropPaths(IDataObject* data_obj,
                                      std::vector<std::string>* out_paths) {
  if (data_obj == nullptr || out_paths == nullptr) {
    return false;
  }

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
        const UINT length = ::DragQueryFileW(hdrop, i, nullptr, 0);
        if (length == 0) {
          continue;
        }
        std::wstring buffer(static_cast<size_t>(length) + 1, L'\0');
        const UINT copied =
            ::DragQueryFileW(hdrop, i, buffer.data(), length + 1);
        if (copied > 0) {
          buffer.resize(copied);
          std::string utf8 = WideToUtf8(buffer);
          if (!utf8.empty()) {
            out_paths->push_back(std::move(utf8));
          }
        }
      }
      ::GlobalUnlock(medium.hGlobal);
      ok = true;
    }
  }

  ::ReleaseStgMedium(&medium);
  return ok;
}

std::string FileDropTarget::WideToUtf8(const std::wstring& wide) {
  if (wide.empty()) {
    return {};
  }
  const int required = ::WideCharToMultiByte(
      CP_UTF8, 0, wide.data(), static_cast<int>(wide.size()), nullptr, 0,
      nullptr, nullptr);
  if (required <= 0) {
    return {};
  }
  std::string utf8(static_cast<size_t>(required), '\0');
  ::WideCharToMultiByte(CP_UTF8, 0, wide.data(), static_cast<int>(wide.size()),
                        utf8.data(), required, nullptr, nullptr);
  return utf8;
}

void FileDropTarget::ScreenToLogicalClient(POINTL pt,
                                           double* out_x,
                                           double* out_y) const {
  POINT client_pt = {pt.x, pt.y};
  double scale = 1.0;
  if (hwnd_ != nullptr) {
    ::ScreenToClient(hwnd_, &client_pt);
    const UINT dpi = FlutterDesktopGetDpiForHWND(hwnd_);
    if (dpi > 0) {
      scale = static_cast<double>(dpi) / 96.0;
    }
  }
  *out_x = static_cast<double>(client_pt.x) / scale;
  *out_y = static_cast<double>(client_pt.y) / scale;
}

void FileDropTarget::SendEvent(const char* method,
                               const std::vector<std::string>* paths,
                               bool include_position,
                               double x,
                               double y) {
  if (!channel_) {
    return;
  }
  flutter::EncodableMap payload;
  if (paths != nullptr) {
    flutter::EncodableList list;
    list.reserve(paths->size());
    for (const auto& path : *paths) {
      list.emplace_back(path);
    }
    payload[flutter::EncodableValue("paths")] =
        flutter::EncodableValue(std::move(list));
  }
  if (include_position) {
    payload[flutter::EncodableValue("x")] = flutter::EncodableValue(x);
    payload[flutter::EncodableValue("y")] = flutter::EncodableValue(y);
  }
  channel_->InvokeMethod(
      method, std::make_unique<flutter::EncodableValue>(std::move(payload)));
}
