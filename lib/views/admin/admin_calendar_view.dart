import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../controllers/admin/admin_booking_controller.dart';
import '../../controllers/admin/admin_studio_controller.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/app_routes.dart';
import '../../core/design_system/design_system.dart';
import '../../core/utils/admin_calendar.dart';
import '../../core/utils/date_time_utils.dart';
import '../../models/booking_model.dart';
import '../../models/room_model.dart';
import '../../models/schedule_block_model.dart';
import '../../models/studio_model.dart';
import 'admin_block_sheet.dart';
import 'admin_session_close.dart';
import 'admin_walk_in.dart';
import 'widgets/admin_ui.dart';

class AdminCalendarView extends StatefulWidget {
  const AdminCalendarView({super.key});

  @override
  State<AdminCalendarView> createState() => _AdminCalendarViewState();
}

class _AdminCalendarViewState extends State<AdminCalendarView> {
  bool _weekView = false;
  DateTime? _anchorDate;
  String? _roomId;
  DateTime? _selectDay;
  int? _selectAnchorHour;
  final Set<int> _selectedHours = <int>{};
  final Map<String, GlobalKey> _cellKeys = <String, GlobalKey>{};

  static const List<String> _dayKeys = <String>[
    'mon',
    'tue',
    'wed',
    'thu',
    'fri',
    'sat',
    'sun',
  ];
  static const Map<String, String> _dayLabels = <String, String>{
    'mon': 'Monday',
    'tue': 'Tuesday',
    'wed': 'Wednesday',
    'thu': 'Thursday',
    'fri': 'Friday',
    'sat': 'Saturday',
    'sun': 'Sunday',
  };

  bool get _selecting => _selectDay != null && _selectedHours.isNotEmpty;

  DateTime _anchor(StudioModel studio) {
    return _anchorDate ?? AdminCalendar.studioToday(timeZone: studio.timezone);
  }

  String _cellId(DateTime day, int hour) =>
      '${day.year}-${day.month}-${day.day}-$hour';

  GlobalKey _keyFor(DateTime day, int hour) {
    return _cellKeys.putIfAbsent(_cellId(day, hour), GlobalKey.new);
  }

  String? _cellAt(Offset global) {
    for (final MapEntry<String, GlobalKey> entry in _cellKeys.entries) {
      final RenderObject? render = entry.value.currentContext
          ?.findRenderObject();
      if (render is! RenderBox || !render.hasSize) continue;
      final Rect rect = render.localToGlobal(Offset.zero) & render.size;
      if (rect.contains(global)) return entry.key;
    }
    return null;
  }

  void _clearSelection() {
    setState(() {
      _selectDay = null;
      _selectAnchorHour = null;
      _selectedHours.clear();
    });
  }

