#include "window_presentation.h"
#include "window_position.h"
#include "window_caption.h"

#include <algorithm>

bool WindowPresentation::SetSize(HWND window, std::optional<int> width,
    std::optional<int> height, std::optional<bool> requested_floating,
    std::optional<bool> resizable, std::optional<int> requested_x,
    std::optional<int> requested_y) {
  const bool floating = requested_floating.value_or(floating_);
  const bool entering = floating && !floating_;
  const bool restoring = !floating && floating_;
  if ((width && (*width < (floating ? 160 : 320) || *width > 4096)) ||
      (height && (*height < 120 || *height > 2160)) ||
      (requested_x && (*requested_x < -32768 || *requested_x > 32767)) ||
      (requested_y && (*requested_y < -32768 || *requested_y > 32767))) return false;
  WINDOWPLACEMENT placement{sizeof(WINDOWPLACEMENT)};
  if (!::GetWindowPlacement(window, &placement)) return false;
  const LONG_PTR old_style = ::GetWindowLongPtr(window, GWL_STYLE);
  const LONG_PTR old_extended = ::GetWindowLongPtr(window, GWL_EXSTYLE);
  const bool repair_normal_chrome = !floating &&
      ((old_style & WS_OVERLAPPEDWINDOW) != WS_OVERLAPPEDWINDOW || (old_style & WS_POPUP) != 0);
  const bool resize_policy_requested = floating && resizable.has_value();
  if (!entering && !restoring && !width && !height && !resize_policy_requested &&
      !requested_x && !requested_y && !repair_normal_chrome) return true;
  const bool old_pinned = (old_extended & WS_EX_TOPMOST) != 0;
  const auto rollback = [&]() {
    ::SetWindowLongPtr(window, GWL_STYLE, old_style);
    ::SetWindowLongPtr(window, GWL_EXSTYLE, old_extended);
    ::SetWindowPos(window, old_pinned ? HWND_TOPMOST : HWND_NOTOPMOST,
        0, 0, 0, 0, SWP_FRAMECHANGED | SWP_NOMOVE | SWP_NOSIZE |
        SWP_NOACTIVATE | SWP_NOOWNERZORDER);
    ::SetWindowPlacement(window, &placement);
    return false;
  };
  RECT client{};
  if (!::GetClientRect(window, &client)) return false;
  const UINT initial_dpi = ::GetDpiForWindow(window);
  // Capture an independent geometry fallback before changing style, restoring
  // a maximized window, moving to the corner or applying floating dimensions.
  RECT initial_bounds{};
  if (entering && !::GetWindowRect(window, &initial_bounds)) return false;
  client.bottom -= CaptionInset(window);
  SIZE initial_client_size{client.right, client.bottom};
  if (entering && (::IsZoomed(window) || ::IsIconic(window))) {
    // For a maximized/minimized normal window the fallback must retain its
    // restored rectangle, not the temporary full-screen/iconic dimensions.
    initial_bounds = placement.rcNormalPosition;
    MONITORINFO monitor{sizeof(MONITORINFO)};
    if (!(old_extended & WS_EX_TOOLWINDOW) &&
        ::GetMonitorInfo(::MonitorFromWindow(window, MONITOR_DEFAULTTONEAREST), &monitor)) {
      ::OffsetRect(&initial_bounds, monitor.rcWork.left-monitor.rcMonitor.left,
                   monitor.rcWork.top-monitor.rcMonitor.top);
    }
    RECT frame{};
    if (!::AdjustWindowRectExForDpi(&frame,
        static_cast<DWORD>(old_style & ~(WS_MAXIMIZE | WS_MINIMIZE)), FALSE,
        static_cast<DWORD>(old_extended), initial_dpi)) return false;
    initial_client_size = {initial_bounds.right-initial_bounds.left-(frame.right-frame.left),
                           initial_bounds.bottom-initial_bounds.top-(frame.bottom-frame.top)};
  }
  int client_width = ::MulDiv(client.right, 96, initial_dpi);
  int client_height = ::MulDiv(client.bottom, 96, initial_dpi);
  LONG_PTR style = restoring ? normal_style_ : old_style;
  LONG_PTR extended = restoring ? normal_extended_style_ : old_extended;
  const bool can_resize = resizable.value_or(!entering && (style & WS_THICKFRAME) != 0);
  if (floating) {
    style = (style & ~(WS_OVERLAPPEDWINDOW | WS_MAXIMIZE | WS_MINIMIZE)) |
        WS_POPUP | (can_resize ? WS_THICKFRAME : 0);
    extended &= ~(WS_EX_DLGMODALFRAME | WS_EX_CLIENTEDGE | WS_EX_STATICEDGE | WS_EX_WINDOWEDGE);
  } else {
    // Normal windows always expose the standard OS controls. A JS payload may
    // still carry the floating window's resizable:false; it must not override
    // the restored frame, resize border, system menu or min/max buttons.
    style = (style & ~WS_POPUP) | WS_OVERLAPPEDWINDOW;
  }
  const bool pinned = entering || (restoring ? (extended & WS_EX_TOPMOST) != 0 : old_pinned);
  // Only geometry requests leave a maximized/minimized state. Empty updates and
  // mode-only normal calls leave the user's current placement untouched.
  if (!restoring && (entering || width || height || requested_x || requested_y) &&
      (::IsZoomed(window) || ::IsIconic(window))) {
    ::ShowWindow(window, SW_RESTORE);
    if (!::GetClientRect(window, &client)) return rollback();
    client.bottom -= CaptionInset(window);
    const UINT dpi = ::GetDpiForWindow(window);
    client_width = ::MulDiv(client.right, 96, dpi);
    client_height = ::MulDiv(client.bottom, 96, dpi);
    style &= ~(WS_MAXIMIZE | WS_MINIMIZE);
  }
  ::SetLastError(0);
  if (!::SetWindowLongPtr(window, GWL_STYLE, style) && ::GetLastError() != 0) return rollback();
  ::SetLastError(0);
  if (!::SetWindowLongPtr(window, GWL_EXSTYLE, extended) && ::GetLastError() != 0) return rollback();
  if (!::SetWindowPos(window, pinned ? HWND_TOPMOST : HWND_NOTOPMOST,
      0, 0, 0, 0, SWP_FRAMECHANGED | SWP_NOMOVE | SWP_NOSIZE |
      SWP_NOACTIVATE | SWP_NOOWNERZORDER)) return rollback();

  if (restoring) {
    if (!::SetWindowPlacement(window, &normal_placement_)) {
      RECT fallback = normal_bounds_;
      // Preserve the saved logical client size if the monitor DPI changed.
      const UINT dpi = ::GetDpiForWindow(window);
      RECT size{0, 0, ::MulDiv(normal_client_size_.cx, dpi, normal_dpi_),
                      ::MulDiv(normal_client_size_.cy, dpi, normal_dpi_)};
      if (!::AdjustWindowRectExForDpi(&size, static_cast<DWORD>(style), FALSE,
          static_cast<DWORD>(extended), dpi)) return rollback();
      fallback.right = fallback.left + size.right - size.left;
      fallback.bottom = fallback.top + size.bottom - size.top;
      MONITORINFO monitor{sizeof(MONITORINFO)};
      if (::GetMonitorInfo(::MonitorFromRect(&fallback, MONITOR_DEFAULTTONEAREST), &monitor)) {
        fallback = window_position::Clamp(fallback, monitor.rcWork);
      }
      if (!::SetWindowPos(window, nullptr, fallback.left, fallback.top,
          fallback.right-fallback.left, fallback.bottom-fallback.top,
          SWP_NOZORDER | SWP_NOACTIVATE | SWP_NOOWNERZORDER)) return rollback();
      if (normal_placement_.showCmd == SW_SHOWMAXIMIZED) ::ShowWindow(window, SW_MAXIMIZE);
    }
    if (width || height || requested_x || requested_y) {
      if (::IsZoomed(window) || ::IsIconic(window)) ::ShowWindow(window, SW_RESTORE);
      if (!::GetClientRect(window, &client)) return rollback();
      client.bottom -= CaptionInset(window);
      const UINT dpi = ::GetDpiForWindow(window);
      client_width = ::MulDiv(client.right, 96, dpi);
      client_height = ::MulDiv(client.bottom, 96, dpi);
      style = ::GetWindowLongPtr(window, GWL_STYLE);
    }
  }
  if ((!restoring && (entering || width || height || resize_policy_requested)) || width || height || requested_x || requested_y) {
    const UINT dpi = ::GetDpiForWindow(window);
    RECT bounds{0, 0, ::MulDiv(width.value_or(client_width), dpi, 96),
                     ::MulDiv(height.value_or(client_height), dpi, 96)};
    if (!::AdjustWindowRectExForDpi(&bounds, static_cast<DWORD>(style), FALSE,
        static_cast<DWORD>(extended), dpi)) return rollback();
    RECT previous{};
    if (!::GetWindowRect(window, &previous)) return rollback();
    const int outer_width = bounds.right - bounds.left;
    const int outer_height = bounds.bottom - bounds.top;
    RECT target{requested_x.value_or(previous.left), requested_y.value_or(previous.top), 0, 0};
    target.right = target.left + outer_width;
    target.bottom = target.top + outer_height;
    MONITORINFO monitor{sizeof(MONITORINFO)};
    const HMONITOR display = (requested_x || requested_y)
        ? ::MonitorFromRect(&target, MONITOR_DEFAULTTONEAREST)
        : ::MonitorFromWindow(window, MONITOR_DEFAULTTONEAREST);
    if (::GetMonitorInfo(display, &monitor)) {
      if (entering) {
        const auto automatic = window_position::Floating(monitor.rcWork, outer_width, outer_height, dpi);
        if (!requested_x) target.left = automatic.left;
        if (!requested_y) target.top = automatic.top;
        target.right = target.left + outer_width;
        target.bottom = target.top + outer_height;
      }
      target = window_position::Clamp(target, monitor.rcWork);
    }
    if (!::SetWindowPos(window, nullptr, target.left, target.top, outer_width, outer_height,
        SWP_NOZORDER | SWP_NOACTIVATE | SWP_NOOWNERZORDER)) return rollback();
    const UINT destination_dpi = ::GetDpiForWindow(window);
    if (destination_dpi != dpi) {
      RECT corrected{0, 0, ::MulDiv(width.value_or(client_width), destination_dpi, 96),
                           ::MulDiv(height.value_or(client_height), destination_dpi, 96)};
      if (!::AdjustWindowRectExForDpi(&corrected, static_cast<DWORD>(style), FALSE,
          static_cast<DWORD>(extended), destination_dpi)) return rollback();
      const int w = corrected.right - corrected.left, h = corrected.bottom - corrected.top;
      target.right = target.left + w;
      target.bottom = target.top + h;
      if (::GetMonitorInfo(display, &monitor)) {
        if (entering) {
          const auto automatic = window_position::Floating(monitor.rcWork, w, h, destination_dpi);
          if (!requested_x) target.left = automatic.left;
          if (!requested_y) target.top = automatic.top;
          target.right = target.left + w;
          target.bottom = target.top + h;
        }
        target = window_position::Clamp(target, monitor.rcWork);
      }
      if (!::SetWindowPos(window, nullptr, target.left, target.top, w, h,
          SWP_NOZORDER | SWP_NOACTIVATE | SWP_NOOWNERZORDER)) return rollback();
    }
  }
  if (entering) {
    normal_style_ = old_style & ~(WS_MAXIMIZE | WS_MINIMIZE);
    normal_extended_style_ = old_extended;
    normal_placement_ = placement;
    normal_bounds_ = initial_bounds;
    normal_client_size_ = initial_client_size;
    normal_dpi_ = initial_dpi;
  }
  floating_ = floating;
  return true;
}

bool WindowPresentation::PositionInitialWindow(HWND window) {
  POINT cursor{};
  const HMONITOR display = ::GetCursorPos(&cursor)
      ? ::MonitorFromPoint(cursor, MONITOR_DEFAULTTOPRIMARY)
      : ::MonitorFromWindow(nullptr, MONITOR_DEFAULTTOPRIMARY);
  MONITORINFO monitor{sizeof(MONITORINFO)};
  if (!::GetMonitorInfo(display, &monitor)) return false;
  // Moving while still hidden lets WM_DPICHANGED establish the destination DPI
  // before calculating the final size and position.
  if (!::SetWindowPos(window, nullptr, monitor.rcWork.left, monitor.rcWork.top,
      0, 0, SWP_NOSIZE | SWP_NOZORDER | SWP_NOACTIVATE)) return false;
  const UINT dpi = ::GetDpiForWindow(window);
  const auto rect = window_position::Initial(monitor.rcWork,
      ::MulDiv(1280, dpi, 96), ::MulDiv(720, dpi, 96), dpi);
  return ::SetWindowPos(window, nullptr, rect.left, rect.top,
      rect.right - rect.left, rect.bottom - rect.top,
      SWP_NOZORDER | SWP_NOACTIVATE) != FALSE;
}
