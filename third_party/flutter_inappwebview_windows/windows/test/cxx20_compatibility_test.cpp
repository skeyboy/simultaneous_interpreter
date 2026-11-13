#include <cassert>
#include <iostream>
#include <filesystem>
#include <winrt/base.h>
#include "../utils/util.h"
#include "../utils/string.h"
#include "../types/rect.h"
#include "../types/size_2d.h"
#include "../types/permission_response.h"
#include "../types/web_resource_response.h"

#ifndef __cpp_lib_coroutine
#error C++/WinRT must use standard coroutine support
#endif

int main() {
  using namespace flutter_inappwebview_plugin;
  winrt::init_apartment();
  std::string text = "AbC";
  to_lowercase(text);
  assert(text == "abc");
  to_uppercase(text);
  assert(text == "ABC");
  assert(to_lowercase_copy(text) == "abc");
  assert(text == "ABC");
  assert(to_uppercase_copy(std::string("xyz")) == "XYZ");
  assert(join(std::vector<std::string>{}, ",").empty());
  assert(join(std::vector<std::string>{"a"}, ",") == "a");
  assert(join(std::vector<std::string>{"a", "b", "c"}, ",") == "a,b,c");
  assert(join(std::vector<std::wstring>{}, std::wstring(L"," )).empty());
  assert(join(std::vector<std::wstring>{L"a", L"b"}, std::wstring(L",")) == L"a,b");
  assert(variant_to_string(std::variant<std::string, int64_t>(std::string("value"))) == "value");
  assert(variant_to_string(std::variant<std::string, int64_t>(int64_t(42))) == "42");
  const std::u8string utf8 = u8"folder/\u4e2d\u6587";
  assert(std::filesystem::path(utf8).u8string() == utf8);
  winrt::uninit_apartment();
  std::cout << "C++20 WebView compatibility: standard coroutines, headers, string mutation/copy and variant conversion passed\n";
}
