#include "flutter_window.h"
#include "update_security.h"
#include <filesystem>
#include <fstream>
#include <utility>
#include <algorithm>
#include <flutter/standard_method_codec.h>
#include <flutter/method_result_functions.h>
#include "utils.h"

namespace {
using flutter::EncodableValue;
using flutter::EncodableMap;
std::wstring Wide(const std::string& value) {
  if (value.empty() || value.find('\0') != std::string::npos) return {};
  const auto length = ::MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS, value.data(), static_cast<int>(value.size()), nullptr, 0);
  if (length <= 0) return {};
  std::wstring result(length, L'\0');
  ::MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS, value.data(), static_cast<int>(value.size()), result.data(), length);
  return result;
}
std::wstring Field(const EncodableMap& data, const char* key) {
  const auto it = data.find(EncodableValue(key));
  const auto* value = it == data.end() ? nullptr : std::get_if<std::string>(&it->second);
  return value ? Wide(*value) : L"";
}
std::wstring Signers(const EncodableMap& data) {
  const auto it = data.find(EncodableValue("signers"));
  const auto* list = it == data.end() ? nullptr : std::get_if<flutter::EncodableList>(&it->second);
  if (!list || list->empty() || list->size() > 8) return {};
  std::wstring pins;
  for (const auto& entry : *list) {
    const auto* value = std::get_if<std::string>(&entry);
    if (!value || value->size() != 64 || value->find_first_not_of("0123456789abcdefABCDEF") != std::string::npos) return {};
    if (!pins.empty()) pins += L";";
    pins += Wide(*value);
  }
  return pins;
}
std::string UpdateEnvironment(const std::wstring& executable) {
  std::ifstream marker(std::filesystem::path(executable).parent_path() / "update-environment.txt");
  std::string environment;
  if (std::getline(marker, environment) && !environment.empty() && environment.size() <= 60 &&
      environment.find_first_not_of("abcdefghijklmnopqrstuvwxyz0123456789-_") == std::string::npos)
    return environment;
  return "local";
}
bool IsInstalled(const std::wstring& executable) {
#ifndef NDEBUG
  constexpr auto id = L"{50F8771A-88BB-4DCD-957F-7BDA23FB7214}";
#else
  constexpr auto id = L"{B5B871AF-9EBF-4D87-8C3B-59DCBBD36BC0}";
#endif
  const auto environment = UpdateEnvironment(executable);
  const auto suffix = environment == "production" ? L"" : L"-" + Wide(environment);
  const auto key = std::wstring(L"Software\\Microsoft\\Windows\\CurrentVersion\\Uninstall\\") + id + suffix + L"_is1";
  wchar_t location[32768]{}; DWORD size = sizeof(location);
  if (::RegGetValueW(HKEY_CURRENT_USER, key.c_str(), L"InstallLocation", RRF_RT_REG_SZ, nullptr, location, &size) != ERROR_SUCCESS) return false;
  std::error_code error;
  return std::filesystem::equivalent(location, app_update::InstallRoot(executable), error) && !error;
}
// Inno embeds the environment in ProductName and the four numeric components
// in FileVersion. Check the actual EXE before the helper can close this app.
std::string CheckInstaller(const std::wstring& path) {
  DWORD unused = 0;
  const DWORD size = ::GetFileVersionInfoSizeW(path.c_str(), &unused);
  std::vector<BYTE> bytes(size);
  void* value = nullptr;
  UINT length = 0;
  if (!size || !::GetFileVersionInfoW(path.c_str(), 0, size, bytes.data()) ||
      !::VerQueryValueW(bytes.data(), L"\\", &value, &length) || length < sizeof(VS_FIXEDFILEINFO))
    return "INCOMPATIBLE_PACKAGE";
  const auto* info = static_cast<const VS_FIXEDFILEINFO*>(value);
  if (std::make_pair(info->dwFileVersionMS, info->dwFileVersionLS) <
      std::make_pair<DWORD, DWORD>(MAKELONG(FLUTTER_VERSION_MINOR, FLUTTER_VERSION_MAJOR),
                     MAKELONG(FLUTTER_VERSION_BUILD, FLUTTER_VERSION_PATCH)))
    return "DOWNGRADE_REJECTED";
  if (!::VerQueryValueW(bytes.data(), L"\\VarFileInfo\\Translation", &value, &length) ||
      length < 2 * sizeof(WORD)) return "INCOMPATIBLE_PACKAGE";
  const auto* translation = static_cast<const WORD*>(value);
  wchar_t query[80]{};
  swprintf_s(query, L"\\StringFileInfo\\%04x%04x\\ProductName", translation[0], translation[1]);
  if (!::VerQueryValueW(bytes.data(), query, &value, &length) || !length)
    return "INCOMPATIBLE_PACKAGE";
  // Inno reserves a fixed-width string resource padded with spaces.
  std::wstring product(static_cast<const wchar_t*>(value), length);
  while (!product.empty() && (product.back() == L'\0' || product.back() == L' '))
    product.pop_back();
  const auto environment = UpdateEnvironment(app_update::ExecutablePath());
  std::wstring expected = L"Simultaneous Interpreter";
#ifndef NDEBUG
  if (environment == "local") return {};  // Unpackaged developer smoke test.
  expected += L" Debug";
#endif
  if (product != expected + L" [" + Wide(environment) + L"]")
    return "INCOMPATIBLE_PACKAGE";
  return {};
}
bool Handoff(const EncodableMap& data, PendingUpdateHandoff& pending, std::string& failure) {
  auto fail = [&failure](const char* stage, DWORD error) {
    failure = std::string(stage) + " (Win32 " + std::to_string(error) + ")";
    return false;
  };
  const auto executable = app_update::ExecutablePath();
#ifdef NDEBUG
  if (!IsInstalled(executable)) return fail("installationMode", ERROR_NOT_SUPPORTED);
#endif
  app_update::Handoff job;
  const auto package = Field(data, "path"), directory = Field(data, "directory"), hash = Field(data, "sha256"), pins = Signers(data);
  const auto verification = data.find(EncodableValue("verifySignature"));
  job.verify_signature = verification == data.end() || !std::holds_alternative<bool>(verification->second) || std::get<bool>(verification->second);
  if (package.empty() || directory.empty() || hash.size() != 64 || (job.verify_signature && pins.empty()) ||
      hash.find_first_not_of(L"0123456789abcdef") != std::wstring::npos ||
      package.size() >= app_update::kPathSize || directory.size() >= app_update::kPathSize || executable.size() >= app_update::kPathSize ||
      std::filesystem::path(package).parent_path() != std::filesystem::path(directory)) return fail("handoffArguments", ERROR_INVALID_PARAMETER);
  wcscpy_s(job.package, package.c_str()); wcscpy_s(job.restart, executable.c_str());
  wcscpy_s(job.directory, directory.c_str()); wcscpy_s(job.sha256, hash.c_str()); wcscpy_s(job.signers, pins.c_str());
  const auto source = std::filesystem::path(executable).parent_path() / L"update_helper.exe";
  const auto helper = std::filesystem::path(directory) / L"update_helper.exe";
  if (!::CopyFileW(source.c_str(), helper.c_str(), FALSE)) return fail("copyHelper", ::GetLastError());
  SECURITY_ATTRIBUTES security{sizeof(security), nullptr, TRUE};
  HANDLE lock = ::CreateMutexW(&security, FALSE, app_update::UpdateMutexName(executable).c_str());
  if (!lock) return fail("createUpdateLock", ::GetLastError());
  if (::GetLastError() == ERROR_ALREADY_EXISTS) { ::CloseHandle(lock); return fail("updateAlreadyRunning", ERROR_ALREADY_EXISTS); }
  HANDLE input = nullptr, output = nullptr;
  HANDLE ready = ::CreateEventW(&security, TRUE, FALSE, nullptr);
  HANDLE parent = ::OpenProcess(SYNCHRONIZE, TRUE, ::GetCurrentProcessId());
  bool ok = ready && parent && ::CreatePipe(&input, &output, &security, 65536);
  DWORD error = ok ? ERROR_SUCCESS : ::GetLastError();
  const char* stage = "createHandoffHandles";
  if (ok) ::SetHandleInformation(output, HANDLE_FLAG_INHERIT, 0);
  SIZE_T attribute_size = 0;
  ::InitializeProcThreadAttributeList(nullptr, 1, 0, &attribute_size);
  std::vector<BYTE> storage(attribute_size);
  auto* attributes = reinterpret_cast<LPPROC_THREAD_ATTRIBUTE_LIST>(storage.data());
  const bool initialized = ::InitializeProcThreadAttributeList(attributes, 1, 0, &attribute_size) != FALSE;
  HANDLE handles[]{input, ready, parent, lock};
  if (ok) {
    stage = "configureInheritedHandles";
    ok = initialized && ::UpdateProcThreadAttribute(attributes, 0, PROC_THREAD_ATTRIBUTE_HANDLE_LIST, handles, sizeof(handles), nullptr, nullptr);
    if (!ok) error = ::GetLastError();
  }
  STARTUPINFOEXW startup{}; startup.StartupInfo.cb = sizeof(startup); startup.lpAttributeList = attributes;
  PROCESS_INFORMATION process{};
  std::wstring command = L"\"" + helper.wstring() + L"\" " +
      std::to_wstring(reinterpret_cast<uintptr_t>(input)) + L" " + std::to_wstring(reinterpret_cast<uintptr_t>(ready)) + L" " +
      std::to_wstring(reinterpret_cast<uintptr_t>(parent)) + L" " + std::to_wstring(reinterpret_cast<uintptr_t>(lock));
  if (ok) {
    stage = "createHelperProcess";
    ok = ::CreateProcessW(helper.c_str(), command.data(), nullptr, nullptr, TRUE,
        EXTENDED_STARTUPINFO_PRESENT | CREATE_NO_WINDOW, nullptr, directory.c_str(), &startup.StartupInfo, &process) != FALSE;
    if (!ok) error = ::GetLastError();
  }
  if (initialized) ::DeleteProcThreadAttributeList(attributes);
  if (ok) {
    stage = "writeHandoff";
    DWORD written = 0;
    ok = ::WriteFile(output, &job, sizeof(job), &written, nullptr) && written == sizeof(job);
    if (!ok) error = ::GetLastError();
  }
  if (output) ::CloseHandle(output); if (input) ::CloseHandle(input);
  if (parent) ::CloseHandle(parent); ::CloseHandle(lock);
  if (process.hThread) ::CloseHandle(process.hThread);
  if (!ok) {
    if (ready) ::CloseHandle(ready);
    if (process.hProcess) { ::TerminateProcess(process.hProcess, 1); ::CloseHandle(process.hProcess); }
    return fail(stage, error);
  }
  // Never block the Flutter/Win32 UI thread waiting for a GUI child to start.
  // Dart polls the inherited event while the parent continues pumping messages.
  pending.ready = ready;
  pending.process = process.hProcess;
  return true;
}
}

