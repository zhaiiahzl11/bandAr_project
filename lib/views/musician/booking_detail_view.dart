import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../controllers/auth_controller.dart';
import '../../controllers/musician/my_bookings_controller.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/app_routes.dart';
import '../../core/constants/firestore_collections.dart';
import '../../core/design_system/design_system.dart';
import '../../core/widgets/app_network_image.dart';
import '../../core/utils/auth_exceptions.dart';
import '../../core/utils/booking_share_utils.dart';
import '../../core/utils/date_time_utils.dart';
import '../../core/utils/refund_utils.dart';
import '../../models/booking_model.dart';
import '../../models/payment_model.dart';
import '../../models/studio_model.dart';
import '../../models/user_model.dart';
import '../../repositories/dispute_repository.dart';
import '../shell/app_page_scaffold.dart';

class BookingDetailView extends StatefulWidget {
  const BookingDetailView({super.key, required this.bookingId});

  final String bookingId;

  @override
  State<BookingDetailView> createState() => _BookingDetailViewState();
}

class _BookingDetailViewState extends State<BookingDetailView> {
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

  Future<void> _cancel(BookingModel booking) async {
    final StudioModel? studio = _controller.studio;
    final double refund = studio == null
        ? 0
        : RefundUtils.musicianCancelRefund(booking: booking, studio: studio);
    final String policy = studio == null
        ? 'Cancellation follows the studio policy.'
        : (studio.cancellationPolicy.trim().isEmpty
              ? '${studio.cancellationHoursNotice}h notice · ${studio.refundPercent.toStringAsFixed(0)}% refund'
              : studio.cancellationPolicy);
    final bool confirmed = await DialogService.destructiveConfirm(
      context: context,
      title: 'Cancel booking',
      message: policy,
      impact: refund > 0
          ? 'Estimated refund: ${DateTimeUtils.formatMoney(refund)}'
          : 'No refund applies under the current policy.',
      confirmLabel: 'Cancel booking',
      cancelLabel: 'Keep booking',
      holdToConfirm: true,
    );
    if (!confirmed || !mounted) return;

    final String? reason = await DialogService.reason(
      context: context,
      title: 'Why are you cancelling?',
      confirmLabel: 'Confirm cancel',
      cancelLabel: 'Keep booking',
      fieldLabel: 'Reason',
    );
    if (reason == null || !mounted) return;

    final bool ok = await _controller.cancel(booking: booking, reason: reason);
    if (!mounted) return;
    final String? message = _controller.infoMessage ?? _controller.errorMessage;
    if (message != null) {
      ToastService.show(
        context,
        message,
        kind: ok ? ToastKind.success : ToastKind.error,
      );
    }
    if (ok) setState(() {});
  }

  Future<void> _dispute(BookingModel booking) async {
    final UserModel? user = context.read<AuthController>().currentUser;
    if (user == null) return;
    final String? reason = await DialogService.reason(
      context: context,
      title: 'Open a dispute',
      confirmLabel: 'Submit dispute',
      hint: 'What should Super Admin review?',
    );
    if (reason == null || !mounted) return;
    try {
      await DisputeRepository().open(
        actor: user,
        booking: booking,
        reason: reason,
      );
      if (!mounted) return;
      ToastService.show(context, 'Dispute submitted.');
    } catch (error) {
      if (!mounted) return;
      ToastService.show(
        context,
        AuthExceptionMapper.messageOf(error),
        kind: ToastKind.error,
      );
    }
  }

