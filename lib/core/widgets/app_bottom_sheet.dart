import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_motion.dart';
import '../theme/app_spacing.dart';

/// Shared modal sheet with token padding and motion.
Future<T?> showAppBottomSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isScrollControlled = true,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: isScrollControlled,
    backgroundColor: context.bandar.elevated,
    barrierColor: context.bandar.overlay,
    sheetAnimationStyle: AnimationStyle(
      duration: AppMotion.normal,
      reverseDuration: AppMotion.fast,
    ),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AppSpacing.radiusXl),
      ),
    ),
    builder: (BuildContext sheetContext) {
      return Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
        ),
        child: builder(sheetContext),
      );
    },
  );
}

/// Standard sheet chrome: handle, title, body, optional footer.
class AppBottomSheetScaffold extends StatelessWidget {
  const AppBottomSheetScaffold({
    super.key,
    required this.child,
    this.title,
    this.footer,
    this.expand = false,
  });

  final Widget child;
  final String? title;
  final Widget? footer;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final Widget body = expand ? Expanded(child: child) : child;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.lg,
      ),
      child: Column(
        mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Center(
            child: Container(
              width: AppSpacing.sheetHandleWidth,
              height: AppSpacing.sheetHandleHeight,
              decoration: BoxDecoration(
                color: context.bandar.border,
                borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
              ),
            ),
          ),
          if (title != null) ...<Widget>[
            const SizedBox(height: AppSpacing.md),
            Text(title!, style: Theme.of(context).textTheme.titleLarge),
          ],
          const SizedBox(height: AppSpacing.md),
          body,
          if (footer != null) ...<Widget>[
            const SizedBox(height: AppSpacing.md),
            footer!,
          ],
        ],
      ),
    );
  }
}
