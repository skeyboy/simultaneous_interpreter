#pragma once

#include <windows.h>
#include <cmath>

namespace flutter_inappwebview_plugin {
// Flutter reports logical coordinates relative to its client area. The texture
// can look correct even when the separate HWND used by native popups is stale.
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
  const bool topmost = (::GetWindowLongPtrW(root, GWL_EXSTYLE) & WS_EX_TOPMOST) != 0;
  const bool host_topmost = (::GetWindowLongPtrW(host, GWL_EXSTYLE) & WS_EX_TOPMOST) != 0;
  if (target.x == host_client.x && target.y == host_client.y &&
      topmost == host_topmost) return true;
  // Use the host's actual non-client offset, independent of frame style/DPI.
  const bool success = ::SetWindowPos(host, topmost ? HWND_TOPMOST : HWND_NOTOPMOST,
      target.x - (host_client.x - host_rect.left),
      target.y - (host_client.y - host_rect.top), 0, 0,
      SWP_NOSIZE | SWP_NOACTIVATE | SWP_NOOWNERZORDER) != FALSE;
  if (moved) *moved = success;
  return success;
}
}