void FlutterWindow::ConfigureUpdateChannel() {
  update_channel_ = std::make_unique<flutter::MethodChannel<EncodableValue>>(
      flutter_controller_->engine()->messenger(), "interpreter/app_update", &flutter::StandardMethodCodec::GetInstance());
  update_channel_->SetMethodCallHandler([this](const auto& call, auto result) {
    const auto method = call.method_name();
    if (method == "info") {
      const auto executable = app_update::ExecutablePath();
      SYSTEM_INFO system{}; ::GetNativeSystemInfo(&system);
      const std::string os_arch = system.wProcessorArchitecture == PROCESSOR_ARCHITECTURE_ARM64 ? "arm64" : "x64";
#ifdef _M_ARM64
      const std::string process_arch = "arm64";
#else
      const std::string process_arch = "x64";
#endif
#ifndef NDEBUG
      const std::string mode = "debug";
#else
      const std::string mode = "release";
#endif
      OSVERSIONINFOW version{}; version.dwOSVersionInfoSize = sizeof(version);
      using RtlVersion = LONG(WINAPI*)(OSVERSIONINFOW*);
      const auto rtl = reinterpret_cast<RtlVersion>(::GetProcAddress(::GetModuleHandleW(L"ntdll.dll"), "RtlGetVersion"));
      if (rtl) rtl(&version);
      const auto directory = std::filesystem::path(executable).parent_path();
      std::error_code error;
      const bool helper = std::filesystem::is_regular_file(directory / L"update_helper.exe", error);
      const bool installed = IsInstalled(executable);
      const auto layout = directory.parent_path().filename() == L"bin" ? "universal" : process_arch;
      const auto app_version = std::to_string(FLUTTER_VERSION_MAJOR) + "." + std::to_string(FLUTTER_VERSION_MINOR) + "." + std::to_string(FLUTTER_VERSION_PATCH);
      result->Success(EncodableValue(EncodableMap{
        {EncodableValue("appId"), EncodableValue("simultaneous_interpreter")},
        {EncodableValue("version"), EncodableValue(app_version)},
        {EncodableValue("build"), EncodableValue(std::to_string(FLUTTER_VERSION_BUILD))},
        {EncodableValue("buildNumber"), EncodableValue(FLUTTER_VERSION_BUILD)},
        {EncodableValue("releaseSequence"), EncodableValue(FLUTTER_VERSION_BUILD)},
        {EncodableValue("channel"), EncodableValue("pnuts")},
        {EncodableValue("platform"), EncodableValue("windows")},
        {EncodableValue("osArch"), EncodableValue(os_arch)},
        {EncodableValue("processArch"), EncodableValue(process_arch)},
        {EncodableValue("osBuild"), EncodableValue(static_cast<int32_t>(version.dwBuildNumber))},
        {EncodableValue("updateEnvironment"), EncodableValue(UpdateEnvironment(executable))},
        {EncodableValue("appMode"), EncodableValue(mode)},
        {EncodableValue("installationMode"), EncodableValue(installed ? "installed" : "portable")},
        {EncodableValue("packageLayout"), EncodableValue(layout)},
        {EncodableValue("helperAvailable"), EncodableValue(helper)}
      })); return;
    }
    if (method == "installationStatus") {
      result->Success(EncodableValue(app_update::UpdateActive(app_update::ExecutablePath()) ? "active" : "idle")); return;
    }
    if (closing_ || root_->closing_ || log_viewer_) { result->Error("BRIDGE_CLOSED", "Update owner unavailable"); return; }
    if (method == "publish") {
      if (root_ != this || !call.arguments()) { result->Error("FORBIDDEN", "Main update owner only"); return; }
      update_channel_->InvokeMethod("status", std::make_unique<EncodableValue>(*call.arguments()));
      for (const auto& child : children_) {
        if (child->update_channel_ && !child->closing_ && !child->log_viewer_)
          child->update_channel_->InvokeMethod("status", std::make_unique<EncodableValue>(*call.arguments()));
      }
      result->Success(); return;
    }
    if (method == "call" || method == "version") {
      if (!root_->update_channel_) { result->Error("BACKEND_UNAVAILABLE", "Update owner unavailable"); return; }
      EncodableMap message{{EncodableValue("kind"), EncodableValue(method)}, {EncodableValue("isMain"), EncodableValue(root_ == this)}};
      if (call.arguments()) message[EncodableValue("data")] = *call.arguments();
      auto reply = std::shared_ptr<flutter::MethodResult<EncodableValue>>(std::move(result));
      root_->update_channel_->InvokeMethod("dispatch", std::make_unique<EncodableValue>(message),
        std::make_unique<flutter::MethodResultFunctions<EncodableValue>>(
          [reply](const auto* value) { if (value) reply->Success(*value); else reply->Success(); },
          [reply](const auto& code, const auto& text, const auto*) { reply->Error(code, text); },
          [reply]() { reply->Error("BACKEND_UNAVAILABLE", "Update owner not ready"); }));
      return;
    }
    if (root_ != this) { result->Error("FORBIDDEN", "Main update owner only"); return; }
    if (method == "cancelHandoff") {
      if (pending_update_handoff_) ::TerminateProcess(pending_update_handoff_->process, 1);
      pending_update_handoff_.reset(); update_handoff_ = false;
      result->Success(); return;
    }
    if (method == "handoffStatus") {
      if (!pending_update_handoff_) { result->Error("HANDOFF_NOT_FOUND", "No pending helper startup"); return; }
      HANDLE events[]{pending_update_handoff_->ready, pending_update_handoff_->process};
      const DWORD status = ::WaitForMultipleObjects(2, events, FALSE, 0);
      if (status == WAIT_OBJECT_0) {
        pending_update_handoff_.reset();
        result->Success(EncodableValue(true));
      } else if (status == WAIT_OBJECT_0 + 1) {
        DWORD code = 0; ::GetExitCodeProcess(pending_update_handoff_->process, &code);
        pending_update_handoff_.reset(); update_handoff_ = false;
        result->Error("HELPER_EXITED", "Update helper exited before readiness (exit " + std::to_string(code) + ")");
      } else if (status == WAIT_TIMEOUT) result->Success(EncodableValue(false));
      else result->Error("HELPER_WAIT_FAILED", "Cannot inspect helper readiness (Win32 " + std::to_string(::GetLastError()) + ")");
      return;
    }
    if (method == "warnUpdate" && call.arguments()) {
      if (const auto* message = std::get_if<std::string>(call.arguments()))
        ::MessageBoxW(GetHandle(), Wide(*message).c_str(), L"Update", MB_OK | MB_ICONWARNING);
      result->Success(); return;
    }
    if (method == "warnPackage") {
      ::MessageBoxW(GetHandle(), L"\u4e0b\u8f7d\u5b8c\u6210\uff0c\u4f46\u6587\u4ef6\u4e0d\u662f\u53d7\u652f\u6301\u7684 Windows EXE \u5b89\u88c5\u5305\u3002\u8bf7\u68c0\u67e5\u66f4\u65b0\u5730\u5740\u540e\u91cd\u8bd5\u3002", L"\u66f4\u65b0\u63d0\u793a", MB_OK | MB_ICONWARNING);
      result->Success(); return;
    }
    if (method == "busy") {
      const bool busy = app_update::HasOtherAppInstance(app_update::ExecutablePath(), ::GetCurrentProcessId());
      result->Success(EncodableValue(busy)); return;
    }
    if (method == "exit") {
      result->Success();
      ::PostMessageW(GetHandle(), TrayIcon::kExit, 0, 0);
      return;
    }
    const auto* data = call.arguments() ? std::get_if<EncodableMap>(call.arguments()) : nullptr;
    if (!data) { result->Error("INVALID_REQUEST", "Invalid native update operation"); return; }
    if (method == "freeBytes") {
      const auto path = Field(*data, "directory");
      ULARGE_INTEGER available{};
      if (!path.empty() && ::GetDiskFreeSpaceExW(path.c_str(), &available, nullptr, nullptr))
        result->Success(EncodableValue(static_cast<int64_t>(available.QuadPart)));
      else result->Error("FILE_WRITE_FAILED", "Cannot inspect update storage space");
      return;
    }
    if (method == "verify") {
      if (app_update::VerifyPublisher(Field(*data, "path"), Signers(*data))) result->Success();
      else result->Error("PACKAGE_SIGNATURE_INVALID", "Installer publisher signature is invalid");
      return;
    }
    if (method == "handoff") {
      if (update_handoff_ || pending_update_handoff_) { result->Error("INSTALLER_BUSY", "An update handoff is already in progress"); return; }
      const auto rejection = CheckInstaller(Field(*data, "path"));
      if (!rejection.empty()) {
        result->Error(rejection, "Installer version or environment does not match the running application");
        return;
      }
      auto pending = std::make_unique<PendingUpdateHandoff>();
      std::string failure;
      if (Handoff(*data, *pending, failure)) {
        pending_update_handoff_ = std::move(pending);
        update_handoff_ = true; result->Success();
      } else result->Error("INSTALLER_LAUNCH_FAILED", "Cannot establish installer handoff: " + failure);
      return;
    }
    result->NotImplemented();
  });
}
