#pragma once

#include <windows.h>
#include <cmath>

namespace flutter_inappwebview_plugin {
// Flutter reports logical coordinates relative to its client area. The texture
// can look correct even when the HWND used by native popups is stale.
inline bool UpdateWebViewHostPosition(HWND flutter_view, HWND host,
                                     double x, double y, double scale,
                                     bool* moved = nullptr) {
  if (moved) *moved = false;
  if (!std::isfinite(x) || !std::isfinite(y) ||
      !std::isfinite(scale) || scale <= 0) return false;
  POINT target{static_cast<LONG>(std::lround(x * scale)),
               static_cast<LONG>(std::lround(y * scale))};
  POINT host_client{0, 0};
  RECT host_rect{};
  if (!::ClientToScreen(flutter_view, &target) ||
      !::ClientToScreen(host, &host_client) ||
      !::GetWindowRect(host, &host_rect)) return false;
  const HWND root = ::GetAncestor(flutter_view, GA_ROOT);
  const bool child = (::GetWindowLongPtrW(host, GWL_STYLE) & WS_CHILD) != 0;
  const bool topmost = (::GetWindowLongPtrW(root, GWL_EXSTYLE) & WS_EX_TOPMOST) != 0;
  const bool host_topmost = (::GetWindowLongPtrW(host, GWL_EXSTYLE) & WS_EX_TOPMOST) != 0;
  if (target.x == host_client.x && target.y == host_client.y &&
      (child || topmost == host_topmost)) return true;
  if (child) {
    // SetWindowPos takes parent-client coordinates for a child HWND. Topmost
    // belongs to the app's root; a child must not change sibling z-order.
    const HWND parent = ::GetParent(host);
    if (!parent || !::ScreenToClient(parent, &target)) return false;
  }
  // Use the host's actual non-client offset, independent of frame style/DPI.
  const bool success = ::SetWindowPos(host, child ? nullptr : (topmost ? HWND_TOPMOST : HWND_NOTOPMOST),
      target.x - (host_client.x - host_rect.left),
      target.y - (host_client.y - host_rect.top), 0, 0,
      SWP_NOSIZE | SWP_NOACTIVATE | SWP_NOOWNERZORDER |
          (child ? SWP_NOZORDER : 0)) != FALSE;
  if (moved) *moved = success;
  return success;
}
}
