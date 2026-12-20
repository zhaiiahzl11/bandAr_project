import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/admin/admin_booking_controller.dart';
import '../../controllers/admin/admin_studio_controller.dart';
import '../../core/design_system/design_system.dart';
import '../../core/utils/admin_booking_list.dart';
import '../../core/utils/date_time_utils.dart';
import '../../core/utils/pricing_utils.dart';
import '../../models/room_model.dart';
import '../../models/studio_model.dart';

/// Existing walk-in cash flow, reused by Today, Bookings, and Calendar.
Future<void> recordAdminWalkIn(
  BuildContext context, {
  String? roomId,
  DateTime? date,
  int? hour,
  int hours = 1,
}) async {
  final AdminStudioController studioController = context
      .read<AdminStudioController>();
  final AdminBookingController bookingController = context
      .read<AdminBookingController>();
  final StudioModel? studio = studioController.studio;
  final List<RoomModel> rooms = studioController.rooms
      .where((RoomModel room) => room.isActive)
      .toList();
  if (studio == null || rooms.isEmpty) {
    showAppToast(context, 'Add an active room before recording a walk-in.');
    return;
  }

  final TextEditingController nameController = TextEditingController();
  RoomModel selectedRoom = rooms.first;
  if (roomId != null) {
    for (final RoomModel room in rooms) {
      if (room.id == roomId) {
        selectedRoom = room;
        break;
      }
    }
  }
  DateTime selectedDate = date ?? DateTime.now();
  TimeOfDay selectedTime = hour == null
      ? TimeOfDay.fromDateTime(DateTime.now().add(const Duration(hours: 1)))
      : TimeOfDay(hour: hour.clamp(0, 23), minute: 0);
  int selectedHours = hours.clamp(1, 12);
  String? localError;

  final bool? saved = await DialogService.formSheet<bool>(
    context: context,
    title: 'Walk-in cash',
    builder: (BuildContext dialogContext) {
      return StatefulBuilder(
        builder: (BuildContext context, StateSetter setLocal) {
          final DateTime previewStart = DateTimeUtils.combineStudioLocal(
            date: selectedDate,
            hour: selectedTime.hour,
            timeZone: studio.timezone,
          );
          final double total = PricingUtils.roomCharge(
            studio: studio,
            room: selectedRoom,
            startAt: previewStart,
            hours: selectedHours,
          );
          final String? conflict = AdminBookingList.walkInConflict(
            roomId: selectedRoom.id,
            startAt: previewStart,
            hours: selectedHours,
            bookings: bookingController.bookings,
            blocks: studioController.blocks,
          );
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      AppTextField(
                        controller: nameController,
                        label: 'Musician name',
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      DropdownButtonFormField<String>(
                        // ignore: deprecated_member_use
                        value: selectedRoom.id,
                        decoration: const InputDecoration(labelText: 'Room'),
                        items: rooms
                            .map(
                              (RoomModel room) => DropdownMenuItem<String>(
                                value: room.id,
                                child: Text(room.name),
                              ),
                            )
                            .toList(),
                        onChanged: (String? id) {
                          if (id == null) return;
                          setLocal(() {
                            selectedRoom = rooms.firstWhere(
                              (RoomModel room) => room.id == id,
                            );
                          });
                        },
                      ),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Date'),
                        subtitle: Text(DateTimeUtils.formatDate(selectedDate)),
                        trailing: const Icon(Icons.calendar_month_outlined),
                        onTap: () async {
                          final DateTime now = DateTime.now();
                          final DateTime? picked = await DialogService.pickDate(
                            context: context,
                            initialDate: selectedDate,
                            firstDate: DateTime(now.year, now.month, now.day),
                            lastDate: now.add(const Duration(days: 365)),
                          );
                          if (picked != null) {
                            setLocal(() => selectedDate = picked);
                          }
                        },
                      ),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Start time'),
                        subtitle: Text(selectedTime.format(context)),
                        trailing: const Icon(Icons.schedule_outlined),
                        onTap: () async {
                          final TimeOfDay? picked = await DialogService.pickTime(
                            context: context,
                            initialTime: selectedTime,
                          );
                          if (picked != null) {
                            setLocal(() => selectedTime = picked);
                          }
                        },
                      ),
                      Row(
                        children: [
                          const Text('Hours'),
                          const Spacer(),
                          IconButton(
                            onPressed: () =>
                                setLocal(
                                  () => selectedHours = (selectedHours - 1)
                                      .clamp(1, 12),
                                ),
                            icon: const Icon(Icons.remove_circle_outline),
                          ),
                          Text('$selectedHours'),
                          IconButton(
                            onPressed: () =>
                                setLocal(
                                  () => selectedHours = (selectedHours + 1)
                                      .clamp(1, 12),
                                ),
                            icon: const Icon(Icons.add_circle_outline),
                          ),
                        ],
                      ),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Cash amount: ${DateTimeUtils.formatMoney(total)}',
                        ),
                      ),
                      if (conflict != null) ...[
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          conflict,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: AppColors.danger),
                        ),
                      ],
                      if (localError != null) ...[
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
                        label: 'Save',
                        onPressed: conflict != null
                            ? null
                            : () {
                                if (nameController.text.trim().isEmpty) {
                                  setLocal(() {
                                    localError = 'Musician name is required';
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

  final String musicianName = nameController.text.trim();
  nameController.dispose();
  if (saved != true || !context.mounted) return;

  final DateTime startAt = DateTimeUtils.combineStudioLocal(
    date: selectedDate,
    hour: selectedTime.hour,
    timeZone: studio.timezone,
  );
  final String? conflict = AdminBookingList.walkInConflict(
    roomId: selectedRoom.id,
    startAt: startAt,
    hours: selectedHours,
    bookings: bookingController.bookings,
    blocks: studioController.blocks,
  );
  if (conflict != null) {
    ToastService.error(context, conflict);
    return;
  }
  await bookingController.recordWalkInCash(
    studio: studio,
    room: selectedRoom,
    musicianName: musicianName,
    startAt: startAt,
    hours: selectedHours,
  );
  if (!context.mounted) return;
  final String? message =
      bookingController.infoMessage ?? bookingController.errorMessage;
  if (message != null) {
    showAppToast(
      context,
      message,
      kind: bookingController.errorMessage == null
          ? ToastKind.success
          : ToastKind.error,
    );
  }
}
