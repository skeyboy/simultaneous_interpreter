#include "../win32_window.h"
#include "../window_presentation.h"
#include <windowsx.h>
#include <cassert>
#include <crtdbg.h>
#include <iostream>
#include <dwmapi.h>
#include <fstream>
#include <cstring>
#include <algorithm>

void InspectCaption(HWND window, const char* name) {
  wchar_t directory[MAX_PATH]{};
  const bool capture = ::GetEnvironmentVariableW(L"SI_CAPTION_SNAPSHOTS", directory, MAX_PATH) != 0;
  const bool was_topmost = (::GetWindowLongPtrW(window, GWL_EXSTYLE) & WS_EX_TOPMOST) != 0;
  if (capture) ::SetWindowPos(window, HWND_TOPMOST, 0, 0, 0, 0, SWP_NOMOVE | SWP_NOSIZE | SWP_NOACTIVATE);
  ::RedrawWindow(window, nullptr, nullptr, RDW_INVALIDATE | RDW_UPDATENOW | RDW_ALLCHILDREN);
  const auto deadline = ::GetTickCount64() + 200;
  while (::GetTickCount64() < deadline) {
    MSG message{};
    while (::PeekMessageW(&message, nullptr, 0, 0, PM_REMOVE)) {
      ::TranslateMessage(&message);
      ::DispatchMessageW(&message);
    }
    ::MsgWaitForMultipleObjects(0, nullptr, FALSE, 10, QS_ALLINPUT);
  }
  ::DwmFlush();
  RECT bounds{}, buttons{}, refresh{};
  ::GetWindowRect(window, &bounds);
  ::GetWindowRect(::GetDlgItem(window, 0x5348), &refresh);
  assert(SUCCEEDED(::DwmGetWindowAttribute(window, DWMWA_CAPTION_BUTTON_BOUNDS, &buttons, sizeof(buttons))));
  ::OffsetRect(&buttons, bounds.left, bounds.top);
  MONITORINFO monitor{sizeof(monitor)};
  ::GetMonitorInfoW(::MonitorFromWindow(window, MONITOR_DEFAULTTONEAREST), &monitor);
  POINT origin{};
  ::ClientToScreen(window, &origin);
  std::cout << name << ": DPI=" << GetDpiForWindow(window) << " clientY=" << origin.y
      << " systemY=" << buttons.top << "," << buttons.bottom
      << " refreshY=" << refresh.top << "," << refresh.bottom << std::endl;
  const LONG visible_top = std::max(buttons.top, monitor.rcWork.top);
  assert(refresh.top >= monitor.rcWork.top);
  assert(std::abs((refresh.top + refresh.bottom) - (visible_top + buttons.bottom)) <= 2);
  // Optional real DWM screenshots for visual comparison (no desktop input).
  if (!capture) return;
  const int width = ::MulDiv(240, ::GetDpiForWindow(window), 96);
  const int height = ::MulDiv(48, ::GetDpiForWindow(window), 96);
  const int x = std::min(bounds.right, monitor.rcMonitor.right) - width;
  const int y = std::max(bounds.top, monitor.rcMonitor.top);
  const auto screen = ::GetDC(nullptr);
  const auto memory = ::CreateCompatibleDC(screen);
  BITMAPINFO info{};
  info.bmiHeader = {sizeof(BITMAPINFOHEADER), width, -height, 1, 32, BI_RGB};
  void* pixels = nullptr;
  const auto bitmap = ::CreateDIBSection(screen, &info, DIB_RGB_COLORS, &pixels, nullptr, 0);
  const auto previous = ::SelectObject(memory, bitmap);
  ::BitBlt(memory, 0, 0, width, height, screen, x, y, SRCCOPY);
  BITMAPFILEHEADER header{};
  header.bfType = 0x4d42;
  header.bfOffBits = sizeof(header) + sizeof(info.bmiHeader);
  header.bfSize = header.bfOffBits + width * height * 4;
  const std::wstring filename = std::wstring(directory) + L"/" + std::wstring(name, name + strlen(name)) + L".bmp";
  std::ofstream file(filename, std::ios::binary);
  file.write(reinterpret_cast<const char*>(&header), sizeof(header));
  file.write(reinterpret_cast<const char*>(&info.bmiHeader), sizeof(info.bmiHeader));
  file.write(static_cast<const char*>(pixels), width * height * 4);
  ::SelectObject(memory, previous);
  ::DeleteObject(bitmap);
  ::DeleteDC(memory);
  ::ReleaseDC(nullptr, screen);
  if (!was_topmost) ::SetWindowPos(window, HWND_NOTOPMOST, 0, 0, 0, 0, SWP_NOMOVE | SWP_NOSIZE | SWP_NOACTIVATE);
}

