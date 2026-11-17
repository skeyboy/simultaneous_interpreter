#include "update_security.h"
#include <filesystem>
#include <cstdio>

int main() {
  constexpr auto expected = L"ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad";
  if (app_update::HashBytes("abc", 3) != expected) return 1;
  wchar_t temporary[MAX_PATH]{}; ::GetTempPathW(MAX_PATH, temporary);
  wchar_t filename[MAX_PATH]{}; ::GetTempFileNameW(temporary, L"siu", 0, filename);
  HANDLE file = ::CreateFileW(filename, GENERIC_READ | GENERIC_WRITE, FILE_SHARE_READ,
      nullptr, OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL, nullptr);
  if (file == INVALID_HANDLE_VALUE) return 2;
  DWORD written = 0;
  const bool ok = ::WriteFile(file, "abc", 3, &written, nullptr) && written == 3 && app_update::HashFile(file) == expected;
  ::CloseHandle(file);
  const bool rejects_unsigned = !app_update::VerifyPublisher(filename, std::wstring(64, L'0'));
  ::DeleteFileW(filename);
  if (!ok || !rejects_unsigned) return 3;
  const auto executable = std::filesystem::path(temporary) / L"si-update-isolated-test" / L"app.exe";
  if (app_update::UpdateActive(executable.wstring())) return 4;
  HANDLE mutex = ::CreateMutexW(nullptr, FALSE, app_update::UpdateMutexName(executable.wstring()).c_str());
  const bool active = mutex && app_update::UpdateActive(executable.wstring());
  if (mutex) ::CloseHandle(mutex);
  if (!active || app_update::UpdateActive(executable.wstring())) return 5;
  puts("Native SHA-256, unsigned installer rejection, and update-instance lock passed.");
  return 0;
}
