import 'package:get_it/get_it.dart';
import 'package:injectable/injectable.dart';
import 'package:interpreter_core/interpreter_core.dart';
import 'di.config.dart';
import 'src/platform/windows/desktop_app_info.dart';
import 'src/platform/windows/native_desktop_windows.dart';

final getIt = GetIt.instance;

@module
abstract class AppModule {
  @lazySingleton
  AppInfo get appInfo => DesktopAppInfo();

  @lazySingleton
  DesktopWindows get desktopWindows => NativeDesktopWindows();
}

@InjectableInit()
void configureDependencies() => getIt.init();
