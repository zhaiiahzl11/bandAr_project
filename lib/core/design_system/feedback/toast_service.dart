import 'package:flutter/material.dart';

import '../tokens/app_colors.dart';
import '../tokens/app_motion.dart';
import '../tokens/app_spacing.dart';

enum ToastKind { info, success, error, warning }

/// Single toast path for success, error, warning, and undo feedback.
abstract final class ToastService {
  static void show(
    BuildContext context,
    String message, {
    ToastKind kind = ToastKind.info,
    VoidCallback? onUndo,
    String undoLabel = 'Undo',
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final _ToastPalette palette = _ToastPalette.of(context, kind);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: AppMotion.toast,
          backgroundColor: palette.background,
          behavior: SnackBarBehavior.floating,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            side: BorderSide(color: palette.border),
          ),
          content: Row(
            children: <Widget>[
              Icon(
                palette.icon,
                color: palette.foreground,
                size: AppSpacing.iconMd,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  message,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: palette.foreground,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          action: onUndo != null
              ? SnackBarAction(
                  label: undoLabel,
                  textColor: palette.action,
                  onPressed: onUndo,
                )
              : (actionLabel == null || onAction == null)
              ? null
              : SnackBarAction(
                  label: actionLabel,
                  textColor: palette.action,
                  onPressed: onAction,
                ),
        ),
      );
  }

  static void success(BuildContext context, String message) {
    show(context, message, kind: ToastKind.success);
  }

  static void error(BuildContext context, String message) {
    show(context, message, kind: ToastKind.error);
  }

  static void warning(BuildContext context, String message) {
    show(context, message, kind: ToastKind.warning);
  }

  static void info(BuildContext context, String message) {
    show(context, message);
  }
}

class _ToastPalette {
  const _ToastPalette({
    required this.background,
    required this.foreground,
    required this.action,
    required this.border,
    required this.icon,
  });

  final Color background;
  final Color foreground;
  final Color action;
  final Color border;
  final IconData icon;

  factory _ToastPalette.of(BuildContext context, ToastKind kind) {
    final BandArColors colors = context.bandar;
    return switch (kind) {
      ToastKind.success => const _ToastPalette(
        background: AppColors.success,
        foreground: AppColors.textOnSuccess,
        action: AppColors.textOnSuccess,
        border: AppColors.success,
        icon: Icons.check_circle_outline_rounded,
      ),
      ToastKind.error => const _ToastPalette(
        background: AppColors.danger,
        foreground: AppColors.textOnDanger,
        action: AppColors.textOnDanger,
        border: AppColors.danger,
        icon: Icons.error_outline_rounded,
      ),
      ToastKind.warning => const _ToastPalette(
        background: AppColors.warning,
        foreground: AppColors.textOnWarning,
        action: AppColors.textOnWarning,
        border: AppColors.warning,
        icon: Icons.warning_amber_rounded,
      ),
      ToastKind.info => _ToastPalette(
        background: colors.toastInfoBg,
        foreground: colors.toastInfoFg,
        action: AppColors.orange,
        border: colors.border,
        icon: Icons.info_outline_rounded,
      ),
    };
  }
}
