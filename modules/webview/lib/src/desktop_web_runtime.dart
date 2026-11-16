import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:path_provider/path_provider.dart';

class DesktopWebRuntime {
  DesktopWebRuntime._();
  static WebViewEnvironment? environment;
  static Uri? contentUri;
  static bool isBundledDemo = false;
  static Future<void> initialize({String profile = 'default'}) async {
    if (!Platform.isWindows) throw UnsupportedError('Windows only');
    final root = await getApplicationSupportDirectory();
    if (!RegExp(r'^[a-zA-Z0-9_-]{1,80}$').hasMatch(profile))
      throw ArgumentError('Invalid WebView profile');
    final mode = kDebugMode
        ? 'debug'
        : kProfileMode
        ? 'profile'
        : 'release';
    final data = Directory('${root.path}/WebView2/$mode/$profile');
    await data.create(recursive: true);
    environment = await WebViewEnvironment.create(
      settings: WebViewEnvironmentSettings(userDataFolder: data.path),
    );
  }
}
