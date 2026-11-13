#include "web_shortcut_hook.h"
#include <algorithm>

namespace {
using flutter::EncodableValue;
using flutter::EncodableMap;
using flutter::EncodableList;
const EncodableValue* Field(const EncodableMap& map, const char* key) {
  const auto it = map.find(EncodableValue(key));
  return it == map.end() ? nullptr : &it->second;
}
int64_t Integer(const EncodableValue* value) {
  if (!value) return -1;
  if (const auto* number = std::get_if<int32_t>(value)) return *number;
  if (const auto* number = std::get_if<int64_t>(value)) return *number;
  return -1;
}
EncodableMap Failure(const std::string& action, const char* reason) {
  return {{EncodableValue("success"), EncodableValue(false)},
    {EncodableValue("errors"), EncodableValue(EncodableList{EncodableValue(EncodableMap{
      {EncodableValue("action"), EncodableValue(action)},
      {EncodableValue("reason"), EncodableValue(reason)}})})}};
}
UINT Modifier(int code) {
  switch (code) {
    case VK_CONTROL: return MOD_CONTROL;
    case VK_MENU: return MOD_ALT;
    case VK_SHIFT: return MOD_SHIFT;
    case VK_LWIN: return MOD_WIN;
    default: return 0;
  }
}
}

WebShortcutHook* WebShortcutHook::owner_ = nullptr;

int WebShortcutHook::Normalize(int code) {
  switch (code) {
    case VK_LCONTROL: case VK_RCONTROL: return VK_CONTROL;
    case VK_LMENU: case VK_RMENU: return VK_MENU;
    case VK_LSHIFT: case VK_RSHIFT: return VK_SHIFT;
    case VK_RWIN: return VK_LWIN;
    default: return code;
  }
}

void WebShortcutHook::Clear() {
  if (hook_) { ::UnhookWindowsHookEx(hook_); hook_ = nullptr; }
  if (owner_ == this) owner_ = nullptr;
  for (const int id : reservations_) ::UnregisterHotKey(window_, id);
  reservations_.clear();
  actions_.clear();
  raw_held_.clear();
  matcher_.Reset({});
}

EncodableMap WebShortcutHook::Replace(const EncodableMap& request) {
  const auto generation = Integer(Field(request, "generation"));
  if (generation < generation_) return Failure("", "stale_document");
  Clear();
  generation_ = generation;
  const auto* input = Field(request, "bindings");
  const auto* bindings = input ? std::get_if<EncodableList>(input) : nullptr;
  if (generation < 0 || !bindings || bindings->size() > 128) return Failure("", "invalid_request");
  std::vector<std::set<int>> chords;
  std::set<std::string> seen_actions;
  for (const auto& item : *bindings) {
    const auto* binding = std::get_if<EncodableMap>(&item);
    const auto* action_field = binding ? Field(*binding, "action") : nullptr;
    const auto* action = action_field ? std::get_if<std::string>(action_field) : nullptr;
    const auto* codes_field = binding ? Field(*binding, "codes") : nullptr;
    const auto* codes = codes_field ? std::get_if<EncodableList>(codes_field) : nullptr;
    if (!action || action->empty() || action->size() > 512 || !seen_actions.insert(*action).second ||
        !codes || codes->empty() || codes->size() > 2) { Clear(); return Failure("", "invalid_request"); }
    std::set<int> chord;
    UINT modifiers = 0;
    int ordinary = 0, ordinary_count = 0;
    for (const auto& code : *codes) {
      const auto key = Integer(&code);
      if (key <= 0 || key > 255 || !chord.insert(static_cast<int>(key)).second) {
        Clear(); return Failure(*action, "unsupported_combination");
      }
      const auto modifier = Modifier(static_cast<int>(key));
      if (modifier) modifiers |= modifier;
      else { ordinary = static_cast<int>(key); ordinary_count++; }
    }
    if (std::find(chords.begin(), chords.end(), chord) != chords.end()) {
      Clear(); return Failure(*action, "occupied");
    }
    // Known secure/system/application combinations cannot be promised as usable.
    if ((modifiers & MOD_WIN && (ordinary == 'L' || ordinary == 'U')) ||
        (modifiers & MOD_ALT && (ordinary == VK_TAB || ordinary == VK_F4)) ||
        chord.count(VK_F12) || chord.count(VK_F5) ||
        (modifiers & MOD_CONTROL && ordinary == 'R')) {
      Clear(); return Failure(*action, "reserved_by_system");
    }
    // Reserve representable chords, detecting OS/other-process hotkey conflicts.
    // Two ordinary keys and modifier-only chords use hook observation instead.
    if (ordinary_count == 1) {
      const int id = 0x6000 + static_cast<int>(actions_.size());
      if (!::RegisterHotKey(window_, id, modifiers | MOD_NOREPEAT, ordinary)) {
        Clear(); return Failure(*action, "occupied");
      }
      reservations_.push_back(id);
    }
    actions_.push_back(*action);
    chords.push_back(std::move(chord));
  }
  if (!actions_.empty()) {
    if (owner_ && owner_ != this) { Clear(); return Failure("", "occupied"); }
    std::set<int> held;
    for (int code = 7; code <= 255; ++code) {
      if (code == VK_CONTROL || code == VK_MENU || code == VK_SHIFT) continue;
      if (::GetAsyncKeyState(code) & 0x8000) { raw_held_.insert(code); held.insert(Normalize(code)); }
    }
    matcher_.Reset(std::move(chords), std::move(held));
    owner_ = this;
    hook_ = ::SetWindowsHookExW(WH_KEYBOARD_LL, Keyboard, ::GetModuleHandleW(nullptr), 0);
    if (!hook_) { Clear(); return Failure("", "backend_unavailable"); }
  }
  return {{EncodableValue("success"), EncodableValue(true)}};
}

LRESULT CALLBACK WebShortcutHook::Keyboard(int code, WPARAM message, LPARAM data) {
  auto* self = owner_;
  if (code == HC_ACTION && self) {
    const auto* event = reinterpret_cast<const KBDLLHOOKSTRUCT*>(data);
    const bool down = message == WM_KEYDOWN || message == WM_SYSKEYDOWN;
    const bool up = message == WM_KEYUP || message == WM_SYSKEYUP;
    if (down || up) {
      const int raw = static_cast<int>(event->vkCode);
      const int normalized = Normalize(raw);
      bool changed;
      if (down) changed = self->raw_held_.insert(raw).second;
      else {
        changed = self->raw_held_.erase(raw) != 0;
        if (std::any_of(self->raw_held_.begin(), self->raw_held_.end(),
            [normalized](int key) { return Normalize(key) == normalized; })) changed = false;
      }
      if (changed) {
        const int index = self->matcher_.Key(normalized, down);
        if (index >= 0) ::PostMessageW(self->window_, kFired, static_cast<WPARAM>(self->generation_), index);
      }
    }
  }
  // Observe keyboard events. No synthetic DOM events or unrelated key swallowing.
  return ::CallNextHookEx(nullptr, code, message, data);
}

bool WebShortcutHook::Event(WPARAM generation, LPARAM index, EncodableMap& event) const {
  if (!hook_ || static_cast<int64_t>(generation) != generation_ || index < 0 ||
      static_cast<size_t>(index) >= actions_.size()) return false;
  event = {{EncodableValue("generation"), EncodableValue(generation_)},
    {EncodableValue("action"), EncodableValue(actions_[static_cast<size_t>(index)])}};
  return true;
}
