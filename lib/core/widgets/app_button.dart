import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_motion.dart';
import '../theme/app_spacing.dart';

enum AppButtonVariant { primary, secondary, text, destructive }

/// Shared button used by every role.
class AppButton extends StatefulWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.isLoading = false,
    this.icon,
    this.expanded = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final bool isLoading;
  final IconData? icon;
  final bool expanded;

  @override
  State<AppButton> createState() => _AppButtonState();
}

class _AppButtonState extends State<AppButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final VoidCallback? handler = widget.isLoading || widget.onPressed == null
        ? null
        : () {
            AppHaptics.selection();
            widget.onPressed!();
          };

    final Widget child = widget.isLoading
        ? SizedBox(
            width: AppSpacing.iconMd,
            height: AppSpacing.iconMd,
            child: CircularProgressIndicator(
              strokeWidth: AppSpacing.progressStroke,
              color:
                  widget.variant == AppButtonVariant.primary ||
                      widget.variant == AppButtonVariant.destructive
                  ? AppColors.textOnOrange
                  : AppColors.orange,
            ),
          )
        : Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (widget.icon != null) ...<Widget>[
                Icon(widget.icon, size: AppSpacing.iconSm),
                const SizedBox(width: AppSpacing.xs),
              ],
              Flexible(
                child: Text(widget.label, overflow: TextOverflow.ellipsis),
              ),
            ],
          );

    final Widget button = switch (widget.variant) {
      AppButtonVariant.primary => FilledButton(
        onPressed: handler,
        child: child,
      ),
      AppButtonVariant.secondary => OutlinedButton(
        onPressed: handler,
        child: child,
      ),
      AppButtonVariant.text => TextButton(onPressed: handler, child: child),
      AppButtonVariant.destructive => FilledButton(
        onPressed: handler,
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.danger,
          foregroundColor: AppColors.textOnDanger,
        ),
        child: child,
      ),
    };

    return Semantics(
      button: true,
      enabled: handler != null,
      label: widget.label,
      child: Listener(
        onPointerDown: handler == null
            ? null
            : (_) => setState(() => _pressed = true),
        onPointerUp: (_) => setState(() => _pressed = false),
        onPointerCancel: (_) => setState(() => _pressed = false),
        child: AnimatedScale(
          scale: _pressed ? 0.98 : 1,
          duration: AppMotion.fast,
          curve: AppMotion.curve,
          child: AnimatedOpacity(
            duration: AppMotion.fast,
            opacity: handler == null && !widget.isLoading ? 0.72 : 1,
            child: SizedBox(
              width: widget.expanded ? double.infinity : null,
              height: AppSpacing.buttonHeight,
              child: button,
            ),
          ),
        ),
      ),
    );
  }
}
