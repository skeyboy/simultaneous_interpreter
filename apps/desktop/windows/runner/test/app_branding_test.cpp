#include "../app_branding.h"
#include <iostream>
#include <vector>
#define CHECK(condition) if (!(condition)) { std::cerr << "Check failed: " #condition "\n"; return 1; }

int main() {
#ifdef SI_DEBUG_BUILD
  CHECK(AppBrandName() == AppBrandName(::GetUserDefaultUILanguage(), true));
#else
  CHECK(AppBrandName() == AppBrandName(::GetUserDefaultUILanguage(), false));
#endif
  const std::vector<std::pair<LANGID, std::wstring>> cases = {
      {0x0409, L"Simultaneous Interpreter"}, {0x0419, L"Simultaneous Interpreter"},
      {0x0411, L"Simultaneous Interpreter"}, {0x0804, L"译员同传"},
      {0x1004, L"译员同传"}, {0x0404, L"譯員同傳"},
      {0x0c04, L"譯員同傳"}, {0x1404, L"譯員同傳"}};
  for (const auto& entry : cases) {
    CHECK(AppBrandName(entry.first, false) == entry.second);
    CHECK(AppBrandName(entry.first, true) == entry.second + L" Debug");
    if (entry.first == 0x0419 || entry.first == 0x0411) continue;
    const auto resource = ::FindResourceExW(nullptr, RT_VERSION, MAKEINTRESOURCEW(1), entry.first);
    CHECK(resource);
    const auto data = ::LockResource(::LoadResource(nullptr, resource));
    CHECK(data);
    wchar_t query[128]{};
    swprintf_s(query, L"\\StringFileInfo\\%04x04b0\\ProductName", entry.first);
    void* value = nullptr;
    UINT length = 0;
    CHECK(::VerQueryValueW(data, query, &value, &length));
#ifdef SI_DEBUG_BUILD
    CHECK(std::wstring(static_cast<wchar_t*>(value)) == entry.second + L" Debug");
#else
    CHECK(std::wstring(static_cast<wchar_t*>(value)) == entry.second);
#endif
  }
  std::cout << "Native branding and multilingual version resources passed.\n";
}
