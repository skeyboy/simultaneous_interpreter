#include "flutter_window.h"
#include <wincrypt.h>
#include <flutter/standard_method_codec.h>
#include <flutter/method_result_functions.h>

void FlutterWindow::ConfigureWebRuntimeChannel() {
  web_runtime_channel_ = std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
      flutter_controller_->engine()->messenger(), "interpreter/web_runtime",
      &flutter::StandardMethodCodec::GetInstance());
  web_runtime_channel_->SetMethodCallHandler([this](const auto& call, auto result) {
    if (closing_ || root_->closing_ || log_viewer_) {
      result->Error("BRIDGE_CLOSED", "Web runtime unavailable"); return;
    }
    if (call.method_name() == "protect" || call.method_name() == "unprotect") {
      const auto* bytes = call.arguments() ? std::get_if<std::vector<uint8_t>>(call.arguments()) : nullptr;
      if (root_ != this || !bytes || bytes->size() > 2 * 1024 * 1024) {
        result->Error("INVALID_ARGUMENT", "Invalid host storage payload"); return;
      }
      DATA_BLOB input{static_cast<DWORD>(bytes->size()), const_cast<BYTE*>(bytes->data())}, output{};
      const bool encrypt = call.method_name() == "protect";
      const BOOL ok = encrypt
          ? ::CryptProtectData(&input, L"Interpreter Web state", nullptr, nullptr, nullptr, CRYPTPROTECT_UI_FORBIDDEN, &output)
          : ::CryptUnprotectData(&input, nullptr, nullptr, nullptr, nullptr, CRYPTPROTECT_UI_FORBIDDEN, &output);
      if (!ok) { result->Error("PERSISTENCE_FAILED", "Windows data protection failed"); return; }
      std::vector<uint8_t> data(output.pbData, output.pbData + output.cbData);
      ::SecureZeroMemory(output.pbData, output.cbData);
      ::LocalFree(output.pbData);
      result->Success(flutter::EncodableValue(data));
      return;
    }
    if (call.method_name() != "acquire" || !call.arguments() || !root_->web_runtime_channel_) {
      result->NotImplemented(); return;
    }
    auto reply = std::shared_ptr<flutter::MethodResult<flutter::EncodableValue>>(std::move(result));
    root_->web_runtime_channel_->InvokeMethod("acquire", std::make_unique<flutter::EncodableValue>(*call.arguments()),
      std::make_unique<flutter::MethodResultFunctions<flutter::EncodableValue>>(
        [reply](const auto* value) { if (value) reply->Success(*value); else reply->Success(); },
        [reply](const auto& code, const auto& text, const auto*) { reply->Error(code, text); },
        [reply]() { reply->Error("RUNTIME_UNAVAILABLE", "Main Web runtime is not ready"); }));
  });
}