  Future<void> _openHours(AdminStudioController controller) async {
    final StudioModel? studio = controller.studio;
    if (studio == null) return;
    final Map<String, Map<String, String>> hours = <String, Map<String, String>>{};
    for (final String day in _dayKeys) {
      hours[day] = <String, String>{
        'open': studio.weeklyHours[day]?['open'] ?? '10:00',
        'close': studio.weeklyHours[day]?['close'] ?? '22:00',
        'closed': studio.weeklyHours[day]?['closed'] ?? 'false',
      };
    }

    await DialogService.formSheet<void>(
      context: context,
      title: 'Opening hours',
      builder: (BuildContext sheetContext) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setLocal) {
            Future<void> editTime(String day, String key) async {
              final List<String> parts = (hours[day]?[key] ?? '10:00').split(
                ':',
              );
              final TimeOfDay? picked = await DialogService.pickTime(
                context: context,
                initialTime: TimeOfDay(
                  hour: int.tryParse(parts[0]) ?? 10,
                  minute: int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0,
                ),
              );
              if (picked == null) return;
              setLocal(() {
                hours[day]![key] =
                    '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
              });
            }

            String? hoursError() {
              for (final String day in _dayKeys) {
                if (hours[day]?['closed'] == 'true') continue;
                final int? open = DateTimeUtils.parseHmToMinutes(
                  hours[day]?['open'],
                );
                final int? close = DateTimeUtils.parseHmToMinutes(
                  hours[day]?['close'],
                );
                if (open == null || close == null || close <= open) {
                  return '${_dayLabels[day]} close time must be after the open time.';
                }
              }
              return null;
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Expanded(
                  child: ListView(
                    children: <Widget>[
                      for (final String day in _dayKeys) ...<Widget>[
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: AppSpacing.xs,
                          ),
                          child: Row(
                            children: <Widget>[
                              SizedBox(
                                width: AppSpacing.chartLabelWidth,
                                child: Text(
                                  _dayLabels[day]!,
                                  style: Theme.of(context).textTheme.titleSmall,
                                ),
                              ),
                              Expanded(
                                child: hours[day]!['closed'] == 'true'
                                    ? Text(
                                        'Closed',
                                        textAlign: TextAlign.right,
                                        style: Theme.of(
                                          context,
                                        ).textTheme.bodySmall,
                                      )
                                    : Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.end,
                                        children: <Widget>[
                                          AppButton(
                                            label: hours[day]!['open']!,
                                            variant: AppButtonVariant.text,
                                            expanded: false,
                                            onPressed: () =>
                                                editTime(day, 'open'),
                                          ),
                                          const Text('–'),
                                          AppButton(
                                            label: hours[day]!['close']!,
                                            variant: AppButtonVariant.text,
                                            expanded: false,
                                            onPressed: () =>
                                                editTime(day, 'close'),
                                          ),
                                        ],
                                      ),
                              ),
                              Switch(
                                value: hours[day]!['closed'] != 'true',
                                onChanged: (bool open) {
                                  setLocal(() {
                                    hours[day]!['closed'] = open
                                        ? 'false'
                                        : 'true';
                                  });
                                },
                              ),
                            ],
                          ),
                        ),
                        const AdminHairline(),
                      ],
                    ],
                  ),
                ),
                AppButton(
                  label: 'Save hours',
                  isLoading: controller.isSubmitting,
                  onPressed: () async {
                    final String? error = hoursError();
                    if (error != null) {
                      ToastService.warning(context, error);
                      return;
                    }
                    final bool ok = await controller.saveWeeklyHours(hours);
                    if (!context.mounted) return;
                    final String? message =
                        controller.infoMessage ?? controller.errorMessage;
                    if (message != null) {
                      ToastService.show(
                        context,
                        message,
                        kind: ok ? ToastKind.success : ToastKind.error,
                      );
                    }
                    if (ok) Navigator.pop(sheetContext);
                  },
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _openBlocks(AdminStudioController controller) async {
    await DialogService.formSheet<void>(
      context: context,
      title: 'Blocked periods',
      builder: (BuildContext sheetContext) {
        return AnimatedBuilder(
          animation: controller,
          builder: (BuildContext context, Widget? child) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Expanded(
                  child: controller.blocks.isEmpty
                      ? const EmptyState(
                          title: 'No blocked periods',
                          message:
                              'Tap an open hour, or select several hours, to block a room.',
                          icon: Icons.event_busy_outlined,
                        )
                      : ListView.separated(
                          itemCount: controller.blocks.length,
                          separatorBuilder: (_, _) => const AdminHairline(),
                          itemBuilder: (BuildContext context, int index) {
                            final ScheduleBlockModel block =
                                controller.blocks[index];
                            return _BlockTile(
                              block: block,
                              roomName: _roomName(controller, block.roomId),
                              timeZone: controller.studio?.timezone,
                              onRemove: () => _removeBlock(controller, block),
                            );
                          },
                        ),
                ),
                AppButton(
                  label: 'Add block',
                  onPressed: () {
                    Navigator.pop(sheetContext);
                    promptAdminBlock(
                      context,
                      roomId: _roomId,
                      date: controller.studio == null
                          ? null
                          : _anchor(controller.studio!),
                    );
                  },
                ),
              ],
            );
          },
        );
      },
    );
  }

  String _roomName(AdminStudioController controller, String roomId) {
    for (final RoomModel room in controller.rooms) {
      if (room.id == roomId) return room.name;
    }
    return roomId;
  }

  Future<void> _removeBlock(
    AdminStudioController controller,
    ScheduleBlockModel block,
  ) async {
    final String roomName = _roomName(controller, block.roomId);
    final bool confirmed = await DialogService.destructiveConfirm(
      context: context,
      title: 'Remove block',
      message: 'Remove this blocked period from $roomName?',
      confirmLabel: 'Remove',
      holdToConfirm: true,
    );
    if (!confirmed || !mounted) return;
    final bool ok = await controller.deleteBlock(block.id);
    if (!mounted) return;
    final String? message = controller.infoMessage ?? controller.errorMessage;
    if (!ok && message != null) {
      ToastService.error(context, message);
    } else if (ok) {
      ToastService.success(context, 'Blocked period removed.');
    }
  }

  Future<void> _onOpenSlot({
    required StudioModel studio,
    required String roomId,
    required DateTime day,
    required int hour,
  }) async {
    final bool ended = AdminCalendar.hourEnded(
      day: day,
      hour: hour,
      timeZone: studio.timezone,
    );
    await DialogService.formSheet<void>(
      context: context,
      title: 'Open hour',
      builder: (BuildContext sheetContext) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              '${DateTimeUtils.formatDate(day)} · ${_hourLabel(hour)}',
              style: Theme.of(sheetContext).textTheme.bodyMedium,
            ),
            const SizedBox(height: AppSpacing.lg),
            AppButton(
              label: 'Walk-in',
              onPressed: ended
                  ? null
                  : () {
                      Navigator.pop(sheetContext);
                      recordAdminWalkIn(
                        context,
                        roomId: roomId,
                        date: day,
                        hour: hour,
                      );
                    },
            ),
            if (ended) ...<Widget>[
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Walk-in is only available for hours that have not ended.',
                style: Theme.of(sheetContext).textTheme.bodySmall,
              ),
            ],
            const SizedBox(height: AppSpacing.sm),
            AppButton(
              label: 'Block this hour',
              variant: AppButtonVariant.secondary,
              onPressed: () {
                Navigator.pop(sheetContext);
                promptAdminBlock(
                  context,
                  roomId: roomId,
                  date: day,
                  start: TimeOfDay(hour: hour, minute: 0),
                  end: hour >= 23
                      ? const TimeOfDay(hour: 23, minute: 59)
                      : TimeOfDay(hour: hour + 1, minute: 0),
                );
              },
            ),
            const Spacer(),
            AppButton(
              label: 'Cancel',
              variant: AppButtonVariant.text,
              onPressed: () => Navigator.pop(sheetContext),
            ),
          ],
        );
      },
    );
  }

  Future<void> _onBookingTap(BookingModel booking, String? timeZone) async {
    final AdminBookingController controller = context
        .read<AdminBookingController>();
    final bool endedConfirmed =
        booking.status == BookingStatus.confirmed &&
        booking.endAt.isBefore(DateTimeUtils.nowUtc());
    await DialogService.formSheet<void>(
      context: context,
      title: 'Session',
      builder: (BuildContext sheetContext) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Expanded(
              child: ListView(
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          booking.musicianName,
                          style: Theme.of(sheetContext).textTheme.titleMedium,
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
                    label: 'Amount',
                    value: DateTimeUtils.formatMoney(booking.total),
                    emphasize: true,
                  ),
                  if (AdminCalendar.isWalkIn(booking)) ...<Widget>[
                    const AdminHairline(),
                    const AppKeyValue(label: 'Source', value: 'Walk-in cash'),
                  ],
                ],
              ),
            ),
            if (booking.status == BookingStatus.requested ||
                booking.status == BookingStatus.pendingVerification) ...<Widget>[
              AppButton(
                label: booking.status == BookingStatus.requested
                    ? 'Accept request'
                    : 'Approve',
                onPressed: () async {
                  Navigator.pop(sheetContext);
                  if (booking.status == BookingStatus.requested) {
                    await controller.respondToRequest(
                      booking: booking,
                      action: 'accept',
                    );
                  } else {
                    await controller.approvePayment(booking);
                  }
                  if (!mounted) return;
                  _toastBooking(controller);
                },
              ),
              const SizedBox(height: AppSpacing.sm),
              AppButton(
                label: booking.status == BookingStatus.requested
                    ? 'Decline request'
                    : 'Reject',
                variant: AppButtonVariant.secondary,
                onPressed: () async {
                  Navigator.pop(sheetContext);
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
                  if (reason == null || !mounted) return;
                  if (booking.status == BookingStatus.requested) {
                    await controller.respondToRequest(
                      booking: booking,
                      action: 'decline',
                      reason: reason,
                    );
                  } else {
                    await controller.rejectPayment(
                      booking: booking,
                      reason: reason,
                    );
                  }
                  if (!mounted) return;
                  _toastBooking(controller);
                },
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
            if (endedConfirmed)
              AppButton(
                label: 'Close session',
                onPressed: () {
                  Navigator.pop(sheetContext);
                  promptAdminSessionClose(context, booking);
                },
              ),
            if (endedConfirmed) const SizedBox(height: AppSpacing.sm),
            AppButton(
              label: 'Close',
              variant: AppButtonVariant.secondary,
              onPressed: () => Navigator.pop(sheetContext),
            ),
          ],
        );
      },
    );
  }

  void _toastBooking(AdminBookingController controller) {
    final String? message = controller.infoMessage ?? controller.errorMessage;
    if (message == null) return;
    ToastService.show(
      context,
      message,
      kind: controller.errorMessage == null
          ? ToastKind.success
          : ToastKind.error,
    );
  }

  Future<void> _onBlockTap(
    AdminStudioController controller,
    ScheduleBlockModel block,
  ) async {
    await DialogService.formSheet<void>(
      context: context,
      title: 'Blocked',
      builder: (BuildContext sheetContext) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            AppKeyValue(
              label: 'Room',
              value: _roomName(controller, block.roomId),
            ),
            const AdminHairline(),
            AppKeyValue(
              label: 'When',
              value:
                  '${DateTimeUtils.formatStudioDateTime(block.startAt, timeZone: controller.studio?.timezone)} – ${DateTimeUtils.formatStudioTime(block.endAt, timeZone: controller.studio?.timezone)}',
            ),
            if (block.reason.isNotEmpty) ...<Widget>[
              const AdminHairline(),
              AppKeyValue(label: 'Reason', value: block.reason),
            ],
            const Spacer(),
            AppButton(
              label: 'Remove block',
              variant: AppButtonVariant.destructive,
              onPressed: () {
                Navigator.pop(sheetContext);
                _removeBlock(controller, block);
              },
            ),
            const SizedBox(height: AppSpacing.sm),
            AppButton(
              label: 'Close',
              variant: AppButtonVariant.secondary,
              onPressed: () => Navigator.pop(sheetContext),
            ),
          ],
        );
      },
    );
  }

  void _beginSelect(DateTime day, int hour, AdminCalendarSlot slot) {
    if (!slot.isOpen) return;
    setState(() {
      _selectDay = AdminCalendar.civilDay(day);
      _selectAnchorHour = hour;
      _selectedHours
        ..clear()
        ..add(hour);
    });
  }

  void _extendSelect({
    required Offset global,
    required StudioModel studio,
    required String roomId,
    required List<BookingModel> bookings,
    required List<ScheduleBlockModel> blocks,
  }) {
    if (_selectDay == null || _selectAnchorHour == null) return;
    final String? id = _cellAt(global);
    if (id == null) return;
    final List<String> parts = id.split('-');
    if (parts.length < 4) return;
    final DateTime day = DateTime(
      int.parse(parts[0]),
      int.parse(parts[1]),
      int.parse(parts[2]),
    );
    if (day != _selectDay) return;
    final int hour = int.parse(parts[3]);
    final List<int> range = AdminCalendar.hoursBetween(
      _selectAnchorHour!,
      hour,
    );
    for (final int candidate in range) {
      final AdminCalendarSlot slot = AdminCalendar.slot(
        studio: studio,
        roomId: roomId,
        day: day,
        hour: candidate,
        bookings: bookings,
        blocks: blocks,
      );
      if (!slot.isOpen) return;
    }
    setState(() {
      _selectedHours
        ..clear()
        ..addAll(range);
    });
  }

  Future<void> _finishSelect(String roomId) async {
    if (!_selecting || _selectDay == null) {
      _clearSelection();
      return;
    }
    final List<int> hours = _selectedHours.toList()..sort();
    final int startHour = hours.first;
    final int endHour = hours.last + 1;
    final DateTime day = _selectDay!;
    _clearSelection();
    await promptAdminBlock(
      context,
      roomId: roomId,
      date: day,
      start: TimeOfDay(hour: startHour, minute: 0),
      end: endHour >= 24
          ? const TimeOfDay(hour: 23, minute: 59)
          : TimeOfDay(hour: endHour, minute: 0),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AdminStudioController studioCtrl = context
        .watch<AdminStudioController>();
    final AdminBookingController bookingCtrl = context
        .watch<AdminBookingController>();
    final TextTheme textTheme = Theme.of(context).textTheme;
    final StudioModel? studio = studioCtrl.studio;

    if (studio == null) {
      return AdminPageScaffold(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: EmptyState(
            title: 'Studio profile needed',
            message: 'Create your studio profile before using the calendar.',
            actionLabel: 'Studio profile',
            onAction: () => context.go(AppRoutes.adminStudioProfile),
          ),
        ),
      );
    }

    final List<RoomModel> rooms = studioCtrl.rooms;
    if (_roomId == null && rooms.isNotEmpty) {
      _roomId = rooms.first.id;
    }
    if (_roomId != null &&
        rooms.isNotEmpty &&
        rooms.every((RoomModel room) => room.id != _roomId)) {
      _roomId = rooms.first.id;
    }
    final String? roomId = rooms.isEmpty ? null : (_roomId ?? rooms.first.id);
    final DateTime anchor = _anchor(studio);
    final List<DateTime> days = AdminCalendar.visibleDays(
      anchor: anchor,
      weekView: _weekView,
    );
    final (int openHour, int closeHour) = AdminCalendar.hourRange(
      studio: studio,
      days: days,
    );

    return AdminPageScaffold(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.sm,
              AppSpacing.sm,
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text('Calendar', style: textTheme.headlineSmall),
                ),
                IconButton(
                  tooltip: 'Opening hours',
                  onPressed: () => _openHours(studioCtrl),
                  icon: const Icon(Icons.schedule_outlined),
                ),
                IconButton(
                  tooltip: 'Blocked periods',
                  onPressed: () => _openBlocks(studioCtrl),
                  icon: const Icon(Icons.event_busy_outlined),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: AppSegmentedControl<bool>(
              selected: _weekView,
              onChanged: (bool week) => setState(() => _weekView = week),
              segments: const <ButtonSegment<bool>>[
                ButtonSegment<bool>(value: false, label: Text('Day')),
                ButtonSegment<bool>(value: true, label: Text('Week')),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.sm,
              AppSpacing.sm,
              AppSpacing.sm,
              0,
            ),
            child: Row(
              children: <Widget>[
                IconButton(
                  tooltip: 'Previous',
                  onPressed: () {
                    setState(() {
                      _anchorDate = anchor.subtract(
                        Duration(days: _weekView ? 7 : 1),
                      );
                    });
                  },
                  icon: const Icon(Icons.chevron_left),
                ),
                Expanded(
                  child: AppButton(
                    label: _weekView
                        ? '${DateTimeUtils.formatDate(days.first)} – ${DateTimeUtils.formatDate(days.last)}'
                        : DateTimeUtils.formatDate(anchor),
                    variant: AppButtonVariant.text,
                    onPressed: () async {
                      final DateTime today = AdminCalendar.studioToday(
                        timeZone: studio.timezone,
                      );
                      final DateTime? picked = await DialogService.pickDate(
                        context: context,
                        initialDate: anchor,
                        firstDate: today.subtract(const Duration(days: 365)),
                        lastDate: today.add(const Duration(days: 365)),
                      );
                      if (picked == null || !mounted) return;
                      setState(() => _anchorDate = AdminCalendar.civilDay(picked));
                    },
                  ),
                ),
                IconButton(
                  tooltip: 'Next',
                  onPressed: () {
                    setState(() {
                      _anchorDate = anchor.add(
                        Duration(days: _weekView ? 7 : 1),
                      );
                    });
                  },
                  icon: const Icon(Icons.chevron_right),
                ),
                AppButton(
                  label: 'Today',
                  variant: AppButtonVariant.text,
                  expanded: false,
                  onPressed: () {
                    setState(() {
                      _anchorDate = AdminCalendar.studioToday(
                        timeZone: studio.timezone,
                      );
                    });
                  },
                ),
              ],
            ),
          ),
          if (rooms.isNotEmpty)
            SizedBox(
              height: AppSpacing.touchTarget + AppSpacing.sm,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                scrollDirection: Axis.horizontal,
                itemCount: rooms.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(width: AppSpacing.sm),
                itemBuilder: (BuildContext context, int index) {
                  final RoomModel room = rooms[index];
                  return AppChip(
                    label: room.name,
                    selected: room.id == roomId,
                    onTap: () => setState(() => _roomId = room.id),
                  );
                },
              ),
            ),
          const Padding(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.xs,
              AppSpacing.lg,
              AppSpacing.sm,
            ),
            child: _CalendarLegend(),
          ),
          Expanded(
            child: rooms.isEmpty || roomId == null
                ? EmptyState(
                    title: 'No rooms yet',
                    message: 'Add a room to see the calendar.',
                    actionLabel: 'Rooms',
                    onAction: () => context.go(AppRoutes.adminStudioRooms),
                  )
                : RefreshIndicator(
                    onRefresh: () async {
                      await Future.wait(<Future<void>>[
                        studioCtrl.refresh(),
                        bookingCtrl.refresh(),
                      ]);
                    },
                    child: _CalendarGrid(
                    studio: studio,
                    roomId: roomId,
                    weekView: _weekView,
                    days: days,
                    openHour: openHour,
                    closeHour: closeHour,
                    bookings: bookingCtrl.bookings,
                    blocks: studioCtrl.blocks,
                    selectedDay: _selectDay,
                    selectedHours: _selectedHours,
                    selecting: _selecting,
                    keyFor: _keyFor,
                    onTapSlot: (DateTime day, int hour, AdminCalendarSlot slot) {
                      if (_selecting) return;
                      if (slot.booking != null) {
                        _onBookingTap(slot.booking!, studio.timezone);
                        return;
                      }
                      if (slot.block != null) {
                        _onBlockTap(studioCtrl, slot.block!);
                        return;
                      }
                      if (slot.kind == AdminCalendarSlotKind.closed) {
                        ToastService.info(context, 'This hour is closed.');
                        return;
                      }
                      _onOpenSlot(
                        studio: studio,
                        roomId: roomId,
                        day: day,
                        hour: hour,
                      );
                    },
                    onLongPressStart:
                        (DateTime day, int hour, AdminCalendarSlot slot) {
                          _beginSelect(day, hour, slot);
                        },
                    onLongPressMove: (Offset global) {
                      _extendSelect(
                        global: global,
                        studio: studio,
                        roomId: roomId,
                        bookings: bookingCtrl.bookings,
                        blocks: studioCtrl.blocks,
                      );
                    },
                    onLongPressEnd: () => _finishSelect(roomId),
                    ),
                  ),
          ),
          if (_selecting)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.sm,
                AppSpacing.lg,
                AppSpacing.md,
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      '${_selectedHours.length} hour${_selectedHours.length == 1 ? '' : 's'} selected',
                      style: textTheme.bodyMedium,
                    ),
                  ),
                  AppButton(
                    label: 'Cancel',
                    variant: AppButtonVariant.text,
                    expanded: false,
                    onPressed: _clearSelection,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

String _hourLabel(int hour) {
  final int display = hour % 12 == 0 ? 12 : hour % 12;
  return '$display ${hour < 12 ? 'AM' : 'PM'}';
}

class _CalendarLegend extends StatelessWidget {
  const _CalendarLegend();

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.xs,
      children: const <Widget>[
        _LegendDot(kind: AdminCalendarSlotKind.confirmed, label: 'Confirmed'),
        _LegendDot(kind: AdminCalendarSlotKind.pending, label: 'Pending'),
        _LegendDot(kind: AdminCalendarSlotKind.walkIn, label: 'Walk-in'),
        _LegendDot(kind: AdminCalendarSlotKind.blocked, label: 'Blocked'),
        _LegendDot(kind: AdminCalendarSlotKind.open, label: 'Open'),
      ],
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.kind, required this.label});

  final AdminCalendarSlotKind kind;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: AppSpacing.sm,
          height: AppSpacing.sm,
          decoration: BoxDecoration(
            color: _slotFill(context, kind, selected: false),
            borderRadius: BorderRadius.circular(AppSpacing.radiusXs),
            border: Border.all(color: context.bandar.border),
          ),
        ),
        const SizedBox(width: AppSpacing.xxs),
        Text(label, style: Theme.of(context).textTheme.labelSmall),
      ],
    );
  }
}

