#include "tray_icon.h"
#include <shellapi.h>
#include <windowsx.h>
#include <utility>
#include "resource.h"

TrayIcon::TrayIcon(std::function<void()> restore, std::function<void()> exit)
    : restore_(std::move(restore)), exit_(std::move(exit)),
      taskbar_created_(::RegisterWindowMessageW(L"TaskbarCreated")) {
  WNDCLASSW type{};
  type.lpfnWndProc = WindowProc;
  type.hInstance = ::GetModuleHandleW(nullptr);
  type.lpszClassName = L"InterpreterTrayHost";
  ::RegisterClassW(&type);
  // A hidden top-level tool window receives Explorer's TaskbarCreated broadcast.
  // A message-only window would not receive this broadcast.
  window_ = ::CreateWindowExW(WS_EX_TOOLWINDOW, type.lpszClassName, L"",
      WS_POPUP, 0, 0, 0, 0, nullptr, nullptr, type.hInstance, this);
}
TrayIcon::~TrayIcon() {
  Remove();
  if (window_) ::DestroyWindow(window_);
}
LRESULT CALLBACK TrayIcon::WindowProc(HWND window, UINT message, WPARAM wparam, LPARAM lparam) {
  if (message == WM_NCCREATE) {
    auto create = reinterpret_cast<CREATESTRUCTW*>(lparam);
    ::SetWindowLongPtrW(window, GWLP_USERDATA, reinterpret_cast<LONG_PTR>(create->lpCreateParams));
  }
  auto self = reinterpret_cast<TrayIcon*>(::GetWindowLongPtrW(window, GWLP_USERDATA));
  if (self && self->HandleMessage(message, wparam, lparam)) return 0;
  return ::DefWindowProcW(window, message, wparam, lparam);
}

bool TrayIcon::Initialize() {
  if (!window_ || available_) return available_;
  NOTIFYICONDATAW data{};
  data.cbSize = sizeof(data);
  data.hWnd = window_;
  data.uID = 1;
  data.uFlags = NIF_MESSAGE | NIF_ICON | NIF_TIP | NIF_SHOWTIP;
  data.uCallbackMessage = kCallback;
  data.hIcon = static_cast<HICON>(::LoadImageW(
      ::GetModuleHandleW(nullptr), MAKEINTRESOURCEW(IDI_TRAY_ICON), IMAGE_ICON,
      ::GetSystemMetrics(SM_CXSMICON), ::GetSystemMetrics(SM_CYSMICON), LR_SHARED));
  wcsncpy_s(data.szTip, title_.c_str(), _TRUNCATE);
  available_ = ::Shell_NotifyIconW(NIM_ADD, &data) != FALSE;
  if (available_) {
    data.uVersion = NOTIFYICON_VERSION_4;
    version4_ = ::Shell_NotifyIconW(NIM_SETVERSION, &data) != FALSE;
    // A valid legacy icon is still usable if setting version 4 fails.
  }
  return available_;
}
void TrayIcon::SetLabels(const std::wstring& title, const std::wstring& show, const std::wstring& exit) {
  title_ = title; show_ = show; exit_label_ = exit;
  if (!available_) return;
  NOTIFYICONDATAW data{};
  data.cbSize = sizeof(data); data.hWnd = window_; data.uID = 1;
  data.uFlags = NIF_TIP | NIF_SHOWTIP;
  wcsncpy_s(data.szTip, title_.c_str(), _TRUNCATE);
  ::Shell_NotifyIconW(NIM_MODIFY, &data);
}
void TrayIcon::Remove() {
  if (!available_) return;
  NOTIFYICONDATAW data{};
  data.cbSize = sizeof(data); data.hWnd = window_; data.uID = 1;
  ::Shell_NotifyIconW(NIM_DELETE, &data);
  available_ = false;
}
bool TrayIcon::HandleMessage(UINT message, WPARAM wparam, LPARAM lparam) {
  if (taskbar_created_ != 0 && message == taskbar_created_) {
    available_ = false;
    if (!Initialize()) restore_(); // Never leave an inaccessible background app.
    return true;
  }
  if (message != kCallback) return false;
  const UINT event = version4_ ? LOWORD(lparam) : static_cast<UINT>(lparam);
  const UINT icon = version4_ ? HIWORD(lparam) : static_cast<UINT>(wparam);
  if (icon != 1) return true;
  if (event == NIN_SELECT || event == NIN_KEYSELECT || event == WM_LBUTTONUP || event == WM_LBUTTONDBLCLK) {
    restore_();
  } else if (event == WM_CONTEXTMENU || event == WM_RBUTTONUP) {
    POINT point{-1, -1};
    if (version4_) point = {GET_X_LPARAM(wparam), GET_Y_LPARAM(wparam)};
    if (point.x == -1 && point.y == -1) ::GetCursorPos(&point);
    HMENU menu = ::CreatePopupMenu();
    if (!menu) return true;
    ::AppendMenuW(menu, MF_STRING, 1, show_.c_str());
    ::AppendMenuW(menu, MF_SEPARATOR, 0, nullptr);
    ::AppendMenuW(menu, MF_STRING, 2, exit_label_.c_str());
    ::SetForegroundWindow(window_);
    const UINT choice = ::TrackPopupMenuEx(menu, TPM_RETURNCMD | TPM_RIGHTBUTTON,
                                          point.x, point.y, window_, nullptr);
    ::DestroyMenu(menu);
    ::PostMessageW(window_, WM_NULL, 0, 0);
    if (choice == 1) restore_();
    if (choice == 2) exit_();
  }
  return true;
}
