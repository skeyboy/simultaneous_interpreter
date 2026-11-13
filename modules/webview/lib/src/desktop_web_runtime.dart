import 'dart:io';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:path_provider/path_provider.dart';

class DesktopWebRuntime {
  DesktopWebRuntime._();
  static WebViewEnvironment? environment;
  static Uri? contentUri;
  static bool isBundledDemo = false;
  static Future<void> initialize() async {
    if (!Platform.isWindows) throw UnsupportedError('Windows only');
    final root = await getApplicationSupportDirectory();
    final data = Directory('${root.path}/WebView2');
    await data.create(recursive: true);
    environment = await WebViewEnvironment.create(
      settings: WebViewEnvironmentSettings(userDataFolder: data.path),
    );
  }
}
