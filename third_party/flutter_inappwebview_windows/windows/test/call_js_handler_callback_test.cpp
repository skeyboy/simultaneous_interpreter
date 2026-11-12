#include "../in_app_webview/webview_channel_delegate.h"

#include <iostream>

using flutter_inappwebview_plugin::WebViewChannelDelegate;

int main() {
  WebViewChannelDelegate::CallJsHandlerCallback callback;
  bool replied = false;
  bool isNull = false;
  const flutter::EncodableValue* received = nullptr;
  callback.defaultBehaviour = [&](const std::optional<const flutter::EncodableValue*> result) {
    replied = true;
    isNull = !result.has_value();
    received = result.value_or(nullptr);
  };

  // StandardMethodCodec decodes Dart null to MethodResult::Success(nullptr).
  // Unknown handlers and built-in handlers without a return value take this path.
  callback.Success();
  if (!replied || !isNull) return 1;

  replied = false;
  const flutter::EncodableValue nullValue;
  callback.Success(nullValue);
  if (!replied || !isNull) return 2;

  replied = false;
  const flutter::EncodableValue json(std::string("{\"ok\":true}"));
  callback.Success(json);
  if (!replied || isNull || received != &json) return 3;

  replied = false;
  callback.NotImplemented();
  if (!replied || !isNull) return 4;

  std::cout << "CallJsHandlerCallback: null, explicit null, JSON and NotImplemented passed\n";
  return 0;
}
