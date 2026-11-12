#include "../utils/webview_host_position.h"
#include <cassert>
#include <iostream>

using flutter_inappwebview_plugin::UpdateWebViewHostPosition;

int main() {
  SetProcessDpiAwarenessContext(DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE_V2);
  HWND window = CreateWindowExW(0, L"STATIC", L"position test",
      WS_OVERLAPPEDWINDOW, 120, 90, 900, 640, nullptr, nullptr, nullptr, nullptr);
  HWND view = CreateWindowExW(0, L"STATIC", L"flutter view", WS_CHILD,
      0, 0, 800, 600, window, nullptr, nullptr, nullptr);
  HWND host = CreateWindowExW(0, L"STATIC", L"popup host", 0,
      0, 0, 800, 600, view, nullptr, nullptr, nullptr);
  assert(window && view && host);
  int checks = 0;
  const auto check = [&](double x, double y, double scale) {
    assert(UpdateWebViewHostPosition(view, host, x, y, scale));
    POINT expected{static_cast<LONG>(std::lround(x * scale)),
                   static_cast<LONG>(std::lround(y * scale))};
    POINT actual{};
    assert(ClientToScreen(view, &expected));
    assert(ClientToScreen(host, &actual));
    assert(expected.x == actual.x && expected.y == actual.y);
    assert((GetWindowLongPtrW(host, GWL_EXSTYLE) & WS_EX_TOPMOST) ==
           (GetWindowLongPtrW(window, GWL_EXSTYLE) & WS_EX_TOPMOST));
    bool moved = true;
    assert(UpdateWebViewHostPosition(view, host, x, y, scale, &moved));
    assert(!moved);  // Repeated pointer input must not disturb an open popup.
    ++checks;
  };
  for (double scale : {1.0, 1.25, 1.5, 2.0}) {
    check(12.5, 56.5, scale);
    // A window move does not change Flutter's cached local widget geometry.
    SetWindowPos(window, nullptr, 430, 270, 1000, 720, SWP_NOZORDER | SWP_NOACTIVATE);
    check(12.5, 56.5, scale);
    SetWindowLongPtrW(window, GWL_STYLE, WS_POPUP);
    SetWindowPos(window, HWND_TOPMOST, -160, 80, 360, 360,
                 SWP_NOACTIVATE | SWP_FRAMECHANGED);
    check(0, 0, scale);
    check(-10.5, -20.5, scale);
    SetWindowLongPtrW(window, GWL_STYLE, WS_OVERLAPPEDWINDOW);
    SetWindowPos(window, HWND_NOTOPMOST, 120, 90, 900, 640,
                 SWP_NOACTIVATE | SWP_FRAMECHANGED);
    ShowWindow(window, SW_MAXIMIZE);
    check(0, 56, scale);
    ShowWindow(window, SW_RESTORE);
    check(0, 56, scale);
  }
  assert(!UpdateWebViewHostPosition(nullptr, host, 0, 0, 1));
  assert(!UpdateWebViewHostPosition(view, host, 0, 0, 0));
  DestroyWindow(host);
  DestroyWindow(window);
  std::cout << "WebView host position: " << checks << " checks passed\n";
}
