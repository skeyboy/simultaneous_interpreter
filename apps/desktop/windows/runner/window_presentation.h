#ifndef RUNNER_WINDOW_PRESENTATION_H_
#define RUNNER_WINDOW_PRESENTATION_H_

#include <windows.h>
#include <optional>

// Per-window state, independent of the Flutter engine so native behavior can be
// exercised with real HWNDs. Capture only when entering floating mode: repeated
// floating resizes must never overwrite the normal window's placement.
class WindowPresentation {
 public:
  bool SetSize(HWND window, std::optional<int> width, std::optional<int> height,
               std::optional<bool> floating, std::optional<bool> resizable = std::nullopt,
               std::optional<int> x = std::nullopt, std::optional<int> y = std::nullopt);
  static bool PositionInitialWindow(HWND window);
  bool floating() const { return floating_; }

 private:
  friend struct WindowPresentationTest;
  bool floating_ = false;
  LONG_PTR normal_style_ = WS_OVERLAPPEDWINDOW;
  LONG_PTR normal_extended_style_ = 0;
  WINDOWPLACEMENT normal_placement_{sizeof(WINDOWPLACEMENT)};
  RECT normal_bounds_{};
  SIZE normal_client_size_{};
  UINT normal_dpi_ = 96;
};

#endif  // RUNNER_WINDOW_PRESENTATION_H_
