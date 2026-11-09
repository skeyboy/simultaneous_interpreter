# Local Windows lifecycle patch

Based on flutter_inappwebview_windows 0.6.0, with the upstream LICENSE retained.

The manager keeps static compositor/graphics/dispatcher objects beyond engine lifetime. On the tested Windows 11 ARM64 environment this produced dcomp.dll exception 0xe0464645 during process teardown. Track live managers and close/release shared composition resources when the last manager is destroyed on the platform thread. Multiple engines retain shared resources until the last one closes. No changes to Dart API or message protocol.

Remove this override when an upstream version provides and passes the equivalent lifecycle fix. Never edit the global Pub cache. Reproduction: tool/test_windows_tray.ps1 after a Debug build; the process must exit with code 0, not only hide successfully.

## Closing secondary windows while rendering or awaiting RPC

The upstream CustomPlatformView destructor unregisters an external texture asynchronously, then immediately destroys its TextureVariant and capture bridge. Flutter can still invoke that texture callback on the raster thread until unregistration completes. The callback holds raw pointers into those objects, creating a use-after-free window. See the bundled Flutter texture_registrar.h and [engine implementation](https://api.flutter.dev/windows-embedder/flutter__windows__texture__registrar_8cc_source.html).

The local fix separates raster callback state from platform capture ownership. Destruction detaches the bridge under a mutex, clears view callbacks and stops capture on the platform thread. The TextureVariant stays alive until the unregistration completion callback. Late raster callbacks return null; returned descriptors live in retained callback state. The GPU surface's existing AddRef/release callback contract is preserved. The older pixel-buffer path copies pixels before releasing the capture buffer.

CallJsHandler response/error closures also capture a weak lifetime token, invalidated before InAppWebView teardown, so late Dart replies cannot evaluate JavaScript on a freed view. These fixes target concrete lifetime violations; no crash dump was available for the reported Lost connection to device, and the first unpatched lifecycle test passed, so the exact reported crash attribution remains unconfirmed.

Regression: build Debug with WINDOW_LIFECYCLE_SMOKE_TEST=true and SKIP_DEV_PAGE=true, then run tool/test_windows_lifecycle.ps1. It creates two child engines per cycle, observes pending runtimeBridge RPC through the native log broker, closes both children, and repeats four times before explicit application exit. Default builds do not run this test; debug control methods are excluded from Release. The supported Windows SDK uses the GPU texture path; the older pixel-buffer path is retained but not exercised by that integration test.
