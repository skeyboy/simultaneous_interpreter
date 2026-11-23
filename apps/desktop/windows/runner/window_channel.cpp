#include "flutter_window.h"

#include <algorithm>
#include <windowsx.h>
#include <shellapi.h>
#include <winrt/Windows.Devices.Enumeration.h>
#include "utils.h"
#include <flutter/standard_method_codec.h>
#include <flutter/method_result_functions.h>
bool CommitShortcutFile(const std::string& directory, bool recovered);

void FlutterWindow::ConfigureWindowChannel() {
  window_channel_ = std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
      flutter_controller_->engine()->messenger(), "interpreter/windows",
      &flutter::StandardMethodCodec::GetInstance());
  window_channel_->SetMethodCallHandler([this](const auto& call, auto result) {
    if (root_->update_handoff_ && call.method_name() == "open") {
      result->Error("APP_BUSY", "Application is handing off an update"); return;
    }
    if (call.method_name() == "shortcuts.commit") {
      const auto* fields = call.arguments() ? std::get_if<flutter::EncodableMap>(call.arguments()) : nullptr;
      if (root_ != this || !fields) {
        result->Error("FORBIDDEN", "Only the shortcut owner can commit settings"); return;
      }
      const auto dir = fields->find(flutter::EncodableValue("directory"));
      const auto recovery = fields->find(flutter::EncodableValue("recoveredFromBackup"));
      const auto* directory = dir == fields->end() ? nullptr : std::get_if<std::string>(&dir->second);
      const bool recovered = recovery != fields->end() && std::get_if<bool>(&recovery->second) && std::get<bool>(recovery->second);
      if (!directory || directory->empty()) { result->Error("INVALID_REQUEST", "Invalid shortcut directory"); return; }
      if (CommitShortcutFile(*directory, recovered)) result->Success();
      else result->Error("PERSISTENCE_FAILED", "Atomic settings replacement failed");
      return;
    }
#ifndef NDEBUG
    if (call.method_name() == "debug.shortcuts.read" || call.method_name() == "debug.shortcuts.write") {
      if (root_ != this) { result->Error("FORBIDDEN", "Main engine only"); return; }
      constexpr auto key = L"Software\\SimultaneousInterpreter\\Debug\\Shortcuts";
      if (call.method_name() == "debug.shortcuts.write") {
        const auto* json = call.arguments() ? std::get_if<std::string>(call.arguments()) : nullptr;
        if (!json || json->size() > 65536 || json->find('\0') != std::string::npos) {
          result->Error("INVALID_ARGUMENT", "Expected bounded JSON settings"); return;
        }
        // REG_BINARY stores exact UTF-8 JSON; RegSetKeyValue replaces one value.
        const auto status = ::RegSetKeyValueW(HKEY_CURRENT_USER, key, L"Settings", REG_BINARY,
            json->data(), static_cast<DWORD>(json->size()));
        if (status == ERROR_SUCCESS) result->Success();
        else result->Error("PERSISTENCE_FAILED", "Cannot save shortcut demo settings");
      } else {
        DWORD size = 0;
        auto status = ::RegGetValueW(HKEY_CURRENT_USER, key, L"Settings", RRF_RT_REG_BINARY, nullptr, nullptr, &size);
        if (status == ERROR_FILE_NOT_FOUND || status == ERROR_PATH_NOT_FOUND) { result->Success(); return; }
        if (status != ERROR_SUCCESS || size > 65536) { result->Error("PERSISTENCE_FAILED", "Cannot read settings"); return; }
        std::string json(size, '\0');
        status = ::RegGetValueW(HKEY_CURRENT_USER, key, L"Settings", RRF_RT_REG_BINARY, nullptr, json.data(), &size);
        if (status == ERROR_SUCCESS) result->Success(flutter::EncodableValue(json));
        else result->Error("PERSISTENCE_FAILED", "Cannot read settings");
      }
      return;
    }
#endif
    if (call.method_name() == "microphone.hasGrant" ||
        call.method_name() == "microphone.rememberGrant" ||
        call.method_name() == "microphone.revokeGrant") {
      const auto* origin = call.arguments() ? std::get_if<std::string>(call.arguments()) : nullptr;
      if (!origin || origin->empty() || origin->size() > 4096 || origin->find('\0') != std::string::npos) {
        result->Error("INVALID_ARGUMENT", "Expected a site origin"); return;
      }
      const int length = ::MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS, origin->data(), static_cast<int>(origin->size()), nullptr, 0);
      if (length <= 0) { result->Error("INVALID_ARGUMENT", "Invalid UTF-8 origin"); return; }
      std::wstring site(length, L'\0');
      ::MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS, origin->data(), static_cast<int>(origin->size()), site.data(), length);
      // Shared by all app windows/engines and preserved across process restarts.
      constexpr auto key = L"Software\\SimultaneousInterpreter\\Permissions\\Microphone";
      LSTATUS status;
      if (call.method_name() == "microphone.hasGrant") {
        DWORD granted = 0, size = sizeof(granted);
        status = ::RegGetValueW(HKEY_CURRENT_USER, key, site.c_str(), RRF_RT_REG_DWORD, nullptr, &granted, &size);
        if (status == ERROR_SUCCESS || status == ERROR_FILE_NOT_FOUND || status == ERROR_PATH_NOT_FOUND) {
          result->Success(flutter::EncodableValue(status == ERROR_SUCCESS && granted == 1)); return;
        }
      } else if (call.method_name() == "microphone.rememberGrant") {
        const DWORD granted = 1;
        status = ::RegSetKeyValueW(HKEY_CURRENT_USER, key, site.c_str(), REG_DWORD, &granted, sizeof(granted));
        if (status == ERROR_SUCCESS) { result->Success(); return; }
      } else {
        status = ::RegDeleteKeyValueW(HKEY_CURRENT_USER, key, site.c_str());
        if (status == ERROR_SUCCESS || status == ERROR_FILE_NOT_FOUND || status == ERROR_PATH_NOT_FOUND) {
          result->Success(); return;
        }
      }
      result->Error("PERMISSION_STORE_FAILED", "Cannot access saved microphone permission");
      return;
    }
    if (call.method_name() == "microphone.accessStatus") {
      std::string status = "unspecified";
      try {
        using namespace winrt::Windows::Devices::Enumeration;
        const auto access = DeviceAccessInformation::CreateFromDeviceClass(DeviceClass::AudioCapture);
        switch (access.CurrentStatus()) {
          case DeviceAccessStatus::Allowed: status = "allowed"; break;
          case DeviceAccessStatus::DeniedByUser: status = "deniedByUser"; break;
          case DeviceAccessStatus::DeniedBySystem: status = "deniedBySystem"; break;
          default: break;
        }
      } catch (const winrt::hresult_error&) {
        // Advisory query: unknown is never reported as a grant.
      }
      result->Success(flutter::EncodableValue(status));
      return;
    }
    if (call.method_name() == "microphone.openSettings") {
      const auto opened = reinterpret_cast<INT_PTR>(::ShellExecuteW(
          GetHandle(), L"open", L"ms-settings:privacy-microphone", nullptr, nullptr, SW_SHOWNORMAL));
      if (opened <= 32) result->Error("SETTINGS_UNAVAILABLE", "Cannot open microphone privacy settings");
      else result->Success();
      return;
    }
    if (call.method_name() == "setLocalizedStrings") {
      const auto* labels = call.arguments() ? std::get_if<flutter::EncodableMap>(call.arguments()) : nullptr;
      if (!labels) { result->Error("INVALID_ARGUMENT", "Expected localization labels"); return; }
      auto text = [labels](const char* key) -> std::wstring {
        const auto it = labels->find(flutter::EncodableValue(key));
        if (it == labels->end()) return {};
        const auto* value = std::get_if<std::string>(&it->second);
        if (!value || value->empty() || value->size() > 1024) return {};
        const int length = ::MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS, value->data(), static_cast<int>(value->size()), nullptr, 0);
        if (length <= 0) return {};
        std::wstring decoded(length, L'\0');
        ::MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS, value->data(), static_cast<int>(value->size()), decoded.data(), length);
        return decoded;
      };
      const auto app = text("appTitle"), logs = text("logsTitle"), show = text("showMain"), exit = text("exit");
      if (!log_viewer_) caption_.SetRefreshLabel(text("refreshPage"));
      if (app.empty() || logs.empty() || show.empty() || exit.empty()) {
        result->Error("INVALID_ARGUMENT", "Missing localization label"); return;
      }
      if (root_ == this) {
        ::SetWindowTextW(GetHandle(), app.c_str());
        if (tray_) tray_->SetLabels(app, show, exit);
      } else if (log_viewer_) {
        ::SetWindowTextW(GetHandle(), logs.c_str());
      }
      result->Success();
      return;
    }
