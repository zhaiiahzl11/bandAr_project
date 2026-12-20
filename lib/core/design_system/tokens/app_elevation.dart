import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_spacing.dart';

/// Shared elevation and shadow tokens.
abstract final class AppElevation {
  static const double none = 0;
  static const double low = 1;
  static const double mid = 4;
  static const double high = 12;

  static List<BoxShadow> card(BuildContext context) {
    return level(context, 1);
  }

  /// 1 = resting card, 2 = raised sheet/menu, 3 = modal.
  static List<BoxShadow> level(BuildContext context, int depth) {
    final bool dark = Theme.of(context).brightness == Brightness.dark;
    final double alpha = switch (depth) {
      2 => dark ? 0.40 : 0.10,
      3 => dark ? 0.48 : 0.14,
      _ => dark ? 0.28 : 0.06,
    };
    final double blur = switch (depth) {
      2 => AppSpacing.shadowBlurLg,
      3 => AppSpacing.shadowBlurLg + AppSpacing.xs,
      _ => AppSpacing.shadowBlur,
    };
    return <BoxShadow>[
      BoxShadow(
        color: AppColors.shadow.withValues(alpha: alpha),
        blurRadius: blur,
        offset: Offset(
          0,
          depth >= 2 ? AppSpacing.shadowOffsetLg : AppSpacing.shadowOffset,
        ),
      ),
    ];
  }

  static List<BoxShadow> preview(BuildContext context) {
    return <BoxShadow>[
      BoxShadow(
        color: AppColors.shadow.withValues(alpha: 0.10),
        blurRadius: AppSpacing.shadowBlurLg,
        offset: const Offset(0, AppSpacing.shadowOffsetLg),
      ),
    ];
  }
}
