#include "update_security.h"
#include <shellapi.h>
#include <filesystem>
#include <string>
#include <cstdio>
#include <cwchar>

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
bool Launch(const std::wstring& file, const std::wstring& arguments, bool wait, DWORD& code, HANDLE* retained = nullptr) {
  std::wstring command = L"\"" + file + L"\" " + arguments;
  STARTUPINFOW startup{}; startup.cb = sizeof(startup);
  startup.dwFlags = STARTF_USESHOWWINDOW;
  startup.wShowWindow = SW_SHOWNORMAL;
  PROCESS_INFORMATION process{};
  const auto directory = std::filesystem::path(file).parent_path().wstring();
  if (!::CreateProcessW(file.c_str(), command.data(), nullptr, nullptr, FALSE, 0,
      nullptr, directory.c_str(), &startup, &process)) {
    if (::GetLastError() != ERROR_ELEVATION_REQUIRED) return false;
    SHELLEXECUTEINFOW elevated{}; elevated.cbSize=sizeof(elevated);
    elevated.fMask=SEE_MASK_NOCLOSEPROCESS; elevated.lpVerb=L"runas";
    elevated.lpFile=file.c_str(); elevated.lpParameters=arguments.c_str();
    elevated.lpDirectory=directory.c_str(); elevated.nShow=SW_SHOWNORMAL;
    if(!::ShellExecuteExW(&elevated) || !elevated.hProcess) return false;
    if(retained){*retained=elevated.hProcess;return true;}
    if(wait){::WaitForSingleObject(elevated.hProcess,INFINITE);::GetExitCodeProcess(elevated.hProcess,&code);}
    ::CloseHandle(elevated.hProcess); return true;
  }
  ::CloseHandle(process.hThread);
  if(retained){*retained=process.hProcess;return true;}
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
  bool read = true;
  while (received < sizeof(request)) {
    DWORD chunk = 0;
    if (!::ReadFile(pipe, reinterpret_cast<BYTE*>(&request) + received,
        static_cast<DWORD>(sizeof(request)) - received, &chunk, nullptr) || !chunk) {
      read = false; break;
    }
    received += chunk;
  }
  ::CloseHandle(pipe);
  if (!read) return 20;
  if (request.magic != 0x53495531) return 21;
  // Debug CRT wcscpy_s fills unused buffer bytes with 0xFE. A valid string
  // needs a bounded terminator, not a zero in the final slot of its capacity.
  if (!std::wmemchr(request.package, L'\0', app_update::kPathSize)) return 22;
  if (!std::wmemchr(request.restart, L'\0', app_update::kPathSize)) return 23;
  if (!std::wmemchr(request.directory, L'\0', app_update::kPathSize)) return 24;
  if (!std::wmemchr(request.sha256, L'\0', 65)) return 25;
  if (!std::wmemchr(request.signers, L'\0', 1024)) return 26;
  HANDLE package = ::CreateFileW(request.package, GENERIC_READ, FILE_SHARE_READ,
      nullptr, OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL, nullptr);
  if (package == INVALID_HANDLE_VALUE || app_update::HashFile(package) != request.sha256 ||
      (request.verify_signature && !app_update::VerifyPublisher(request.package, request.signers))) {
    if (package != INVALID_HANDLE_VALUE) ::CloseHandle(package);
    Result(request.directory, "failed", "PACKAGE_SIGNATURE_INVALID");
    ::CloseHandle(lock);
    // Parent is still alive; it receives this failure instead of disappearing.
    return 5;
  }
  // Keep the verified file open without write/delete sharing until Setup exits.
  const auto log = (std::filesystem::path(request.directory) / L"install.log").wstring();
  DWORD code = 0;
  HANDLE installer = nullptr;
  const bool launched = Launch(request.package,
      L"/APPUPDATE=1 /NORESTART /NORESTARTAPPLICATIONS /RESTARTEXITCODE=3010 /LOG=\"" + log + L"\"", false, code, &installer);
  if(!launched) {
    const DWORD error=::GetLastError();
    Result(request.directory,"failed",error==ERROR_CANCELLED?"INSTALL_CANCELLED":"INSTALLER_LAUNCH_FAILED");
    ::CloseHandle(package);::CloseHandle(parent);::CloseHandle(ready);::CloseHandle(lock);return 27;
  }
  // The installer was created successfully before authorizing the app to exit.
  // /SILENT and /VERYSILENT are deliberately absent: the user completes its wizard.
  ::WaitForInputIdle(installer, 1000);
  DWORD startup_code=STILL_ACTIVE;
  if(::GetExitCodeProcess(installer,&startup_code) && startup_code!=STILL_ACTIVE && startup_code!=0) {
    Result(request.directory,startup_code==2 || startup_code==5?"cancelled":"failed",
      startup_code==2 || startup_code==5?"INSTALL_CANCELLED":"INSTALLER_LAUNCH_FAILED");
    ::CloseHandle(installer);::CloseHandle(package);::CloseHandle(parent);::CloseHandle(ready);::CloseHandle(lock);return 27;
  }
  if (!::SetEvent(ready)) {::CloseHandle(installer);return 3;}
  ::CloseHandle(ready);
  if (::WaitForSingleObject(parent, 60000) != WAIT_OBJECT_0) {
    Result(request.directory,"failed","APP_EXIT_TIMEOUT");
    ::CloseHandle(parent);::CloseHandle(installer);::CloseHandle(package);::CloseHandle(lock);return 4;
  }
  ::CloseHandle(parent);
  ::WaitForSingleObject(installer,INFINITE);
  ::GetExitCodeProcess(installer,&code);::CloseHandle(installer);
  ::CloseHandle(package);
  if(code==0 || code==3010) {
    // Installer process has exited and no package handle remains. If antivirus
    // still holds it, the application's startup cleanup retries the deletion.
    ::DeleteFileW(request.package);
    const auto partial=std::wstring(request.package)+L".part";
    ::DeleteFileW(partial.c_str());
  }
  if (code == 3010) Result(request.directory, "awaitingRestart", "SYSTEM_RESTART_REQUIRED");
  else if (code == 0) Result(request.directory, "completed", "OK");
  else if (code == 2 || code == 5) Result(request.directory, "cancelled", "INSTALL_CANCELLED");
  else Result(request.directory, "failed", "INSTALL_FAILED");
  ::CloseHandle(lock);
  if (code != 3010) { DWORD ignored = 0; Launch(request.restart, L"", false, ignored); }
  return 0;
}