class _BlockTile extends StatelessWidget {
  const _BlockTile({
    required this.block,
    required this.roomName,
    required this.timeZone,
    required this.onRemove,
  });

  final ScheduleBlockModel block;
  final String roomName;
  final String? timeZone;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(roomName),
      subtitle: Text(
        '${DateTimeUtils.formatStudioDateTime(block.startAt, timeZone: timeZone)} → ${DateTimeUtils.formatStudioTime(block.endAt, timeZone: timeZone)}'
        '${block.reason.isEmpty ? '' : '\n${block.reason}'}',
      ),
      trailing: IconButton(
        tooltip: 'Remove block',
        onPressed: onRemove,
        icon: const Icon(Icons.delete_outline),
      ),
    );
  }
}

class _CalendarGrid extends StatelessWidget {
  const _CalendarGrid({
    required this.studio,
    required this.roomId,
    required this.weekView,
    required this.days,
    required this.openHour,
    required this.closeHour,
    required this.bookings,
    required this.blocks,
    required this.selectedDay,
    required this.selectedHours,
    required this.selecting,
    required this.keyFor,
    required this.onTapSlot,
    required this.onLongPressStart,
    required this.onLongPressMove,
    required this.onLongPressEnd,
  });

  final StudioModel studio;
  final String roomId;
  final bool weekView;
  final List<DateTime> days;
  final int openHour;
  final int closeHour;
  final List<BookingModel> bookings;
  final List<ScheduleBlockModel> blocks;
  final DateTime? selectedDay;
  final Set<int> selectedHours;
  final bool selecting;
  final GlobalKey Function(DateTime day, int hour) keyFor;
  final void Function(DateTime day, int hour, AdminCalendarSlot slot) onTapSlot;
  final void Function(DateTime day, int hour, AdminCalendarSlot slot)
  onLongPressStart;
  final ValueChanged<Offset> onLongPressMove;
  final VoidCallback onLongPressEnd;

