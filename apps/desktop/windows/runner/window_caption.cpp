#include "window_caption.h"

#include <commctrl.h>
#include <dwmapi.h>
#include <windowsx.h>
#include <algorithm>
#include <cmath>

namespace {
constexpr int kRefreshButton = 0x5348;
int Dip(HWND window, int value) {
  return ::MulDiv(value, ::GetDpiForWindow(window), 96);
}
LRESULT CALLBACK RefreshButtonProc(HWND window, UINT message, WPARAM wparam,
    LPARAM lparam, UINT_PTR id, DWORD_PTR data) {
  if (message == WM_MOUSEMOVE) {
    TRACKMOUSEEVENT tracking{sizeof(tracking), TME_LEAVE, window, 0};
    ::TrackMouseEvent(&tracking);
    ::InvalidateRect(window, nullptr, FALSE);
  } else if (message == WM_MOUSELEAVE) {
    ::InvalidateRect(window, nullptr, FALSE);
  } else if (message == WM_NCDESTROY) {
    ::RemoveWindowSubclass(window, RefreshButtonProc, id);
  }
  return ::DefSubclassProc(window, message, wparam, lparam);
}
}

void WindowCaption::Initialize(HWND window, std::function<void()> refresh) {
  window_ = window;
  refresh_ = std::move(refresh);
  ::SetPropW(window_, L"Interpreter.RefreshCaption", reinterpret_cast<HANDLE>(1));
  button_ = ::CreateWindowExW(0, L"BUTTON", label_.c_str(),
      WS_CHILD | WS_VISIBLE | WS_DISABLED | BS_OWNERDRAW | BS_NOTIFY,
      0, 0, 0, 0, window_, reinterpret_cast<HMENU>(static_cast<INT_PTR>(kRefreshButton)),
      ::GetModuleHandleW(nullptr), nullptr);
  ::SetWindowSubclass(button_, RefreshButtonProc, 1, 0);
  INITCOMMONCONTROLSEX controls{sizeof(controls), ICC_WIN95_CLASSES};
  ::InitCommonControlsEx(&controls);
  tooltip_ = ::CreateWindowExW(WS_EX_TOPMOST, TOOLTIPS_CLASSW, nullptr,
      WS_POPUP | TTS_ALWAYSTIP | TTS_NOPREFIX, CW_USEDEFAULT, CW_USEDEFAULT,
      CW_USEDEFAULT, CW_USEDEFAULT, window_, nullptr, ::GetModuleHandleW(nullptr), nullptr);
  TOOLINFOW tool{sizeof(tool)};
  tool.uFlags = TTF_IDISHWND | TTF_SUBCLASS;
  tool.hwnd = window_;
  tool.uId = reinterpret_cast<UINT_PTR>(button_);
  tool.lpszText = label_.data();
  ::SendMessageW(tooltip_, TTM_ADDTOOLW, 0, reinterpret_cast<LPARAM>(&tool));
  ::SetWindowPos(window_, nullptr, 0, 0, 0, 0,
      SWP_NOMOVE | SWP_NOSIZE | SWP_NOZORDER | SWP_NOACTIVATE | SWP_FRAMECHANGED);
  Layout();
}

void WindowCaption::SetRefreshEnabled(bool enabled) {
  if (button_) {
    ::EnableWindow(button_, enabled);
    ::InvalidateRect(button_, nullptr, FALSE);
  }
}

void WindowCaption::SetRefreshLabel(std::wstring label) {
  if (label.empty()) return;
  label_ = std::move(label);
  ::SetWindowTextW(button_, label_.c_str());
  TOOLINFOW tool{sizeof(tool)};
  tool.hwnd = window_;
  tool.uId = reinterpret_cast<UINT_PTR>(button_);
  tool.lpszText = label_.data();
  ::SendMessageW(tooltip_, TTM_UPDATETIPTEXTW, 0, reinterpret_cast<LPARAM>(&tool));
}

