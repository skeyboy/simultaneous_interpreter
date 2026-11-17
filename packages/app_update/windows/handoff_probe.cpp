#include "update_security.h"
#include <cstdio>
#include <vector>
#include <algorithm>
#include <filesystem>
#include <fstream>

int wmain(int argc, wchar_t** argv) {
  if (argc < 2 || argc > 4) return 64;
  const bool lifecycle=argc==4;
  const bool chunked=argc==3;
  std::filesystem::path test_directory;
  SECURITY_ATTRIBUTES security{sizeof(security), nullptr, TRUE};
  HANDLE input = nullptr, output = nullptr;
  HANDLE ready = ::CreateEventW(&security, TRUE, FALSE, nullptr);
  HANDLE parent = lifecycle ? ::CreateEventW(&security,TRUE,FALSE,nullptr) : ::OpenProcess(SYNCHRONIZE, TRUE, ::GetCurrentProcessId());
  HANDLE lock = ::CreateMutexW(&security, FALSE, nullptr);
  if (!ready || !parent || !lock || !::CreatePipe(&input, &output, &security, 65536)) return 2;
  ::SetHandleInformation(output, HANDLE_FLAG_INHERIT, 0);
  SIZE_T size=0; ::InitializeProcThreadAttributeList(nullptr,1,0,&size);
  std::vector<BYTE> attributes_buffer(size);
  auto* attributes=reinterpret_cast<LPPROC_THREAD_ATTRIBUTE_LIST>(attributes_buffer.data());
  if(!::InitializeProcThreadAttributeList(attributes,1,0,&size)) return 3;
  HANDLE inherited[]{input,ready,parent,lock};
  if(!::UpdateProcThreadAttribute(attributes,0,PROC_THREAD_ATTRIBUTE_HANDLE_LIST,inherited,sizeof(inherited),nullptr,nullptr))return 4;
  STARTUPINFOEXW startup{};startup.StartupInfo.cb=sizeof(startup);startup.lpAttributeList=attributes;
  PROCESS_INFORMATION child{};
  std::wstring command=L"\""+std::wstring(argv[1])+L"\" "+std::to_wstring(reinterpret_cast<uintptr_t>(input))+L" "+
    std::to_wstring(reinterpret_cast<uintptr_t>(ready))+L" "+std::to_wstring(reinterpret_cast<uintptr_t>(parent))+L" "+
    std::to_wstring(reinterpret_cast<uintptr_t>(lock));
  const auto started=::GetTickCount64();
  if(!::CreateProcessW(argv[1],command.data(),nullptr,nullptr,TRUE,EXTENDED_STARTUPINFO_PRESENT|CREATE_NO_WINDOW,
      nullptr,nullptr,&startup.StartupInfo,&child)){printf("CreateProcess error=%lu\n",::GetLastError());return 5;}
  ::DeleteProcThreadAttributeList(attributes);
  app_update::Handoff job;
  if(lifecycle) {
    wchar_t temporary[MAX_PATH]{};::GetTempPathW(MAX_PATH,temporary);
    test_directory=std::filesystem::path(temporary)/(L"si-helper-lifecycle-"+std::to_wstring(::GetCurrentProcessId())+L"-"+std::to_wstring(::GetTickCount64()));
    std::filesystem::create_directory(test_directory);
    const auto package=test_directory/L"setup.exe", restart=test_directory/L"app.exe";
    if(!::CopyFileW(argv[3],package.c_str(),TRUE) || !::CopyFileW(argv[3],restart.c_str(),TRUE))return 8;
    wcscpy_s(job.package,package.c_str());wcscpy_s(job.restart,restart.c_str());wcscpy_s(job.directory,test_directory.c_str());
    HANDLE package_handle=::CreateFileW(package.c_str(),GENERIC_READ,FILE_SHARE_READ,nullptr,OPEN_EXISTING,0,nullptr);
    if(package_handle==INVALID_HANDLE_VALUE)return 9;
    wcscpy_s(job.sha256,app_update::HashFile(package_handle).c_str());::CloseHandle(package_handle);
    job.verify_signature=false;
  }
  DWORD written=0;
  while(written<sizeof(job)) {
    const DWORD length=chunked?static_cast<DWORD>(std::min<size_t>(512,sizeof(job)-written)):
      static_cast<DWORD>(sizeof(job)-written);
    DWORD chunk=0;
    if(!::WriteFile(output,reinterpret_cast<const BYTE*>(&job)+written,length,&chunk,nullptr) || !chunk){
      printf("WriteFile error=%lu\n",::GetLastError());::TerminateProcess(child.hProcess,1);return 6;
    }
    written+=chunk;
    if(chunked)::Sleep(2);
  }
  HANDLE waiting[]{ready,child.hProcess};
  const auto status=::WaitForMultipleObjects(2,waiting,FALSE,10000);
  DWORD exit_code=0;::GetExitCodeProcess(child.hProcess,&exit_code);
  printf("ready_status=%lu helper_exit=%lu elapsed_ms=%llu sent=%lu expected=%zu\n",status,exit_code,
    ::GetTickCount64()-started,written,sizeof(job));
  bool completed=status==WAIT_OBJECT_0;
  if(lifecycle && completed) {
    ::SetEvent(parent); // Stand in for the production parent-process exit.
    completed=::WaitForSingleObject(child.hProcess,10000)==WAIT_OBJECT_0;
    for(int attempt=0;attempt<50 && !std::filesystem::exists(test_directory/L"restarted.txt");attempt++)::Sleep(100);
    std::ifstream arguments_file(test_directory/L"installer.args.txt");
    const std::string installer_arguments((std::istreambuf_iterator<char>(arguments_file)),{});
    std::ifstream result_file(test_directory/L"result.json");
    const std::string result((std::istreambuf_iterator<char>(result_file)),{});
    completed=completed && std::filesystem::exists(test_directory/L"restarted.txt") &&
      installer_arguments.find("/SILENT")!=std::string::npos && result.find("completed")!=std::string::npos;
    printf("unsigned fixture automatic install/restart: %s\n",completed?"passed":"failed");
  } else {
    // Stop the handshake-only probe before the real parent exits; no installer runs.
    ::TerminateProcess(child.hProcess,0);::WaitForSingleObject(child.hProcess,5000);
  }
  for(auto handle:{input,output,ready,parent,lock,child.hThread,child.hProcess})::CloseHandle(handle);
  return completed?0:7;
}
