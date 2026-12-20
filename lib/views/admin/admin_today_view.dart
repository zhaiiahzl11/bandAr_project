import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../controllers/admin/admin_booking_controller.dart';
import '../../controllers/admin/admin_studio_controller.dart';
import '../../controllers/auth_controller.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/app_routes.dart';
import '../../core/design_system/design_system.dart';
import '../../core/utils/admin_booking_list.dart';
import '../../core/utils/date_time_utils.dart';
import '../../core/utils/studio_analytics.dart';
import '../../core/utils/studio_completeness.dart';
import '../../models/booking_model.dart';
import '../notifications/notification_bell.dart';
import 'admin_session_close.dart';
import 'admin_walk_in.dart';
import 'widgets/admin_ui.dart';

class AdminTodayView extends StatelessWidget {
  const AdminTodayView({super.key});

  Future<void> _accept(
    BuildContext context,
    AdminBookingController controller,
    BookingModel booking,
  ) async {
    if (booking.status == BookingStatus.requested) {
      await controller.respondToRequest(booking: booking, action: 'accept');
    } else {
      await controller.approvePayment(booking);
    }
    if (!context.mounted) return;
    final String? message = controller.infoMessage ?? controller.errorMessage;
    if (message != null) {
      ToastService.show(
        context,
        message,
        kind: controller.errorMessage == null
            ? ToastKind.success
            : ToastKind.error,
      );
    }
  }

  Future<void> _reject(
    BuildContext context,
    AdminBookingController controller,
    BookingModel booking,
  ) async {
    final String? reason = await DialogService.reason(
      context: context,
      title: booking.status == BookingStatus.requested
          ? 'Decline request'
          : 'Reject payment',
      confirmLabel: booking.status == BookingStatus.requested
          ? 'Decline'
          : 'Reject',
      cancelLabel: 'Keep pending',
    );
    if (reason == null || !context.mounted) return;
    if (booking.status == BookingStatus.requested) {
      await controller.respondToRequest(
        booking: booking,
        action: 'decline',
        reason: reason,
      );
    } else {
      await controller.rejectPayment(booking: booking, reason: reason);
    }
    if (!context.mounted) return;
    final String? message = controller.infoMessage ?? controller.errorMessage;
    if (message != null) {
      ToastService.show(
        context,
        message,
        kind: controller.errorMessage == null
            ? ToastKind.success
            : ToastKind.error,
      );
    }
  }

  String _greeting() {
    final int hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 18) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final AdminStudioController studioCtrl = context
        .watch<AdminStudioController>();
    final AdminBookingController bookingCtrl = context
        .watch<AdminBookingController>();
    final AuthController auth = context.watch<AuthController>();
    final TextTheme textTheme = Theme.of(context).textTheme;
    final StudioAnalyticsSnapshot stats = StudioAnalytics.fromBookings(
      bookingCtrl.bookings,
    );
    final StudioCompleteness completeness = StudioCompleteness.from(
      studio: studioCtrl.studio,
      rooms: studioCtrl.rooms,
    );
    final DateTime now = DateTime.now();
    final DateTime weekStart = DateTime(
      now.year,
      now.month,
      now.day,
    ).subtract(const Duration(days: 6));
    final double weekEarnings = bookingCtrl.bookings
        .where(
          (BookingModel booking) =>
              StudioAnalytics.isVerifiedPayment(booking) &&
              !booking.startAt.toLocal().isBefore(weekStart),
        )
        .fold<double>(
          0,
          (double sum, BookingModel booking) =>
              sum + StudioAnalytics.verifiedAmount(booking),
        );
    final List<BookingModel> unpaid = bookingCtrl.bookings
        .where(
          (BookingModel booking) =>
              booking.status == BookingStatus.awaitingPayment,
        )
        .toList();
    final List<BookingModel> needsClose = AdminBookingList.needsClose(
      bookingCtrl.bookings,
    );
    final String ownerName = (auth.currentUser?.name ?? 'there')
        .split(' ')
        .first;
    final String studioName = studioCtrl.studio?.name ?? 'Your studio';

