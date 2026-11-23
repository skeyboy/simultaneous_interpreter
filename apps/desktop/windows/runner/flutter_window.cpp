#include "flutter_window.h"

#include <optional>
#include <algorithm>
#include <flutter/standard_method_codec.h>

#include "flutter/generated_plugin_registrant.h"

const std::wstring& InterpreterInstanceIdentity();

FlutterWindow::FlutterWindow(const flutter::DartProject& project, FlutterWindow* root, flutter::EncodableValue data)
    : root_(root ? root : this), initial_data_(std::move(data)), project_(project) {}

FlutterWindow::~FlutterWindow() {
  // Clear the controller via OnDestroy before member destructors run. DestroyWindow
  // can re-enter the window proc; it must never see a half-destroyed controller.
  Destroy();
}

bool FlutterWindow::OnCreate() {
  if (!Win32Window::OnCreate()) {
    return false;
  }
  // Position the main window before creating the engine / showing its first
  // frame. Secondary windows retain their explicitly configured placement.
  if (root_ == this && !WindowPresentation::PositionInitialWindow(GetHandle())) {
    return false;
  }
  if (!log_viewer_) {
    caption_.Initialize(GetHandle(), [this]() {
      if (!closing_ && page_actions_channel_) {
        page_actions_channel_->InvokeMethod("refreshPage", nullptr);
      }
    });
  }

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
  SetChildContent(flutter_controller_->view()->GetNativeWindow());
  ConfigureWindowChannel();
  if (!log_viewer_) {
    page_actions_channel_ = std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
        flutter_controller_->engine()->messenger(), "interpreter/page_actions",
        &flutter::StandardMethodCodec::GetInstance());
    page_actions_channel_->SetMethodCallHandler([this](const auto& call, auto result) {
#ifndef NDEBUG
      // Integration tests use the real BUTTON -> WM_COMMAND -> Dart path,
      // without injecting desktop input or disturbing another active app.
      if (call.method_name() == "debug.clickRefresh") {
        const HWND button = ::GetDlgItem(GetHandle(), 0x5348);
        if (!button || !::IsWindowEnabled(button) || !CaptionInset(GetHandle())) {
          result->Error("NOT_READY", "Refresh button is not available"); return;
        }
        ::SendMessageW(button, BM_CLICK, 0, 0);
        result->Success();
        return;
      }
#endif
      if (call.method_name() == "setRefreshEnabled") {
        const auto* enabled = call.arguments() ? std::get_if<bool>(call.arguments()) : nullptr;
        if (!enabled) { result->Error("INVALID_ARGUMENT", "Expected bool"); return; }
        caption_.SetRefreshEnabled(*enabled);
        result->Success();
      } else {
        result->NotImplemented();
      }
    });
  }
  ConfigureWebRuntimeChannel();
  ConfigureUpdateChannel();
  if (root_ == this) ::SetPropW(GetHandle(), InterpreterInstanceIdentity().c_str(), reinterpret_cast<HANDLE>(1));
  ConfigureShortcutChannel();
  if (root_ == this && !tray_) {
    tray_ = std::make_unique<TrayIcon>([this]() { RestoreFromTray(); }, [this]() {
      if (GetHandle()) ::PostMessageW(GetHandle(), TrayIcon::kExit, 0, 0);
      else ::PostQuitMessage(0);
    });
    tray_->Initialize();
  }

  flutter_controller_->engine()->SetNextFrameCallback([this]() {
    // Secondary windows own their visibility, even while the main window is hidden.
    if (root_ != this || !backgrounded_) this->Show();
  });

  // Flutter can complete the first frame before the "show window" callback is
  // registered. The following call ensures a frame is pending to ensure the
  // window is shown. It is a no-op if the first frame hasn't completed yet.
  flutter_controller_->ForceRedraw();

  return true;
}

void FlutterWindow::HideToTray() {
  if (backgrounded_ || closing_) return;
  if (!tray_ || !tray_->Initialize()) {
    // A transient Explorer failure must not turn an ordinary close into exit.
    ::ShowWindow(GetHandle(), SW_SHOW);
    ::MessageBoxW(GetHandle(), L"\u7cfb\u7edf\u6258\u76d8\u6682\u4e0d\u53ef\u7528\uff0c\u7a97\u53e3\u5c06\u4fdd\u6301\u6253\u5f00\u3002",
        AppBrandName().c_str(), MB_OK | MB_ICONINFORMATION);
    return;
  }
  backgrounded_ = true;
  ::ShowWindow(GetHandle(), SW_HIDE);
}

