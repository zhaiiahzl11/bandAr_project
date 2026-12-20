import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Quiet page canvas shared by every role.
class AppBackground extends StatelessWidget {
  const AppBackground({
    super.key,
    required this.child,
    this.intensity = 1,
    this.plain = false,
  });

  final Widget child;
  final double intensity;
  final bool plain;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(color: context.bandar.canvas, child: child);
  }
}
