# Local Windows lifecycle patch

## MSVC compiler PDB writes and Debug incremental linking

Enable `/FS` for the plugin's MSVC compiler invocations. Debug `/Zi` translation
units share the target's compiler PDB (for example `vc143.pdb`), so concurrent
writes must be coordinated through MSPDBSRV. This addresses C1041 during
VSCode/Flutter Windows Debug builds while keeping debugging symbols and parallel
compilation. Change the managed CMake source, not generated `.vcxproj` files or
the temporary `.plugin_symlinks` tree. Separate build processes must still use
separate output directories.

Disable incremental linking for this plugin in Debug with `/INCREMENTAL:NO` to
avoid LNK1104 on its `.ilk` database. Keep `/DEBUG` and linker PDB output for
native debugging. This trades incremental native relinking for predictable
full links; Dart hot reload remains available. Avoid running a verification
build and a VSCode launch against `C:\si` simultaneously.

Reference: [Microsoft /FS documentation](https://learn.microsoft.com/en-us/cpp/build/reference/fs-force-synchronous-pdb-writes?view=msvc-170).
Linker reference: [Microsoft /INCREMENTAL documentation](https://learn.microsoft.com/en-us/cpp/build/reference/incremental-link-incrementally?view=msvc-170).

## Application-update bridge source

The `appUpdate` and `getFlutterVersion` callbacks accept only messages whose
WebView2-reported source equals the current top-level document URL. Frame/source
flags supplied inside the JS message are not trusted. The Dart host additionally
checks the configured document generation/origin; update commands require a
bundled business page or an explicitly configured HTTPS origin. Signed release
manifests and installer publisher validation remain independent checks.

## Incremental NuGet restore

The dependency target previously ran three nuget processes on every default
build. Versioned stamps, imported targets and required headers now declare the
restore outputs, with an explicit plugin dependency. Missing output or a changed
version restores only the selected package; restore_nuget.cmake validates the
managed path and removes incomplete package contents before invoking NuGet, so
its 'already installed' check cannot preserve a missing header.

## Microphone permissions and null permission replies

Without an onPermissionRequest callback, Dart returns null. The upstream
PermissionRequestCallback decoder dereferenced that null before reaching its
default DENY branch. Treat null, explicit null and non-map replies as absent;
test missing implementation, error and valid grant replies as well. Run
`tool/test_windows_webview_callback.ps1 -Workspace C:\si-microphone-1111 -Permission`.

PermissionRequested now retains its COM event args through the async reply,
does not capture the WebView's raw this in reply closures, denies late replies
after destruction, and completes the deferral once. SavesInProfile is disabled
when supported so new host decisions do not silently become permanent site
permissions. The deprecated Android callback string conversion is isolated
from Windows integer permission resources. Dart's AssetWebView explicitly
grants only microphone requests from its secure configured/current origin.

## Native select/context menu screen coordinates

The texture-backed view's hidden owned HWND used estimated title-bar/border
metrics and was repositioned only when Dart's cached widget geometry changed.
Moving/maximizing the app or changing normal/floating frame styles could leave
native HTML select menus anchored at an old screen position although the texture
and pointer hit testing remained correct. WebView2 was also never notified of
parent position changes.

Map the signed, fractional logical widget offset through the Flutter HWND's
actual client origin with ClientToScreen, align the host's client origin, and
call NotifyParentWindowPositionChanged. Subscribe to top-level geometry messages
and resync before pointer button input; unregister the delegate on teardown.
The composition host is now a hidden child HWND (see the focus fix below).
Its coordinates are mapped into its parent's client area; topmost state belongs
to the app root, and unchanged geometry does not trigger redundant moves.
Run `tool/test_windows_webview_position.ps1 -Workspace C:\si` to exercise window
movement, frame switching, maximize/restore, topmost synchronization, negative
positions and 100/125/150/200% scale inputs using real Win32 HWNDs.

## Browser input deactivating the app

The texture host was created with style 0. Passing Flutter's HWND as hWndParent
therefore assigned an owner, rather than creating a child. WebView2 keyboard
focus activated that hidden top-level host and deactivated the app. Subsequent
Flutter clicks reactivated the app, producing repeated activation changes.
This reproduces with real WebView2 composition controllers without any injected
JS, both with and without topmost mode. Drag JS only calls the native move loop
after a six-pixel mouse movement; ordinary clicks do not call it. Topmost updates
already use SWP_NOACTIVATE.

CreateWebViewHost now specifies WS_CHILD. Browser focus stays beneath the app's
root HWND. Position updates use parent-client coordinates and SWP_NOZORDER for
children. Notify WebView2 on ancestor geometry changes even when the child's
local offset stays unchanged. The hidden host remains texture-backed.

Run `tool/test_windows_webview_focus.ps1 -Workspace C:\si`: the same real
WebView2 test first reproduces legacy activation loss, then verifies 40 input
cycles on the fixed factory in normal/topmost modes. The position test also
checks 40 focus cycles and that geometry updates leave another active window
alone. No focus timers or forced foreground-window calls are added.

## Single-click DOM focus after pointer/focus transitions

The private button channel previously carried only button/isDown, so native
SendMouseInput reused lastCursorPos_ from a separate hover/move message. A down
or up without a preceding hover could hit the previous element instead of the
current input/dialog control. Carry local x/y on down, up and cancellation, and
update the native cursor in that same channel handler before forwarding the
button. Touch retains its existing per-event coordinates.
Remove the 50ms Flutter focus retry as well: a later focus selection must not
be overridden by a timer left behind by an earlier WebView click. The regression
selects another focus target inside that interval and fails with the old retry.

The Flutter regression sends button events without hover and checks their own
coordinates. The real WebView2 test now verifies DOM single-click focus and modal
controls, both with and without the actual app drag/context-menu scripts. Wait
for browser click delivery before reading DOM focus; native SendMouseInput
success alone is insufficient to prove DOM event delivery.

## Null JavaScript handler replies and CMake dependency target

Loading `http://192.168.0.15:8081/interpreter` reproduced a native access violation (`0xc0000005`) in `flutter_inappwebview_windows_plugin.dll`. The native stack runs from `StandardMethodCodec::DecodeAndProcessResponseEnvelopeInternal` through the JS handler callback to `EncodableValue::IsNull`. Flutter represents a successful Dart `null` reply as a null pointer. The upstream `CallJsHandlerCallback` wraps this pointer in an engaged optional; the reply closure checks only `has_value()` and then dereferences the null pointer. Unknown JS handlers and built-in handlers with no return value can trigger this path.

Normalize both null pointers and null EncodableValues to `std::nullopt` in the callback decoder, and retain a defensive pointer check in the JS response closure. Empty results resolve the JS promise with `null`; JSON responses and the existing weak lifetime guard remain intact. The callback constructor is inline so its real MethodResult success path can be tested without linking a WebView engine. Run `tool/test_windows_webview_callback.ps1 -Workspace C:\si` after building Windows; it verifies empty success, explicit null, JSON, and NotImplemented.

The NuGet commands now live directly in `add_custom_target(... ALL COMMAND ...)`. This preserves the dependency-download target and removes the unsupported `add_custom_command(TARGET ... DEPENDS ...)` signature that produces CMP0175 warnings with newer CMake.

Based on flutter_inappwebview_windows 0.6.0, with the upstream LICENSE retained.

The manager keeps static compositor/graphics/dispatcher objects beyond engine lifetime. On the tested Windows 11 ARM64 environment this produced dcomp.dll exception 0xe0464645 during process teardown. Track live managers and close/release shared composition resources when the last manager is destroyed on the platform thread. Multiple engines retain shared resources until the last one closes. No changes to Dart API or message protocol.

Remove this override when an upstream version provides and passes the equivalent lifecycle fix. Never edit the global Pub cache. Reproduction: tool/test_windows_tray.ps1 after a Debug build; the process must exit with code 0, not only hide successfully.

## Closing secondary windows while rendering or awaiting RPC

The upstream CustomPlatformView destructor unregisters an external texture asynchronously, then immediately destroys its TextureVariant and capture bridge. Flutter can still invoke that texture callback on the raster thread until unregistration completes. The callback holds raw pointers into those objects, creating a use-after-free window. See the bundled Flutter texture_registrar.h and [engine implementation](https://api.flutter.dev/windows-embedder/flutter__windows__texture__registrar_8cc_source.html).

The local fix separates raster callback state from platform capture ownership. Destruction detaches the bridge under a mutex, clears view callbacks and stops capture on the platform thread. The TextureVariant stays alive until the unregistration completion callback. Late raster callbacks return null; returned descriptors live in retained callback state. The GPU surface's existing AddRef/release callback contract is preserved. The older pixel-buffer path copies pixels before releasing the capture buffer.

CallJsHandler response/error closures also capture a weak lifetime token, invalidated before InAppWebView teardown, so late Dart replies cannot evaluate JavaScript on a freed view. These fixes target concrete lifetime violations; no crash dump was available for the reported Lost connection to device, and the first unpatched lifecycle test passed, so the exact reported crash attribution remains unconfirmed.

Regression: build Debug with WINDOW_LIFECYCLE_SMOKE_TEST=true and SKIP_DEV_PAGE=true, then run tool/test_windows_lifecycle.ps1. It creates two child engines per cycle, observes pending runtimeBridge RPC through the native log broker, closes both children, and repeats four times before explicit application exit. Default builds do not run this test; debug control methods are excluded from Release. The supported Windows SDK uses the GPU texture path; the older pixel-buffer path is retained but not exercised by that integration test.

## Live resize work reduction

Continuous layout updates previously issued unbounded asynchronous setSize calls.
Keep one native resize in flight and replace pending sizes with the latest layout;
the last requested size is always applied. The interaction performance regression
blocks native size completion during 100 layouts and requires exactly two calls
(first and final), while repeated pointer clicks still require zero size calls.

The GPU texture bridge previously copied and flushed last_frame_ on every Flutter
texture read, including repeated reads of the same WebView frame during resize.
Mark incoming capture frames dirty and reuse the copied GPU surface until a new
frame arrives (or the surface must be recreated after capture resumes). The
existing AddRef/release descriptor lifetime and mutex protection remain in place.
The runner also stops forcing synchronous child painting on every WM_SIZE;
Flutter renders after its own metrics/frame scheduling.

## Current MSVC / C++20 coroutine compatibility

The Windows ARM64 GitHub runner uses MSVC14.51. In C++17 mode, C++/WinRT selects experimental/coroutine; the new STL rejects this deprecated header with STL1011. Compile the WebView plugin and host WinRT targets as C++20 so the SDK selects standard coroutine support. The standalone native callback regression also uses /std:c++20. Do not suppress STL1011 or downgrade the runner toolchain.

C++20 strict parsing also exposes upstream header defects: add the missing dependent-false template, remove illegal member qualifications, fix mutable string parameters and the stray return, and accept the moved accumulate value in join. Empty join uses a character-type-neutral string. The C++20 regression compiles the affected headers and verifies narrow/wide joins, case conversion, variant conversion and UTF-8 filesystem paths. Host shortcut-file paths use a C++20 UTF-8 path instead of deprecated u8path.
