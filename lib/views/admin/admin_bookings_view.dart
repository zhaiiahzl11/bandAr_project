import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/admin/admin_booking_controller.dart';
import '../../controllers/admin/admin_studio_controller.dart';
import '../../controllers/auth_controller.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/firestore_collections.dart';
import '../../core/design_system/design_system.dart';
import '../../core/utils/admin_booking_list.dart';
import '../../core/widgets/app_network_image.dart';
import '../../core/utils/auth_exceptions.dart';
import '../../core/utils/date_time_utils.dart';
import '../../models/booking_model.dart';
import '../../models/payment_model.dart';
import '../../repositories/dispute_repository.dart';
import 'admin_session_close.dart';
import 'widgets/admin_ui.dart';

class AdminBookingsView extends StatefulWidget {
  const AdminBookingsView({super.key, this.statusFilter = 'all'});

  /// pending, confirmed, cancelled, or all.
  /// Nullable so a hot reload of an older Bookings widget does not crash.
  final String? statusFilter;

  @override
  State<AdminBookingsView> createState() => _AdminBookingsViewState();
}

class _AdminBookingsViewState extends State<AdminBookingsView> {
  final Set<String> _selected = <String>{};

  bool get _pendingFilter => (widget.statusFilter ?? 'all') == 'pending';

  bool _canBulk(BookingModel booking) {
    return booking.status == BookingStatus.requested ||
        booking.status == BookingStatus.pendingVerification;
  }

  List<BookingModel> _selectedBookings(List<BookingModel> bookings) {
    return bookings
        .where((BookingModel booking) => _selected.contains(booking.id))
        .toList();
  }