  Future<void> _review(BookingModel booking) async {
    final UserModel? user = context.read<AuthController>().currentUser;
    if (user == null) return;
    int rating = 5;
    final TextEditingController comment = TextEditingController();
    final bool? submitted = await DialogService.formSheet<bool>(
      context: context,
      title: 'Review session',
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setLocal) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                RatingStars(
                  value: rating,
                  onChanged: (int star) => setLocal(() => rating = star),
                ),
                TextField(
                  controller: comment,
                  minLines: 2,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Comment (optional)',
                  ),
                ),
                const Spacer(),
                Row(
                  children: [
                    Expanded(
                      child: AppButton(
                        label: 'Cancel',
                        variant: AppButtonVariant.secondary,
                        onPressed: () => Navigator.pop(dialogContext, false),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: AppButton(
                        label: 'Submit',
                        onPressed: () => Navigator.pop(dialogContext, true),
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        );
      },
    );
    final String text = comment.text;
    comment.dispose();
    if (submitted != true || !mounted) return;
    final bool ok = await _controller.submitReview(
      booking: booking,
      musician: user,
      rating: rating,
      comment: text,
    );
    if (!mounted) return;
    final String? message = _controller.infoMessage ?? _controller.errorMessage;
    if (message != null) {
      ToastService.show(
        context,
        message,
        kind: ok ? ToastKind.success : ToastKind.error,
      );
    }
    if (ok) setState(() {});
  }

  Future<void> _reschedule(BookingModel booking) async {
    final DateTime now = DateTime.now();
    final DateTime localStart = booking.startAt.toLocal();
    final DateTime? date = await DialogService.pickDate(
      context: context,
      initialDate: localStart.isAfter(now)
          ? localStart
          : now.add(const Duration(days: 1)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
    );
    if (date == null || !mounted) return;

    final TimeOfDay? time = await DialogService.pickTime(
      context: context,
      initialTime: TimeOfDay.fromDateTime(localStart),
    );
    if (time == null || !mounted) return;

    int hours = booking.hours;
    final int? pickedHours = await DialogService.picker<int>(
      context: context,
      builder: (context) {
        int temp = hours;
        return AlertDialog(
          title: const Text('Hours'),
          content: StatefulBuilder(
            builder: (context, setLocal) {
              return Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    onPressed: () =>
                        setLocal(() => temp = (temp - 1).clamp(1, 12)),
                    icon: const Icon(Icons.remove_circle_outline),
                  ),
                  Text(
                    '$temp',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  IconButton(
                    onPressed: () =>
                        setLocal(() => temp = (temp + 1).clamp(1, 12)),
                    icon: const Icon(Icons.add_circle_outline),
                  ),
                ],
              );
            },
          ),
          actionsAlignment: MainAxisAlignment.end,
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, temp),
              child: const Text('Continue'),
            ),
          ],
        );
      },
    );
    if (pickedHours == null || !mounted) return;
    hours = pickedHours;

    final DateTime newStart = DateTimeUtils.combineStudioLocal(
      date: date,
      hour: time.hour,
    );

    await _controller.reschedule(
      booking: booking,
      newStartAt: newStart,
      hours: hours,
    );
    if (!mounted) return;
    final String? message = _controller.infoMessage ?? _controller.errorMessage;
    if (message != null) {
      ToastService.show(context, message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<MyBookingsController>.value(
      value: _controller,
      child: AppPageScaffold(
        child: Consumer<MyBookingsController>(
          builder: (context, controller, _) {
            if (controller.isLoading) {
              return const Padding(
                padding: EdgeInsets.all(AppSpacing.lg),
                child: LoadingSkeleton(lines: 5),
              );
            }
            final booking = controller.selected;
            final PaymentModel? payment = controller.payment;
            if (booking == null) {
              return EmptyState(
                title: 'Booking not found',
                message:
                    controller.errorMessage ?? 'This booking is unavailable.',
              );
            }

            final textTheme = Theme.of(context).textTheme;
            final StudioModel? studio = controller.studio;
            return ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.pageGutter,
                AppSpacing.sm,
                AppSpacing.pageGutter,
                AppSpacing.xl,
              ),
              children: [
                AppBackHeader(
                  title: 'Booking',
                  onBack: () => context.pop(),
                  titleTrailing: StatusChip(status: booking.status),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(booking.studioName, style: textTheme.titleLarge),
                Text(
                  '${booking.roomName} · ${booking.studioCity}',
                  style: textTheme.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.md),
                AppKeyValue(
                  label: 'When',
                  value: DateTimeUtils.formatStudioDateTime(booking.startAt),
                ),
                const AppHairline(),
                AppKeyValue(
                  label: 'Duration',
                  value:
                      '${DateTimeUtils.formatStudioTime(booking.endAt)} · ${booking.hours} hr',
                ),
                const AppHairline(),
                AppKeyValue(
                  label: 'Total',
                  value: DateTimeUtils.formatMoney(booking.total),
                  emphasize: true,
                ),
                if (booking.splitCount > 1) ...[
                  const AppHairline(),
                  AppKeyValue(
                    label: 'Split',
                    value:
                        '${booking.splitCount} people · ${DateTimeUtils.formatMoney(booking.splitShare)} each',
                  ),
                ],
                if (booking.bandmates.isNotEmpty) ...[
                  const AppHairline(),
                  AppKeyValue(
                    label: 'Bandmates',
                    value: booking.bandmates.join(', '),
                  ),
                ],
                if (booking.selectedAddons.isNotEmpty) ...[
                  const AppHairline(),
                  AppKeyValue(
                    label: 'Add-ons',
                    value: booking.selectedAddons.map((a) => a.name).join(', '),
                  ),
                ],
                if (studio != null) ...[
                  const SizedBox(height: AppSpacing.lg),
                  const AppSectionLabel('Cancellation policy'),
                  Text(
                    studio.cancellationPolicy.trim().isEmpty
                        ? '${studio.cancellationHoursNotice}h notice · ${studio.refundPercent.toStringAsFixed(0)}% refund'
                        : studio.cancellationPolicy,
                    style: textTheme.bodySmall,
                  ),
                  if (booking.canCancel)
                    Text(
                      'Estimated refund if you cancel now: ${DateTimeUtils.formatMoney(RefundUtils.musicianCancelRefund(booking: booking, studio: studio))}',
                      style: textTheme.bodySmall,
                    ),
                ],
                if (booking.cancellationReason != null) ...[
                  const AppHairline(),
                  AppKeyValue(
                    label: 'Cancelled',
                    value: booking.cancellationReason!,
                  ),
                  const AppHairline(),
                  AppKeyValue(
                    label: 'Refund',
                    value: DateTimeUtils.formatMoney(booking.refundAmount),
                  ),
                ],
                if (payment != null) ...[
                  const SizedBox(height: AppSpacing.xl),
                  const AppSectionLabel('Payment'),
                  AppKeyValue(
                    label: 'Amount',
                    value: DateTimeUtils.formatMoney(payment.amount),
                  ),
                  const AppHairline(),
                  AppKeyValue(
                    label: 'Method',
                    value: PaymentMethod.label(payment.method),
                  ),
                  const AppHairline(),
                  AppKeyValue(
                    label: 'Status',
                    value: statusLabel(payment.status),
                  ),
                  if (payment.displayReference.isNotEmpty) ...[
                    const AppHairline(),
                    AppKeyValue(
                      label: 'Reference',
                      value: payment.displayReference,
                    ),
                  ],
                  if (payment.proofUrl != null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                      child: AppNetworkImage(
                        url: payment.proofUrl!,
                        height: AppSpacing.proofThumb,
                        width: double.infinity,
                        errorLabel: 'Payment screenshot attached',
                      ),
                    ),
                  ],
                  if (payment.rejectionReason != null)
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.sm),
                      child: Text(
                        payment.rejectionReason!,
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.danger,
                        ),
                      ),
                    ),
                  if (payment.failureReason != null)
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.sm),
                      child: Text(
                        payment.failureReason!,
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.danger,
                        ),
                      ),
                    ),
                ],
                if (booking.status == BookingStatus.pendingVerification) ...[
                  const SizedBox(height: AppSpacing.lg),
                  Text('Pending studio approval.', style: textTheme.bodySmall),
                ],
                if (booking.status == BookingStatus.requested) ...[
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    'Waiting for the studio to accept this request. You can cancel while it is pending.',
                    style: textTheme.bodySmall,
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                AppButton(
                  label: 'Add to calendar',
                  icon: Icons.event_outlined,
                  variant: AppButtonVariant.secondary,
                  onPressed: () => BookingShareUtils.addToCalendar(booking),
                ),
                const SizedBox(height: AppSpacing.sm),
                AppButton(
                  label: 'Share session',
                  icon: Icons.share_outlined,
                  variant: AppButtonVariant.secondary,
                  onPressed: () => BookingShareUtils.share(booking),
                ),
                if (booking.canReview && !controller.hasExistingReview) ...[
                  const SizedBox(height: AppSpacing.lg),
                  AppButton(
                    label: 'Leave a review',
                    isLoading: controller.isSubmitting,
                    onPressed: () => _review(booking),
                  ),
                ],
                if (booking.canRebook) ...[
                  const SizedBox(height: AppSpacing.sm),
                  AppButton(
                    label: 'Rebook this room',
                    variant: AppButtonVariant.secondary,
                    onPressed: () => context.push(
                      AppRoutes.bookPath(booking.studioId, booking.roomId),
                    ),
                  ),
                ],
                if (booking.awaitsPaymentProof) ...[
                  const SizedBox(height: AppSpacing.lg),
                  AppButton(
                    label: booking.status == BookingStatus.paymentRejected
                        ? 'Submit corrected payment'
                        : 'Continue to payment',
                    isLoading: controller.isSubmitting,
                    onPressed: () =>
                        context.push(AppRoutes.paymentPath(booking.id)),
                  ),
                ],
                if (booking.canManage) ...[
                  const SizedBox(height: AppSpacing.lg),
                  AppButton(
                    label: 'Reschedule',
                    isLoading: controller.isSubmitting,
                    onPressed: () => _reschedule(booking),
                  ),
                ],
                if (booking.canCancel) ...[
                  const SizedBox(height: AppSpacing.sm),
                  AppButton(
                    label: 'Cancel booking',
                    variant: AppButtonVariant.destructive,
                    onPressed: controller.isSubmitting
                        ? null
                        : () => _cancel(booking),
                  ),
                ],
                const SizedBox(height: AppSpacing.sm),
                AppButton(
                  label: 'Open a dispute',
                  variant: AppButtonVariant.secondary,
                  onPressed: () => _dispute(booking),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