#ifndef NDEBUG
    if (call.method_name() == "debug.exitApplication") {
      result->Success();
      ::PostMessageW(root_->GetHandle(), TrayIcon::kExit, 0, 0);
      return;
    }
    if (call.method_name() == "debug.closeSecondary" || call.method_name() == "debug.secondaryExists") {
      int64_t id = 0;
      if (call.arguments() && std::holds_alternative<int64_t>(*call.arguments())) id = std::get<int64_t>(*call.arguments());
      else if (call.arguments() && std::holds_alternative<int32_t>(*call.arguments())) id = std::get<int32_t>(*call.arguments());
      else { result->Error("INVALID_ARGUMENT", "Expected window id"); return; }
      const auto target = reinterpret_cast<HWND>(static_cast<intptr_t>(id));
      const auto found = std::find_if(root_->children_.begin(), root_->children_.end(),
          [target](const auto& child) { return child->GetHandle() == target; });
      const bool exists = found != root_->children_.end();
      if (call.method_name() == "debug.closeSecondary" && exists) ::PostMessageW(target, WM_CLOSE, 0, 0);
      if (call.method_name() == "debug.secondaryExists") result->Success(flutter::EncodableValue(exists));
      else result->Success();
      return;
    }
#endif
    if (call.method_name() == "logs.append") {
      const auto* entry = call.arguments() ? std::get_if<flutter::EncodableMap>(call.arguments()) : nullptr;
      if (!entry) { result->Error("INVALID_ARGUMENT", "Expected log entry"); return; }
      auto copy = *entry;
      copy[flutter::EncodableValue("sequence")] = flutter::EncodableValue(++root_->log_sequence_);
      copy[flutter::EncodableValue("windowId")] = flutter::EncodableValue(static_cast<int64_t>(reinterpret_cast<intptr_t>(GetHandle())));
      root_->log_entries_.push_back(flutter::EncodableValue(copy));
      if (root_->log_entries_.size() > 1000) root_->log_entries_.pop_front();
      result->Success();
    } else if (call.method_name() == "logs.read") {
      int64_t after = 0;
      if (call.arguments()) {
        if (const auto* integer32 = std::get_if<int32_t>(call.arguments())) after = *integer32;
        else if (const auto* integer64 = std::get_if<int64_t>(call.arguments())) after = *integer64;
        else { result->Error("INVALID_ARGUMENT", "Expected sequence number"); return; }
      }
      flutter::EncodableList entries;
      for (const auto& item : root_->log_entries_) {
        const auto& entry = std::get<flutter::EncodableMap>(item);
        if (std::get<int64_t>(entry.at(flutter::EncodableValue("sequence"))) > after) entries.push_back(item);
      }
      result->Success(flutter::EncodableValue(entries));
    } else if (call.method_name() == "getState") {
      result->Success(WindowState());
    } else if (call.method_name() == "getContext") {
      auto state = std::get<flutter::EncodableMap>(WindowState());
      state[flutter::EncodableValue("data")] = initial_data_;
      const auto brand = AppBrandName();
      const int bytes = ::WideCharToMultiByte(CP_UTF8, 0, brand.data(), static_cast<int>(brand.size()), nullptr, 0, nullptr, nullptr);
      std::string title(bytes, '\0');
      ::WideCharToMultiByte(CP_UTF8, 0, brand.data(), static_cast<int>(brand.size()), title.data(), bytes, nullptr, nullptr);
      state[flutter::EncodableValue("appTitle")] = flutter::EncodableValue(title);
      state[flutter::EncodableValue("role")] = flutter::EncodableValue(log_viewer_ ? "logs" : "business");
      result->Success(flutter::EncodableValue(state));
    } else if (call.method_name() == "startDragging") {
      if (closing_ || backgrounded_) { result->Error("BRIDGE_CLOSED", "Window unavailable"); return; }
      // Start the native move loop after replying, so the platform channel is free.
      POINT cursor{};
      if (!::GetCursorPos(&cursor) || !(::GetAsyncKeyState(VK_LBUTTON) & 0x8000)) {
        result->Success(); return;
      }
      ::ReleaseCapture();
      result->Success();
      ::PostMessageW(GetHandle(), WM_NCLBUTTONDOWN, HTCAPTION, MAKELPARAM(cursor.x, cursor.y));
    } else if (call.method_name() == "setWindowSize") {
      if (closing_) { result->Error("BRIDGE_CLOSED", "Window is closing"); return; }
      const auto* options = call.arguments() ? std::get_if<flutter::EncodableMap>(call.arguments()) : nullptr;
      if (!options || std::any_of(options->begin(), options->end(), [](const auto& entry) {
        const auto* key = std::get_if<std::string>(&entry.first);
        return !key || (*key != "width" && *key != "height" && *key != "mode" && *key != "resizable" && *key != "x" && *key != "y");
      })) { result->Error("INVALID_ARGUMENT", "Expected optional width, height, mode and resizable"); return; }
      std::optional<bool> floating;
      const auto mode_entry = options->find(flutter::EncodableValue("mode"));
      if (mode_entry != options->end()) {
        const auto* mode = std::get_if<std::string>(&mode_entry->second);
        if (!mode || (*mode != "normal" && *mode != "floating")) {
          result->Error("INVALID_ARGUMENT", "Invalid mode"); return;
        }
        floating = *mode == "floating";
      }
      std::optional<bool> resizable;
      const auto resize_entry = options->find(flutter::EncodableValue("resizable"));
      if (resize_entry != options->end()) {
        const auto* value = std::get_if<bool>(&resize_entry->second);
        if (!value) { result->Error("INVALID_ARGUMENT", "resizable must be bool"); return; }
        resizable = *value;
      }
      auto dimension = [options](const char* key, int minimum, int maximum, std::optional<int>& value) {
        const auto entry = options->find(flutter::EncodableValue(key));
        if (entry == options->end()) return true;
        int64_t number = 0;
        if (const auto* integer32 = std::get_if<int32_t>(&entry->second)) number = *integer32;
        else if (const auto* integer64 = std::get_if<int64_t>(&entry->second)) number = *integer64;
        else return false;
        if (number < minimum || number > maximum) return false;
        value = static_cast<int>(number);
        return true;
      };
      std::optional<int> width, height, x, y;
      const bool target_floating = floating.value_or(presentation_.floating());
      if (!dimension("width", target_floating ? 160 : 320, 4096, width) ||
          !dimension("height", 120, 2160, height) ||
          !dimension("x", -32768, 32767, x) || !dimension("y", -32768, 32767, y)) {
        result->Error("INVALID_ARGUMENT", "Invalid window size"); return;
      }
      if (!SetWindowSize(width, height, floating, resizable, x, y)) { result->Error("WINDOW_ERROR", "Configure window failed"); return; }
      result->Success(WindowState());
    } else if (call.method_name() == "setAlwaysOnTop") {
      const auto* enabled = call.arguments() ? std::get_if<bool>(call.arguments()) : nullptr;
      if (!enabled) { result->Error("INVALID_ARGUMENT", "Expected bool"); return; }
      if (!::SetWindowPos(GetHandle(), *enabled ? HWND_TOPMOST : HWND_NOTOPMOST,
                          0, 0, 0, 0, SWP_NOMOVE | SWP_NOSIZE | SWP_NOACTIVATE | SWP_NOOWNERZORDER)) {
        result->Error("WINDOW_ERROR", "SetWindowPos failed"); return;
      }
      result->Success(WindowState());
    } else if (call.method_name() == "open" || call.method_name() == "logs.open") {
      if (closing_ || root_->closing_) {
        result->Error("BRIDGE_CLOSED", "Window is closing"); return;
      }
      const bool opening_logs = call.method_name() == "logs.open";
      if (opening_logs && root_->log_window_ && !root_->log_window_->closing_ && root_->log_window_->GetHandle()) {
        HWND target = root_->log_window_->GetHandle();
        ::ShowWindow(target, ::IsIconic(target) ? SW_RESTORE : SW_SHOW);
        ::SetForegroundWindow(target);
        result->Success(root_->log_window_->WindowState());
        return;
      }
      auto& children = root_->children_;
      children.erase(std::remove_if(children.begin(), children.end(),
          [](const auto& child) { return child->GetHandle() == nullptr && !child->destroying_; }), children.end());
      const auto business_count = std::count_if(children.begin(), children.end(),
          [](const auto& child) { return !child->log_viewer_; });
      if (!opening_logs && business_count >= 8) {
        result->Error("WINDOW_LIMIT", "At most 8 secondary windows"); return;
      }
      using flutter::EncodableValue;
      using flutter::EncodableMap;
      const EncodableMap empty;
      const EncodableMap log_options{
        {EncodableValue("width"), EncodableValue(1100)},
        {EncodableValue("height"), EncodableValue(720)}
      };
      const auto* options = call.arguments() ? std::get_if<EncodableMap>(call.arguments()) : &empty;
      if (opening_logs) options = &log_options;
      if (!options) { result->Error("INVALID_ARGUMENT", "Expected options map"); return; }
      auto get = [options](const char* key) -> const EncodableValue* {
        const auto entry = options->find(EncodableValue(key));
        return entry == options->end() ? nullptr : &entry->second;
      };
      auto number = [&get](const char* key, int fallback, int min, int max, int& value) {
        const auto* item = get(key);
        int64_t number = fallback;
        if (item) {
          if (auto integer32 = std::get_if<int32_t>(item)) number = *integer32;
          else if (auto integer64 = std::get_if<int64_t>(item)) number = *integer64;
          else return false;
        }
        if (number < min || number > max) return false;
        value = static_cast<int>(number);
        return true;
      };
      int width, height, x, y;
      if (!number("width", 1100, 320, 4096, width) || !number("height", 720, 240, 2160, height) ||
          !number("x", 80, -32768, 32767, x) || !number("y", 80, -32768, 32767, y)) {
        result->Error("INVALID_ARGUMENT", "Invalid window bounds"); return;
      }
      std::wstring title = AppWindowTitle(opening_logs);
      if (const auto* value = get("title")) {
        auto text = std::get_if<std::string>(value);
        if (!text || text->empty() || text->find('\0') != std::string::npos) {
          result->Error("INVALID_ARGUMENT", "Invalid title"); return;
        }
        const int length = ::MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS, text->data(), static_cast<int>(text->size()), nullptr, 0);
        if (length <= 0 || length > 128) { result->Error("INVALID_ARGUMENT", "Invalid title"); return; }
        title.resize(length);
        ::MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS, text->data(), static_cast<int>(text->size()), title.data(), length);
      }
      bool pinned = false;
      if (const auto* value = get("alwaysOnTop")) {
        auto enabled = std::get_if<bool>(value);
        if (!enabled) { result->Error("INVALID_ARGUMENT", "Expected bool"); return; }
        pinned = *enabled;
      }
      const auto* data = get("data");
      auto child = std::make_unique<FlutterWindow>(project_, root_, data ? *data : EncodableValue());
      child->log_viewer_ = opening_logs;
      if (!child->Create(title, Win32Window::Point(80, 80), Win32Window::Size(width, height))) {
        result->Error("WINDOW_ERROR", "Create window failed"); return;
      }
      if (!::SetWindowPos(child->GetHandle(), pinned ? HWND_TOPMOST : HWND_NOTOPMOST,
                          x, y, width, height, SWP_NOACTIVATE | SWP_NOOWNERZORDER)) {
        result->Error("WINDOW_ERROR", "Configure window failed"); return;
      }
      if (opening_logs) {
        root_->log_window_ = child.get();
        ::SetWindowTextW(child->GetHandle(), AppWindowTitle(true).c_str());
      }
      child->SetQuitOnClose(false);
      const auto state = child->WindowState();
      children.push_back(std::move(child));
      result->Success(state);
    } else {
      result->NotImplemented();
    }
  });
}

