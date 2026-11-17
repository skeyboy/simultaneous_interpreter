#include "update_security.h"
#include <shellapi.h>
#include <filesystem>
#include <string>
#include <cstdio>

namespace {
void Result(const std::wstring& directory, const char* state, const char* code) {
  const auto target = std::filesystem::path(directory) / L"result.json";
  const auto temporary = target.wstring() + L".tmp";
  FILE* file = nullptr;
  if (_wfopen_s(&file, temporary.c_str(), L"wb") != 0 || !file) return;
  fprintf(file, "{\"state\":\"%s\",\"code\":\"%s\"}", state, code);
  fflush(file); fclose(file);
  ::MoveFileExW(temporary.c_str(), target.c_str(), MOVEFILE_REPLACE_EXISTING | MOVEFILE_WRITE_THROUGH);
}
bool Launch(const std::wstring& file, const std::wstring& arguments, bool wait, DWORD& code) {
  std::wstring command = L"\"" + file + L"\" " + arguments;
  STARTUPINFOW startup{}; startup.cb = sizeof(startup);
  PROCESS_INFORMATION process{};
  const auto directory = std::filesystem::path(file).parent_path().wstring();
  if (!::CreateProcessW(file.c_str(), command.data(), nullptr, nullptr, FALSE, 0,
      nullptr, directory.c_str(), &startup, &process)) return false;
  ::CloseHandle(process.hThread);
  if (wait) { ::WaitForSingleObject(process.hProcess, INFINITE); ::GetExitCodeProcess(process.hProcess, &code); }
  ::CloseHandle(process.hProcess);
  return true;
}
}
int WINAPI wWinMain(HINSTANCE, HINSTANCE, wchar_t*, int) {
  int count = 0;
  auto** arguments = ::CommandLineToArgvW(::GetCommandLineW(), &count);
  if (!arguments || count != 5) { if (arguments) ::LocalFree(arguments); return 1; }
  HANDLE pipe = reinterpret_cast<HANDLE>(_wcstoui64(arguments[1], nullptr, 10));
  HANDLE ready = reinterpret_cast<HANDLE>(_wcstoui64(arguments[2], nullptr, 10));
  HANDLE parent = reinterpret_cast<HANDLE>(_wcstoui64(arguments[3], nullptr, 10));
  HANDLE lock = reinterpret_cast<HANDLE>(_wcstoui64(arguments[4], nullptr, 10));
  ::LocalFree(arguments);
  app_update::Handoff request{};
  DWORD received = 0;
  const bool read = ::ReadFile(pipe, &request, sizeof(request), &received, nullptr) && received == sizeof(request);
  ::CloseHandle(pipe);
  if (!read || request.magic != 0x53495531 || request.package[app_update::kPathSize - 1] ||
      request.restart[app_update::kPathSize - 1] || request.directory[app_update::kPathSize - 1] ||
      request.sha256[64] || request.signers[1023]) return 2;
  // ACK only after retaining the actual process handle and reading the full job.
  if (!::SetEvent(ready)) return 3;
  ::CloseHandle(ready);
  if (::WaitForSingleObject(parent, 60000) != WAIT_OBJECT_0) {
    Result(request.directory, "failed", "APP_EXIT_TIMEOUT");
    ::CloseHandle(parent); ::CloseHandle(lock); return 4;
  }
  ::CloseHandle(parent);
  if (app_update::HasOtherAppInstance(request.restart, ::GetCurrentProcessId())) {
    Result(request.directory, "failed", "APP_BUSY");
    ::CloseHandle(lock);
    DWORD ignored = 0; Launch(request.restart, L"", false, ignored);
    return 6;
  }
  HANDLE package = ::CreateFileW(request.package, GENERIC_READ, FILE_SHARE_READ,
      nullptr, OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL, nullptr);
  if (package == INVALID_HANDLE_VALUE || app_update::HashFile(package) != request.sha256 ||
      !app_update::VerifyPublisher(request.package, request.signers)) {
    if (package != INVALID_HANDLE_VALUE) ::CloseHandle(package);
    Result(request.directory, "failed", "PACKAGE_SIGNATURE_INVALID");
    ::CloseHandle(lock);
    ::MessageBoxW(nullptr, L"The update package could not be verified. Download the update again.", L"Application update", MB_OK | MB_ICONERROR);
    DWORD ignored = 0; Launch(request.restart, L"", false, ignored);
    return 5;
  }
  // Keep the verified file open without write/delete sharing until Setup exits.
  const auto log = (std::filesystem::path(request.directory) / L"install.log").wstring();
  DWORD code = 0;
  const bool launched = Launch(request.package,
      L"/APPUPDATE=1 /NORESTART /NORESTARTAPPLICATIONS /RESTARTEXITCODE=3010 /LOG=\"" + log + L"\"", true, code);
  ::CloseHandle(package);
  if (!launched) Result(request.directory, "failed", "INSTALLER_LAUNCH_FAILED");
  else if (code == 3010) Result(request.directory, "awaitingRestart", "SYSTEM_RESTART_REQUIRED");
  else if (code == 0) Result(request.directory, "completed", "OK");
  else if (code == 2 || code == 5) Result(request.directory, "cancelled", "INSTALL_CANCELLED");
  else Result(request.directory, "failed", "INSTALL_FAILED");
  ::CloseHandle(lock);
  if (code != 3010) { DWORD ignored = 0; Launch(request.restart, L"", false, ignored); }
  return 0;
}
