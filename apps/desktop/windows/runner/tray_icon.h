#ifndef RUNNER_TRAY_ICON_H_
#define RUNNER_TRAY_ICON_H_
#include <windows.h>
#include <functional>
#include <string>
#include "app_branding.h"

// Process-level notification icon. Its hidden host outlives business windows.
class TrayIcon {
 public:
  static constexpr UINT kCallback = WM_APP + 70;
  static constexpr UINT kExit = WM_APP + 71;
  static constexpr UINT kDestroy = WM_APP + 72;
  TrayIcon(std::function<void()> restore, std::function<void()> exit);
  ~TrayIcon();
  bool Initialize();
  void SetLabels(const std::wstring& title, const std::wstring& show, const std::wstring& exit);
  bool available() const { return available_; }
 private:
  static LRESULT CALLBACK WindowProc(HWND, UINT, WPARAM, LPARAM);
  bool HandleMessage(UINT message, WPARAM wparam, LPARAM lparam);
  void Remove();
  std::wstring title_ = AppBrandName();
  std::wstring show_ = L"Show main window";
  std::wstring exit_label_ = L"Exit app";
  HWND window_ = nullptr;
  std::function<void()> restore_;
  std::function<void()> exit_;
  UINT taskbar_created_;
  bool available_ = false;
  bool version4_ = false;
};
#endif