void WindowCaption::Layout() {
  const int height = CaptionInset(window_);
  ::ShowWindow(button_, height ? SW_SHOWNA : SW_HIDE);
  MARGINS margins{0, 0, height, 0};
  ::DwmExtendFrameIntoClientArea(window_, &margins);
  if (!height) return;
  RECT client{}, buttons{}, bounds{};
  ::GetClientRect(window_, &client);
  ::GetWindowRect(window_, &bounds);
  POINT origin{};
  ::ClientToScreen(window_, &origin);
  // DWM reports the actual system-button cluster, including maximized and
  // per-monitor DPI layouts. Never assume three fixed physical-pixel widths.
  int right = client.right - Dip(window_, 138);
  if (SUCCEEDED(::DwmGetWindowAttribute(window_, DWMWA_CAPTION_BUTTON_BOUNDS,
                                       &buttons, sizeof(buttons))) && buttons.right > buttons.left) {
    right = bounds.left + buttons.left - origin.x;
  }
  const int width = Dip(window_, 36);
  ::SetWindowPos(button_, HWND_TOP, std::max(0, right - width), 0,
      width, height, SWP_NOACTIVATE);
  RECT header{0, 0, client.right, height};
  ::InvalidateRect(window_, &header, FALSE);
}

void WindowCaption::PaintButton(const DRAWITEMSTRUCT& item) {
  const bool disabled = (item.itemState & ODS_DISABLED) != 0;
  POINT cursor{};
  ::GetCursorPos(&cursor);
  ::ScreenToClient(button_, &cursor);
  const bool hovered = ::PtInRect(&item.rcItem, cursor) != FALSE;
  const auto background = ::CreateSolidBrush(
      hovered && !disabled ? RGB(48,48,48) : RGB(32,32,32));
  ::FillRect(item.hDC, &item.rcItem, background);
  ::DeleteObject(background);
  const int cx = (item.rcItem.left + item.rcItem.right) / 2;
  const int cy = (item.rcItem.top + item.rcItem.bottom) / 2;
  // System caption glyphs occupy roughly 10 DIPs, including maximize/close.
  const double radius = Dip(window_, 5);
  POINT arc[33]{};
  // Clockwise arc ending at the upper right, matching the reference icon.
  for (int i = 0; i <= 32; ++i) {
    const double angle = (35.0 + i * 285.0 / 32.0) * 3.141592653589793 / 180.0;
    arc[i] = {cx + static_cast<LONG>(std::lround(radius * std::cos(angle))),
              cy - static_cast<LONG>(std::lround(radius * std::sin(angle)))};
  }
  const auto pen = ::CreatePen(PS_SOLID, std::max(1, Dip(window_, 1)),
      disabled ? RGB(100,100,100) : RGB(205,205,205));
  const auto old = ::SelectObject(item.hDC, pen);
  ::Polyline(item.hDC, arc, 33);
  POINT arrow[]{{arc[0].x - Dip(window_, 3), arc[0].y}, arc[0],
                {arc[0].x, arc[0].y - Dip(window_, 3)}};
  ::Polyline(item.hDC, arrow, 3);
  ::SelectObject(item.hDC, old);
  ::DeleteObject(pen);
}

