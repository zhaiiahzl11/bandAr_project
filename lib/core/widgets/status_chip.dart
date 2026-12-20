import 'package:flutter/material.dart';

import '../constants/app_constants.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

String statusLabel(String status) {
  return switch (status) {
    BookingStatus.requested => 'Requested',
    BookingStatus.awaitingPayment => 'Awaiting payment',
    BookingStatus.pendingVerification => 'Pending',
    BookingStatus.paymentRejected => 'Rejected',
    BookingStatus.confirmed => 'Confirmed',
    BookingStatus.completed => 'Completed',
    BookingStatus.cancelled => 'Cancelled',
    BookingStatus.declined => 'Declined',
    BookingStatus.expired => 'Expired',
    BookingStatus.noShow => 'No-show',
    AccountStatus.banned => 'Banned',
    AccountStatus.closed => 'Closed',
    DisputeStatus.open || ReviewReportStatus.open => 'Open',
    DisputeStatus.resolved => 'Resolved',
    DisputeStatus.dismissed || ReviewReportStatus.dismissed => 'Dismissed',
    ReviewReportStatus.actioned => 'Actioned',
    'verified' || 'succeeded' => 'Verified/Paid',
    'rejected' => 'Rejected',
    'pending' => 'Pending',
    StudioStatus.approved => 'Approved',
    StudioStatus.suspended => 'Suspended',
    _ => status,
  };
}

class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final Color color = switch (status) {
      BookingStatus.confirmed ||
      StudioStatus.approved ||
      AccountStatus.active => AppColors.success,
      BookingStatus.requested ||
      BookingStatus.awaitingPayment ||
      BookingStatus.pendingVerification ||
      StudioStatus.pending ||
      DisputeStatus.open ||
      ReviewReportStatus.open => AppColors.warning,
      BookingStatus.paymentRejected => AppColors.danger,
      BookingStatus.completed => AppColors.info,
      BookingStatus.cancelled ||
      BookingStatus.declined ||
      BookingStatus.expired ||
      BookingStatus.noShow ||
      StudioStatus.rejected ||
      StudioStatus.suspended ||
      AccountStatus.suspended ||
      AccountStatus.banned ||
      AccountStatus.closed => AppColors.danger,
      _ => context.bandar.muted,
    };

    return Semantics(
      label: 'Status ${statusLabel(status)}',
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xs,
          vertical: AppSpacing.xxs,
        ),
        decoration: BoxDecoration(
          color: color.withValues(alpha: context.isDark ? 0.18 : 0.10),
          borderRadius: BorderRadius.circular(AppSpacing.radiusXs),
        ),
        child: Text(
          statusLabel(status),
          style: Theme.of(context).textTheme.labelSmall
              ?.copyWith(color: color, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}
