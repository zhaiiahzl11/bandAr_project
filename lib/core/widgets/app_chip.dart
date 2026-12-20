import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// Filter and selection chip using design tokens.
class AppChip extends StatelessWidget {
  const AppChip({
    super.key,
    required this.label,
    this.selected = false,
    this.onTap,
    this.onDeleted,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final VoidCallback? onDeleted;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final BandArColors colors = context.bandar;
    return Semantics(
      button: onTap != null,
      selected: selected,
      label: label,
      child: FilterChip(
        avatar: icon == null
            ? null
            : Icon(
                icon,
                size: AppSpacing.iconSm,
                color: selected ? AppColors.orangeDeep : colors.muted,
              ),
        label: Text(label),
        selected: selected,
        onSelected: onTap == null ? null : (_) => onTap!(),
        onDeleted: onDeleted,
        showCheckmark: false,
        selectedColor: colors.accentSoft,
        backgroundColor: colors.elevated,
        side: BorderSide(color: selected ? AppColors.orange : colors.border),
        labelStyle: Theme.of(context).textTheme.labelMedium
            ?.copyWith(color: selected ? AppColors.orangeDeep : colors.ink),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xs,
          vertical: AppSpacing.xxs,
        ),
        materialTapTargetSize: MaterialTapTargetSize.padded,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
        ),
      ),
    );
  }
}
