#include "../in_app_webview/webview_channel_delegate.h"
#include <iostream>

using flutter_inappwebview_plugin::WebViewChannelDelegate;

int main() {
  WebViewChannelDelegate::PermissionRequestCallback callback;
  int defaults = 0;
  int granted = 0;
  callback.defaultBehaviour = [&](auto) { ++defaults; };
  callback.nonNullSuccess = [&](auto response) {
    if (response->action == flutter_inappwebview_plugin::grant) ++granted;
    return false;
  };
  callback.error = [&](auto, auto, auto) { ++defaults; };
  callback.Success();
  callback.Success(flutter::EncodableValue());
  callback.Success(flutter::EncodableValue("malformed"));
  callback.NotImplemented();
  callback.Error("ERROR", "failed");
  callback.Success(flutter::EncodableValue(flutter::EncodableMap{
    {"resources", flutter::EncodableList{flutter::EncodableValue(int64_t(1))}},
    {"action", flutter::EncodableValue(int64_t(1))}
  }));
  if (defaults != 5 || granted != 1) return 1;
  std::cout << "Permission callback: null, malformed, missing, error and grant passed\n";
}
