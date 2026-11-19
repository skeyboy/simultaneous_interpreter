#include "../utils/webview_host.h"
#include <WebView2.h>
#include <wrl.h>
#include <cassert>
#include <crtdbg.h>
#include <functional>
#include <iostream>
#include <string>
#include <fstream>
#include <iterator>
#include <cstring>

using namespace Microsoft::WRL;

void PumpUntil(const std::function<bool()>& done) {
  const auto deadline = GetTickCount64() + 15000;
  while (!done() && GetTickCount64() < deadline) {
    MSG msg;
    while (PeekMessageW(&msg, nullptr, 0, 0, PM_REMOVE)) {
      TranslateMessage(&msg);
      DispatchMessageW(&msg);
    }
    MsgWaitForMultipleObjects(0, nullptr, FALSE, 10, QS_ALLINPUT);
  }
  assert(done());
}

std::wstring Eval(ICoreWebView2* web, LPCWSTR script) {
  bool done = false;
  std::wstring result;
  assert(SUCCEEDED(web->ExecuteScript(script,
      Callback<ICoreWebView2ExecuteScriptCompletedHandler>(
          [&](HRESULT hr, LPCWSTR json) -> HRESULT {
            assert(SUCCEEDED(hr)); result = json; done = true; return S_OK;
          }).Get())));
  PumpUntil([&] { return done; });
  return result;
}