  @override
  Widget build(BuildContext context) {
    final Widget grid = Column(
      crossAxisAlignment: weekView
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          mainAxisSize: weekView ? MainAxisSize.min : MainAxisSize.max,
          children: <Widget>[
            const SizedBox(width: AppSpacing.slotTimeCol),
            for (final DateTime day in days)
              _dayHeader(context, day),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        for (int hour = openHour; hour < closeHour; hour++)
          SizedBox(
            height: AppSpacing.slotRowHeight,
            child: Row(
              mainAxisSize: weekView ? MainAxisSize.min : MainAxisSize.max,
              children: <Widget>[
                SizedBox(
                  width: AppSpacing.slotTimeCol,
                  child: Text(
                    _hourLabel(hour),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
                for (final DateTime day in days) _dayCell(day, hour),
              ],
            ),
          ),
      ],
    );

    return SingleChildScrollView(
      physics: selecting
          ? const NeverScrollableScrollPhysics()
          : const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.sm,
        0,
        AppSpacing.sm,
        AppSpacing.lg,
      ),
      child: weekView
          ? SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: selecting
                  ? const NeverScrollableScrollPhysics()
                  : const AlwaysScrollableScrollPhysics(),
              child: grid,
            )
          : grid,
    );
  }

  Widget _dayHeader(BuildContext context, DateTime day) {
    final Widget label = Text(
      weekView
          ? '${DateTimeUtils.weekdayKey(day).toUpperCase()} ${day.day}'
          : DateTimeUtils.formatDate(day),
      textAlign: TextAlign.center,
      style: Theme.of(context).textTheme.labelMedium,
    );
    if (weekView) {
      return SizedBox(width: AppSpacing.slotRoomCol, child: label);
    }
    return Expanded(child: label);
  }