  Future<void> _toastResult(
    BuildContext context,
    AdminBookingController controller,
  ) async {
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

  Future<void> _cancel(
    BuildContext context,
    AdminBookingController controller,
    BookingModel booking,
  ) async {
    final String? value = await DialogService.reason(
      context: context,
      title: 'Cancel booking',
      confirmLabel: 'Cancel booking',
      cancelLabel: 'Keep',
    );
    if (value == null || !context.mounted) return;
    await controller.cancel(booking: booking, reason: value);
    if (!context.mounted) return;
    await _toastResult(context, controller);
  }

  Future<void> _declineRequest(
    BuildContext context,
    AdminBookingController controller,
    BookingModel booking,
  ) async {
    final String? value = await DialogService.reason(
      context: context,
      title: 'Decline request',
      confirmLabel: 'Decline',
      cancelLabel: 'Keep pending',
      hint: 'Why this request cannot be accepted',
    );
    if (value == null || !context.mounted) return;
    await controller.respondToRequest(
      booking: booking,
      action: 'decline',
      reason: value,
    );
    if (!context.mounted) return;
    await _toastResult(context, controller);
  }

  Future<void> _reject(
    BuildContext context,
    AdminBookingController controller,
    BookingModel booking,
  ) async {
    final String? value = await DialogService.reason(
      context: context,
      title: 'Reject payment',
      confirmLabel: 'Reject',
      cancelLabel: 'Keep pending',
      hint: 'Why this payment cannot be verified',
    );
    if (value == null || !context.mounted) return;
    await controller.rejectPayment(booking: booking, reason: value);
    if (!context.mounted) return;
    await _toastResult(context, controller);
  }

  Future<void> _approve(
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
    await _toastResult(context, controller);
  }

  Future<void> _showDetails(
    BuildContext context,
    AdminBookingController controller,
    BookingModel booking,
  ) async {
    final PaymentModel? payment = await controller.paymentFor(booking);
    if (!context.mounted) return;
    final String? proofUrl = payment?.proofUrl ?? booking.paymentProofUrl;
    final String reference =
        payment?.displayReference ?? booking.paymentReference ?? '—';
    final String method = PaymentMethod.label(
      payment?.method ?? booking.paymentMethod ?? '',
    );
    final double amount = payment?.amount ?? booking.total;
    final String? timeZone = context.read<AdminStudioController>().studio?.timezone;

    await showAppSidePanel<void>(
      context: context,
      builder: (BuildContext panelContext) {
        final TextTheme textTheme = Theme.of(panelContext).textTheme;
        final bool canCancel =
            booking.status == BookingStatus.confirmed ||
            booking.status == BookingStatus.awaitingPayment ||
            booking.status == BookingStatus.pendingVerification ||
            booking.status == BookingStatus.paymentRejected ||
            booking.status == BookingStatus.requested;
        final bool endedConfirmed =
            booking.status == BookingStatus.confirmed &&
            booking.endAt.isBefore(DateTimeUtils.nowUtc());
        return SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.md,
                  AppSpacing.sm,
                  AppSpacing.sm,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Booking details',
                        style: textTheme.titleLarge,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close',
                      onPressed: () => Navigator.pop(panelContext),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
              ),
              const AdminHairline(),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            booking.musicianName,
                            style: textTheme.titleMedium,
                          ),
                        ),
                        StatusBadge(status: booking.status),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppKeyValue(label: 'Room', value: booking.roomName),
                    const AdminHairline(),
                    AppKeyValue(
                      label: 'Date',
                      value: DateTimeUtils.formatStudioDate(
                        booking.startAt,
                        timeZone: timeZone,
                      ),
                    ),
                    const AdminHairline(),
                    AppKeyValue(
                      label: 'Time',
                      value:
                          '${DateTimeUtils.formatStudioTime(booking.startAt, timeZone: timeZone)} – ${DateTimeUtils.formatStudioTime(booking.endAt, timeZone: timeZone)}',
                    ),
                    const AdminHairline(),
                    AppKeyValue(
                      label: 'Duration',
                      value: '${booking.hours} hour(s)',
                    ),
                    const AdminHairline(),
                    AppKeyValue(
                      label: 'Method',
                      value: method.isEmpty ? '—' : method,
                    ),
                    const AdminHairline(),
                    AppKeyValue(label: 'Reference', value: reference),
                    const AdminHairline(),
                    AppKeyValue(
                      label: 'Booking amount',
                      value: DateTimeUtils.formatMoney(booking.total),
                    ),
                    const AdminHairline(),
                    AppKeyValue(
                      label: 'Submitted amount',
                      value: DateTimeUtils.formatMoney(amount),
                      emphasize: true,
                    ),
                    if (booking.paymentStatus != null) ...[
                      const AdminHairline(),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: AppSpacing.sm,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Payment',
                                style: textTheme.bodyMedium?.copyWith(
                                  color: panelContext.bandar.muted,
                                ),
                              ),
                            ),
                            StatusBadge(status: booking.paymentStatus!),
                          ],
                        ),
                      ),
                    ],
                    if (booking.cancellationReason != null) ...[
                      const AdminHairline(),
                      AppKeyValue(
                        label: 'Cancellation',
                        value: booking.cancellationReason!,
                      ),
                    ],
                    if (booking.paymentRejectionReason != null) ...[
                      const AdminHairline(),
                      AppKeyValue(
                        label: 'Rejection',
                        value: booking.paymentRejectionReason!,
                      ),
                    ],
                    const SizedBox(height: AppSpacing.lg),
                    Text('Payment proof', style: textTheme.titleSmall),
                    const SizedBox(height: AppSpacing.sm),
                    if (proofUrl != null && proofUrl.isNotEmpty)
                      GestureDetector(
                        onTap: () {
                          DialogService.imagePreview(
                            context: panelContext,
                            url: proofUrl,
                          );
                        },
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(
                            AppSpacing.radiusMd,
                          ),
                          child: AppNetworkImage(
                            url: proofUrl,
                            height: AppSpacing.tableBlock,
                            width: double.infinity,
                            errorLabel:
                                'Could not load the payment screenshot.',
                          ),
                        ),
                      )
                    else
                      Text(
                        'No payment screenshot was attached.',
                        style: textTheme.bodySmall,
                      ),
                  ],
                ),
              ),
              const AdminHairline(),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.md,
                  AppSpacing.lg,
                  AppSpacing.md,
                ),
                child: Wrap(
                  alignment: WrapAlignment.end,
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    if (canCancel)
                      AppButton(
                        label: 'Cancel',
                        variant: AppButtonVariant.secondary,
                        expanded: false,
                        onPressed: controller.isSubmitting
                            ? null
                            : () {
                                Navigator.pop(panelContext);
                                _cancel(context, controller, booking);
                              },
                      ),
                    AppButton(
                      label: 'Dispute',
                      variant: AppButtonVariant.secondary,
                      expanded: false,
                      onPressed: () {
                        Navigator.pop(panelContext);
                        _dispute(context, booking);
                      },
                    ),
                    if (endedConfirmed)
                      AppButton(
                        label: 'Close session',
                        variant: AppButtonVariant.secondary,
                        expanded: false,
                        onPressed: controller.isSubmitting
                            ? null
                            : () {
                                Navigator.pop(panelContext);
                                promptAdminSessionClose(context, booking);
                              },
                      ),
                    if (booking.status == BookingStatus.requested) ...[
                      AppButton(
                        label: 'Accept request',
                        expanded: false,
                        onPressed: controller.isSubmitting
                            ? null
                            : () async {
                                Navigator.pop(panelContext);
                                await controller.respondToRequest(
                                  booking: booking,
                                  action: 'accept',
                                );
                                if (!context.mounted) return;
                                await _toastResult(context, controller);
                              },
                      ),
                      AppButton(
                        label: 'Decline request',
                        variant: AppButtonVariant.secondary,
                        expanded: false,
                        onPressed: () {
                          Navigator.pop(panelContext);
                          _declineRequest(context, controller, booking);
                        },
                      ),
                    ],
                    if (booking.status ==
                        BookingStatus.pendingVerification) ...[
                      AppButton(
                        label: 'Reject',
                        variant: AppButtonVariant.secondary,
                        expanded: false,
                        onPressed: () {
                          Navigator.pop(panelContext);
                          _reject(context, controller, booking);
                        },
                      ),
                      AppButton(
                        label: 'Approve',
                        expanded: false,
                        onPressed: () async {
                          Navigator.pop(panelContext);
                          await controller.approvePayment(booking);
                          if (!context.mounted) return;
                          await _toastResult(context, controller);
                        },
                      ),
                    ],
                    if (!canCancel &&
                        booking.status != BookingStatus.confirmed &&
                        booking.status != BookingStatus.pendingVerification &&
                        booking.status != BookingStatus.requested)
                      AppButton(
                        label: 'Close',
                        variant: AppButtonVariant.text,
                        expanded: false,
                        onPressed: () => Navigator.pop(panelContext),
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _dispute(BuildContext context, BookingModel booking) async {
    final user = context.read<AuthController>().currentUser;
    if (user == null) return;
    final String? reason = await DialogService.reason(
      context: context,
      title: 'Open a dispute',
      confirmLabel: 'Submit dispute',
      hint: 'What should Super Admin review?',
    );
    if (reason == null || !context.mounted) return;
    try {
      await DisputeRepository().open(
        actor: user,
        booking: booking,
        reason: reason,
      );
      if (!context.mounted) return;
      ToastService.success(context, 'Dispute submitted.');
    } catch (error) {
      if (!context.mounted) return;
      ToastService.error(context, AuthExceptionMapper.messageOf(error));
    }
  }

  Future<bool> _onSwipe(
    BuildContext context,
    AdminBookingController controller,
    BookingModel booking,
    DismissDirection direction,
  ) async {
    final bool pending =
        booking.status == BookingStatus.requested ||
        booking.status == BookingStatus.pendingVerification;
    final bool endedConfirmed =
        booking.status == BookingStatus.confirmed &&
        booking.endAt.isBefore(DateTimeUtils.nowUtc());
    if (pending && direction == DismissDirection.startToEnd) {
      await _approve(context, controller, booking);
    } else if (pending && direction == DismissDirection.endToStart) {
      if (booking.status == BookingStatus.requested) {
        await _declineRequest(context, controller, booking);
      } else {
        await _reject(context, controller, booking);
      }
    } else if (endedConfirmed) {
      await promptAdminSessionClose(context, booking);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final AdminBookingController controller = context
        .watch<AdminBookingController>();
    final AdminStudioController studioCtrl = context
        .watch<AdminStudioController>();
    final TextTheme textTheme = Theme.of(context).textTheme;
    final String filter = widget.statusFilter ?? 'all';
    final List<BookingModel> ordered = AdminBookingList.filtered(
      controller.bookings,
      filter,
    );
    final List<BookingModel> selected = _selectedBookings(ordered);
    final List<BookingModel> needsClose = AdminBookingList.needsClose(
      controller.bookings,
    );
    final List<AdminBookingDateGroup> groups = AdminBookingList.grouped(
      ordered,
      timeZone: studioCtrl.studio?.timezone,
    );
    final List<_BookingListEntry> rows = <_BookingListEntry>[
      for (final AdminBookingDateGroup group in groups) ...<_BookingListEntry>[
        _BookingListEntry.header(group.label),
        for (final BookingModel booking in group.bookings)
          _BookingListEntry.booking(booking),
      ],
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (needsClose.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              0,
              AppSpacing.lg,
              AppSpacing.sm,
            ),
            child: AppCard(
              onTap: () => promptAdminCloseQueue(context, needsClose),
              child: Text(
                needsClose.length == 1
                    ? '1 past session still needs completed or no-show.'
                    : '${needsClose.length} past sessions still need completed or no-show.',
                style: textTheme.bodyMedium,
              ),
            ),
          ),
        if (_pendingFilter && selected.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              0,
              AppSpacing.lg,
              AppSpacing.sm,
            ),
            child: Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                AppButton(
                  label: 'Approve selected',
                  expanded: false,
                  isLoading: controller.isSubmitting,
                  onPressed: controller.isSubmitting
                      ? null
                      : () async {
                          await controller.bulkApprove(selected);
                          if (!context.mounted) return;
                          setState(() => _selected.clear());
                          await _toastResult(context, controller);
                        },
                ),
                AppButton(
                  label: 'Reject selected',
                  variant: AppButtonVariant.secondary,
                  expanded: false,
                  onPressed: controller.isSubmitting
                      ? null
                      : () async {
                          final String? reason = await DialogService.reason(
                            context: context,
                            title: 'Reject selected',
                            confirmLabel: 'Reject',
                            cancelLabel: 'Keep pending',
                            hint: 'Why these bookings cannot be accepted',
                          );
                          if (reason == null || !context.mounted) return;
                          await controller.bulkReject(
                            bookings: selected,
                            reason: reason,
                          );
                          if (!context.mounted) return;
                          setState(() => _selected.clear());
                          await _toastResult(context, controller);
                        },
                ),
              ],
            ),
          ),
        Expanded(
          child: controller.isLoading
              ? const Padding(
                  padding: EdgeInsets.all(AppSpacing.lg),
                  child: LoadingSkeleton(lines: 6),
                )
              : ordered.isEmpty
              ? RefreshIndicator(
                  onRefresh: controller.refresh,
                  child: const CustomScrollView(
                    physics: AlwaysScrollableScrollPhysics(),
                    slivers: <Widget>[
                      SliverFillRemaining(
                        child: EmptyState(
                          title: 'No bookings',
                          message: 'Nothing matches this list yet.',
                          icon: Icons.event_busy_outlined,
                        ),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: controller.refresh,
                  child: ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.sm,
                      AppSpacing.lg,
                      AppSpacing.xl,
                    ),
                    itemCount: rows.length,
                    itemBuilder: (BuildContext context, int index) {
                      final _BookingListEntry entry = rows[index];
                      if (entry.header != null) {
                        return Padding(
                          padding: const EdgeInsets.only(
                            top: AppSpacing.sm,
                            bottom: AppSpacing.xs,
                          ),
                          child: Text(
                            entry.header!,
                            style: textTheme.titleSmall,
                          ),
                        );
                      }
                      final BookingModel booking = entry.booking!;
                      final bool pending = _canBulk(booking);
                      final bool endedConfirmed =
                          booking.status == BookingStatus.confirmed &&
                          booking.endAt.isBefore(DateTimeUtils.nowUtc());
                      return Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: Dismissible(
                          key: ValueKey<String>(booking.id),
                          direction: pending || endedConfirmed
                              ? DismissDirection.horizontal
                              : DismissDirection.none,
                          confirmDismiss: (DismissDirection direction) {
                            return _onSwipe(
                              context,
                              controller,
                              booking,
                              direction,
                            );
                          },
                          background: _SwipeHint(
                            alignment: Alignment.centerLeft,
                            color: AppColors.success,
                            icon: pending
                                ? Icons.check_rounded
                                : Icons.task_alt_rounded,
                            label: pending ? 'Approve' : 'Close',
                          ),
                          secondaryBackground: _SwipeHint(
                            alignment: Alignment.centerRight,
                            color: AppColors.danger,
                            icon: pending
                                ? Icons.close_rounded
                                : Icons.person_off_outlined,
                            label: pending ? 'Reject' : 'Close',
                          ),
                          child: AppCard(
                            onTap: () =>
                                _showDetails(context, controller, booking),
                            child: Row(
                              children: [
                                if (_pendingFilter && pending)
                                  Checkbox(
                                    value: _selected.contains(booking.id),
                                    onChanged: (bool? value) {
                                      setState(() {
                                        if (value == true) {
                                          _selected.add(booking.id);
                                        } else {
                                          _selected.remove(booking.id);
                                        }
                                      });
                                    },
                                  ),
                                AppAvatar(
                                  name: booking.musicianName,
                                  size: AppSpacing.xxl,
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        booking.musicianName,
                                        style: textTheme.titleSmall,
                                      ),
                                      Text(
                                        '${DateTimeUtils.formatStudioTime(booking.startAt, timeZone: studioCtrl.studio?.timezone)} – ${DateTimeUtils.formatStudioTime(booking.endAt, timeZone: studioCtrl.studio?.timezone)} · ${booking.roomName}',
                                        style: textTheme.bodySmall,
                                      ),
                                      if (endedConfirmed)
                                        Text(
                                          'Needs completed or no-show',
                                          style: textTheme.labelSmall?.copyWith(
                                            color: AppColors.warning,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    StatusBadge(status: booking.status),
                                    const SizedBox(height: AppSpacing.xxs),
                                    Text(
                                      DateTimeUtils.formatMoney(booking.total),
                                      style: textTheme.titleSmall,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }
}

class _BookingListEntry {
  const _BookingListEntry.header(this.header) : booking = null;
  const _BookingListEntry.booking(this.booking) : header = null;

  final String? header;
  final BookingModel? booking;
}

class _SwipeHint extends StatelessWidget {
  const _SwipeHint({
    required this.alignment,
    required this.color,
    required this.icon,
    required this.label,
  });

  final Alignment alignment;
  final Color color;
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      alignment: alignment,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color),
          const SizedBox(width: AppSpacing.xs),
          Text(label, style: Theme.of(context).textTheme.labelLarge),
        ],
      ),
    );
  }
}
