import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_elevation.dart';
import '../theme/app_spacing.dart';

/// On wide Flutter Web windows, render the musician and auth experience
/// inside a phone-sized frame so the mobile layout stays inspectable.
class MobilePreviewFrame extends StatelessWidget {
  const MobilePreviewFrame({super.key, required this.child});

  final Widget child;

  /// Logical size close to the RMX3760 portrait viewport (~360–412 wide).
  static const double phoneWidth = AppSpacing.previewPhoneWidth;
  static const double phoneHeight = AppSpacing.previewPhoneHeight;
  static const EdgeInsets phoneSafeArea = EdgeInsets.only(
    top: AppSpacing.xl,
    bottom: AppSpacing.md,
  );

  @override
  Widget build(BuildContext context) {
    if (!kIsWeb) return child;

    final MediaQueryData media = MediaQuery.of(context);
    final bool alreadyPhoneSized =
        media.size.shortestSide <= phoneWidth + AppSpacing.lg;
    if (alreadyPhoneSized) return child;

    final ThemeData theme = Theme.of(context);
    final BandArColors colors =
        theme.extension<BandArColors>() ?? BandArColors.light;
    final double maxW = media.size.width - AppSpacing.xxl;
    final double maxH = media.size.height - AppSpacing.xxxl;
    final double scale = math.min(
      1.0,
      math.min(maxW / phoneWidth, maxH / phoneHeight),
    );

    return ColoredBox(
      color: theme.brightness == Brightness.dark
          ? AppColors.previewDark
          : AppColors.previewLight,
      child: SizedBox.expand(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.md,
                AppSpacing.xs,
              ),
              child: Text(
                'Mobile preview',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: colors.muted,
                ),
              ),
            ),
            Expanded(
              child: Center(
                child: Transform.scale(
                  scale: scale.isFinite && scale > 0 ? scale : 1,
                  child: Container(
                    width: phoneWidth,
                    height: phoneHeight,
                    decoration: BoxDecoration(
                      color: colors.canvas,
                      borderRadius: BorderRadius.circular(AppSpacing.radiusXl),
                      border: Border.all(color: colors.border),
                      boxShadow: AppElevation.preview(context),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: MediaQuery(
                      data: media.copyWith(
                        size: const Size(phoneWidth, phoneHeight),
                        padding: phoneSafeArea,
                        viewPadding: phoneSafeArea,
                        viewInsets: EdgeInsets.zero,
                      ),
                      child: child,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
