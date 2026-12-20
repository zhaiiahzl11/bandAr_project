import '../../models/booking_model.dart';
import '../../models/schedule_block_model.dart';
import '../../models/studio_model.dart';
import '../constants/app_constants.dart';
import 'availability_utils.dart';
import 'date_time_utils.dart';

enum AdminCalendarSlotKind {
  open,
  closed,
  blocked,
  confirmed,
  pending,
  walkIn,
}

class AdminCalendarSlot {
  const AdminCalendarSlot({
    required this.kind,
    required this.label,
    this.booking,
    this.block,
  });

  final AdminCalendarSlotKind kind;
  final String label;
  final BookingModel? booking;
  final ScheduleBlockModel? block;

  bool get isOpen => kind == AdminCalendarSlotKind.open;
}

/// Presentation helpers for the owner Calendar grid.
abstract final class AdminCalendar {
  static DateTime civilDay(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  static DateTime studioToday({String? timeZone, DateTime? now}) {
    final DateTime wall = DateTimeUtils.studioWallClock(
      now ?? DateTimeUtils.nowUtc(),
      timeZone: timeZone,
    );
    return DateTime(wall.year, wall.month, wall.day);
  }

  static DateTime weekStart(DateTime day) {
    final DateTime civil = civilDay(day);
    return civil.subtract(Duration(days: civil.weekday - 1));
  }

  static List<DateTime> visibleDays({
    required DateTime anchor,
    required bool weekView,
  }) {
    if (!weekView) return <DateTime>[civilDay(anchor)];
    final DateTime start = weekStart(anchor);
    return List<DateTime>.generate(
      7,
      (int index) => start.add(Duration(days: index)),
    );
  }

  static (int, int) hourRange({
    required StudioModel studio,
    required List<DateTime> days,
  }) {
    int open = 23;
    int close = 0;
    for (final DateTime day in days) {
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

  static bool isWalkIn(BookingModel booking) {
    return booking.source == 'walkIn' || booking.musicianId == 'walk-in';
  }

  static AdminCalendarSlot slot({
    required StudioModel studio,
    required String roomId,
    required DateTime day,
    required int hour,
    required List<BookingModel> bookings,
    required List<ScheduleBlockModel> blocks,
  }) {
    final Map<String, String>? hours =
        studio.weeklyHours[DateTimeUtils.weekdayKey(day)];
    if (hours != null && hours['closed'] == 'true') {
      return const AdminCalendarSlot(
        kind: AdminCalendarSlotKind.closed,
        label: 'Closed',
      );
    }
    if (hours != null) {
      final int? open = DateTimeUtils.parseHmToMinutes(hours['open']);
      final int? close = DateTimeUtils.parseHmToMinutes(hours['close']);
      if (open != null && close != null) {
        final int slotStart = hour * 60;
        if (slotStart < open || slotStart >= close) {
          return const AdminCalendarSlot(
            kind: AdminCalendarSlotKind.closed,
            label: 'Closed',
          );
        }
      }
    }

    final DateTime startAt = DateTimeUtils.combineStudioLocal(
      date: day,
      hour: hour,
      timeZone: studio.timezone,
    );
    final DateTime endAt = startAt.add(const Duration(hours: 1));

    for (final ScheduleBlockModel block in blocks) {
      if (block.roomId == roomId && block.overlaps(startAt, endAt)) {
        return AdminCalendarSlot(
          kind: AdminCalendarSlotKind.blocked,
          label: block.reason.trim().isEmpty ? 'Blocked' : block.reason.trim(),
          block: block,
        );
      }
    }

    for (final BookingModel booking in bookings) {
      if (booking.roomId != roomId || !booking.occupiesSlot) continue;
      if (booking.startAt.isBefore(endAt) && booking.endAt.isAfter(startAt)) {
        if (isWalkIn(booking) && booking.status == BookingStatus.confirmed) {
          return AdminCalendarSlot(
            kind: AdminCalendarSlotKind.walkIn,
            label: booking.musicianName,
            booking: booking,
          );
        }
        if (booking.status == BookingStatus.confirmed) {
          return AdminCalendarSlot(
            kind: AdminCalendarSlotKind.confirmed,
            label: booking.musicianName,
            booking: booking,
          );
        }
        return AdminCalendarSlot(
          kind: AdminCalendarSlotKind.pending,
          label: 'Held',
          booking: booking,
        );
      }
    }

    return const AdminCalendarSlot(
      kind: AdminCalendarSlotKind.open,
      label: 'Open',
    );
  }

  static String? rangeConflict({
    required String roomId,
    required DateTime startAt,
    required DateTime endAt,
    required List<BookingModel> bookings,
    required List<ScheduleBlockModel> blocks,
  }) {
    final DateTime startUtc = startAt.toUtc();
    final DateTime endUtc = endAt.toUtc();
    if (!endUtc.isAfter(startUtc)) {
      return 'End time must be after the start time.';
    }
    if (AvailabilityUtils.overlapsAnyBlock(
      blocks: blocks,
      roomId: roomId,
      startAt: startUtc,
      endAt: endUtc,
    )) {
      return 'That room is already blocked for the selected time.';
    }
    for (final BookingModel booking in bookings) {
      if (booking.roomId != roomId || !booking.occupiesSlot) continue;
      if (AvailabilityUtils.overlapsAnyBookingWindow(
        startAt: startUtc,
        endAt: endUtc,
        existingStart: booking.startAt,
        existingEnd: booking.endAt,
      )) {
        return 'That time overlaps ${booking.musicianName} · ${booking.roomName}.';
      }
    }
    return null;
  }

  static bool hourEnded({
    required DateTime day,
    required int hour,
    String? timeZone,
    DateTime? now,
  }) {
    final DateTime endAt = DateTimeUtils.combineStudioLocal(
      date: day,
      hour: hour,
      timeZone: timeZone,
    ).add(const Duration(hours: 1));
    return !endAt.isAfter(now ?? DateTimeUtils.nowUtc());
  }

  /// Minutes from midnight in the studio timezone, or null if [now] is outside.
  static int? nowMinutes({
    required DateTime day,
    String? timeZone,
    DateTime? now,
  }) {
    final DateTime wall = DateTimeUtils.studioWallClock(
      now ?? DateTimeUtils.nowUtc(),
      timeZone: timeZone,
    );
    if (wall.year != day.year ||
        wall.month != day.month ||
        wall.day != day.day) {
      return null;
    }
    return wall.hour * 60 + wall.minute;
  }

  static List<int> hoursBetween(int startHour, int endHour) {
    final int from = startHour < endHour ? startHour : endHour;
    final int to = startHour < endHour ? endHour : startHour;
    return <int>[for (int hour = from; hour <= to; hour++) hour];
  }
}
