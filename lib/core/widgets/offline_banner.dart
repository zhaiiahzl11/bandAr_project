import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/offline_controller.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final OfflineController offline = context.watch<OfflineController>();
    if (!offline.isOffline) return const SizedBox.shrink();
    return Material(
      color: AppColors.warning,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs,
          ),
          child: Row(
            children: [
              const Icon(
                Icons.wifi_off_rounded,
                color: AppColors.textOnOrange,
                size: AppSpacing.iconSm,
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  'You are offline. Cached bookings stay visible; new changes sync when you reconnect.',
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: AppColors.textOnOrange),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
