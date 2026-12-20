import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../controllers/musician/payment_controller.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/app_routes.dart';
import '../../core/design_system/design_system.dart';
import '../../core/utils/date_time_utils.dart';
import '../../models/booking_model.dart';
import '../shell/app_page_scaffold.dart';
import 'widgets/online_payment_form.dart';

class PaymentView extends StatefulWidget {
  const PaymentView({super.key, required this.bookingId});

  final String bookingId;

  @override
  State<PaymentView> createState() => _PaymentViewState();
}

class _PaymentViewState extends State<PaymentView> {
  late final PaymentController _controller;

  @override
  void initState() {
    super.initState();
    _controller = PaymentController()..load(widget.bookingId);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submitProof() async {
    final bool ok = await _controller.submitProof();
    if (!mounted) return;
    final String? message = _controller.infoMessage ?? _controller.errorMessage;
    if (message != null) {
      ToastService.show(
        context,
        message,
        kind: ok ? ToastKind.success : ToastKind.error,
      );
    }
    if (ok) {
      context.go(AppRoutes.confirmPath(widget.bookingId));
    } else if (_controller.booking?.status == BookingStatus.expired) {
      context.go(AppRoutes.musicianBookings);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<PaymentController>.value(
      value: _controller,
      child: AppPageScaffold(
        child: Consumer<PaymentController>(
          builder: (context, controller, _) {
            if (controller.isLoading) {
              return const Padding(
                padding: EdgeInsets.all(AppSpacing.lg),
                child: LoadingSkeleton(lines: 5),
              );
            }
            final BookingModel? booking = controller.booking;
            if (booking == null) {
              return EmptyState(
                title: 'Payment unavailable',
                message: controller.errorMessage ?? 'Booking not found.',
              );
            }

            final TextTheme textTheme = Theme.of(context).textTheme;
            final bool canPay =
                booking.awaitsPaymentProof &&
                !(booking.status == BookingStatus.awaitingPayment &&
                    booking.isHoldExpired);

            return ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.pageGutter,
                AppSpacing.sm,
                AppSpacing.pageGutter,
                AppSpacing.xl,
              ),
              children: [
                AppBackHeader(
                  title: 'Payment',
                  onBack: () => context.pop(),
                  titleTrailing: StatusChip(status: booking.status),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(booking.studioName, style: textTheme.titleMedium),
                Text(
                  '${booking.roomName} · ${DateTimeUtils.formatStudioDateTime(booking.startAt)}',
                  style: textTheme.bodySmall,
                ),
                if (booking.holdExpiresAt != null &&
                    booking.status == BookingStatus.awaitingPayment) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Hold expires ${DateTimeUtils.formatStudioDateTime(booking.holdExpiresAt!)}',
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.warning,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                Text(
                  DateTimeUtils.formatMoney(booking.total),
                  style: textTheme.headlineSmall?.copyWith(
                    color: AppColors.orangeHot,
                  ),
                ),
                if (booking.splitCount > 1) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Split ${booking.splitCount} ways · ${DateTimeUtils.formatMoney(booking.splitShare)} each. You still pay the studio.',
                    style: textTheme.bodySmall,
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                OnlinePaymentForm(controller: controller, booking: booking),
                if (controller.errorMessage != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    controller.errorMessage!,
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.danger,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                if (canPay && !controller.proofStepVisible)
                  AppButton(
                    label: 'Pay now',
                    onPressed: controller.beginProofStep,
                  )
                else if (canPay)
                  AppButton(
                    label: booking.status == BookingStatus.paymentRejected
                        ? 'Submit corrected payment'
                        : 'Submit payment proof',
                    isLoading: controller.isSubmitting,
                    onPressed: controller.isSubmitting ? null : _submitProof,
                  )
                else
                  AppButton(
                    label: 'Back to bookings',
                    onPressed: () => context.go(AppRoutes.musicianBookings),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
