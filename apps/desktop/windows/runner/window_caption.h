#ifndef RUNNER_WINDOW_CAPTION_H_
#define RUNNER_WINDOW_CAPTION_H_

#include <windows.h>
#include <functional>
#include <optional>
#include <string>

// The extended caption occupies client pixels, but these are never part of
// Flutter's content viewport or the public window sizing contract.
inline int CaptionInset(HWND window) {
  return ::GetPropW(window, L"Interpreter.RefreshCaption") &&
                 (::GetWindowLongPtrW(window, GWL_STYLE) & WS_CAPTION)
             ? ::GetSystemMetricsForDpi(SM_CYCAPTION, ::GetDpiForWindow(window)) +
                   (::IsZoomed(window) ? 0 :
                       ::GetSystemMetricsForDpi(SM_CYFRAME, ::GetDpiForWindow(window)) +
                       ::GetSystemMetricsForDpi(SM_CXPADDEDBORDER, ::GetDpiForWindow(window)))
             : 0;
}

class WindowCaption {
 public:
  void Initialize(HWND window, std::function<void()> refresh);
  void SetRefreshEnabled(bool enabled);
  void SetRefreshLabel(std::wstring label);
  std::optional<LRESULT> HandleMessage(UINT message, WPARAM wparam, LPARAM lparam);

 private:
  void Layout();
  void PaintButton(const DRAWITEMSTRUCT& item);
  HWND window_ = nullptr;
  HWND button_ = nullptr;
  HWND tooltip_ = nullptr;
  std::wstring label_ = L"Refresh page";
  std::function<void()> refresh_;
};
#endif
