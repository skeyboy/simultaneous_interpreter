import 'package:flutter/material.dart';

/// Keep window-size dependencies inside the toolbar, away from the WebView.
class WorkspaceToolbarActions extends StatelessWidget {
  const WorkspaceToolbarActions({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.sizeOf(context).width < 640) return const SizedBox.shrink();
    return Row(mainAxisSize: MainAxisSize.min, children: children);
  }
}
