// Harmless installer/restart stand-in for the native helper lifecycle test.
#include "update_security.h"
#include <filesystem>
#include <cstdio>
int WINAPI wWinMain(HINSTANCE,HINSTANCE,wchar_t*,int) {
  const auto directory=std::filesystem::path(app_update::ExecutablePath()).parent_path();
  const std::wstring command=::GetCommandLineW();
  const bool install=command.find(L"/APPUPDATE=1")!=std::wstring::npos;
  FILE* output=nullptr;
  if(_wfopen_s(&output,(directory/(install?L"installer.args.txt":L"restarted.txt")).c_str(),L"wb")!=0)return 1;
  if(install) {
    for(const auto value:command) fputc(value<128?static_cast<int>(value):'?',output);
  } else fputs("restarted",output);
  fclose(output);return 0;
}
