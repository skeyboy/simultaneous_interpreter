#ifndef RUNNER_APP_BRANDING_H_
#define RUNNER_APP_BRANDING_H_
#include <windows.h>
#include <string>

// Product identity follows the Windows display language, independently of Web UI.
inline std::wstring AppBrandName(LANGID language, bool debug) {
  std::wstring name = L"Simultaneous Interpreter";
  if (PRIMARYLANGID(language) == LANG_CHINESE) {
    const auto region = SUBLANGID(language);
    name = (region == SUBLANG_CHINESE_TRADITIONAL ||
            region == SUBLANG_CHINESE_HONGKONG || region == SUBLANG_CHINESE_MACAU)
        ? L"\u8b6f\u54e1\u540c\u50b3" : L"\u8bd1\u5458\u540c\u4f20";
  }
  return name + (debug ? L" Debug" : L"");
}

inline std::wstring AppBrandName() {
#if defined(SI_DEBUG_BUILD) || !defined(NDEBUG)
  constexpr bool debug = true;
#else
  constexpr bool debug = false;
#endif
  return AppBrandName(::GetUserDefaultUILanguage(), debug);
}

inline std::wstring AppWindowTitle(bool logs) {
  const auto language = ::GetUserDefaultUILanguage();
  if (PRIMARYLANGID(language) == LANG_CHINESE) {
    const auto region = SUBLANGID(language);
    const bool traditional = region == SUBLANG_CHINESE_TRADITIONAL ||
        region == SUBLANG_CHINESE_HONGKONG || region == SUBLANG_CHINESE_MACAU;
    return AppBrandName() + (logs ? (traditional ? L" \u00b7 \u65e5\u8a8c" : L" \u00b7 \u65e5\u5fd7")
                                : (traditional ? L" \u00b7 \u526f\u8996\u7a97" : L" \u00b7 \u526f\u7a97\u53e3"));
  }
  return AppBrandName() + (logs ? L" \u00b7 Logs" : L" \u00b7 Secondary window");
}
#endif
