import 'package:auto_route/auto_route.dart';
import 'package:interpreter_interpretation/interpreter_interpretation.dart';
import 'package:flutter/material.dart';
import 'src/dev/demo_bridge.dart';
part 'router.gr.dart';

@AutoRouterConfig()
class AppRouter extends RootStackRouter {
  @override
  List<AutoRoute> get routes => [
    AutoRoute(page: WorkspaceRoute.page, initial: true),
  ];
}

@RoutePage()
class WorkspacePage extends StatelessWidget {
  const WorkspacePage({super.key});
  @override
  Widget build(BuildContext context) => InterpretationPage(
    registryFactory: (info, windows) =>
        createDemoRegistry(appInfo: info, windows: windows),
    runtimeBindings: DemoRuntimeModuleBindings(
      demoRuntimeApi: DemoRuntimeApi(),
    ),
  );
}
