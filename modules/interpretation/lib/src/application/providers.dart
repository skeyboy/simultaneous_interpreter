import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:interpreter_core/interpreter_core.dart';

final desktopWindowsProvider = Provider<DesktopWindows>(
  (ref) => throw UnimplementedError(),
);

final appInfoProvider = Provider<AppInfo>((ref) => throw UnimplementedError());
final eventCountProvider = NotifierProvider<EventCount, int>(EventCount.new);

class EventCount extends Notifier<int> {
  @override
  int build() => 0;
  void increment() => state++;
}
