import 'package:flutter/material.dart';

abstract final class AppLayout {
  static const navigationBreakpoint = 800.0;
  static const expandedNavigationBreakpoint = 1180.0;
  static const columnsBreakpoint = 960.0;
  static const maxWorkspaceWidth = 1440.0;
}

/// Uses the space available to the page, including when a sidebar is present.
class ResponsiveColumns extends StatelessWidget {
  const ResponsiveColumns({
    super.key,
    required this.primary,
    required this.secondary,
    this.secondaryWidth = 340,
    this.compactChildren,
  });

  final Widget primary;
  final Widget secondary;
  final double secondaryWidth;
  final List<Widget>? compactChildren;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      if (constraints.maxWidth < AppLayout.columnsBreakpoint) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children:
              compactChildren ??
              [primary, const SizedBox(height: 20), secondary],
        );
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: primary),
          const SizedBox(width: 24),
          SizedBox(width: secondaryWidth, child: secondary),
        ],
      );
    },
  );
}
