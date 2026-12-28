#include "flutter_window.h"

#include <optional>
#include <flutter/method_channel.h>
#include <flutter/standard_method_codec.h>
#include <wtsapi32.h>

namespace {
using Channel = flutter::MethodChannel<flutter::EncodableValue>;
DWORD copied_sequence = 0;

void ClearOwnedText(HWND owner) {
  if (!copied_sequence || !OpenClipboard(owner)) return;
  if (GetClipboardSequenceNumber() == copied_sequence) EmptyClipboard();
  copied_sequence = 0;
  CloseClipboard();
}

bool CopyPrivateText(HWND owner, const std::string& text) {
  const UINT exclude = RegisterClipboardFormatW(
      L"ExcludeClipboardContentFromMonitorProcessing");
  if (!exclude || text.empty() || text.size() > INT_MAX) return false;
  const int length = static_cast<int>(text.size());
  const int count = MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS,
                                         text.data(), length, nullptr, 0);
  if (!count) return false;
  HGLOBAL buffer = GlobalAlloc(GHND, (static_cast<SIZE_T>(count) + 1) * sizeof(WCHAR));
  if (!buffer) return false;
  auto* dest = static_cast<WCHAR*>(GlobalLock(buffer));
  if (!dest) {
    GlobalFree(buffer);
    return false;
  }
  const int written = MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS,
                                          text.data(), length, dest, count);
  GlobalUnlock(buffer);
  bool ok = false;
  if (written == count && OpenClipboard(owner)) {
    HGLOBAL marker = GlobalAlloc(GHND, sizeof(DWORD));
    if (marker && EmptyClipboard() && SetClipboardData(exclude, marker)) {
      ok = SetClipboardData(CF_UNICODETEXT, buffer) != nullptr;
      if (ok) copied_sequence = GetClipboardSequenceNumber();
    } else if (marker) {
      GlobalFree(marker);
    }
    CloseClipboard();
  }
  if (!ok) GlobalFree(buffer);
  return ok;
}
}  // namespace

#include "flutter/generated_plugin_registrant.h"

FlutterWindow::FlutterWindow(const flutter::DartProject& project)
    : project_(project) {}

FlutterWindow::~FlutterWindow() {}

bool FlutterWindow::OnCreate() {
  if (!Win32Window::OnCreate()) {
    return false;
  }

  // Best effort on supported Windows versions. This is not a DRM boundary.
  ::SetWindowDisplayAffinity(GetHandle(), 0x00000011);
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
  WTSRegisterSessionNotification(GetHandle(), NOTIFY_FOR_THIS_SESSION);
  Channel channel(flutter_controller_->engine()->messenger(), "aegis/device",
                  &flutter::StandardMethodCodec::GetInstance());
  channel.SetMethodCallHandler([this](const auto& call, auto reply) {
    if (call.method_name() == "copy") {
      const auto* text = std::get_if<std::string>(call.arguments());
      if (text && CopyPrivateText(GetHandle(), *text)) {
        reply->Success();
      } else {
        reply->Error("clipboard", "Clipboard unavailable");
      }
    } else if (call.method_name() == "clear") {
      ClearOwnedText(GetHandle());
      reply->Success();
    } else {
      reply->NotImplemented();
    }
  });
  SetChildContent(flutter_controller_->view()->GetNativeWindow());

  flutter_controller_->engine()->SetNextFrameCallback([&]() {
    this->Show();
  });

  // Flutter can complete the first frame before the "show window" callback is
  // registered. The following call ensures a frame is pending to ensure the
  // window is shown. It is a no-op if the first frame hasn't completed yet.
  flutter_controller_->ForceRedraw();

  return true;
}

void FlutterWindow::OnDestroy() {
  WTSUnRegisterSessionNotification(GetHandle());
  ClearOwnedText(GetHandle());
  if (flutter_controller_) {
    flutter_controller_ = nullptr;
  }

  Win32Window::OnDestroy();
}

LRESULT
FlutterWindow::MessageHandler(HWND hwnd, UINT const message,
                              WPARAM const wparam,
                              LPARAM const lparam) noexcept {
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
    case WM_WTSSESSION_CHANGE:
      if (wparam == WTS_SESSION_LOCK || wparam == WTS_REMOTE_DISCONNECT ||
          wparam == WTS_CONSOLE_DISCONNECT) {
        ClearOwnedText(hwnd);
        ShowWindow(hwnd, SW_MINIMIZE);
      }
      break;
    case WM_GETMINMAXINFO: {
      auto* info = reinterpret_cast<MINMAXINFO*>(lparam);
      info->ptMinTrackSize.x = 480;
      info->ptMinTrackSize.y = 420;
      return 0;
    }
    case WM_FONTCHANGE:
      flutter_controller_->engine()->ReloadSystemFonts();
      break;
  }

  return Win32Window::MessageHandler(hwnd, message, wparam, lparam);
}
