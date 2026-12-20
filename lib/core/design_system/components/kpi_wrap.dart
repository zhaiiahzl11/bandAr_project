import 'package:flutter/material.dart';

import '../tokens/app_spacing.dart';

/// KPI cards that share the available width instead of a fixed card size.
class KpiWrap extends StatelessWidget {
  const KpiWrap({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double width = constraints.maxWidth;
        final int columns = width >= AppSpacing.stackBreakpoint ? 3 : 2;
        final double itemWidth =
            (width - (AppSpacing.sm * (columns - 1))) / columns;
        return Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: <Widget>[
            for (final Widget child in children)
              SizedBox(width: itemWidth, child: child),
          ],
        );
      },
    );
  }
}
