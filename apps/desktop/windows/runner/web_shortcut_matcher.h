#ifndef RUNNER_WEB_SHORTCUT_MATCHER_H_
#define RUNNER_WEB_SHORTCUT_MATCHER_H_

#include <set>
#include <vector>
#include <utility>

// Platform-independent chord state. Native hook and automation use this same
// matcher: no timers, DOM focus, or business action names enter keyboard logic.
class WebShortcutMatcher {
 public:
  void Reset(std::vector<std::set<int>> bindings, std::set<int> held = {}) {
    bindings_ = std::move(bindings);
    held_ = std::move(held);
    chorded_ = !held_.empty(); // Keys held during reconfiguration cannot fire.
  }
  int Key(int code, bool down) {
    if (down) {
      if (!held_.insert(code).second) return -1;
      if (held_.size() > 1) chorded_ = true;
      if (held_.size() == 2) return Match();
      return -1;
    }
    const int result = !chorded_ && held_.size() == 1 && held_.count(code) ? Match() : -1;
    held_.erase(code);
    if (held_.empty()) chorded_ = false;
    return result;
  }
 private:
  int Match() const {
    for (size_t i = 0; i < bindings_.size(); ++i) {
      if (held_ == bindings_[i]) return static_cast<int>(i);
    }
    return -1;
  }
  std::vector<std::set<int>> bindings_;
  std::set<int> held_;
  bool chorded_ = false;
};
#endif
