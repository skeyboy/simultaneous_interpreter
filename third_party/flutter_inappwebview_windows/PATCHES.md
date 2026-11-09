# Local Windows lifecycle patch

Based on flutter_inappwebview_windows 0.6.0, with the upstream LICENSE retained.

The manager keeps static compositor/graphics/dispatcher objects beyond engine lifetime. On the tested Windows 11 ARM64 environment this produced dcomp.dll exception 0xe0464645 during process teardown. Track live managers and close/release shared composition resources when the last manager is destroyed on the platform thread. Multiple engines retain shared resources until the last one closes. No changes to Dart API or message protocol.

Remove this override when an upstream version provides and passes the equivalent lifecycle fix. Never edit the global Pub cache. Reproduction: tool/test_windows_tray.ps1 after a Debug build; the process must exit with code 0, not only hide successfully.
