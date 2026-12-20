import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_routes.dart';

import '../../controllers/admin/admin_booking_controller.dart';
import '../../controllers/admin/admin_studio_controller.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/date_time_utils.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/app_ui.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_chip.dart';
import '../../models/booking_model.dart';
import '../../models/room_model.dart';
import '../../models/schedule_block_model.dart';
import '../../models/studio_model.dart';
import 'widgets/admin_ui.dart';

class AdminScheduleView extends StatefulWidget {
  const AdminScheduleView({super.key, this.onNeedProfile});

  /// Kept so hot reload can update an already running session.
  final VoidCallback? onNeedProfile;

  @override
  State<AdminScheduleView> createState() => _AdminScheduleViewState();
}

class _AdminScheduleViewState extends State<AdminScheduleView> {
  late Map<String, Map<String, String>> _hours;
  bool _hoursReady = false;
  bool _weekView = false;
  DateTime _anchorDate = DateTime.now();
  String? _roomId;

  static const List<String> _days = <String>[
    'mon',
    'tue',
    'wed',
    'thu',
    'fri',
    'sat',
    'sun',
  ];

  static const Map<String, String> _labels = <String, String>{
    'mon': 'Monday',
    'tue': 'Tuesday',
    'wed': 'Wednesday',
    'thu': 'Thursday',
    'fri': 'Friday',
    'sat': 'Saturday',
    'sun': 'Sunday',
  };

  void _ensureHours(AdminStudioController controller) {
    if (_hoursReady) return;
    final source =
        controller.studio?.weeklyHours ?? <String, Map<String, String>>{};
    _hours = <String, Map<String, String>>{};
    for (final String day in _days) {
      _hours[day] = <String, String>{
        'open': source[day]?['open'] ?? '10:00',
        'close': source[day]?['close'] ?? '22:00',
        'closed': source[day]?['closed'] ?? 'false',
      };
    }
    _hoursReady = controller.studio != null;
  }

  Future<void> _editTime({required String day, required String key}) async {
    final List<String> parts = (_hours[day]?[key] ?? '10:00').split(':');
    final TimeOfDay? picked = await DialogService.pickTime(
      context: context,
      initialTime: TimeOfDay(
        hour: int.tryParse(parts[0]) ?? 10,
        minute: int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0,
      ),
    );
    if (picked == null) return;
    setState(() {
      _hours[day]![key] =
          '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
    });
  }

