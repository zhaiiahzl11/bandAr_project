import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../controllers/admin/admin_booking_controller.dart';
import '../../controllers/admin/admin_studio_controller.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/app_routes.dart';
import '../../core/design_system/design_system.dart';
import '../../core/utils/date_time_utils.dart';
import '../../core/utils/studio_analytics.dart';
import '../../core/utils/studio_completeness.dart';
import '../../models/booking_model.dart';
import 'widgets/admin_charts.dart';
import 'widgets/admin_ui.dart';

class AdminDashboardView extends StatelessWidget {
  const AdminDashboardView({super.key});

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
      ToastService.show(context, message);
    }
  }

  String _setupPath(StudioCompleteness completeness) {
    if (completeness.remaining.isEmpty) {
      return AppRoutes.adminStudioProfile;
    }
    final String label = completeness.remaining.first.label;
    if (label == 'Rooms') return AppRoutes.adminStudioRooms;
    if (label == 'Weekly hours') return AppRoutes.adminStudioSchedule;
    return AppRoutes.adminStudioProfile;
  }

  @override
  Widget build(BuildContext context) {
    final AdminStudioController studioCtrl = context
        .watch<AdminStudioController>();
    final AdminBookingController bookingCtrl = context
        .watch<AdminBookingController>();
    final TextTheme textTheme = Theme.of(context).textTheme;
    final StudioAnalyticsSnapshot stats = StudioAnalytics.fromBookings(
      bookingCtrl.bookings,
    );
    final StudioCompleteness completeness = StudioCompleteness.from(
      studio: studioCtrl.studio,
      rooms: studioCtrl.rooms,
    );

    return RefreshIndicator(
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
          AppSpacing.xl,
        ),
        children: [
          if (studioCtrl.studio != null) ...[
            Text(studioCtrl.studio!.name, style: textTheme.bodySmall),
            const SizedBox(height: AppSpacing.md),
          ],
          if (studioCtrl.isLoading || bookingCtrl.isLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
              child: LoadingSkeleton(lines: 5),
            )
          else ...[
            SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Studio setup',
                          style: textTheme.titleMedium,
                        ),
                      ),
                      Text(
                        '${completeness.percent}%',
                        style: textTheme.titleMedium?.copyWith(
                          color: AppColors.orangeHot,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  LinearProgressIndicator(
                    value: completeness.ratio,
                    minHeight: AppSpacing.xs,
                    color: AppColors.orange,
                    backgroundColor: context.bandar.soft,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    completeness.isComplete
                        ? 'Profile, hours, photos, and rooms are ready.'
                        : completeness.remaining.first.hint,
                    style: textTheme.bodySmall,
                  ),
                  if (!completeness.isComplete) ...[
                    const SizedBox(height: AppSpacing.sm),
                    ...completeness.remaining.take(4).map((
                      StudioCompletenessItem item,
                    ) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.xxs),
                        child: Text(
                          '• ${item.label}',
                          style: textTheme.bodySmall,
                        ),
                      );
                    }),
                    const SizedBox(height: AppSpacing.md),
                    AppButton(
                      label: 'Continue setup',
                      variant: AppButtonVariant.secondary,
                      onPressed: () => context.go(_setupPath(completeness)),
                    ),
                  ],
                ],
              ),
            ),
            if (studioCtrl.studio != null) ...[
              const SizedBox(height: AppSpacing.lg),
              SectionCard(
                child: SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Instant book'),
                  subtitle: Text(
                    studioCtrl.studio!.isRequestToBook
                        ? 'Musicians send a request before payment.'
                        : 'Musicians pay after they confirm a slot.',
                  ),
                  value: !studioCtrl.studio!.isRequestToBook,
                  onChanged: studioCtrl.isSubmitting
                      ? null
                      : (bool value) async {
                          await studioCtrl.setInstantBook(value);
                          if (!context.mounted) return;
                          final String? message =
                              studioCtrl.infoMessage ?? studioCtrl.errorMessage;
                          if (message != null) {
                            ToastService.show(context, message);
                          }
                        },
                ),
              ),
            ],
            const AdminSectionLabel('Today'),
            _MetricGrid(
              items: <(String, String)>[
                ('Today’s sessions', '${stats.todaySessions.length}'),
                ('Pending requests', '${bookingCtrl.pendingPayments.length}'),
                (
                  'Today’s earnings',
                  DateTimeUtils.formatMoney(stats.todayEarnings),
                ),
                (
                  'Total earnings',
                  DateTimeUtils.formatMoney(stats.totalRevenue),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            const AdminSectionLabel('Quick actions'),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                AppButton(
                  label: 'Pending',
                  expanded: false,
                  onPressed: () => context.go(AppRoutes.adminBookingsPending),
                ),
                AppButton(
                  label: 'Calendar',
                  variant: AppButtonVariant.secondary,
                  expanded: false,
                  onPressed: () => context.go(AppRoutes.adminStudioSchedule),
                ),
                AppButton(
                  label: 'Rooms',
                  variant: AppButtonVariant.secondary,
                  expanded: false,
                  onPressed: () => context.go(AppRoutes.adminStudioRooms),
                ),
                AppButton(
                  label: 'Reports',
                  variant: AppButtonVariant.secondary,
                  expanded: false,
                  onPressed: () => context.go(AppRoutes.adminReports),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            const AdminSectionLabel('Today’s sessions'),
            if (stats.todaySessions.isEmpty)
              const AdminEmptyNote('No confirmed sessions today.')
            else
              ...stats.todaySessions.map((BookingModel booking) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: SectionCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(booking.musicianName, style: textTheme.titleSmall),
                        Text(
                          '${DateTimeUtils.formatStudioTime(booking.startAt)} – ${DateTimeUtils.formatStudioTime(booking.endAt)} · ${booking.roomName}',
                          style: textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                );
              }),
            if (bookingCtrl.pendingPayments.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.lg),
              const AdminSectionLabel('Needs a decision'),
              ...bookingCtrl.pendingPayments.take(5).map((
                BookingModel booking,
              ) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: SectionCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                booking.musicianName,
                                style: textTheme.titleSmall,
                              ),
                            ),
                            StatusChip(status: booking.status),
                          ],
                        ),
                        Text(
                          '${booking.roomName} · ${DateTimeUtils.formatStudioDateTime(booking.startAt)}',
                          style: textTheme.bodySmall,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Row(
                          children: [
                            Expanded(
                              child: AppButton(
                                label: booking.status == BookingStatus.requested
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
                                label: booking.status == BookingStatus.requested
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
            ],
            const SizedBox(height: AppSpacing.xl),
            const AdminSectionLabel('Revenue overview'),
            Text(
              DateTimeUtils.formatMoney(stats.totalRevenue),
              style: textTheme.displaySmall?.copyWith(
                color: context.bandar.ink,
              ),
            ),
            Text('Total revenue', style: textTheme.bodySmall),
            const SizedBox(height: AppSpacing.xl),
            const AdminSectionLabel('Booking statistics'),
            _MetricGrid(
              items: <(String, String)>[
                ('Total bookings', '${stats.totalBookings}'),
                ('Confirmed bookings', '${stats.confirmedBookings}'),
                ('Pending bookings', '${stats.pendingBookings}'),
                ('Cancelled bookings', '${stats.cancelledBookings}'),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            const AdminSectionLabel('Payment statistics'),
            _MetricGrid(
              items: <(String, String)>[
                ('Total paid transactions', '${stats.paidTransactions}'),
                ('Pending payments', '${stats.pendingPayments}'),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),
            const AdminHairline(),
            const SizedBox(height: AppSpacing.lg),
            Text('Booking trend', style: textTheme.titleMedium),
            const SizedBox(height: AppSpacing.xxs),
            Text(
              'New bookings over the last 14 days',
              style: textTheme.bodySmall,
            ),
            const SizedBox(height: AppSpacing.md),
            AdminTrendChart(points: stats.trends),
            const SizedBox(height: AppSpacing.xl),
            Text('Booking status', style: textTheme.titleMedium),
            const SizedBox(height: AppSpacing.sm),
            AdminStatusBars(
              rows: <(String, int, Color)>[
                ('Confirmed', stats.confirmedBookings, AppColors.success),
                ('Pending', stats.pendingBookings, AppColors.warning),
                ('Cancelled', stats.cancelledBookings, AppColors.danger),
              ],
            ),
            if (stats.peakHours.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.xl),
              Text('Peak hours', style: textTheme.titleMedium),
              const SizedBox(height: AppSpacing.sm),
              ...stats.peakHours.map((point) {
                final String label =
                    '${point.hour.toString().padLeft(2, '0')}:00';
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                  child: Text(
                    '$label · ${point.count} session${point.count == 1 ? '' : 's'}',
                    style: textTheme.bodyMedium,
                  ),
                );
              }),
            ],
            if (bookingCtrl.errorMessage != null) ...[
              const SizedBox(height: AppSpacing.md),
              Text(
                bookingCtrl.errorMessage!,
                style: textTheme.bodySmall?.copyWith(color: AppColors.danger),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _MetricGrid extends StatelessWidget {
  const _MetricGrid({required this.items});

  final List<(String, String)> items;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final int columns = constraints.maxWidth >= AppSpacing.compactBreakpoint
            ? (items.length >= 4 ? 4 : 2)
            : 2;
        return Wrap(
          spacing: 0,
          runSpacing: 0,
          children: [
            for (int i = 0; i < items.length; i++)
              SizedBox(
                width: constraints.maxWidth / columns,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border(
                      right: (i + 1) % columns == 0
                          ? BorderSide.none
                          : BorderSide(color: context.bandar.border),
                      bottom: BorderSide(color: context.bandar.border),
                    ),
                  ),
                  child: Padding(
                    padding: EdgeInsets.only(
                      left: i % columns == 0 ? 0 : AppSpacing.md,
                      right: AppSpacing.md,
                    ),
                    child: AppMetric(label: items[i].$1, value: items[i].$2),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