class CaptionTestWindow : public Win32Window {
 public:
  int refreshes = 0;
  void InstallCaption() {
    caption_.Initialize(GetHandle(), [this]() { ++refreshes; });
    caption_.SetRefreshLabel(L"Refresh test page");
  }
  void EnableRefresh(bool enabled) { caption_.SetRefreshEnabled(enabled); }
};

int main() {
  _set_abort_behavior(0, _WRITE_ABORT_MSG | _CALL_REPORTFAULT);
  _CrtSetReportMode(_CRT_ASSERT, _CRTDBG_MODE_FILE);
  _CrtSetReportFile(_CRT_ASSERT, _CRTDBG_FILE_STDERR);
  SetProcessDpiAwarenessContext(DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE_V2);
  CaptionTestWindow window;
  assert(window.Create(L"Caption regression", {100,100}, {800,600}));
  const auto before = window.GetClientArea();
  window.InstallCaption();
  window.Show();
  UpdateWindow(window.GetHandle());
  const auto after = window.GetClientArea();
  assert(after.bottom - after.top == before.bottom - before.top);
  const HWND button = GetDlgItem(window.GetHandle(), 0x5348);
  assert(button && IsWindowVisible(button) && !IsWindowEnabled(button));
  SendMessageW(button, BM_CLICK, 0, 0);
  assert(window.refreshes == 0);
  window.EnableRefresh(true);
  InspectCaption(window.GetHandle(), "normal");
  SendMessageW(button, BM_CLICK, 0, 0);
  assert(window.refreshes == 1);
  RECT button_bounds{};
  GetWindowRect(button, &button_bounds);
  // The button is in the extended caption; its click region is not draggable.
  assert(SendMessageW(window.GetHandle(), WM_NCHITTEST, 0,
      MAKELPARAM((button_bounds.left+button_bounds.right)/2,
                 (button_bounds.top+button_bounds.bottom)/2)) == HTCLIENT);
  WindowPresentation presentation;
  assert(presentation.SetSize(window.GetHandle(), 620, 400, false, true));
  auto content = window.GetClientArea();
  const UINT dpi = GetDpiForWindow(window.GetHandle());
  assert(MulDiv(content.bottom-content.top, 96, dpi) == 400);
  assert(presentation.SetSize(window.GetHandle(), 640, std::nullopt, false, true));
  content = window.GetClientArea();
  assert(MulDiv(content.bottom-content.top, 96, dpi) == 400);
  for (int i = 0; i < 3; ++i) {
    assert(presentation.SetSize(window.GetHandle(), 360, 240, true, false));
    assert(CaptionInset(window.GetHandle()) == 0 && !IsWindowVisible(button));
    SendMessageW(button, BM_CLICK, 0, 0);
    assert(window.refreshes == 1);
    assert(presentation.SetSize(window.GetHandle(), std::nullopt, std::nullopt, false, true));
    assert(CaptionInset(window.GetHandle()) > 0 && IsWindowVisible(button));
    content = window.GetClientArea();
    assert(MulDiv(content.bottom-content.top, 96, dpi) == 400);
  }
  ShowWindow(window.GetHandle(), SW_MAXIMIZE);
  assert(IsZoomed(window.GetHandle()) && IsWindowVisible(button));
  InspectCaption(window.GetHandle(), "maximized");
  SendMessageW(button, BM_CLICK, 0, 0);
  assert(window.refreshes == 2);
  ShowWindow(window.GetHandle(), SW_MINIMIZE);
  assert(IsIconic(window.GetHandle()));
  ShowWindow(window.GetHandle(), SW_RESTORE);
  ShowWindow(window.GetHandle(), SW_SHOWNORMAL);
  InspectCaption(window.GetHandle(), "restored");
  window.EnableRefresh(false);
  SendMessageW(button, BM_CLICK, 0, 0);
  assert(window.refreshes == 2);
  std::cout << "Caption passed: refresh routing/disabled state, preserved viewport, width-only resize, "
      "three floating round trips, maximize/minimize/restore and button hit testing\n";
}
