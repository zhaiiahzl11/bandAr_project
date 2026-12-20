import 'package:intl/intl.dart';

/// Time helpers for BandAr.
///
/// Firestore timestamps are UTC instants. Studio open hours are wall-clock
/// times in the studio timezone (default Asia/Manila, UTC+8, no DST).
/// Civil date pickers still use device-local labels. Booking instants should
/// use the studio formatters so session times stay in studio wall clock.
abstract final class DateTimeUtils {
  static const String defaultStudioTimeZone = 'Asia/Manila';
  static const Duration manilaOffset = Duration(hours: 8);

  static final DateFormat dateLabel = DateFormat('EEE, MMM d, y');
  static final DateFormat timeLabel = DateFormat('h:mm a');
  static final DateFormat dateTimeLabel = DateFormat('EEE, MMM d · h:mm a');

  static DateTime nowUtc() => DateTime.now().toUtc();

  static DateTime asUtc(DateTime value) => value.toUtc();

  static DateTime asLocal(DateTime value) => value.toLocal();

  /// Local DateTime whose calendar fields are the studio wall clock.
  /// DateFormat then prints those fields instead of the device timezone.
  static DateTime asStudioDisplay(DateTime value, {String? timeZone}) {
    final DateTime wall = studioWallClock(value, timeZone: timeZone);
    return DateTime(
      wall.year,
      wall.month,
      wall.day,
      wall.hour,
      wall.minute,
      wall.second,
    );
  }

  static Duration offsetFor(String? timeZone) {
    if (timeZone == 'UTC') return Duration.zero;
    return manilaOffset;
  }

  /// Wall-clock fields for [instant] in the studio timezone.
  /// Returned as a UTC DateTime so `.year/.hour` are studio-local, not device-local.
  static DateTime studioWallClock(DateTime instant, {String? timeZone}) {
    return instant.toUtc().add(offsetFor(timeZone));
  }

  /// Converts a studio-local civil time into a UTC instant.
  static DateTime studioLocalToUtc({
    required int year,
    required int month,
    required int day,
    required int hour,
    int minute = 0,
    String? timeZone,
  }) {
    return DateTime.utc(
      year,
      month,
      day,
      hour,
      minute,
    ).subtract(offsetFor(timeZone));
  }

  static DateTime combine(DateTime date, int hour, int minute) {
    return DateTime(date.year, date.month, date.day, hour, minute);
  }

  static DateTime combineStudioLocal({
    required DateTime date,
    required int hour,
    int minute = 0,
    String? timeZone,
  }) {
    return studioLocalToUtc(
      year: date.year,
      month: date.month,
      day: date.day,
      hour: hour,
      minute: minute,
      timeZone: timeZone,
    );
  }

  static String lockHourStamp(DateTime instant, {String? timeZone}) {
    final DateTime wall = studioWallClock(instant, timeZone: timeZone);
    String pad(int value) => value.toString().padLeft(2, '0');
    return '${wall.year}${pad(wall.month)}${pad(wall.day)}${pad(wall.hour)}';
  }

  /// Reconstructs the UTC start of a studio-local hour from a slot lock id.
  /// Lock ids end with `yyyyMMddHH` in the studio timezone.
  static DateTime? lockStampToUtc(String lockId, {String? timeZone}) {
    if (lockId.length < 10) return null;
    final String stamp = lockId.substring(lockId.length - 10);
    final int? year = int.tryParse(stamp.substring(0, 4));
    final int? month = int.tryParse(stamp.substring(4, 6));
    final int? day = int.tryParse(stamp.substring(6, 8));
    final int? hour = int.tryParse(stamp.substring(8, 10));
    if (year == null || month == null || day == null || hour == null) {
      return null;
    }
    if (month < 1 || month > 12 || day < 1 || day > 31 || hour > 23) {
      return null;
    }
    return studioLocalToUtc(
      year: year,
      month: month,
      day: day,
      hour: hour,
      timeZone: timeZone,
    );
  }

  static String formatDate(DateTime value) => dateLabel.format(asLocal(value));

  static String formatTime(DateTime value) => timeLabel.format(asLocal(value));

  static String formatDateTime(DateTime value) =>
      dateTimeLabel.format(asLocal(value));

  static String formatStudioDate(DateTime value, {String? timeZone}) =>
      dateLabel.format(asStudioDisplay(value, timeZone: timeZone));

  static String formatStudioTime(DateTime value, {String? timeZone}) =>
      timeLabel.format(asStudioDisplay(value, timeZone: timeZone));

  static String formatStudioDateTime(DateTime value, {String? timeZone}) =>
      dateTimeLabel.format(asStudioDisplay(value, timeZone: timeZone));

  static final NumberFormat moneyLabel = NumberFormat('#,##0.00');
  static final DateFormat groupDateLabel = DateFormat('MMM d');

  static String formatMoney(num amount) => '₱${moneyLabel.format(amount)}';

  /// Relative date header for grouped lists: Today, Tomorrow, Yesterday, or MMM d.
  static String formatGroupDate(
    DateTime value, {
    DateTime? now,
    String? timeZone,
  }) {
    final DateTime wall = asStudioDisplay(value, timeZone: timeZone);
    final DateTime todayWall = asStudioDisplay(
      now ?? DateTime.now(),
      timeZone: timeZone,
    );
    final DateTime day = DateTime(wall.year, wall.month, wall.day);
    final DateTime today = DateTime(
      todayWall.year,
      todayWall.month,
      todayWall.day,
    );
    if (day == today) return 'Today';
    if (day == today.add(const Duration(days: 1))) return 'Tomorrow';
    if (day == today.subtract(const Duration(days: 1))) return 'Yesterday';
    return groupDateLabel.format(day);
  }

  static String weekdayKey(DateTime date) {
    const List<String> keys = <String>[
      'mon',
      'tue',
      'wed',
      'thu',
      'fri',
      'sat',
      'sun',
    ];
    return keys[date.weekday - 1];
  }

  static int? parseHmToMinutes(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final List<String> parts = value.split(':');
    if (parts.length < 2) return null;
    final int? hour = int.tryParse(parts[0]);
    final int? minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) return null;
    return hour * 60 + minute;
  }
}