flutter::EncodableValue FlutterWindow::WindowState() {
  using flutter::EncodableValue;
  RECT bounds{};
  ::GetWindowRect(GetHandle(), &bounds);
  RECT client{};
  ::GetClientRect(GetHandle(), &client);
  const UINT dpi = ::GetDpiForWindow(GetHandle());
#ifndef NDEBUG
  MONITORINFO monitor{sizeof(MONITORINFO)};
  ::GetMonitorInfo(::MonitorFromWindow(GetHandle(), MONITOR_DEFAULTTONEAREST), &monitor);
#endif
  const int length = ::GetWindowTextLengthW(GetHandle());
  std::wstring title(length + 1, L'\0');
  ::GetWindowTextW(GetHandle(), title.data(), length + 1);
  return EncodableValue(flutter::EncodableMap{
#ifndef NDEBUG
    {EncodableValue("debugGeometry"), EncodableValue(flutter::EncodableMap{
      {EncodableValue("dpi"), EncodableValue(static_cast<int32_t>(dpi))},
      {EncodableValue("workLeft"), EncodableValue(static_cast<int32_t>(monitor.rcWork.left))},
      {EncodableValue("workTop"), EncodableValue(static_cast<int32_t>(monitor.rcWork.top))},
      {EncodableValue("workRight"), EncodableValue(static_cast<int32_t>(monitor.rcWork.right))},
      {EncodableValue("workBottom"), EncodableValue(static_cast<int32_t>(monitor.rcWork.bottom))},
    })},
#endif
    {EncodableValue("title"), EncodableValue(Utf8FromUtf16(title.c_str()))},
    {EncodableValue("width"), EncodableValue(static_cast<int32_t>(bounds.right - bounds.left))},
    {EncodableValue("height"), EncodableValue(static_cast<int32_t>(bounds.bottom - bounds.top))},
    {EncodableValue("clientWidth"), EncodableValue(::MulDiv(client.right, 96, dpi))},
    {EncodableValue("clientHeight"), EncodableValue(::MulDiv(client.bottom - CaptionInset(GetHandle()), 96, dpi))},
    {EncodableValue("mode"), EncodableValue(presentation_.floating() ? "floating" : "normal")},
    {EncodableValue("titleBarVisible"), EncodableValue((::GetWindowLongPtr(GetHandle(), GWL_STYLE) & WS_CAPTION) != 0)},
    {EncodableValue("resizable"), EncodableValue((::GetWindowLongPtr(GetHandle(), GWL_STYLE) & WS_THICKFRAME) != 0)},
    {EncodableValue("x"), EncodableValue(static_cast<int32_t>(bounds.left))},
    {EncodableValue("y"), EncodableValue(static_cast<int32_t>(bounds.top))},
    {EncodableValue("id"), EncodableValue(static_cast<int64_t>(reinterpret_cast<intptr_t>(GetHandle())))},
    {EncodableValue("isMain"), EncodableValue(root_ == this)},
    {EncodableValue("alwaysOnTop"), EncodableValue((::GetWindowLongPtr(GetHandle(), GWL_EXSTYLE) & WS_EX_TOPMOST) != 0)}
  });
}


