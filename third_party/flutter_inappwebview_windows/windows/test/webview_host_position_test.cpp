#include "../utils/webview_host_position.h"
#include "../utils/webview_host.h"
#include <cassert>
#include <iostream>

using flutter_inappwebview_plugin::UpdateWebViewHostPosition;

int main() {
  SetProcessDpiAwarenessContext(DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE_V2);
  HWND window = CreateWindowExW(0, L"STATIC", L"position test",
      WS_OVERLAPPEDWINDOW, 120, 90, 900, 640, nullptr, nullptr, nullptr, nullptr);
  HWND view = CreateWindowExW(0, L"STATIC", L"flutter view", WS_CHILD,
      0, 0, 800, 600, window, nullptr, nullptr, nullptr);
  HWND host = flutter_inappwebview_plugin::CreateWebViewHost(view, L"STATIC", nullptr);
  assert(window && view && host);
  assert(GetAncestor(host, GA_ROOT) == window);
  assert(GetParent(host) == view);
  int checks = 0;
  const auto check = [&](double x, double y, double scale) {
    assert(UpdateWebViewHostPosition(view, host, x, y, scale));
    POINT expected{static_cast<LONG>(std::lround(x * scale)),
                   static_cast<LONG>(std::lround(y * scale))};
    POINT actual{};
    assert(ClientToScreen(view, &expected));
    assert(ClientToScreen(host, &actual));
    assert(expected.x == actual.x && expected.y == actual.y);
    assert((GetWindowLongPtrW(host, GWL_EXSTYLE) & WS_EX_TOPMOST) == 0);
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
  // Model the native browser focus target, nested under the production host.
  // It must share the app's active root even though the texture host is hidden.
  HWND browser = CreateWindowExW(0, L"EDIT", L"browser focus", WS_CHILD,
      0, 0, 100, 50, host, nullptr, nullptr, nullptr);
  HWND other = CreateWindowExW(0, L"STATIC", L"other app", WS_OVERLAPPEDWINDOW,
      1050, 100, 200, 200, nullptr, nullptr, nullptr, nullptr);
  assert(browser && other);
  ShowWindow(window, SW_SHOW);
  ShowWindow(other, SW_SHOWNOACTIVATE);
  for (bool pinned : {false, true}) {
    SetWindowPos(window, pinned ? HWND_TOPMOST : HWND_NOTOPMOST,
        0, 0, 0, 0, SWP_NOMOVE | SWP_NOSIZE | SWP_NOACTIVATE);
    for (int i = 0; i < 20; ++i) {
      SetActiveWindow(window);
      SetFocus(view);
      assert(GetActiveWindow() == window);
      SetFocus(browser);
      assert(GetFocus() == browser);
      assert(GetActiveWindow() == window);
      assert(GetAncestor(GetFocus(), GA_ROOT) == window);
      SetActiveWindow(other);
      assert(UpdateWebViewHostPosition(view, host, i, i, 1.25));
      assert(GetActiveWindow() == other); // Positioning cannot steal activation.
    }
  }
  DestroyWindow(other);
  DestroyWindow(host);
  DestroyWindow(window);
  std::cout << "WebView host: " << checks << " position checks, 40 focus cycles passed\n";
}
