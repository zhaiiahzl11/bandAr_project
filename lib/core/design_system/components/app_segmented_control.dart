import 'package:flutter/material.dart';

import '../tokens/app_colors.dart';
import '../tokens/app_motion.dart';
import '../tokens/app_spacing.dart';

class AppSegmentedControl<T extends Object> extends StatelessWidget {
  const AppSegmentedControl({
    super.key,
    required this.segments,
    required this.selected,
    required this.onChanged,
  });

  final List<ButtonSegment<T>> segments;
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final BandArColors colors = context.bandar;
    return Semantics(
      container: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.soft,
          borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
          border: Border.all(color: colors.border),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xxs),
          child: Row(
            children: <Widget>[
              for (final ButtonSegment<T> segment in segments)
                Expanded(
                  child: _Segment<T>(
                    segment: segment,
                    selected: segment.value == selected,
                    onTap: () => onChanged(segment.value),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Segment<T extends Object> extends StatelessWidget {
  const _Segment({
    required this.segment,
    required this.selected,
    required this.onTap,
  });

  final ButtonSegment<T> segment;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final BandArColors colors = context.bandar;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: AppColors.transparent,
        child: InkWell(
          onTap: segment.enabled ? onTap : null,
          borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
          child: AnimatedContainer(
            duration: AppMotion.fast,
            curve: AppMotion.curve,
            constraints: const BoxConstraints(
              minHeight: AppSpacing.touchTarget,
            ),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? colors.elevated : AppColors.transparent,
              borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
              boxShadow: selected ? null : const <BoxShadow>[],
            ),
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
            child: DefaultTextStyle(
              style: Theme.of(context).textTheme.labelLarge!.copyWith(
                color: selected ? AppColors.orangeHot : colors.muted,
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: segment.label ?? Text('${segment.value}'),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
