#include "../win32_window.h"

#include <cassert>
#include <crtdbg.h>
#include <cstdlib>
#include <iostream>

class TestWindow : public Win32Window {
 public:
  HWND content = nullptr;
  int activations = 0;
  int deactivations = 0;

 protected:
  bool OnCreate() override {
    content = CreateWindowW(L"EDIT", L"Focus target", WS_CHILD | WS_VISIBLE,
        0, 0, 200, 100, GetHandle(), nullptr, GetModuleHandleW(nullptr), nullptr);
    assert(content);
    SetChildContent(content);
    return true;
  }

  LRESULT MessageHandler(HWND window, UINT message, WPARAM wparam,
                         LPARAM lparam) noexcept override {
    if (message == WM_ACTIVATE) {
      if (LOWORD(wparam) == WA_INACTIVE) ++deactivations;
      else ++activations;
      // Fail deterministically instead of overflowing the stack if focus bounces.
      assert(activations + deactivations < 100);
    }
    return Win32Window::MessageHandler(window, message, wparam, lparam);
  }
};

int main() {
  _set_abort_behavior(0, _WRITE_ABORT_MSG | _CALL_REPORTFAULT);
  _CrtSetReportMode(_CRT_ASSERT, _CRTDBG_MODE_FILE);
  _CrtSetReportFile(_CRT_ASSERT, _CRTDBG_FILE_STDERR);
  TestWindow pinned;
  TestWindow other;
  assert(pinned.Create(L"Pinned activation regression", {100, 100}, {500, 360}));
  assert(other.Create(L"Other activation regression", {650, 100}, {500, 360}));
  pinned.Show();
  other.Show();
  RECT before{};
  assert(GetWindowRect(pinned.GetHandle(), &before));

  for (bool topmost : {false, true}) {
    assert(SetWindowPos(pinned.GetHandle(), topmost ? HWND_TOPMOST : HWND_NOTOPMOST,
        0, 0, 0, 0, SWP_NOMOVE | SWP_NOSIZE | SWP_NOACTIVATE | SWP_NOOWNERZORDER));
    SetActiveWindow(other.GetHandle());
    SetFocus(other.content);
    // Both ordinary and minimized deactivation must leave the new focus alone.
    for (bool minimized : {false, true}) {
      SendMessageW(pinned.GetHandle(), WM_ACTIVATE,
          MAKEWPARAM(WA_INACTIVE, minimized), reinterpret_cast<LPARAM>(other.GetHandle()));
      assert(GetFocus() == other.content);
      assert(GetActiveWindow() == other.GetHandle());
    }
    for (int i = 0; i < 10; ++i) {
      const int prior = pinned.activations + pinned.deactivations;
      SetActiveWindow(pinned.GetHandle());
      assert(GetFocus() == pinned.content);
      SetActiveWindow(other.GetHandle());
      assert(GetFocus() == other.content);
      assert(GetActiveWindow() == other.GetHandle());
      assert(pinned.activations + pinned.deactivations == prior + 2);
    }
    RECT after{};
    assert(GetWindowRect(pinned.GetHandle(), &after));
    assert(EqualRect(&before, &after));
    assert(((GetWindowLongPtrW(pinned.GetHandle(), GWL_EXSTYLE) & WS_EX_TOPMOST) != 0) == topmost);
  }
  std::cout << "Window activation passed: inactive/minimized focus, active child focus, "
      "40 window switches, stable bounds and topmost state\n";
}