  Widget _dayCell(DateTime day, int hour) {
    final Widget cell = _SlotCell(
      key: keyFor(day, hour),
      slot: AdminCalendar.slot(
        studio: studio,
        roomId: roomId,
        day: day,
        hour: hour,
        bookings: bookings,
        blocks: blocks,
      ),
      selected:
          selectedDay == AdminCalendar.civilDay(day) &&
          selectedHours.contains(hour),
      nowMinutes: AdminCalendar.nowMinutes(
        day: day,
        timeZone: studio.timezone,
      ),
      hour: hour,
      onTap: () => onTapSlot(
        day,
        hour,
        AdminCalendar.slot(
          studio: studio,
          roomId: roomId,
          day: day,
          hour: hour,
          bookings: bookings,
          blocks: blocks,
        ),
      ),
      onLongPressStart: () => onLongPressStart(
        day,
        hour,
        AdminCalendar.slot(
          studio: studio,
          roomId: roomId,
          day: day,
          hour: hour,
          bookings: bookings,
          blocks: blocks,
        ),
      ),
      onLongPressMove: onLongPressMove,
      onLongPressEnd: onLongPressEnd,
    );
    if (weekView) {
      return SizedBox(
        width: AppSpacing.slotRoomCol,
        height: AppSpacing.slotRowHeight,
        child: cell,
      );
    }
    return Expanded(
      child: SizedBox(height: AppSpacing.slotRowHeight, child: cell),
    );
  }
}

