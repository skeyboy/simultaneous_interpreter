#pragma once

#include <windows.h>

namespace flutter_inappwebview_plugin {
// This HWND anchors native WebView input/popups; rendering uses a texture.
// Without WS_CHILD, hWndParent denotes an owner and focusing the browser
// activates a separate (hidden) top-level window, deactivating the app.
inline HWND CreateWebViewHost(HWND flutter_view, LPCWSTR class_name,
                              HINSTANCE instance) {
  RECT bounds{};
  if (!GetClientRect(flutter_view, &bounds)) return nullptr;
  return CreateWindowExW(0, class_name, L"", WS_CHILD,
      0, 0, bounds.right - bounds.left, bounds.bottom - bounds.top,
      flutter_view, nullptr, instance, nullptr);
}
}
