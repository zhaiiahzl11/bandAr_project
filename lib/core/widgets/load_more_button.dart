import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';
import 'app_button.dart';

class LoadMoreButton extends StatelessWidget {
  const LoadMoreButton({super.key, required this.onPressed, this.remaining});

  final VoidCallback onPressed;
  final int? remaining;

  @override
  Widget build(BuildContext context) {
    final int leftover = remaining ?? 0;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: AppButton(
        label: leftover > 0 ? 'Load more ($leftover)' : 'Load more',
        variant: AppButtonVariant.secondary,
        onPressed: onPressed,
      ),
    );
  }
}
