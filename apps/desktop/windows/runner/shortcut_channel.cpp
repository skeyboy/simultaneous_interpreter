#include "flutter_window.h"
#include <filesystem>
#include <flutter/method_result_functions.h>
#include <flutter/standard_method_codec.h>

void FlutterWindow::ConfigureShortcutChannel() {
  shortcut_channel_ = std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
      flutter_controller_->engine()->messenger(), "interpreter/shortcuts", &flutter::StandardMethodCodec::GetInstance());
  shortcut_channel_->SetMethodCallHandler([this](const auto& call, auto result) {
#ifndef NDEBUG
    if (call.method_name() == "debug.page.state") {
      if (root_ != this) { result->Error("FORBIDDEN", "Main engine only"); return; }
      result->Success(flutter::EncodableValue(flutter::EncodableMap{
        {flutter::EncodableValue("active"), flutter::EncodableValue(web_shortcuts_ && web_shortcuts_->active())},
        {flutter::EncodableValue("reservations"), flutter::EncodableValue(web_shortcuts_ ? web_shortcuts_->reservation_count() : 0)}}));
      return;
    }
    if (call.method_name() == "debug.page.keys") {
      const auto* keys = call.arguments() ? std::get_if<flutter::EncodableList>(call.arguments()) : nullptr;
      if (root_ != this || closing_ || !keys || keys->size() > 16) {
        result->Error("FORBIDDEN", "Debug main-engine keyboard test only"); return;
      }
      std::vector<INPUT> inputs;
      for (const auto& item : *keys) {
        const auto* number = std::get_if<int32_t>(&item);
        if (!number || (*number < 0 ? -*number : *number) < VK_F20 ||
            (*number < 0 ? -*number : *number) > VK_F24) {
          result->Error("INVALID_REQUEST", "Only test function keys F20-F24 allowed"); return;
        }
        INPUT input{};
        input.type = INPUT_KEYBOARD;
        input.ki.wVk = static_cast<WORD>(*number < 0 ? -*number : *number);
        input.ki.dwFlags = *number < 0 ? KEYEVENTF_KEYUP : 0;
        inputs.push_back(input);
      }
      const auto sent = ::SendInput(static_cast<UINT>(inputs.size()), inputs.data(), sizeof(INPUT));
      if (sent != inputs.size()) result->Error("BACKEND_UNAVAILABLE", "SendInput failed");
      else result->Success();
      return;
    }
#endif
    if (call.method_name() == "page.replace") {
      const auto* data = call.arguments() ? std::get_if<flutter::EncodableMap>(call.arguments()) : nullptr;
      if (root_ != this || log_viewer_ || !data) {
        result->Error("FORBIDDEN", "Only the live main engine owns Web shortcuts"); return;
      }
      if (closing_) {
        const auto it = data->find(flutter::EncodableValue("bindings"));
        const auto* bindings = it == data->end() ? nullptr : std::get_if<flutter::EncodableList>(&it->second);
        if (bindings && bindings->empty()) {
          web_shortcuts_.reset();
          result->Success(flutter::EncodableValue(flutter::EncodableMap{
            {flutter::EncodableValue("success"), flutter::EncodableValue(true)}}));
        } else result->Error("BRIDGE_CLOSED", "Window is closing");
        return;
      }
      if (!web_shortcuts_) web_shortcuts_ = std::make_unique<WebShortcutHook>(GetHandle());
      result->Success(flutter::EncodableValue(web_shortcuts_->Replace(*data)));
      return;
    }
    if (call.method_name() == "profile") {
      const auto* value = call.arguments() ? std::get_if<std::string>(call.arguments()) : nullptr;
      if (!value || value->empty() || value->size() > 4096) { result->Error("INVALID_REQUEST", "Invalid profile"); return; }
      shortcut_profile_ = *value;
      result->Success(); return;
    }
    if (call.method_name() != "call") { result->NotImplemented(); return; }
    if (closing_ || root_->closing_ || log_viewer_ || shortcut_profile_.empty() || !root_->shortcut_channel_) {
      result->Error("BRIDGE_CLOSED", "Shortcut owner unavailable"); return;
    }
    const auto* data = call.arguments() ? std::get_if<flutter::EncodableMap>(call.arguments()) : nullptr;
    if (!data) { result->Error("INVALID_REQUEST", "Expected shortcut request"); return; }
    auto message = *data;
    // Context is derived from the actual engine, never the JS payload.
    message[flutter::EncodableValue("profileId")] = flutter::EncodableValue(shortcut_profile_);
    message[flutter::EncodableValue("isMain")] = flutter::EncodableValue(root_ == this);
    auto reply = std::shared_ptr<flutter::MethodResult<flutter::EncodableValue>>(std::move(result));
    root_->shortcut_channel_->InvokeMethod("dispatch", std::make_unique<flutter::EncodableValue>(message),
      std::make_unique<flutter::MethodResultFunctions<flutter::EncodableValue>>(
        [reply](const auto* value) { if (value) reply->Success(*value); else reply->Success(); },
        [reply](const auto& code, const auto& text, const auto*) { reply->Error(code, text); },
        [reply]() { reply->Error("BACKEND_UNAVAILABLE", "Shortcut owner not ready"); }));
  });
}

// Narrow native atomic-replace operation. It is called only by Dart's store.
bool CommitShortcutFile(const std::string& directory, bool recovered) {
  const auto path = std::filesystem::path(std::u8string(directory.begin(), directory.end()));
  const auto target = path / L"shortcuts.json";
  const auto temporary = path / L"shortcuts.json.tmp";
  const auto backup = path / (recovered ? L"shortcuts.json.corrupt" : L"shortcuts.json.bak");
  if (::GetFileAttributesW(target.c_str()) != INVALID_FILE_ATTRIBUTES) {
    return ::ReplaceFileW(target.c_str(), temporary.c_str(), backup.c_str(), 0, nullptr, nullptr) != FALSE;
  }
  return ::MoveFileExW(temporary.c_str(), target.c_str(), MOVEFILE_WRITE_THROUGH) != FALSE;
}