void FlutterWindow::ConfirmClose() {
  if (closing_ || backgrounded_ || close_confirmation_pending_) return;
  if (skip_close_confirmation_) {
    HideToTray();
    return;
  }
  if (!window_channel_) return;
  close_confirmation_pending_ = true;
  window_channel_->InvokeMethod("confirmClose", nullptr,
    std::make_unique<flutter::MethodResultFunctions<flutter::EncodableValue>>(
      [this](const auto* value) {
        close_confirmation_pending_ = false;
        if (closing_) return;
        const auto* decision = value ? std::get_if<flutter::EncodableMap>(value) : nullptr;
        if (!decision) return;
        const auto action = decision->find(flutter::EncodableValue("action"));
        if (action == decision->end()) return;
        const auto* name = std::get_if<std::string>(&action->second);
        if (!name) return;
        if (*name == "exit") PrepareClose();
        else if (*name == "hide") {
          HideToTray();
          // Remember only successful hides, never cancellation or application exit.
          const auto skip = decision->find(flutter::EncodableValue("skipConfirmation"));
          if (backgrounded_ && skip != decision->end()) {
            const auto* enabled = std::get_if<bool>(&skip->second);
            skip_close_confirmation_ = enabled && *enabled;
          }
        }
      },
      [this](const auto&, const auto&, const auto*) { close_confirmation_pending_ = false; },
      [this]() { close_confirmation_pending_ = false; }));
}

void FlutterWindow::PrepareClose() {
  if (closing_) return;
  closing_ = true;
  web_shortcuts_.reset();
  std::vector<FlutterWindow*> windows{this};
  if (root_ == this) {
    for (const auto& child : children_) {
      if (child->GetHandle()) windows.push_back(child.get());
    }
  }
  auto remaining = std::make_shared<size_t>(windows.size());
  const HWND window = GetHandle();
  auto completed = [remaining, window]() {
    if (--*remaining == 0 && ::IsWindow(window)) {
      ::PostMessageW(window, TrayIcon::kDestroy, 0, 0);
    }
  };
  for (auto* target : windows) {
    target->window_channel_->InvokeMethod("prepareExit", nullptr,
      std::make_unique<flutter::MethodResultFunctions<flutter::EncodableValue>>(
        [completed](const auto*) { completed(); },
        [completed](const auto&, const auto&, const auto*) { completed(); },
        completed));
  }
}

