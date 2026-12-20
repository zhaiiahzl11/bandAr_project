import '../../models/booking_model.dart';
import '../../models/studio_model.dart';
import '../../models/user_model.dart';
import '../constants/app_constants.dart';

/// Client-side preview of what a suspend or ban will affect.
abstract final class AccountImpact {
  static bool isOpenBooking(BookingModel booking) {
    return booking.occupiesSlot || booking.isUpcoming;
  }

  static String preview({
    required UserModel user,
    required List<BookingModel> bookings,
    required List<StudioModel> studios,
    required String action,
  }) {
    final String verb = action == 'ban' ? 'Ban' : 'Suspend';
    if (user.role == UserRoles.superAdmin) {
      return '$verb ${user.name}? This Super Admin will lose platform access immediately. Account history stays on record.';
    }

    if (user.role == UserRoles.admin) {
      final List<StudioModel> owned = studios
          .where((StudioModel studio) => studio.ownerId == user.uid)
          .toList();
      final Set<String> studioIds = owned
          .map((StudioModel studio) => studio.id)
          .toSet();
      final int openSessions = bookings
          .where(
            (BookingModel booking) =>
                studioIds.contains(booking.studioId) && isOpenBooking(booking),
          )
          .length;
      final String studioLabel = owned.isEmpty
          ? 'No studio is linked to this owner.'
          : owned.length == 1
          ? '${owned.first.name} stays on record.'
          : '${owned.length} studios stay on record.';
      return '$verb ${user.name}? Studio management access stops immediately. $studioLabel $openSessions upcoming or held session(s) remain. Booking history is kept.';
    }

    final int openSessions = bookings
        .where(
          (BookingModel booking) =>
              booking.musicianId == user.uid && isOpenBooking(booking),
        )
        .length;
    return '$verb ${user.name}? Sign-in stops immediately. $openSessions upcoming or held session(s) stay on record with the studio.';
  }
}
