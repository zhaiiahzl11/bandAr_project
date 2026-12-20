import '../../models/room_model.dart';
import '../../models/studio_model.dart';
import 'date_time_utils.dart';

/// Room charge for a session. Missing peak/block fields keep hourly pricing.
abstract final class PricingUtils {
  static double roomCharge({
    required StudioModel studio,
    required RoomModel room,
    required DateTime startAt,
    required int hours,
  }) {
    if (hours < 1) return 0;
    if (room.blockHours > 0 && room.blockRate > 0 && hours == room.blockHours) {
      return room.blockRate;
    }

    double total = 0;
    for (int i = 0; i < hours; i++) {
      final DateTime slot = startAt.toUtc().add(Duration(hours: i));
      final DateTime wall = DateTimeUtils.studioWallClock(
        slot,
        timeZone: studio.timezone,
      );
      total += room.hourlyRate * studio.multiplierForHour(wall.hour);
    }
    return total;
  }
}
