import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/admin/admin_booking_controller.dart';
import '../../controllers/admin/admin_studio_controller.dart';
import '../../core/design_system/design_system.dart';
import '../../core/utils/admin_calendar.dart';
import '../../core/utils/date_time_utils.dart';
import '../../models/room_model.dart';

/// Existing block-period flow, reused by Calendar.
Future<void> promptAdminBlock(
  BuildContext context, {
  String? roomId,
  DateTime? date,
  TimeOfDay? start,
  TimeOfDay? end,
}) async {
  final AdminStudioController controller = context.read<AdminStudioController>();
  final AdminBookingController bookings = context.read<AdminBookingController>();
  if (controller.rooms.isEmpty) {
    ToastService.warning(context, 'Add a room before blocking time.');
    return;
  }

  String selectedRoomId = roomId ?? controller.rooms.first.id;
  if (!controller.rooms.any((RoomModel room) => room.id == selectedRoomId)) {
    selectedRoomId = controller.rooms.first.id;
  }
  DateTime selectedDate =
      date ??
      AdminCalendar.studioToday(timeZone: controller.studio?.timezone)
          .add(const Duration(days: 1));
  TimeOfDay selectedStart = start ?? const TimeOfDay(hour: 13, minute: 0);
  TimeOfDay selectedEnd = end ?? const TimeOfDay(hour: 15, minute: 0);
  bool weekly = false;
  final TextEditingController reason = TextEditingController();
  String? localError;

  final bool? saved = await DialogService.formSheet<bool>(
    context: context,
    title: 'Block period',
    builder: (BuildContext dialogContext) {
      return StatefulBuilder(
        builder: (BuildContext context, StateSetter setLocal) {
          final String? timeZone = controller.studio?.timezone;
          final DateTime startAt = DateTimeUtils.combineStudioLocal(
            date: selectedDate,
            hour: selectedStart.hour,
            minute: selectedStart.minute,
            timeZone: timeZone,
          );
          final DateTime endAt = DateTimeUtils.combineStudioLocal(
            date: selectedDate,
            hour: selectedEnd.hour,
            minute: selectedEnd.minute,
            timeZone: timeZone,
          );
          final String? conflict = AdminCalendar.rangeConflict(
            roomId: selectedRoomId,
            startAt: startAt,
            endAt: endAt,
            bookings: bookings.bookings,
            blocks: controller.blocks,
          );
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      DropdownButtonFormField<String>(
                        // ignore: deprecated_member_use
                        value: selectedRoomId,
                        items: controller.rooms
                            .map(
                              (RoomModel room) => DropdownMenuItem<String>(
                                value: room.id,
                                child: Text(room.name),
                              ),
                            )
                            .toList(),
                        onChanged: (String? value) {
                          if (value != null) {
                            setLocal(() => selectedRoomId = value);
                          }
                        },
                        decoration: const InputDecoration(labelText: 'Room'),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      AppButton(
                        label: DateTimeUtils.formatDate(selectedDate),
                        variant: AppButtonVariant.secondary,
                        onPressed: () async {
                          final DateTime today = AdminCalendar.studioToday(
                            timeZone: timeZone,
                          );
                          final DateTime? picked = await DialogService.pickDate(
                            context: context,
                            initialDate: selectedDate.isBefore(today)
                                ? today
                                : selectedDate,
                            firstDate: today,
                            lastDate: today.add(const Duration(days: 365)),
                          );
                          if (picked != null) {
                            setLocal(() => selectedDate = picked);
                          }
                        },
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      AppButton(
                        label: 'Start ${selectedStart.format(context)}',
                        variant: AppButtonVariant.secondary,
                        onPressed: () async {
                          final TimeOfDay? picked = await DialogService.pickTime(
                            context: context,
                            initialTime: selectedStart,
                          );
                          if (picked != null) {
                            setLocal(() => selectedStart = picked);
                          }
                        },
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      AppButton(
                        label: 'End ${selectedEnd.format(context)}',
                        variant: AppButtonVariant.secondary,
                        onPressed: () async {
                          final TimeOfDay? picked = await DialogService.pickTime(
                            context: context,
                            initialTime: selectedEnd,
                          );
                          if (picked != null) {
                            setLocal(() => selectedEnd = picked);
                          }
                        },
                      ),
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Repeat weekly for 8 weeks'),
                        value: weekly,
                        onChanged: (bool? value) {
                          setLocal(() => weekly = value ?? false);
                        },
                      ),
                      AppTextField(
                        controller: reason,
                        label: 'Reason',
                        hint: 'Maintenance',
                      ),
                      if (conflict != null) ...<Widget>[
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          conflict,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: AppColors.danger),
                        ),
                      ],
                      if (localError != null) ...<Widget>[
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          localError!,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: AppColors.danger),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              Row(
                children: <Widget>[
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
                      label: 'Save',
                      onPressed: conflict != null
                          ? null
                          : () {
                              final int startMinutes =
                                  selectedStart.hour * 60 +
                                  selectedStart.minute;
                              final int endMinutes =
                                  selectedEnd.hour * 60 + selectedEnd.minute;
                              if (endMinutes <= startMinutes) {
                                setLocal(() {
                                  localError =
                                      'End time must be after the start time.';
                                });
                                return;
                              }
                              Navigator.pop(dialogContext, true);
                            },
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

  if (saved != true || !context.mounted) {
    reason.dispose();
    return;
  }

  final String? timeZone = controller.studio?.timezone;
  final DateTime startAt = DateTimeUtils.combineStudioLocal(
    date: selectedDate,
    hour: selectedStart.hour,
    minute: selectedStart.minute,
    timeZone: timeZone,
  );
  final DateTime endAt = DateTimeUtils.combineStudioLocal(
    date: selectedDate,
    hour: selectedEnd.hour,
    minute: selectedEnd.minute,
    timeZone: timeZone,
  );
  final String? conflict = AdminCalendar.rangeConflict(
    roomId: selectedRoomId,
    startAt: startAt,
    endAt: endAt,
    bookings: bookings.bookings,
    blocks: controller.blocks,
  );
  if (conflict != null) {
    reason.dispose();
    if (context.mounted) ToastService.error(context, conflict);
    return;
  }

  final bool ok = await controller.addBlock(
    roomId: selectedRoomId,
    startAt: startAt,
    endAt: endAt,
    reason: reason.text,
    weekly: weekly,
  );
  reason.dispose();
  if (!context.mounted) return;
  final String? message = controller.infoMessage ?? controller.errorMessage;
  if (message != null) {
    ToastService.show(
      context,
      message,
      kind: ok ? ToastKind.success : ToastKind.error,
    );
  }
}
