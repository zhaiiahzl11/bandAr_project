import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../controllers/musician/my_bookings_controller.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/app_routes.dart';
import '../../core/design_system/design_system.dart';
import '../../core/utils/booking_share_utils.dart';
import '../../core/utils/date_time_utils.dart';
import '../../models/booking_model.dart';
import '../shell/app_page_scaffold.dart';

class BookingConfirmationView extends StatefulWidget {
  const BookingConfirmationView({super.key, required this.bookingId});

  final String bookingId;

  @override
  State<BookingConfirmationView> createState() =>
      _BookingConfirmationViewState();
}

class _BookingConfirmationViewState extends State<BookingConfirmationView> {
  late final MyBookingsController _controller;

  @override
  void initState() {
    super.initState();
    _controller = MyBookingsController()..loadDetail(widget.bookingId);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _headline(BookingModel booking) {
    return switch (booking.status) {
      BookingStatus.requested => 'Request sent',
      BookingStatus.awaitingPayment => 'Hold created',
      BookingStatus.pendingVerification => 'Payment submitted',
      BookingStatus.confirmed => 'Session confirmed',
      _ => 'Booking update',
    };
  }

  String _message(BookingModel booking) {
    return switch (booking.status) {
      BookingStatus.requested =>
        '${booking.studioName} has ${BookingEngineConstants.requestTtlLabel} to accept this request.',
      BookingStatus.awaitingPayment =>
        'Complete payment within ${BookingEngineConstants.holdTtlLabel} to keep this hold.',
      BookingStatus.pendingVerification =>
        'The studio will review your payment and confirm the session.',
      BookingStatus.confirmed => 'Your session is booked. See you in the room.',
      _ => 'You can review this booking anytime.',
    };
  }

  @override
  Widget build(BuildContext context) {
    return AppPageScaffold(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          if (_controller.isLoading) {
            return const Padding(
              padding: EdgeInsets.all(AppSpacing.lg),
              child: LoadingSkeleton(lines: 5),
            );
          }
          final BookingModel? booking = _controller.selected;
          if (booking == null) {
            return EmptyState(
              title: 'Booking not found',
              message:
                  _controller.errorMessage ?? 'This booking is unavailable.',
            );
          }

          return ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.pageGutter,
              AppSpacing.sm,
              AppSpacing.pageGutter,
              AppSpacing.xl,
            ),
            children: [
              AppBackHeader(
                title: _headline(booking),
                onBack: () => context.go(AppRoutes.musicianBookings),
                titleTrailing: StatusChip(status: booking.status),
              ),
              const SizedBox(height: AppSpacing.lg),
              const Icon(
                Icons.check_circle_outline_rounded,
                color: AppColors.success,
                size: AppSpacing.iconLg,
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                _message(booking),
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: AppSpacing.lg),
              AppKeyValue(label: 'Studio', value: booking.studioName),
              const AppHairline(),
              AppKeyValue(label: 'Room', value: booking.roomName),
              const AppHairline(),
              AppKeyValue(
                label: 'When',
                value: DateTimeUtils.formatStudioDateTime(booking.startAt),
              ),
              const AppHairline(),
              AppKeyValue(
                label: 'Total',
                value: DateTimeUtils.formatMoney(booking.total),
                emphasize: true,
              ),
              const SizedBox(height: AppSpacing.xl),
              AppButton(
                label: 'Add to calendar',
                icon: Icons.event_outlined,
                onPressed: () async {
                  final bool opened = await BookingShareUtils.addToCalendar(
                    booking,
                  );
                  if (!opened && context.mounted) {
                    ToastService.show(
                      context,
                      'Could not open the calendar.',
                      kind: ToastKind.error,
                    );
                  }
                },
              ),
              const SizedBox(height: AppSpacing.sm),
              AppButton(
                label: 'Share session',
                icon: Icons.share_outlined,
                variant: AppButtonVariant.secondary,
                onPressed: () => BookingShareUtils.share(booking),
              ),
              if (booking.awaitsPaymentProof) ...[
                const SizedBox(height: AppSpacing.sm),
                AppButton(
                  label: 'Continue to payment',
                  onPressed: () =>
                      context.go(AppRoutes.paymentPath(booking.id)),
                ),
              ],
              const SizedBox(height: AppSpacing.sm),
              AppButton(
                label: 'View booking',
                variant: AppButtonVariant.secondary,
                onPressed: () =>
                    context.go(AppRoutes.bookingDetailPath(booking.id)),
              ),
              const SizedBox(height: AppSpacing.sm),
              AppButton(
                label: 'Back to bookings',
                variant: AppButtonVariant.text,
                onPressed: () => context.go(AppRoutes.musicianBookings),
              ),
            ],
          );
        },
      ),
    );
  }
}
