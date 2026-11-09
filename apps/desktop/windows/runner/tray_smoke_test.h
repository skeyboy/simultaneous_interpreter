#ifndef RUNNER_TRAY_SMOKE_TEST_H_
#define RUNNER_TRAY_SMOKE_TEST_H_
#ifndef NDEBUG
#include <windows.h>
#include <string>
// Debug-only integration: actual WM_CLOSE and the shell callback handler.
void ScheduleTraySmokeTest(HWND window, const std::string& report_path, unsigned minimum_windows = 1);
#endif
#endif