  Future<void> _addBlock(
    AdminStudioController controller, {
    String? roomId,
    DateTime? date,
    TimeOfDay? start,
    TimeOfDay? end,
  }) async {
    if (controller.rooms.isEmpty) {
      showAppToast(context, 'Add a room before blocking time.');
      return;
    }

    String selectedRoomId = roomId ?? _roomId ?? controller.rooms.first.id;
    DateTime selectedDate = date ?? DateTime.now().add(const Duration(days: 1));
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
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        DropdownButtonFormField<String>(
                          // ignore: deprecated_member_use
                          value: selectedRoomId,
                          items: controller.rooms
                              .map(
                                (RoomModel room) => DropdownMenuItem(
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
                            final DateTime? picked =
                                await DialogService.pickDate(
                                  context: context,
                                  initialDate: selectedDate,
                                  firstDate: DateTime.now(),
                                  lastDate: DateTime.now().add(
                                    const Duration(days: 365),
                                  ),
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
                            final TimeOfDay? picked =
                                await DialogService.pickTime(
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
                            final TimeOfDay? picked =
                                await DialogService.pickTime(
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
                        onPressed: () {
                          final int startMinutes =
                              selectedStart.hour * 60 + selectedStart.minute;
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

    if (saved != true || !mounted) {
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

    final bool ok = await controller.addBlock(
      roomId: selectedRoomId,
      startAt: startAt,
      endAt: endAt,
      reason: reason.text,
      weekly: weekly,
    );
    reason.dispose();
    if (!mounted) return;
    final String? message = controller.infoMessage ?? controller.errorMessage;
    if (message != null) {
      showAppToast(context, message);
    }
    if (ok) setState(() {});
  }

  String? _hoursError() {
    for (final String day in _days) {
      if (_hours[day]?['closed'] == 'true') continue;
      final int? open = DateTimeUtils.parseHmToMinutes(_hours[day]?['open']);
      final int? close = DateTimeUtils.parseHmToMinutes(_hours[day]?['close']);
      if (open == null || close == null || close <= open) {
        return '${_labels[day]} close time must be after the open time.';
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final AdminStudioController controller = context
        .watch<AdminStudioController>();
    final AdminBookingController bookingCtrl = context
        .watch<AdminBookingController>();
    _ensureHours(controller);
    final TextTheme textTheme = Theme.of(context).textTheme;
    if (_roomId == null && controller.rooms.isNotEmpty) {
      _roomId = controller.rooms.first.id;
    }

    if (controller.studio == null) {
      return Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const AdminEmptyNote(
              'Create your studio profile before setting hours.',
            ),
            AppButton(
              label: 'Studio Profile',
              variant: AppButtonVariant.text,
              expanded: false,
              onPressed:
                  widget.onNeedProfile ??
                  () => context.go(AppRoutes.adminStudioProfile),
            ),
          ],
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.xl,
      ),
      children: [
        Text('Calendar', style: textTheme.titleMedium),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Tap an open hour to block that room.',
          style: textTheme.bodySmall,
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            AppChip(
              label: 'Day',
              selected: !_weekView,
              onTap: () => setState(() => _weekView = false),
            ),
            const SizedBox(width: AppSpacing.sm),
            AppChip(
              label: 'Week',
              selected: _weekView,
              onTap: () => setState(() => _weekView = true),
            ),
            const Spacer(),
            IconButton(
              tooltip: 'Previous',
              onPressed: () {
                setState(() {
                  _anchorDate = _anchorDate.subtract(
                    Duration(days: _weekView ? 7 : 1),
                  );
                });
              },
              icon: const Icon(Icons.chevron_left),
            ),
            AppButton(
              label: DateTimeUtils.formatDate(_anchorDate),
              variant: AppButtonVariant.text,
              expanded: false,
              onPressed: () => setState(() => _anchorDate = DateTime.now()),
            ),
            IconButton(
              tooltip: 'Next',
              onPressed: () {
                setState(() {
                  _anchorDate = _anchorDate.add(
                    Duration(days: _weekView ? 7 : 1),
                  );
                });
              },
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
        if (controller.rooms.isNotEmpty)
          DropdownButtonFormField<String>(
            // ignore: deprecated_member_use
            value: controller.rooms.any((RoomModel room) => room.id == _roomId)
                ? _roomId
                : controller.rooms.first.id,
            decoration: const InputDecoration(labelText: 'Room'),
            items: controller.rooms
                .map(
                  (RoomModel room) => DropdownMenuItem<String>(
                    value: room.id,
                    child: Text(room.name),
                  ),
                )
                .toList(),
            onChanged: (String? value) {
              if (value == null) return;
              setState(() => _roomId = value);
            },
          ),
        const SizedBox(height: AppSpacing.md),
        if (controller.rooms.isEmpty)
          const AdminEmptyNote('Add a room to see the calendar.')
        else
          _ScheduleCalendar(
            studio: controller.studio!,
            roomId: _roomId ?? controller.rooms.first.id,
            weekView: _weekView,
            anchorDate: _anchorDate,
            bookings: bookingCtrl.bookings,
            blocks: controller.blocks,
            onOpenSlot: (DateTime date, int hour) {
              _addBlock(
                controller,
                roomId: _roomId ?? controller.rooms.first.id,
                date: date,
                start: TimeOfDay(hour: hour, minute: 0),
                end: hour >= 23
                    ? const TimeOfDay(hour: 23, minute: 59)
                    : TimeOfDay(hour: hour + 1, minute: 0),
              );
            },
          ),
        const SizedBox(height: AppSpacing.xl),
        Text('Weekly hours', style: textTheme.titleMedium),
        const SizedBox(height: AppSpacing.sm),
        ..._days.map((String day) {
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                child: Row(
                  children: [
                    SizedBox(
                      width: AppSpacing.tableColLg,
                      child: Text(_labels[day]!, style: textTheme.titleSmall),
                    ),
                    Expanded(
                      child: _hours[day]!['closed'] == 'true'
                          ? Text(
                              'Closed',
                              textAlign: TextAlign.right,
                              style: textTheme.bodySmall,
                            )
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                AppButton(
                                  label: _hours[day]!['open']!,
                                  variant: AppButtonVariant.text,
                                  expanded: false,
                                  onPressed: () =>
                                      _editTime(day: day, key: 'open'),
                                ),
                                Text('–', style: textTheme.bodyMedium),
                                AppButton(
                                  label: _hours[day]!['close']!,
                                  variant: AppButtonVariant.text,
                                  expanded: false,
                                  onPressed: () =>
                                      _editTime(day: day, key: 'close'),
                                ),
                              ],
                            ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Switch(
                      value: _hours[day]!['closed'] != 'true',
                      onChanged: (bool open) {
                        setState(() {
                          _hours[day]!['closed'] = open ? 'false' : 'true';
                        });
                      },
                    ),
                  ],
                ),
              ),
              const AdminHairline(),
            ],
          );
        }),
        const SizedBox(height: AppSpacing.md),
        AppActionBar(
          children: [
            SizedBox(
              width: AppSpacing.proofPreview,
              child: AppButton(
                label: 'Save hours',
                isLoading: controller.isSubmitting,
                onPressed: () async {
                  final String? error = _hoursError();
                  if (error != null) {
                    showAppToast(context, error);
                    return;
                  }
                  final bool ok = await controller.saveWeeklyHours(_hours);
                  if (!context.mounted) return;
                  final String? message =
                      controller.infoMessage ?? controller.errorMessage;
                  if (message != null) {
                    showAppToast(context, message);
                  }
                  if (ok) setState(() => _hoursReady = false);
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xl),
        Row(
          children: [
            Expanded(
              child: Text('Blocked periods', style: textTheme.titleMedium),
            ),
            AppButton(
              label: 'Add block',
              variant: AppButtonVariant.secondary,
              expanded: false,
              onPressed: () => _addBlock(controller),
            ),
          ],
        ),
        if (controller.blocks.isEmpty)
          const AdminEmptyNote('No blocked periods.')
        else
          ...controller.blocks.map((ScheduleBlockModel block) {
            final Iterable<String> roomNames = controller.rooms
                .where((r) => r.id == block.roomId)
                .map((r) => r.name);
            final String roomName = roomNames.isEmpty
                ? block.roomId
                : roomNames.first;
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(roomName, style: textTheme.titleSmall),
                            Text(
                              '${DateTimeUtils.formatStudioDateTime(block.startAt)} → ${DateTimeUtils.formatStudioTime(block.endAt)}',
                              style: textTheme.bodyMedium,
                            ),
                            if (block.reason.isNotEmpty)
                              Text(block.reason, style: textTheme.bodySmall),
                            if ((block.seriesId ?? '').isNotEmpty)
                              Text('Weekly series', style: textTheme.bodySmall),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Remove block',
                        onPressed: () async {
                          final bool confirmed = await showAppConfirmDialog(
                            context: context,
                            title: 'Remove block',
                            message:
                                'Remove this blocked period from $roomName?',
                            confirmLabel: 'Remove',
                            destructive: true,
                          );
                          if (!confirmed || !context.mounted) return;
                          await controller.deleteBlock(block.id);
                          if (!context.mounted) return;
                          final String? message =
                              controller.infoMessage ?? controller.errorMessage;
                          if (message != null) {
                            showAppToast(context, message);
                          }
                        },
                        icon: const Icon(Icons.delete_outline),
                      ),
                    ],
                  ),
                ),
                const AdminHairline(),
              ],
            );
          }),
      ],
    );
  }
}

class _ScheduleCalendar extends StatelessWidget {
  const _ScheduleCalendar({
    required this.studio,
    required this.roomId,
    required this.weekView,
    required this.anchorDate,
    required this.bookings,
    required this.blocks,
    required this.onOpenSlot,
  });

  final StudioModel studio;
  final String roomId;
  final bool weekView;
  final DateTime anchorDate;
  final List<BookingModel> bookings;
  final List<ScheduleBlockModel> blocks;
  final void Function(DateTime date, int hour) onOpenSlot;

  DateTime get _weekStart {
    final DateTime day = DateTime(
      anchorDate.year,
      anchorDate.month,
      anchorDate.day,
    );
    return day.subtract(Duration(days: day.weekday - 1));
  }

  List<DateTime> get _days {
    if (!weekView) {
      return <DateTime>[
        DateTime(anchorDate.year, anchorDate.month, anchorDate.day),
      ];
    }
    return List<DateTime>.generate(
      7,
      (int index) => _weekStart.add(Duration(days: index)),
    );
  }

  (int, int) _hourRange() {
    int open = 23;
    int close = 0;
    for (final DateTime day in _days) {
      final Map<String, String>? hours =
          studio.weeklyHours[DateTimeUtils.weekdayKey(day)];
      if (hours == null || hours['closed'] == 'true') continue;
      final int? startMinutes = DateTimeUtils.parseHmToMinutes(hours['open']);
      final int? endMinutes = DateTimeUtils.parseHmToMinutes(hours['close']);
      if (startMinutes == null || endMinutes == null) continue;
      final int startHour = startMinutes ~/ 60;
      final int endHour = (endMinutes / 60).ceil();
      if (startHour < open) open = startHour;
      if (endHour > close) close = endHour;
    }
    if (open >= close) return (10, 22);
    return (open, close);
  }

  String _slotLabel(DateTime date, int hour) {
    final String? keyHoursClosed =
        studio.weeklyHours[DateTimeUtils.weekdayKey(date)]?['closed'];
    final Map<String, String>? hours =
        studio.weeklyHours[DateTimeUtils.weekdayKey(date)];
    if (hours != null && keyHoursClosed == 'true') return 'Closed';
    if (hours != null) {
      final int? open = DateTimeUtils.parseHmToMinutes(hours['open']);
      final int? close = DateTimeUtils.parseHmToMinutes(hours['close']);
      if (open != null && close != null) {
        final int slotStart = hour * 60;
        if (slotStart < open || slotStart >= close) return 'Closed';
      }
    }

    final DateTime startAt = DateTimeUtils.combineStudioLocal(
      date: date,
      hour: hour,
      timeZone: studio.timezone,
    );
    final DateTime endAt = startAt.add(const Duration(hours: 1));
    for (final ScheduleBlockModel block in blocks) {
      if (block.roomId == roomId && block.overlaps(startAt, endAt)) {
        return 'Blocked';
      }
    }
    for (final BookingModel booking in bookings) {
      if (booking.roomId != roomId || !booking.occupiesSlot) continue;
      if (booking.startAt.isBefore(endAt) && booking.endAt.isAfter(startAt)) {
        return booking.status == BookingStatus.confirmed
            ? booking.musicianName
            : 'Held';
      }
    }
    return 'Open';
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final (int openHour, int closeHour) = _hourRange();
    final List<DateTime> days = _days;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const SizedBox(width: AppSpacing.tableColLg),
              for (final DateTime day in days)
                SizedBox(
                  width: weekView ? AppSpacing.tableColLg : 160,
                  child: Text(
                    weekView
                        ? DateTimeUtils.weekdayKey(day).toUpperCase()
                        : DateTimeUtils.formatDate(day),
                    style: textTheme.labelMedium,
                  ),
                ),
            ],
          ),
          for (int hour = openHour; hour < closeHour; hour++)
            Row(
              children: [
                SizedBox(
                  width: AppSpacing.tableColLg,
                  child: Text(
                    '${hour.toString().padLeft(2, '0')}:00',
                    style: textTheme.bodySmall,
                  ),
                ),
                for (final DateTime day in days)
                  SizedBox(
                    width: weekView ? AppSpacing.tableColLg : 160,
                    height: 40,
                    child: Padding(
                      padding: const EdgeInsets.all(2),
                      child: _slotCell(context, day, hour),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _slotCell(BuildContext context, DateTime day, int hour) {
    final String label = _slotLabel(day, hour);
    final bool open = label == 'Open';
    return Material(
      color: open
          ? context.bandar.elevated
          : context.bandar.border.withValues(alpha: 0.35),
      borderRadius: BorderRadius.circular(AppSpacing.radiusXs),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: open ? () => onOpenSlot(day, hour) : null,
        child: Center(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelSmall,
          ),
        ),
      ),
    );
  }
}
