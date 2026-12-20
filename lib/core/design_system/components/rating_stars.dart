import 'package:flutter/material.dart';

import '../tokens/app_colors.dart';
import '../tokens/app_spacing.dart';

class RatingStars extends StatelessWidget {
  const RatingStars({
    super.key,
    required this.value,
    this.onChanged,
    this.size = AppSpacing.iconMd,
  });

  final int value;
  final ValueChanged<int>? onChanged;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: List<Widget>.generate(5, (int index) {
        final int star = index + 1;
        final bool filled = star <= value;
        return IconButton(
          tooltip: '$star star${star == 1 ? '' : 's'}',
          onPressed: onChanged == null ? null : () => onChanged!(star),
          icon: Icon(
            filled ? Icons.star_rounded : Icons.star_border_rounded,
            color: AppColors.orangeHot,
            size: size,
          ),
        );
      }),
    );
  }
}
