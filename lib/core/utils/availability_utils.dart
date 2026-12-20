import '../../models/schedule_block_model.dart';
import '../../models/studio_model.dart';
import 'date_time_utils.dart';

abstract final class AvailabilityUtils {
  static bool isWithinOpenHours({
    required StudioModel studio,
    required DateTime startAt,
    required DateTime endAt,
  }) {
    if (!startAt.isBefore(endAt)) return false;

    final DateTime startWall = DateTimeUtils.studioWallClock(
      startAt,
      timeZone: studio.timezone,
    );
    final DateTime endWall = DateTimeUtils.studioWallClock(
      endAt,
      timeZone: studio.timezone,
    );
    final bool endsAtMidnight = endWall.hour == 0 && endWall.minute == 0;
    if (DateTimeUtils.weekdayKey(startWall) !=
            DateTimeUtils.weekdayKey(endWall) &&
        !endsAtMidnight) {
      return false;
    }

    Map<String, String>? hours =
        studio.weeklyHours[DateTimeUtils.weekdayKey(startWall)];
    if (hours?['closed'] == 'true') return false;
    int? openMinutes = DateTimeUtils.parseHmToMinutes(hours?['open']);
    int? closeMinutes = DateTimeUtils.parseHmToMinutes(hours?['close']);
    if (openMinutes == null ||
        closeMinutes == null ||
        closeMinutes <= openMinutes) {
      openMinutes = 10 * 60;
      closeMinutes = 22 * 60;
    }

    final int startMinutes = startWall.hour * 60 + startWall.minute;
    int endMinutes = endWall.hour * 60 + endWall.minute;
    if (endMinutes == 0 && endAt.isAfter(startAt)) {
      endMinutes = 24 * 60;
    }
    return startMinutes >= openMinutes && endMinutes <= closeMinutes;
  }

  static bool isWholeStudioHour(StudioModel studio, DateTime startAt) {
    final DateTime wall = DateTimeUtils.studioWallClock(
      startAt,
      timeZone: studio.timezone,
    );
    return wall.minute == 0 && wall.second == 0;
  }

  static bool overlapsAnyBlock({
    required List<ScheduleBlockModel> blocks,
    required String roomId,
    required DateTime startAt,
    required DateTime endAt,
  }) {
    for (final ScheduleBlockModel block in blocks) {
      if (block.roomId != roomId) continue;
      if (block.overlaps(startAt, endAt)) return true;
    }
    return false;
  }

  static bool overlapsAnyBookingWindow({
    required DateTime startAt,
    required DateTime endAt,
    required DateTime existingStart,
    required DateTime existingEnd,
  }) {
    return existingStart.isBefore(endAt) && existingEnd.isAfter(startAt);
  }
}
