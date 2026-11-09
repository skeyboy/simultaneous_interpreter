#include "tray_smoke_test.h"
#ifndef NDEBUG
#include <shellapi.h>
#include <fstream>
#include <vector>
#include "tray_icon.h"
namespace {
std::string report_path;
unsigned expected_windows = 1;
unsigned attempts = 0;
unsigned stage = 0;
unsigned stable_checks = 0;
std::vector<HWND> original_windows;
bool hidden = false;
bool icon_present = false;
struct SecondaryState { HWND window; RECT bounds; bool topmost; };
std::vector<SecondaryState> secondary;
bool SecondaryUnchanged() {
  for (const auto& saved : secondary) {
    RECT now{};
    ::GetWindowRect(saved.window, &now);
    const bool pinned = (::GetWindowLongPtrW(saved.window, GWL_EXSTYLE) & WS_EX_TOPMOST) != 0;
    if (!::IsWindow(saved.window) || !::IsWindowVisible(saved.window) ||
        !::EqualRect(&now, &saved.bounds) || pinned != saved.topmost) return false;
  }
  return true;
}

std::vector<HWND> AppWindows() {
  std::vector<HWND> windows;
  ::EnumWindows([](HWND window, LPARAM data) -> BOOL {
    DWORD pid = 0;
    ::GetWindowThreadProcessId(window, &pid);
    wchar_t name[128]{};
    ::GetClassNameW(window, name, 128);
    if (pid == ::GetCurrentProcessId() && wcscmp(name, L"FLUTTER_RUNNER_WIN32_WINDOW") == 0) {
      reinterpret_cast<std::vector<HWND>*>(data)->push_back(window);
    }
    return TRUE;
  }, reinterpret_cast<LPARAM>(&windows));
  return windows;
}
HWND TrayHost() {
  HWND found = nullptr;
  ::EnumWindows([](HWND window, LPARAM data) -> BOOL {
    DWORD pid = 0;
    ::GetWindowThreadProcessId(window, &pid);
    wchar_t name[128]{};
    ::GetClassNameW(window, name, 128);
    if (pid == ::GetCurrentProcessId() && wcscmp(name, L"InterpreterTrayHost") == 0) {
      *reinterpret_cast<HWND*>(data) = window;
      return FALSE;
    }
    return TRUE;
  }, reinterpret_cast<LPARAM>(&found));
  return found;
}
bool AllVisible(bool visible) {
  if (original_windows.empty()) return false;
  for (HWND window : original_windows) {
    if (!::IsWindow(window) || (::IsWindowVisible(window) != FALSE) != visible) return false;
  }
  return true;
}
void Finish(HWND window, UINT_PTR timer, bool restored) {
  ::KillTimer(window, timer);
  const bool passed = original_windows.size() >= expected_windows && hidden && restored && icon_present;
  std::ofstream report(report_path);
  report << "{\"windowsBefore\":" << original_windows.size()
         << ",\"mainHiddenOtherWindowsUnchanged\":" << (hidden ? "true" : "false")
         << ",\"trayIconPresent\":" << (icon_present ? "true" : "false")
         << ",\"sameWindowsRestored\":" << (restored ? "true" : "false")
         << ",\"passed\":" << (passed ? "true" : "false") << "}";
  report.close();
  ::SendMessageW(window, WM_CLOSE, 0, 0);
  ::PostMessageW(window, TrayIcon::kExit, 0, 0);
}
void CALLBACK Run(HWND window, UINT, UINT_PTR timer, DWORD) {
  if (stage == 0) {
    // Exercise exactly the title-bar / Alt+F4 system-command path.
    if (!::IsWindowVisible(window)) {
      ::SendMessageW(TrayHost(), TrayIcon::kCallback, 0, MAKELPARAM(NIN_SELECT, 1));
    }
    original_windows = AppWindows();
    if (original_windows.size() < expected_windows || !AllVisible(true)) {
      if (++attempts < 12) return;
      Finish(window, timer, false);
      return;
    }
    if (++stable_checks < 3) return; // Let async per-window smoke checks settle.
    NOTIFYICONIDENTIFIER icon{};
    icon.cbSize = sizeof(icon); icon.hWnd = TrayHost(); icon.uID = 1;
    RECT bounds{};
    icon_present = SUCCEEDED(::Shell_NotifyIconGetRect(&icon, &bounds));
    for (HWND other : original_windows) {
      if (other == window) continue;
      RECT secondary_bounds{}; ::GetWindowRect(other, &secondary_bounds);
      secondary.push_back({other, secondary_bounds, (::GetWindowLongPtrW(other, GWL_EXSTYLE) & WS_EX_TOPMOST) != 0});
    }
    ::SendMessageW(window, WM_SYSCOMMAND, SC_CLOSE, 0);
    stage = 1;
    return; // Must survive subsequent message-loop turns, not just SendMessage.
  }
  if (stage == 1) {
    hidden = ::IsWindow(window) && !::IsWindowVisible(window) && SecondaryUnchanged();
    ::SendMessageW(window, WM_CLOSE, 0, 0); // Repeated close remains idempotent.
    ::SendMessageW(TrayHost(), TrayIcon::kCallback, 0, MAKELPARAM(NIN_SELECT, 1));
    stage = 2;
    return;
  }
  Finish(window, timer, AllVisible(true) && SecondaryUnchanged());
}
}
void ScheduleTraySmokeTest(HWND window, const std::string& path, unsigned minimum_windows) {
  report_path = path;
  expected_windows = minimum_windows;
  ::SetTimer(window, 1701, 1500, Run);
}
#endif

