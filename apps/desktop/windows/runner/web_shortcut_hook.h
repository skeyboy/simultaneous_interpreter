#ifndef RUNNER_WEB_SHORTCUT_HOOK_H_
#define RUNNER_WEB_SHORTCUT_HOOK_H_
#include <windows.h>
#include <flutter/encodable_value.h>
#include "web_shortcut_matcher.h"

class WebShortcutHook {
 public:
  static constexpr UINT kFired = WM_APP + 0x53a;
  explicit WebShortcutHook(HWND window) : window_(window) {}
  ~WebShortcutHook() { Clear(); }
  flutter::EncodableMap Replace(const flutter::EncodableMap& request);
  void Clear();
  bool active() const { return hook_ != nullptr; }
  int reservation_count() const { return static_cast<int>(reservations_.size()); }
  bool Event(WPARAM generation, LPARAM index, flutter::EncodableMap& event) const;
 private:
  static LRESULT CALLBACK Keyboard(int code, WPARAM message, LPARAM data);
  static WebShortcutHook* owner_;
  static int Normalize(int code);
  HWND window_;
  HHOOK hook_ = nullptr;
  int64_t generation_ = 0;
  std::vector<std::string> actions_;
  std::vector<int> reservations_;
  std::set<int> raw_held_;
  WebShortcutMatcher matcher_;
};
#endif