    return AdminPageScaffold(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => recordAdminWalkIn(context),
          backgroundColor: AppColors.orange,
          foregroundColor: AppColors.textOnOrange,
          icon: const Icon(Icons.add_rounded),
          label: const Text('Walk-in'),
        ),
        body: Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.fabClearance),
          child: RefreshIndicator(
            onRefresh: () async {
              await Future.wait(<Future<void>>[
                studioCtrl.refresh(),
                bookingCtrl.refresh(),
              ]);
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.lg,
              ),
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            '${_greeting()}, $ownerName',
                            style: textTheme.bodySmall,
                          ),
                          Text(studioName, style: textTheme.headlineSmall),
                        ],
                      ),
                    ),
                    const NotificationBell(),
                    IconButton(
                      tooltip: 'Insights',
                      onPressed: () => context.go(AppRoutes.adminInsights),
                      icon: const Icon(Icons.insights_outlined),
                    ),
                    IconButton(
                      tooltip: 'Settings',
                      onPressed: () => context.go(AppRoutes.adminSettings),
                      icon: const Icon(Icons.tune_outlined),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                if (studioCtrl.isLoading || bookingCtrl.isLoading)
                  const LoadingSkeleton(lines: 6)
                else ...<Widget>[
                  if (!completeness.isComplete) ...<Widget>[
                    AppCard(
                      onTap: () => context.go(AppRoutes.adminStudio),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            'Finish studio setup',
                            style: textTheme.titleMedium,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          LinearProgressIndicator(value: completeness.ratio),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            completeness.remaining.first.hint,
                            style: textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                  ],
                  Text('Needs attention', style: textTheme.titleMedium),
                  const SizedBox(height: AppSpacing.sm),
                  if (bookingCtrl.pendingPayments.isEmpty &&
                      unpaid.isEmpty &&
                      needsClose.isEmpty)
                    const EmptyState(
                      title: 'Nothing waiting',
                      message:
                          'Pending requests and unpaid holds will show here.',
                      icon: Icons.check_circle_outline_rounded,
                    )
                  else ...<Widget>[
                    ...bookingCtrl.pendingPayments.map((BookingModel booking) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: AppCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: <Widget>[
                              Row(
                                children: <Widget>[
                                  AppAvatar(
                                    name: booking.musicianName,
                                    size: AppSpacing.xxl,
                                  ),
                                  const SizedBox(width: AppSpacing.sm),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: <Widget>[
                                        Text(
                                          booking.musicianName,
                                          style: textTheme.titleSmall,
                                        ),
                                        Text(
                                          '${booking.roomName} · ${DateTimeUtils.formatStudioDateTime(booking.startAt, timeZone: studioCtrl.studio?.timezone)}',
                                          style: textTheme.bodySmall,
                                        ),
                                      ],
                                    ),
                                  ),
                                  StatusBadge(status: booking.status),
                                ],
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              Row(
                                children: <Widget>[
                                  Expanded(
                                    child: AppButton(
                                      label:
                                          booking.status ==
                                              BookingStatus.requested
                                          ? 'Decline'
                                          : 'Reject',
                                      variant: AppButtonVariant.secondary,
                                      onPressed: bookingCtrl.isSubmitting
                                          ? null
                                          : () => _reject(
                                              context,
                                              bookingCtrl,
                                              booking,
                                            ),
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.sm),
                                  Expanded(
                                    child: AppButton(
                                      label:
                                          booking.status ==
                                              BookingStatus.requested
                                          ? 'Accept'
                                          : 'Approve',
                                      isLoading: bookingCtrl.isSubmitting,
                                      onPressed: bookingCtrl.isSubmitting
                                          ? null
                                          : () => _accept(
                                              context,
                                              bookingCtrl,
                                              booking,
                                            ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                    ...unpaid.map(
                      (BookingModel booking) => Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: AppCard(
                          onTap: () =>
                              context.go(AppRoutes.adminBookingsPending),
                          child: Text(
                            '${booking.musicianName} still needs to pay for ${booking.roomName}.',
                            style: textTheme.bodyMedium,
                          ),
                        ),
                      ),
                    ),
                    ...needsClose.map(
                      (BookingModel booking) => Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: AppCard(
                          onTap: () =>
                              promptAdminSessionClose(context, booking),
                          child: Text(
                            '${booking.musicianName} · mark completed or no-show',
                            style: textTheme.bodyMedium,
                          ),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.lg),
                  Text('Today’s sessions', style: textTheme.titleMedium),
                  const SizedBox(height: AppSpacing.sm),
                  if (stats.todaySessions.isEmpty)
                    const EmptyState(
                      title: 'No bookings today',
                      message: 'Share your studio link or add a walk-in.',
                      compact: true,
                    )
                  else
                    ...stats.todaySessions.map((BookingModel booking) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: AppCard(
                          child: Row(
                            children: <Widget>[
                              AppAvatar(
                                name: booking.musicianName,
                                size: AppSpacing.xxl,
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      booking.musicianName,
                                      style: textTheme.titleSmall,
                                    ),
                                    Text(
                                      '${DateTimeUtils.formatStudioTime(booking.startAt, timeZone: studioCtrl.studio?.timezone)} – ${DateTimeUtils.formatStudioTime(booking.endAt, timeZone: studioCtrl.studio?.timezone)} · ${booking.roomName}',
                                      style: textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                DateTimeUtils.formatMoney(booking.total),
                                style: textTheme.titleSmall,
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  const SizedBox(height: AppSpacing.lg),
                  KpiWrap(
                    children: <Widget>[
                      KpiCard(
                        label: 'Today',
                        value: stats.todayEarnings,
                        money: true,
                      ),
                      KpiCard(
                        label: 'This week',
                        value: weekEarnings,
                        money: true,
                      ),
                      KpiCard(
                        label: 'Upcoming',
                        value: bookingCtrl.upcoming.length,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppButton(
                    label: 'Open insights',
                    variant: AppButtonVariant.secondary,
                    onPressed: () => context.go(AppRoutes.adminInsights),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