class _SlotCell extends StatelessWidget {
  const _SlotCell({
    super.key,
    required this.slot,
    required this.selected,
    required this.nowMinutes,
    required this.hour,
    required this.onTap,
    required this.onLongPressStart,
    required this.onLongPressMove,
    required this.onLongPressEnd,
  });

  final AdminCalendarSlot slot;
  final bool selected;
  final int? nowMinutes;
  final int hour;
  final VoidCallback onTap;
  final VoidCallback onLongPressStart;
  final ValueChanged<Offset> onLongPressMove;
  final VoidCallback onLongPressEnd;

  @override
  Widget build(BuildContext context) {
    final int? minutes = nowMinutes;
    final bool showNow =
        minutes != null && minutes >= hour * 60 && minutes < (hour + 1) * 60;
    final double nowFraction = showNow ? ((minutes - hour * 60) / 60) : 0;

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xxs),
      child: Semantics(
        button: true,
        selected: selected,
        label: '${_hourLabel(hour)} ${selected ? 'Selected' : slot.label}',
        child: GestureDetector(
        onTap: onTap,
        onLongPressStart: (_) => onLongPressStart(),
        onLongPressMoveUpdate: (LongPressMoveUpdateDetails details) {
          onLongPressMove(details.globalPosition);
        },
        onLongPressEnd: (_) => onLongPressEnd(),
        child: Stack(
          children: <Widget>[
            DecoratedBox(
              decoration: BoxDecoration(
                color: _slotFill(context, slot.kind, selected: selected),
                borderRadius: BorderRadius.circular(AppSpacing.radiusXs),
                border: Border.all(
                  color: selected ? AppColors.orange : context.bandar.border,
                ),
              ),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xxs,
                  ),
                  child: Text(
                    selected ? 'Selected' : slot.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: selected
                          ? AppColors.textOnOrange
                          : slot.kind == AdminCalendarSlotKind.closed
                          ? context.bandar.muted
                          : context.bandar.ink,
                    ),
                  ),
                ),
              ),
            ),
            if (showNow)
              Positioned(
                left: 0,
                right: 0,
                top: (AppSpacing.slotRowHeight - AppSpacing.xs) * nowFraction,
                child: Container(
                  height: AppSpacing.indicator,
                  color: AppColors.orange,
                ),
              ),
          ],
        ),
        ),
      ),
    );
  }
}

Color _slotFill(
  BuildContext context,
  AdminCalendarSlotKind kind, {
  required bool selected,
}) {
  if (selected) return AppColors.orange;
  final BandArColors colors = context.bandar;
  return switch (kind) {
    AdminCalendarSlotKind.open => colors.elevated,
    AdminCalendarSlotKind.closed => colors.canvas,
    AdminCalendarSlotKind.blocked => colors.soft,
    AdminCalendarSlotKind.confirmed => colors.accentSoft,
    AdminCalendarSlotKind.pending => AppColors.warning.withValues(alpha: 0.22),
    AdminCalendarSlotKind.walkIn => AppColors.info.withValues(alpha: 0.22),
  };
}