void FlutterWindow::RestoreFromTray() {
  if (closing_) return;
  if (!GetHandle()) {
    if (!Create(AppBrandName(), Win32Window::Point(10, 10), Win32Window::Size(1280, 720))) return;
    SetQuitOnClose(false);
  }
  backgrounded_ = false;
  ::ShowWindow(GetHandle(), ::IsIconic(GetHandle()) ? SW_RESTORE : SW_SHOW);
  ::SetForegroundWindow(GetHandle());
}

void FlutterWindow::OnDestroy() {
  if (destroying_) return;
  destroying_ = true;
  if (root_->log_window_ == this) root_->log_window_ = nullptr;
  if (closing_) tray_.reset();
  children_.clear();
  web_shortcuts_.reset();
  shortcut_channel_ = nullptr;
  window_channel_ = nullptr;
  page_actions_channel_ = nullptr;
  web_runtime_channel_ = nullptr;
  update_channel_ = nullptr;
  if (flutter_controller_) {
    flutter_controller_ = nullptr;
  }

  Win32Window::OnDestroy();
  destroying_ = false;
}

LRESULT
FlutterWindow::MessageHandler(HWND hwnd, UINT const message,
                              WPARAM const wparam,
                              LPARAM const lparam) noexcept {
  if (message == WM_APP + 73 && root_ == this) {
    RestoreFromTray();
    return 0;
  }
  // Own both title-bar/Alt+F4 and posted close paths before engine delegates.
  if (message == WebShortcutHook::kFired) {
    flutter::EncodableMap event;
    if (!closing_ && web_shortcuts_ && shortcut_channel_ && web_shortcuts_->Event(wparam, lparam, event)) {
      shortcut_channel_->InvokeMethod("page.fired", std::make_unique<flutter::EncodableValue>(event));
    }
    return 0;
  }
  if (message == WM_HOTKEY && wparam >= 0x6000 && wparam < 0x6080) return 0;
  if (message == WM_CLOSE ||
      (message == WM_SYSCOMMAND && (wparam & 0xfff0) == SC_CLOSE)) {
    if (!closing_) {
      if (root_ == this) ConfirmClose();
      else PrepareClose();
    }
    return 0;
  }
  if (root_ == this && message == TrayIcon::kExit) {
    PrepareClose();
    return 0;
  }
  if (message == TrayIcon::kDestroy || (message == WM_ENDSESSION && wparam)) {
    // Engine shutdown can pump platform messages. Never delete a child whose
    // OnDestroy stack is still active in a nested message loop.
    if (message == TrayIcon::kDestroy && root_ == this &&
        std::any_of(children_.begin(), children_.end(),
                    [](const auto& child) { return child->destroying_; })) {
      ::SetTimer(hwnd, 0x5349, 10, nullptr);
      return 0;
    }
    closing_ = true;
    ::DestroyWindow(hwnd);
    return 0;
  }
  if (message == WM_TIMER && wparam == 0x5349) {
    ::KillTimer(hwnd, 0x5349);
    ::PostMessageW(hwnd, TrayIcon::kDestroy, 0, 0);
    return 0;
  }
  if (message == WM_DESTROY) {
    const bool quit = root_ == this && closing_;
    const auto result = Win32Window::MessageHandler(hwnd, message, wparam, lparam);
    if (quit) ::PostQuitMessage(0);
    return result;
  }
  // Caption controls belong to the host. Flutter/plugins may consume these
  // messages, so dispatch host input and painting before engine delegates.
  if (message == WM_COMMAND || message == WM_DRAWITEM || message == WM_PAINT ||
      message == WM_NCCALCSIZE || message == WM_NCHITTEST) {
    if (const auto result = caption_.HandleMessage(message, wparam, lparam)) {
      return *result;
    }
  }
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
    case WM_FONTCHANGE:
      if (flutter_controller_) flutter_controller_->engine()->ReloadSystemFonts();
      break;
  }

  return Win32Window::MessageHandler(hwnd, message, wparam, lparam);
}




