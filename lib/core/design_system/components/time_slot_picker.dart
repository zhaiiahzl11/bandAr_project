import 'package:flutter/material.dart';

import '../tokens/app_colors.dart';
import '../tokens/app_spacing.dart';

enum TimeSlotState { available, selected, pending, booked, closed }

class TimeSlotPicker extends StatelessWidget {
  const TimeSlotPicker({
    super.key,
    required this.hours,
    required this.stateOf,
    required this.onSelect,
    this.labelOf,
  });

  final List<int> hours;
  final TimeSlotState Function(int hour) stateOf;
  final ValueChanged<int> onSelect;
  final String Function(int hour)? labelOf;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.xs,
      runSpacing: AppSpacing.xs,
      children: <Widget>[
        for (final int hour in hours)
          _SlotChip(
            label: labelOf?.call(hour) ?? _defaultLabel(hour),
            state: stateOf(hour),
            onTap:
                stateOf(hour) == TimeSlotState.available ||
                    stateOf(hour) == TimeSlotState.selected
                ? () => onSelect(hour)
                : null,
          ),
      ],
    );
  }

  static String _defaultLabel(int hour) {
    final int display = hour % 12 == 0 ? 12 : hour % 12;
    final String suffix = hour < 12 ? 'AM' : 'PM';
    return '$display $suffix';
  }
}

class _SlotChip extends StatelessWidget {
  const _SlotChip({
    required this.label,
    required this.state,
    required this.onTap,
  });

  final String label;
  final TimeSlotState state;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final Color background = switch (state) {
      TimeSlotState.selected => AppColors.orange,
      TimeSlotState.available => context.bandar.elevated,
      TimeSlotState.pending => AppColors.warning.withValues(alpha: 0.16),
      TimeSlotState.booked => AppColors.danger.withValues(alpha: 0.12),
      TimeSlotState.closed => context.bandar.soft,
    };
    final Color foreground = switch (state) {
      TimeSlotState.selected => AppColors.textOnOrange,
      TimeSlotState.available => context.bandar.ink,
      TimeSlotState.pending => AppColors.warning,
      TimeSlotState.booked => AppColors.danger,
      TimeSlotState.closed => context.bandar.muted,
    };

    return Semantics(
      button: onTap != null,
      selected: state == TimeSlotState.selected,
      label: '$label ${state.name}',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
        child: Container(
          constraints: const BoxConstraints(minHeight: AppSpacing.touchTarget),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs,
          ),
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
            border: Border.all(color: context.bandar.border),
          ),
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelMedium
                ?.copyWith(color: foreground),
          ),
        ),
      ),
    );
  }
}
