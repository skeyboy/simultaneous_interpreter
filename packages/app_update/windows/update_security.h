#pragma once
#include <windows.h>
#include <string>

namespace app_update {
constexpr size_t kPathSize = 2048;
struct Handoff {
  DWORD magic = 0x53495531;
  bool verify_signature = true;
  wchar_t package[kPathSize]{};
  wchar_t restart[kPathSize]{};
  wchar_t directory[kPathSize]{};
  wchar_t sha256[65]{};
  wchar_t signers[1024]{};
};
std::wstring HashFile(HANDLE file);
std::wstring HashBytes(const void* bytes, DWORD length);
bool VerifyPublisher(const std::wstring& path, const std::wstring& allowed_signers);
std::wstring ExecutablePath();
std::wstring InstallRoot(const std::wstring& executable);
std::wstring UpdateMutexName(const std::wstring& executable);
bool UpdateActive(const std::wstring& executable);
bool HasOtherAppInstance(const std::wstring& executable, DWORD excluded_pid);
}
