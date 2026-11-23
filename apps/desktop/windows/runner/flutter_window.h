#ifndef RUNNER_FLUTTER_WINDOW_H_
#define RUNNER_FLUTTER_WINDOW_H_

#include <flutter/dart_project.h>
#include <flutter/flutter_view_controller.h>

#include <memory>
#include <vector>
#include <deque>
#include <flutter/method_channel.h>
#include <flutter/encodable_value.h>

#include "win32_window.h"
#include "tray_icon.h"
#include "window_presentation.h"
#include "web_shortcut_hook.h"

struct PendingUpdateHandoff {
  HANDLE ready = nullptr;
  HANDLE process = nullptr;
  ~PendingUpdateHandoff() {
    if (ready) ::CloseHandle(ready);
    if (process) ::CloseHandle(process);
  }
};

// Native window hosting an independent Flutter engine and document session.
class FlutterWindow : public Win32Window {
 public:
  // Creates a new FlutterWindow hosting a Flutter view running |project|.
  explicit FlutterWindow(const flutter::DartProject& project, FlutterWindow* root = nullptr, flutter::EncodableValue data = flutter::EncodableValue());
  virtual ~FlutterWindow();

 protected:
  // Win32Window:
  bool OnCreate() override;
  void OnDestroy() override;
  LRESULT MessageHandler(HWND window, UINT const message, WPARAM const wparam,
                         LPARAM const lparam) noexcept override;

 private:
  std::unique_ptr<TrayIcon> tray_;
  bool backgrounded_ = false;
  bool closing_ = false;
  bool update_handoff_ = false;
  std::unique_ptr<PendingUpdateHandoff> pending_update_handoff_;
  bool destroying_ = false;
  bool close_confirmation_pending_ = false;
  bool skip_close_confirmation_ = false;
  WindowPresentation presentation_;
  bool SetWindowSize(std::optional<int> width, std::optional<int> height,
                     std::optional<bool> floating, std::optional<bool> resizable,
                     std::optional<int> x, std::optional<int> y) {
    return presentation_.SetSize(GetHandle(), width, height, floating, resizable, x, y);
  }
  void ConfirmClose();
  void PrepareClose();
  void HideToTray();
  void RestoreFromTray();
  FlutterWindow* root_;
  FlutterWindow* log_window_ = nullptr;
  bool log_viewer_ = false;
  int64_t log_sequence_ = 0;
  std::deque<flutter::EncodableValue> log_entries_;
  flutter::EncodableValue initial_data_;
  std::vector<std::unique_ptr<FlutterWindow>> children_;
  std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>> window_channel_;
  std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>> page_actions_channel_;
  void ConfigureWindowChannel();
  void ConfigureWebRuntimeChannel();
  void ConfigureUpdateChannel();
  std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>> update_channel_;
  std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>> web_runtime_channel_;
  void ConfigureShortcutChannel();
  std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>> shortcut_channel_;
  std::string shortcut_profile_;
  std::unique_ptr<WebShortcutHook> web_shortcuts_;
  flutter::EncodableValue WindowState();
  // The project to run.
  flutter::DartProject project_;

  // The Flutter instance hosted by this window.
  std::unique_ptr<flutter::FlutterViewController> flutter_controller_;
};

#endif  // RUNNER_FLUTTER_WINDOW_H_
