import 'package:flutter/material.dart';

import '../../utils/date_time_utils.dart';
import '../../widgets/section_card.dart';
import '../tokens/app_colors.dart';
import '../tokens/app_motion.dart';
import '../tokens/app_spacing.dart';
import '../tokens/app_typography.dart';

class KpiCard extends StatelessWidget {
  const KpiCard({
    super.key,
    required this.label,
    required this.value,
    this.money = false,
    this.trend,
    this.trendLabel,
  });

  final String label;
  final num value;
  final bool money;
  final num? trend;
  final String? trendLabel;

  @override
  Widget build(BuildContext context) {
    final BandArColors colors = context.bandar;
    final bool? up = trend == null ? null : trend! >= 0;
    final Color trendColor = up == null
        ? colors.muted
        : up
        ? AppColors.success
        : AppColors.danger;

    return Semantics(
      label: money
          ? '$label ${DateTimeUtils.formatMoney(value)}'
          : '$label ${value.round()}',
      child: SectionCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
          Text(label, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: AppSpacing.xs),
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: value.toDouble()),
            duration: AppMotion.slow,
            curve: AppMotion.curve,
            builder: (BuildContext context, double animated, _) {
              final String text = money
                  ? DateTimeUtils.formatMoney(animated)
                  : animated.round().toString();
              return FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  text,
                  maxLines: 1,
                  style: AppTypography.kpiStyle(colors.ink),
                ),
              );
            },
          ),
          if (trend != null || trendLabel != null) ...<Widget>[
            const SizedBox(height: AppSpacing.xs),
            Row(
              children: <Widget>[
                if (up != null)
                  Icon(
                    up
                        ? Icons.trending_up_rounded
                        : Icons.trending_down_rounded,
                    size: AppSpacing.iconSm,
                    color: trendColor,
                  ),
                if (up != null) const SizedBox(width: AppSpacing.xxs),
                Flexible(
                  child: Text(
                    trendLabel ??
                        '${trend! >= 0 ? '+' : ''}${trend!.toStringAsFixed(0)}%',
                    style: Theme.of(context).textTheme.labelSmall
                        ?.copyWith(color: trendColor),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    ),
    );
  }
}
