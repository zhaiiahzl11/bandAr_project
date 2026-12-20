import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/admin/admin_booking_controller.dart';
import '../../core/design_system/design_system.dart';
import '../../core/utils/date_time_utils.dart';
import '../../models/booking_model.dart';

Future<void> promptAdminSessionClose(
  BuildContext context,
  BookingModel booking,
) async {
  final String? action = await DialogService.formSheet<String>(
    context: context,
    title: 'Close session',
    builder: (BuildContext sheetContext) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            '${booking.musicianName} · ${booking.roomName}',
            style: Theme.of(sheetContext).textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            DateTimeUtils.formatStudioDateTime(booking.startAt),
            style: Theme.of(sheetContext).textTheme.bodySmall,
          ),
          const Spacer(),
          AppButton(
            label: 'Mark completed',
            onPressed: () => Navigator.pop(sheetContext, 'complete'),
          ),
          const SizedBox(height: AppSpacing.sm),
          AppButton(
            label: 'Mark no-show',
            variant: AppButtonVariant.secondary,
            onPressed: () => Navigator.pop(sheetContext, 'noshow'),
          ),
          const SizedBox(height: AppSpacing.sm),
          AppButton(
            label: 'Keep open',
            variant: AppButtonVariant.text,
            onPressed: () => Navigator.pop(sheetContext),
          ),
        ],
      );
    },
  );
  if (action == null || !context.mounted) return;

  final AdminBookingController controller = context
      .read<AdminBookingController>();
  if (action == 'complete') {
    await controller.complete(booking);
  } else if (action == 'noshow') {
    final bool confirmed = await DialogService.confirm(
      context: context,
      title: 'Mark no-show',
      message: 'Mark ${booking.musicianName} as a no-show for this session?',
      confirmLabel: 'No-show',
    );
    if (!confirmed || !context.mounted) return;
    await controller.markNoShow(booking);
  }
  if (!context.mounted) return;
  final String? message = controller.infoMessage ?? controller.errorMessage;
  if (message != null) {
    ToastService.show(
      context,
      message,
      kind: controller.errorMessage == null ? ToastKind.success : ToastKind.error,
    );
  }
}

Future<void> promptAdminCloseQueue(
  BuildContext context,
  List<BookingModel> bookings,
) async {
  if (bookings.isEmpty) return;
  if (bookings.length == 1) {
    await promptAdminSessionClose(context, bookings.first);
    return;
  }
  final BookingModel? selected = await DialogService.formSheet<BookingModel>(
    context: context,
    title: 'Sessions to close',
    builder: (BuildContext sheetContext) {
      return ListView.separated(
        itemCount: bookings.length,
        separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
        itemBuilder: (BuildContext context, int index) {
          final BookingModel booking = bookings[index];
          return AppCard(
            onTap: () => Navigator.pop(sheetContext, booking),
            child: Text(
              '${booking.musicianName} · ${booking.roomName}\n${DateTimeUtils.formatStudioDateTime(booking.startAt)}',
            ),
          );
        },
      );
    },
  );
  if (selected == null || !context.mounted) return;
  await promptAdminSessionClose(context, selected);
}
