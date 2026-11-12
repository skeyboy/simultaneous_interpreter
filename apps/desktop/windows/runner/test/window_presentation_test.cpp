#include "../window_presentation.h"
#include "../window_position.h"
#include <cassert>
#include <iostream>
#include <windowsx.h>

struct WindowPresentationTest {
  static void InvalidatePlacement(WindowPresentation& presentation) {
    // Force the real Win32 SetWindowPlacement failure path; geometry backup
    // must remain sufficient to restore the normal window.
    presentation.normal_placement_.length = 0;
  }
};

RECT Bounds(HWND window) {
  RECT rect{};
  assert(GetWindowRect(window, &rect));
  return rect;
}
void SameBounds(HWND window, RECT expected) {
  const auto actual = Bounds(window);
  assert(EqualRect(&actual, &expected));
}
bool Pinned(HWND window) {
  return (GetWindowLongPtrW(window, GWL_EXSTYLE) & WS_EX_TOPMOST) != 0;
}
void CanResize(HWND window, bool enabled) {
  const auto rect = Bounds(window);
  const auto hit = SendMessageW(window, WM_NCHITTEST, 0,
      MAKELPARAM(rect.right - 1, (rect.top + rect.bottom) / 2));
  assert((hit == HTRIGHT) == enabled);
  assert(((GetWindowLongPtrW(window, GWL_STYLE) & WS_THICKFRAME) != 0) == enabled);
}
int main() {
  SetProcessDpiAwarenessContext(DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE_V2);
  for (const RECT work : {RECT{0, 40, 1920, 1040}, RECT{-1920, -120, -40, 960}}) {
    for (UINT dpi : {96u, 120u, 144u, 192u}) {
      const int gap = MulDiv(24, dpi, 96);
      const auto corner = window_position::Floating(work, 360, 360, dpi);
      assert(corner.right == work.right - gap && corner.top == work.top + gap);
      const auto centered = window_position::Initial(work, 900, 640, dpi);
      assert(centered.left == work.left + (work.right - work.left - 900) / 2);
      assert(centered.top == work.top + MulDiv(work.bottom - work.top - 640, 40, 100));
      const auto fitted = window_position::Initial(work, 8000, 8000, dpi);
      assert(fitted.left >= work.left && fitted.top >= work.top &&
             fitted.right <= work.right && fitted.bottom <= work.bottom);
    }
  }
  WNDCLASSW cls{};
  cls.lpfnWndProc = DefWindowProcW;
  cls.hInstance = GetModuleHandleW(nullptr);
  cls.lpszClassName = L"InterpreterPresentationTest";
  assert(RegisterClassW(&cls));
  HWND window = CreateWindowW(cls.lpszClassName, L"Presentation regression",
      WS_OVERLAPPEDWINDOW, 120, 90, 900, 640, nullptr, nullptr, cls.hInstance, nullptr);
  assert(window);
  WindowPresentation presentation;
  ShowWindow(window, SW_SHOWNOACTIVATE);
  for (bool pinned : {false, true}) {
    assert(SetWindowPos(window, pinned ? HWND_TOPMOST : HWND_NOTOPMOST,
        pinned ? 210 : 130, 110, pinned ? 820 : 940, 680, SWP_NOACTIVATE));
    const auto normal = Bounds(window);
    const auto style = GetWindowLongPtrW(window, GWL_STYLE);
    assert(presentation.SetSize(window, 360, 360, true));
    assert(presentation.floating() && Pinned(window));
    assert(!(GetWindowLongPtrW(window, GWL_STYLE) & WS_CAPTION));
    MONITORINFO monitor{sizeof(MONITORINFO)};
    assert(GetMonitorInfo(MonitorFromWindow(window, MONITOR_DEFAULTTONEAREST), &monitor));
    const auto floating_rect = Bounds(window);
    SameBounds(window, window_position::Floating(monitor.rcWork,
        floating_rect.right - floating_rect.left, floating_rect.bottom - floating_rect.top,
        GetDpiForWindow(window)));
    CanResize(window, false);
    assert(SetWindowPos(window, nullptr, 400, 250, 430, 310,
        SWP_NOZORDER | SWP_NOACTIVATE));
    assert(presentation.SetSize(window, 420, 240, true, false));
    CanResize(window, false);
    assert(presentation.SetSize(window, 360, 360, true, true));
    CanResize(window, true);
    // The page can carry its floating resizable:false when returning to normal.
    assert(presentation.SetSize(window, std::nullopt, std::nullopt, false, false));
    assert(!presentation.floating() && Pinned(window) == pinned);
    SameBounds(window, normal);
    assert(GetWindowLongPtrW(window, GWL_STYLE) == style);
    CanResize(window, true);
    assert((GetWindowLongPtrW(window, GWL_STYLE) & WS_OVERLAPPEDWINDOW) == WS_OVERLAPPEDWINDOW);
    assert((GetMenuState(GetSystemMenu(window, FALSE), SC_CLOSE, MF_BYCOMMAND) & MF_DISABLED) == 0);
    const auto restored_normal = Bounds(window);
    assert(presentation.SetSize(window, std::nullopt, std::nullopt, std::nullopt, false));
    CanResize(window, true);
    SameBounds(window, restored_normal);
    const auto rect = Bounds(window);
    assert(SendMessageW(window, WM_NCHITTEST, 0,
        MAKELPARAM(rect.left + 100, rect.top + 15)) == HTCAPTION);
    assert(presentation.SetSize(window, 800, 500, false));
    const auto resized = Bounds(window);
    assert(presentation.SetSize(window, 360, 360, true));
    assert(presentation.SetSize(window, std::nullopt, std::nullopt, false));
    SameBounds(window, resized);
  }
  ShowWindow(window, SW_MAXIMIZE);
  assert(IsZoomed(window));
  assert(presentation.SetSize(window, std::nullopt, std::nullopt, false, false));
  assert(IsZoomed(window));
  assert((GetWindowLongPtrW(window, GWL_STYLE) & WS_THICKFRAME) != 0);
  WINDOWPLACEMENT before{sizeof(WINDOWPLACEMENT)};
  assert(GetWindowPlacement(window, &before));
  assert(presentation.SetSize(window, 360, 360, true));
  assert(!IsZoomed(window));
  assert(presentation.SetSize(window, std::nullopt, std::nullopt, false));
  assert(IsZoomed(window));
  WINDOWPLACEMENT after{sizeof(WINDOWPLACEMENT)};
  assert(GetWindowPlacement(window, &after));
  assert(EqualRect(&before.rcNormalPosition, &after.rcNormalPosition));
  ShowWindow(window, SW_RESTORE);
  CanResize(window, true);
  ShowWindow(window, SW_MINIMIZE);
  assert(IsIconic(window));
  ShowWindow(window, SW_RESTORE);
  assert(!IsIconic(window));
  const auto normal = Bounds(window);
  assert(presentation.SetSize(window, std::nullopt, std::nullopt, std::nullopt));
  SameBounds(window, normal);
  assert(presentation.SetSize(window, std::nullopt, std::nullopt, true));
  assert(presentation.floating());
  CanResize(window, false);
  assert(presentation.SetSize(window, std::nullopt, std::nullopt, std::nullopt, false));
  CanResize(window, false);
  RECT client{};
  assert(GetClientRect(window, &client));
  const auto old_height = client.bottom;
  assert(presentation.SetSize(window, 410, std::nullopt, std::nullopt));
  assert(GetClientRect(window, &client) && client.bottom == old_height);
  assert(presentation.floating());
  CanResize(window, false);
  // Unpinning is independent of resizing or the mode.
  assert(SetWindowPos(window, HWND_NOTOPMOST, 0, 0, 0, 0,
      SWP_NOMOVE | SWP_NOSIZE | SWP_NOACTIVATE));
  assert(presentation.SetSize(window, std::nullopt, 310, std::nullopt, true));
  assert(!Pinned(window));
  CanResize(window, true);
  assert(presentation.SetSize(window, std::nullopt, 510, false));
  assert(!presentation.floating());
  RECT restored_client{};
  assert(GetClientRect(window, &restored_client));
  assert(MulDiv(restored_client.bottom, 96, GetDpiForWindow(window)) == 510);
  const auto partial = Bounds(window);
  assert(partial.left == normal.left && partial.top == normal.top);
  assert(partial.right - partial.left == normal.right - normal.left);
  const auto unchanged = Bounds(window);
  assert(!presentation.SetSize(window, 160, std::nullopt, std::nullopt));
  SameBounds(window, unchanged);
  assert(!presentation.SetSize(nullptr, 360, 360, true));
  const int expected_x = unchanged.left + 20;
  assert(presentation.SetSize(window, 360, 360, true));
  assert(presentation.SetSize(window, std::nullopt, std::nullopt, false,
      std::nullopt, expected_x, std::nullopt));
  auto positioned = Bounds(window);
  assert(positioned.left == expected_x && positioned.top == unchanged.top);
  assert(positioned.right - positioned.left == unchanged.right - unchanged.left);
  const int expected_y = positioned.top + 20;
  assert(presentation.SetSize(window, 360, 360, true));
  assert(presentation.SetSize(window, std::nullopt, std::nullopt, false,
      std::nullopt, std::nullopt, expected_y));
  positioned = Bounds(window);
  assert(positioned.left == expected_x && positioned.top == expected_y);
  assert(presentation.SetSize(window, 360, 360, true, std::nullopt, expected_x, expected_y));
  assert(presentation.SetSize(window, 410, std::nullopt, std::nullopt));
  positioned = Bounds(window);
  assert(positioned.left == expected_x && positioned.top == expected_y);
  assert(presentation.SetSize(window, std::nullopt, std::nullopt, false));
  ShowWindow(window, SW_MAXIMIZE);
  assert(presentation.SetSize(window, 360, 360, true));
  assert(presentation.SetSize(window, std::nullopt, std::nullopt, false,
      std::nullopt, expected_x, expected_y));
  assert(!IsZoomed(window));
  positioned = Bounds(window);
  assert(positioned.left == expected_x && positioned.top == expected_y);
  const auto valid = Bounds(window);
  assert(!presentation.SetSize(window, std::nullopt, std::nullopt, std::nullopt,
      std::nullopt, 32768, std::nullopt));
  SameBounds(window, valid);
  assert(WindowPresentation::PositionInitialWindow(window));
  POINT cursor{}; assert(GetCursorPos(&cursor));
  MONITORINFO startup_monitor{sizeof(MONITORINFO)};
  assert(GetMonitorInfo(MonitorFromPoint(cursor, MONITOR_DEFAULTTOPRIMARY), &startup_monitor));
  const UINT startup_dpi = GetDpiForWindow(window);
  SameBounds(window, window_position::Initial(startup_monitor.rcWork,
      MulDiv(1280, startup_dpi, 96), MulDiv(720, startup_dpi, 96), startup_dpi));
  // Repair a legacy normal HWND with missing controls, even with false in JS.
  SetWindowLongPtrW(window, GWL_STYLE, GetWindowLongPtrW(window, GWL_STYLE) &
      ~(WS_CAPTION | WS_THICKFRAME | WS_MINIMIZEBOX | WS_MAXIMIZEBOX | WS_SYSMENU));
  assert(presentation.SetSize(window, std::nullopt, std::nullopt, false, false));
  assert((GetWindowLongPtrW(window, GWL_STYLE) & WS_OVERLAPPEDWINDOW) == WS_OVERLAPPEDWINDOW);
  CanResize(window, true);
  assert(!presentation.floating());
  // Width/height independently override the cached normal client dimensions.
  assert(presentation.SetSize(window, 900, 600, false));
  RECT cached_client{};
  assert(GetClientRect(window, &cached_client));
  const int cached_height = MulDiv(cached_client.bottom, 96, GetDpiForWindow(window));
  const auto cached_bounds = Bounds(window);
  assert(presentation.SetSize(window, 360, 240, true));
  assert(presentation.SetSize(window, 800, std::nullopt, false));
  RECT width_only{};
  assert(GetClientRect(window, &width_only));
  assert(MulDiv(width_only.right, 96, GetDpiForWindow(window)) == 800);
  assert(MulDiv(width_only.bottom, 96, GetDpiForWindow(window)) == cached_height);
  assert(Bounds(window).left == cached_bounds.left && Bounds(window).top == cached_bounds.top);
  assert(presentation.SetSize(window, 360, 240, true));
  assert(presentation.SetSize(window, std::nullopt, 510, false));
  RECT height_only{};
  assert(GetClientRect(window, &height_only));
  assert(MulDiv(height_only.right, 96, GetDpiForWindow(window)) == 800);
  assert(MulDiv(height_only.bottom, 96, GetDpiForWindow(window)) == 510);
  assert(presentation.SetSize(window, 360, 240, true));
  assert(presentation.SetSize(window, 760, 460, false));
  RECT both{};
  assert(GetClientRect(window, &both));
  assert(MulDiv(both.right, 96, GetDpiForWindow(window)) == 760);
  assert(MulDiv(both.bottom, 96, GetDpiForWindow(window)) == 460);
  const auto latest_normal = Bounds(window);
  assert(presentation.SetSize(window, 360, 240, true));
  assert(presentation.SetSize(window, std::nullopt, std::nullopt, false));
  SameBounds(window, latest_normal);
  CanResize(window, true);
  // Replay the exact sequence reported from WindowsInAppWebView logs.
  for (bool floating : {false, true, false, true, false}) {
    const int width = floating ? 360 : 933, height = floating ? 249 : 210;
    assert(presentation.SetSize(window, width, height, floating, false));
    RECT reported{}; assert(GetClientRect(window, &reported));
    const UINT dpi = GetDpiForWindow(window);
    assert(MulDiv(reported.right, 96, dpi) == width);
    assert(MulDiv(reported.bottom, 96, dpi) == height);
    assert(presentation.floating() == floating);
    CanResize(window, !floating);
    if (!floating) {
      assert((GetWindowLongPtrW(window, GWL_STYLE) & WS_OVERLAPPEDWINDOW) == WS_OVERLAPPEDWINDOW);
    }
  }
  const auto fallback_bounds = Bounds(window);
  assert(presentation.SetSize(window, 360, 249, true));
  assert(presentation.SetSize(window, 420, 300, true));
  WindowPresentationTest::InvalidatePlacement(presentation);
  assert(presentation.SetSize(window, std::nullopt, std::nullopt, false, false));
  SameBounds(window, fallback_bounds);
  CanResize(window, true);
  assert(!presentation.floating());
  const auto fallback_restore_bounds = Bounds(window);
  ShowWindow(window, SW_MAXIMIZE);
  assert(presentation.SetSize(window, 360, 249, true));
  WindowPresentationTest::InvalidatePlacement(presentation);
  assert(presentation.SetSize(window, std::nullopt, std::nullopt, false));
  assert(IsZoomed(window));
  ShowWindow(window, SW_RESTORE);
  SameBounds(window, fallback_restore_bounds);
  DestroyWindow(window);
  std::cout << "Window presentation passed: normal placement, latest resize, repeated floating, "
      "resize hit testing, caption dragging, topmost, maximize/restore, minimize/restore\n";
}
