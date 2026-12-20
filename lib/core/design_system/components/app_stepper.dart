import 'package:flutter/material.dart';

import '../tokens/app_colors.dart';
import '../tokens/app_spacing.dart';

class AppStepper extends StatelessWidget {
  const AppStepper({
    super.key,
    required this.steps,
    required this.currentIndex,
  });

  final List<String> steps;
  final int currentIndex;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    return Row(
      children: <Widget>[
        for (int i = 0; i < steps.length; i++) ...<Widget>[
          if (i > 0)
            Expanded(
              child: Container(
                height: AppSpacing.indicator,
                color: i <= currentIndex
                    ? AppColors.orange
                    : context.bandar.border,
              ),
            ),
          Column(
            children: <Widget>[
              CircleAvatar(
                radius: AppSpacing.sm,
                backgroundColor: i <= currentIndex
                    ? AppColors.orange
                    : context.bandar.soft,
                child: Text(
                  '${i + 1}',
                  style: textTheme.labelSmall?.copyWith(
                    color: i <= currentIndex
                        ? AppColors.textOnOrange
                        : context.bandar.muted,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xxs),
              Text(
                steps[i],
                style: textTheme.labelSmall?.copyWith(
                  color: i == currentIndex
                      ? context.bandar.ink
                      : context.bandar.muted,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
