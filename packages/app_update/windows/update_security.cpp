#include "update_security.h"
#include <bcrypt.h>
#include <wintrust.h>
#include <softpub.h>
#include <wincrypt.h>
#include <filesystem>
#include <vector>
#include <algorithm>
#include <tlhelp32.h>

namespace app_update {
namespace {
std::wstring Hex(const BYTE* data, size_t length) {
  constexpr wchar_t digits[] = L"0123456789abcdef";
  std::wstring result;
  for (size_t i = 0; i < length; ++i) { result += digits[data[i] >> 4]; result += digits[data[i] & 15]; }
  return result;
}
}
std::wstring HashBytes(const void* bytes, DWORD length) {
  BCRYPT_ALG_HANDLE algorithm = nullptr;
  BYTE hash[32]{};
  if (::BCryptOpenAlgorithmProvider(&algorithm, BCRYPT_SHA256_ALGORITHM, nullptr, 0) < 0) return {};
  const auto status = ::BCryptHash(algorithm, nullptr, 0,
      reinterpret_cast<PUCHAR>(const_cast<void*>(bytes)), length, hash, sizeof(hash));
  ::BCryptCloseAlgorithmProvider(algorithm, 0);
  return status >= 0 ? Hex(hash, sizeof(hash)) : L"";
}
std::wstring HashFile(HANDLE file) {
  BCRYPT_ALG_HANDLE algorithm = nullptr;
  BCRYPT_HASH_HANDLE hash = nullptr;
  if (::BCryptOpenAlgorithmProvider(&algorithm, BCRYPT_SHA256_ALGORITHM, nullptr, 0) < 0) return {};
  bool ok = ::BCryptCreateHash(algorithm, &hash, nullptr, 0, nullptr, 0, 0) >= 0;
  LARGE_INTEGER start{};
  ok = ok && ::SetFilePointerEx(file, start, nullptr, FILE_BEGIN);
  std::vector<BYTE> buffer(1024 * 1024);
  DWORD count = 0;
  while (ok) {
    if (!::ReadFile(file, buffer.data(), static_cast<DWORD>(buffer.size()), &count, nullptr)) { ok = false; break; }
    if (!count) break;
    ok = ::BCryptHashData(hash, buffer.data(), count, 0) >= 0;
  }
  BYTE digest[32]{};
  if (ok) ok = ::BCryptFinishHash(hash, digest, sizeof(digest), 0) >= 0;
  if (hash) ::BCryptDestroyHash(hash);
  ::BCryptCloseAlgorithmProvider(algorithm, 0);
  return ok ? Hex(digest, sizeof(digest)) : L"";
}
bool VerifyPublisher(const std::wstring& path, const std::wstring& allowed_signers) {
  WINTRUST_FILE_INFO file{};
  file.cbStruct = sizeof(file); file.pcwszFilePath = path.c_str();
  WINTRUST_DATA trust{};
  trust.cbStruct = sizeof(trust); trust.dwUIChoice = WTD_UI_NONE;
  trust.fdwRevocationChecks = WTD_REVOKE_NONE;
  trust.dwUnionChoice = WTD_CHOICE_FILE; trust.pFile = &file;
  trust.dwStateAction = WTD_STATEACTION_VERIFY;
  // Keep native platform-channel calls bounded; use cached trust-chain data.
  trust.dwProvFlags = WTD_CACHE_ONLY_URL_RETRIEVAL;
  GUID policy = WINTRUST_ACTION_GENERIC_VERIFY_V2;
  const LONG status = ::WinVerifyTrust(reinterpret_cast<HWND>(INVALID_HANDLE_VALUE), &policy, &trust);
  bool allowed = false;
  if (status == ERROR_SUCCESS) {
    auto* provider = ::WTHelperProvDataFromStateData(trust.hWVTStateData);
    auto* signer = provider ? ::WTHelperGetProvSignerFromChain(provider, 0, FALSE, 0) : nullptr;
    if (signer && signer->csCertChain) {
      BYTE digest[32]{}; DWORD size = sizeof(digest);
      if (::CertGetCertificateContextProperty(signer->pasCertChain[0].pCert, CERT_SHA256_HASH_PROP_ID, digest, &size) && size == 32) {
        auto pins = allowed_signers;
        std::transform(pins.begin(), pins.end(), pins.begin(), [](wchar_t c) { return static_cast<wchar_t>(::towlower(c)); });
        allowed = (L";" + pins + L";").find(L";" + Hex(digest, size) + L";") != std::wstring::npos;
      }
    }
  }
  trust.dwStateAction = WTD_STATEACTION_CLOSE;
  ::WinVerifyTrust(reinterpret_cast<HWND>(INVALID_HANDLE_VALUE), &policy, &trust);
  return allowed;
}
std::wstring ExecutablePath() {
  std::vector<wchar_t> path(32768);
  const auto length = ::GetModuleFileNameW(nullptr, path.data(), static_cast<DWORD>(path.size()));
  return length && length < path.size() ? std::wstring(path.data(), length) : L"";
}
std::wstring InstallRoot(const std::wstring& executable) {
  auto directory = std::filesystem::path(executable).parent_path();
  if (directory.parent_path().filename() == L"bin" &&
      (directory.filename() == L"x64" || directory.filename() == L"arm64")) directory = directory.parent_path().parent_path();
  return directory.wstring();
}
std::wstring UpdateMutexName(const std::wstring& executable) {
  auto root = InstallRoot(executable);
  std::transform(root.begin(), root.end(), root.begin(), [](wchar_t c) { return static_cast<wchar_t>(::towlower(c)); });
  return L"Local\\SimultaneousInterpreterUpdate-" + HashBytes(root.data(), static_cast<DWORD>(root.size() * sizeof(wchar_t)));
}
bool UpdateActive(const std::wstring& executable) {
  HANDLE mutex = ::OpenMutexW(SYNCHRONIZE, FALSE, UpdateMutexName(executable).c_str());
  if (!mutex) return false;
  ::CloseHandle(mutex);
  return true;
}
bool HasOtherAppInstance(const std::wstring& executable, DWORD excluded_pid) {
  HANDLE snapshot = ::CreateToolhelp32Snapshot(TH32CS_SNAPPROCESS, 0);
  if (snapshot == INVALID_HANDLE_VALUE) return true;
  PROCESSENTRY32W entry{}; entry.dwSize = sizeof(entry);
  bool busy = false;
  const auto root = InstallRoot(executable);
  for (BOOL found = ::Process32FirstW(snapshot, &entry); found; found = ::Process32NextW(snapshot, &entry)) {
    if (entry.th32ProcessID == excluded_pid || _wcsicmp(entry.szExeFile, L"simultaneous_interpreter.exe") != 0) continue;
    HANDLE process = ::OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, FALSE, entry.th32ProcessID);
    wchar_t path[32768]{}; DWORD size = 32768;
    if (!process || !::QueryFullProcessImageNameW(process, 0, path, &size)) busy = true;
    else busy = _wcsicmp(InstallRoot(path).c_str(), root.c_str()) == 0;
    if (process) ::CloseHandle(process);
    if (busy) break;
  }
  ::CloseHandle(snapshot);
  return busy;
}
}
