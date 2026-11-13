#include "../apps/desktop/windows/runner/web_shortcut_matcher.h"
#include <cassert>
#include <iostream>
int main() {
  WebShortcutMatcher matcher;
  matcher.Reset({{65}, {65, 66}, {17, 75}, {16, 17}});
  assert(matcher.Key(65, true) == -1);
  assert(matcher.Key(65, true) == -1); // repeat
  assert(matcher.Key(65, false) == 0);
  assert(matcher.Key(65, true) == -1);
  assert(matcher.Key(66, true) == 1);
  assert(matcher.Key(66, true) == -1);
  assert(matcher.Key(65, false) == -1);
  assert(matcher.Key(66, false) == -1);
  assert(matcher.Key(66, true) == -1);
  assert(matcher.Key(65, true) == 1); // opposite order
  assert(matcher.Key(66, false) == -1);
  assert(matcher.Key(65, false) == -1);
  assert(matcher.Key(75, true) == -1);
  assert(matcher.Key(17, true) == 2);
  assert(matcher.Key(75, false) == -1);
  assert(matcher.Key(17, false) == -1);
  assert(matcher.Key(16, true) == -1);
  assert(matcher.Key(17, true) == 3);
  matcher.Reset({{65}}, {65});
  assert(matcher.Key(65, false) == -1); // held during change
  assert(matcher.Key(65, true) == -1);
  assert(matcher.Key(65, false) == 0);
  matcher.Reset({});
  assert(matcher.Key(65, true) == -1);
  assert(matcher.Key(65, false) == -1);
  std::cout << "Native chord matcher: release, chords, order, repeats, modifiers, reconfiguration passed\n";
}