std::optional<LRESULT> WindowCaption::HandleMessage(UINT message, WPARAM wparam, LPARAM lparam) {
  if (!window_) return std::nullopt;
  const int height = CaptionInset(window_);
  switch (message) {
    case WM_NCCALCSIZE:
      if (height && wparam) {
        const LONG top = reinterpret_cast<NCCALCSIZE_PARAMS*>(lparam)->rgrc[0].top;
        const auto result = ::DefWindowProcW(window_, message, wparam, lparam);
        // A maximized outer window extends above the monitor work area by
        // its resize border. Keep that invisible border outside the client
        // caption, just as DefWindowProc does for the other three edges.
        const int border = ::IsZoomed(window_) ?
            ::GetSystemMetricsForDpi(SM_CYFRAME, ::GetDpiForWindow(window_)) +
            ::GetSystemMetricsForDpi(SM_CXPADDEDBORDER, ::GetDpiForWindow(window_)) : 0;
        reinterpret_cast<NCCALCSIZE_PARAMS*>(lparam)->rgrc[0].top = top + border;
        return result;
      }
      break;
    case WM_NCHITTEST:
      if (height) {
        LRESULT hit = 0;
        if (::DwmDefWindowProc(window_, message, wparam, lparam, &hit)) return hit;
        hit = ::DefWindowProcW(window_, message, wparam, lparam);
        if (hit != HTCLIENT) return hit;
        POINT point{GET_X_LPARAM(lparam), GET_Y_LPARAM(lparam)};
        ::ScreenToClient(window_, &point);
        const int border = ::GetSystemMetricsForDpi(SM_CYFRAME, ::GetDpiForWindow(window_)) +
            ::GetSystemMetricsForDpi(SM_CXPADDEDBORDER, ::GetDpiForWindow(window_));
        if (!::IsZoomed(window_) && point.y < border) return HTTOP;
        if (point.y < height) {
          RECT button{};
          ::GetWindowRect(button_, &button);
          POINT screen{GET_X_LPARAM(lparam), GET_Y_LPARAM(lparam)};
          return ::PtInRect(&button, screen) ? HTCLIENT : HTCAPTION;
        }
      }
      break;
    case WM_NCMOUSELEAVE: {
      LRESULT ignored = 0;
      ::DwmDefWindowProc(window_, message, wparam, lparam, &ignored);
      break;
    }
    case WM_SIZE:
    case WM_STYLECHANGED:
    case WM_DPICHANGED:
    case WM_THEMECHANGED:
    case WM_DWMCOMPOSITIONCHANGED:
      Layout();
      break;
    case WM_ACTIVATE:
    case WM_SETTEXT:
      ::InvalidateRect(window_, nullptr, FALSE);
      break;
    case WM_DRAWITEM:
      if (wparam == kRefreshButton) {
        PaintButton(*reinterpret_cast<DRAWITEMSTRUCT*>(lparam));
        return TRUE;
      }
      break;
    case WM_COMMAND:
      if (LOWORD(wparam) == kRefreshButton && HIWORD(wparam) == BN_CLICKED) {
        if (::IsWindowEnabled(button_) && height && refresh_) refresh_();
        return 0;
      }
      break;
    case WM_PAINT:
      if (height) {
        PAINTSTRUCT paint{};
        const auto dc = ::BeginPaint(window_, &paint);
        RECT client{};
        ::GetClientRect(window_, &client);
        RECT header{0, 0, client.right, height};
        const auto background = ::CreateSolidBrush(RGB(32,32,32));
        ::FillRect(dc, &header, background);
        ::DeleteObject(background);
        RECT button{};
        ::GetWindowRect(button_, &button);
        POINT right{button.left, button.top};
        ::ScreenToClient(window_, &right);
        header.left = Dip(window_, 12);
        header.right = right.x - Dip(window_, 8);
        wchar_t title[512]{};
        ::GetWindowTextW(window_, title, 512);
        NONCLIENTMETRICSW metrics{sizeof(metrics)};
        ::SystemParametersInfoForDpi(SPI_GETNONCLIENTMETRICS, sizeof(metrics),
            &metrics, 0, ::GetDpiForWindow(window_));
        const auto font = ::CreateFontIndirectW(&metrics.lfCaptionFont);
        const auto old = ::SelectObject(dc, font);
        ::SetBkMode(dc, TRANSPARENT);
        ::SetTextColor(dc, ::GetForegroundWindow() == window_ ? RGB(220,220,220) : RGB(140,140,140));
        ::DrawTextW(dc, title, -1, &header, DT_SINGLELINE | DT_VCENTER | DT_END_ELLIPSIS | DT_NOPREFIX);
        ::SelectObject(dc, old);
        ::DeleteObject(font);
        ::EndPaint(window_, &paint);
        return 0;
      }
      break;
    case WM_DESTROY:
      if (tooltip_) ::DestroyWindow(tooltip_);
      ::RemovePropW(window_, L"Interpreter.RefreshCaption");
      window_ = button_ = tooltip_ = nullptr;
      break;
  }
  return std::nullopt;
}
