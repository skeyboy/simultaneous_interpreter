#include <flutter/dart_project.h>
#include <flutter/flutter_view_controller.h>
#include <windows.h>
#include <fstream>
#include <filesystem>

#include "flutter_window.h"
#include "utils.h"
#include "app_branding.h"
#include "tray_smoke_test.h"
#include "update_security.h"

namespace { std::wstring instance_identity; }
const std::wstring& InterpreterInstanceIdentity() { return instance_identity; }

int APIENTRY wWinMain(_In_ HINSTANCE instance, _In_opt_ HINSTANCE prev,
                      _In_ wchar_t *command_line, _In_ int show_command) {
  wchar_t executable[MAX_PATH]{};
  ::GetModuleFileNameW(nullptr, executable, MAX_PATH);
  // A helper may outlive the old Flutter process. Do not open locked app files
  // or create a second update owner while installation is in progress.
  if (app_update::UpdateActive(app_update::ExecutablePath())) return EXIT_SUCCESS;
  std::string profile;
  std::ifstream profile_file(std::filesystem::path(executable).parent_path() / "runtime-profile.txt");
  std::getline(profile_file, profile);
  if (profile.empty() || profile.size() > 80 || profile.find_first_not_of("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-_") != std::string::npos) profile = "default";
#ifndef NDEBUG
  const std::wstring mode = L"debug-";
#else
  const std::wstring mode = L"release-";
#endif
  const std::wstring identity = L"SimultaneousInterpreter-" + mode + std::wstring(profile.begin(), profile.end());
  instance_identity = identity;
  const HANDLE instance_mutex = ::CreateMutexW(nullptr, FALSE, (L"Local\\" + identity).c_str());
  if (!instance_mutex) return EXIT_FAILURE;
  if (::GetLastError() == ERROR_ALREADY_EXISTS) {
    ::EnumWindows([](HWND hwnd, LPARAM parameter) -> BOOL {
      const auto* key = reinterpret_cast<const std::wstring*>(parameter);
      if (!::GetPropW(hwnd, key->c_str())) return TRUE;
      DWORD pid = 0; ::GetWindowThreadProcessId(hwnd, &pid);
      ::AllowSetForegroundWindow(pid);
      ::PostMessageW(hwnd, WM_APP + 73, 0, 0);
      return FALSE;
    }, reinterpret_cast<LPARAM>(&identity));
    ::CloseHandle(instance_mutex);
    return EXIT_SUCCESS;
  }
  // Attach to console when present (e.g., 'flutter run') or create a
  // new console when running with a debugger.
  if (!::AttachConsole(ATTACH_PARENT_PROCESS) && ::IsDebuggerPresent()) {
    CreateAndAttachConsole();
  }

  // Initialize COM, so that it is available for use in the library and/or
  // plugins.
  ::CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);

  flutter::DartProject project(L"data");

  std::vector<std::string> command_line_arguments =
      GetCommandLineArguments();

#ifndef NDEBUG
  std::string tray_report;
  unsigned tray_windows = 1;
  for (const auto& argument : command_line_arguments) {
    const std::string prefix = "--tray-smoke-report=";
    if (argument.rfind(prefix, 0) == 0) tray_report = argument.substr(prefix.size());
    const std::string count_prefix = "--tray-smoke-windows=";
    if (argument.rfind(count_prefix, 0) == 0 && argument.size() == count_prefix.size() + 1 &&
        argument.back() >= '1' && argument.back() <= '9') tray_windows = argument.back() - '0';
  }
#endif

  project.set_dart_entrypoint_arguments(std::move(command_line_arguments));

  FlutterWindow window(project);
  Win32Window::Point origin(10, 10);
  Win32Window::Size size(1280, 720);
  if (!window.Create(AppBrandName(), origin, size)) {
    return EXIT_FAILURE;
  }
  window.SetQuitOnClose(false); // Application lifetime belongs to the tray exit command.
#ifndef NDEBUG
  if (!tray_report.empty()) ScheduleTraySmokeTest(window.GetHandle(), tray_report, tray_windows);
#endif

  ::MSG msg;
  while (::GetMessage(&msg, nullptr, 0, 0)) {
    ::TranslateMessage(&msg);
    ::DispatchMessage(&msg);
  }

  ::CoUninitialize();
  ::CloseHandle(instance_mutex);
  return EXIT_SUCCESS;
}