int main(int argc, char** argv) {
  _set_abort_behavior(0, _WRITE_ABORT_MSG | _CALL_REPORTFAULT);
  _CrtSetReportMode(_CRT_ASSERT, _CRTDBG_MODE_FILE);
  _CrtSetReportFile(_CRT_ASSERT, _CRTDBG_FILE_STDERR);
  assert(SUCCEEDED(CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED)));
  const bool legacy = argc > 1 && std::strcmp(argv[1], "legacy") == 0;
  HWND app = CreateWindowExW(0, L"STATIC", L"WebView focus regression",
      WS_OVERLAPPEDWINDOW, 100, 100, 640, 480, nullptr, nullptr, nullptr, nullptr);
  HWND flutter = CreateWindowExW(0, L"STATIC", L"Flutter", WS_CHILD | WS_VISIBLE,
      0, 0, 600, 400, app, nullptr, nullptr, nullptr);
  HWND host = legacy ? CreateWindowExW(0, L"STATIC", L"", 0,
      0, 0, 600, 400, flutter, nullptr, nullptr, nullptr) :
      flutter_inappwebview_plugin::CreateWebViewHost(flutter, L"STATIC", nullptr);
  assert(app && flutter && host);
  wchar_t temp[MAX_PATH];
  GetTempPathW(MAX_PATH, temp);
  const auto profile = std::wstring(temp) + L"si-webview-focus-regression";
  ComPtr<ICoreWebView2Environment> env;
  bool ready = false;
  assert(SUCCEEDED(CreateCoreWebView2EnvironmentWithOptions(nullptr, profile.c_str(), nullptr,
      Callback<ICoreWebView2CreateCoreWebView2EnvironmentCompletedHandler>(
          [&](HRESULT hr, ICoreWebView2Environment* value) -> HRESULT {
            assert(SUCCEEDED(hr)); env = value; ready = true; return S_OK;
          }).Get())));
  PumpUntil([&] { return ready; });
  ComPtr<ICoreWebView2Environment3> env3;
  assert(SUCCEEDED(env.As(&env3)));
  ComPtr<ICoreWebView2CompositionController> composition;
  ready = false;
  assert(SUCCEEDED(env3->CreateCoreWebView2CompositionController(host,
      Callback<ICoreWebView2CreateCoreWebView2CompositionControllerCompletedHandler>(
          [&](HRESULT hr, ICoreWebView2CompositionController* value) -> HRESULT {
            assert(SUCCEEDED(hr)); composition = value; ready = true; return S_OK;
          }).Get())));
  PumpUntil([&] { return ready; });
  ComPtr<ICoreWebView2Controller> controller;
  assert(SUCCEEDED(composition.As(&controller)));
  ComPtr<ICoreWebView2> web;
  assert(SUCCEEDED(controller->get_CoreWebView2(&web)));
  controller->put_Bounds({0, 0, 600, 400});
  controller->put_IsVisible(TRUE);
  const bool scripts = argc > 2;
  if (scripts) {
    std::ifstream file(argv[2], std::ios::binary);
    assert(file.good());
    const std::string bytes((std::istreambuf_iterator<char>(file)), {});
    const int length = MultiByteToWideChar(CP_UTF8, 0, bytes.data(), static_cast<int>(bytes.size()), nullptr, 0);
    std::wstring script(length, L'\0');
    MultiByteToWideChar(CP_UTF8, 0, bytes.data(), static_cast<int>(bytes.size()), script.data(), length);
    ready = false;
    assert(SUCCEEDED(web->AddScriptToExecuteOnDocumentCreated(script.c_str(),
        Callback<ICoreWebView2AddScriptToExecuteOnDocumentCreatedCompletedHandler>(
            [&](HRESULT hr, LPCWSTR) -> HRESULT {
              assert(SUCCEEDED(hr)); ready = true; return S_OK;
            }).Get())));
    PumpUntil([&] { return ready; });
  }
  ready = false;
  EventRegistrationToken token{};
  web->add_NavigationCompleted(Callback<ICoreWebView2NavigationCompletedEventHandler>(
      [&](ICoreWebView2*, ICoreWebView2NavigationCompletedEventArgs* args) -> HRESULT {
        BOOL success = FALSE; args->get_IsSuccess(&success); assert(success);
        ready = true; return S_OK;
      }).Get(), &token);
  assert(SUCCEEDED(web->NavigateToString(LR"HTML(
    <style>input,button{position:absolute;left:8px;width:180px;height:36px;box-sizing:border-box}
    #a{top:8px}#b{top:60px}#open{top:112px}dialog{margin:0;left:240px;top:10px}
    #inside,#other,#close{position:static;display:block}</style>
    <input id=a autofocus><input id=b><button id=open onclick="popup.showModal()">Open</button>
    <dialog id=popup><input id=inside><input id=other><button id=close onclick="popup.close()">Close</button></dialog>
    <script>window.events=[];for(const name of ['mousedown','mouseup','click','focusin','focusout'])
    document.addEventListener(name,e=>events.push(name+':'+e.target.id),true);</script>
  )HTML")));
  PumpUntil([&] { return ready; });
  if (scripts) {
    assert(Eval(web.Get(), L"window.__interpreterWindowDragInstalled===true") == L"true");
  } else {
    assert(Eval(web.Get(), L"window.__interpreterWindowDragInstalled===true") == L"false");
  }
  ShowWindow(app, SW_SHOW);
  const auto click = [&](POINT point, LPCWSTR expected) {
    Eval(web.Get(), L"events=[]");
    SetActiveWindow(app);
    SetFocus(flutter);
    composition->SendMouseInput(COREWEBVIEW2_MOUSE_EVENT_KIND_MOVE,
        COREWEBVIEW2_MOUSE_EVENT_VIRTUAL_KEYS_NONE, 0, point);
    composition->SendMouseInput(COREWEBVIEW2_MOUSE_EVENT_KIND_LEFT_BUTTON_DOWN,
        COREWEBVIEW2_MOUSE_EVENT_VIRTUAL_KEYS_LEFT_BUTTON, 0, point);
    composition->SendMouseInput(COREWEBVIEW2_MOUSE_EVENT_KIND_LEFT_BUTTON_UP,
        COREWEBVIEW2_MOUSE_EVENT_VIRTUAL_KEYS_NONE, 0, point);
    PumpUntil([&] { return Eval(web.Get(), L"events.some(e=>e.startsWith('click:'))") == L"true"; });
    const auto active = Eval(web.Get(), L"document.activeElement.id");
    if (active != expected) std::wcout << L"Expected " << expected << L", got " << active << std::endl;
    assert(active == expected);
    assert(Eval(web.Get(), L"events.filter(e=>e.startsWith('click:')).length") == L"1");
    assert(GetActiveWindow() == (legacy ? host : app));
  };
  for (bool pinned : {false, true}) {
    SetWindowLongPtrW(app, GWL_STYLE, pinned ? WS_POPUP | WS_THICKFRAME : WS_OVERLAPPEDWINDOW);
    SetWindowPos(app, pinned ? HWND_TOPMOST : HWND_NOTOPMOST, 0, 0, 0, 0,
        SWP_NOMOVE | SWP_NOSIZE | SWP_NOACTIVATE | SWP_FRAMECHANGED);
    for (int i = 0; i < 20; ++i) {
      Eval(web.Get(), L"events=[]");
      SetActiveWindow(app);
      SetFocus(flutter);
      const bool second = (i % 2) != 0;
      POINT point{30, second ? 75 : 20};
      composition->SendMouseInput(COREWEBVIEW2_MOUSE_EVENT_KIND_MOVE,
          COREWEBVIEW2_MOUSE_EVENT_VIRTUAL_KEYS_NONE, 0, point);
      // Model Flutter taking native focus before forwarding each click.
      composition->SendMouseInput(COREWEBVIEW2_MOUSE_EVENT_KIND_LEFT_BUTTON_DOWN,
          COREWEBVIEW2_MOUSE_EVENT_VIRTUAL_KEYS_LEFT_BUTTON, 0, point);
      composition->SendMouseInput(COREWEBVIEW2_MOUSE_EVENT_KIND_LEFT_BUTTON_UP,
          COREWEBVIEW2_MOUSE_EVENT_VIRTUAL_KEYS_NONE, 0, point);
      assert(GetActiveWindow() == (legacy ? host : app));
      assert(GetAncestor(GetFocus(), GA_ROOT) == (legacy ? host : app));
      PumpUntil([&] { return Eval(web.Get(), L"events.some(e=>e.startsWith('mouseup:'))") == L"true"; });
      const auto active = Eval(web.Get(), L"document.activeElement.id");
      if (active != (second ? L"\"b\"" : L"\"a\"")) {
        std::wcout << L"click " << i << L": " << active << L" "
                   << Eval(web.Get(), L"JSON.stringify(events)") << std::endl;
      }
      assert(active == (second ? L"\"b\"" : L"\"a\""));
    }
  }
  if (!legacy) {
    // Reproduce stale hover: intending to click B but forwarding cached A
    // coordinates focuses A, with and without the app's interaction scripts.
    click({30, 20}, L"\"a\"");
    const auto clickElement = [&](LPCWSTR id, LPCWSTR expected) {
      const auto script = std::wstring(L"(()=>{const r=document.getElementById('") + id +
          L"').getBoundingClientRect();return [Math.round(r.x+r.width/2),Math.round(r.y+r.height/2)]})()";
      const auto json = Eval(web.Get(), script.c_str());
      POINT point{};
      assert(swscanf_s(json.c_str(), L"[%ld,%ld]", &point.x, &point.y) == 2);
      click(point, expected);
    };
    for (int cycle = 0; cycle < 4; ++cycle) {
      clickElement(L"b", L"\"b\"");
      clickElement(L"a", L"\"a\"");
      clickElement(L"open", L"\"inside\"");
      clickElement(L"other", L"\"other\"");
      clickElement(L"inside", L"\"inside\"");
      clickElement(L"close", L"\"open\"");
      clickElement(L"b", L"\"b\"");
    }
    std::cout << "DOM single-click inputs/dialogs passed; interaction scripts "
              << (scripts ? "ON" : "OFF") << "\n";
  }
  web->remove_NavigationCompleted(token);
  controller->Close();
  web.Reset(); controller.Reset(); composition.Reset(); env3.Reset(); env.Reset();
  DestroyWindow(host); DestroyWindow(app);
  CoUninitialize();
  std::cout << (legacy ? "Legacy reproduced: browser deactivates app" :
      "Fixed: app stays active during browser input") << " (40 cycles, normal/floating topmost)\n";
}
