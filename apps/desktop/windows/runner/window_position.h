#ifndef RUNNER_WINDOW_POSITION_H_
#define RUNNER_WINDOW_POSITION_H_

#include <windows.h>
#include <algorithm>

namespace window_position {
constexpr int kMarginDip = 24;
inline RECT Clamp(RECT rect, RECT work) {
  const LONG width = rect.right - rect.left, height = rect.bottom - rect.top;
  rect.left = std::max(work.left, std::min(rect.left, work.right - width));
  rect.top = std::max(work.top, std::min(rect.top, work.bottom - height));
  rect.right = rect.left + width;
  rect.bottom = rect.top + height;
  return rect;
}
inline RECT Floating(RECT work, int width, int height, UINT dpi) {
  const int margin = ::MulDiv(kMarginDip, dpi, 96);
  RECT rect{work.right - margin - width, work.top + margin,
            work.right - margin, work.top + margin + height};
  return Clamp(rect, work);
}
inline RECT Initial(RECT work, int width, int height, UINT dpi) {
  const int margin = ::MulDiv(kMarginDip, dpi, 96);
  width = std::max(1, std::min<int>(width, work.right - work.left - 2 * margin));
  height = std::max(1, std::min<int>(height, work.bottom - work.top - 2 * margin));
  const LONG x = work.left + (work.right - work.left - width) / 2;
  const LONG y = work.top + ::MulDiv(work.bottom - work.top - height, 40, 100);
  return {x, y, x + width, y + height};
}
}  // namespace window_position

#endif
