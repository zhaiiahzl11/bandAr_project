import '../../models/booking_model.dart';
import '../../models/schedule_block_model.dart';
import '../constants/app_constants.dart';
import 'availability_utils.dart';
import 'date_time_utils.dart';
import 'studio_analytics.dart';

class AdminBookingDateGroup {
  const AdminBookingDateGroup({required this.label, required this.bookings});

  final String label;
  final List<BookingModel> bookings;
}

/// Presentation helpers for the owner Bookings list.
abstract final class AdminBookingList {
  static bool matchesFilter(BookingModel booking, String filter) {
    switch (filter) {
      case 'pending':
        return booking.status == BookingStatus.requested ||
            booking.status == BookingStatus.awaitingPayment ||
            booking.status == BookingStatus.pendingVerification ||
            booking.status == BookingStatus.paymentRejected;
      case 'confirmed':
        return StudioAnalytics.isConfirmed(booking);
      case 'cancelled':
        return StudioAnalytics.isCancelled(booking);
      default:
        return true;
    }
  }

  static List<BookingModel> filtered(
    List<BookingModel> bookings,
    String filter,
  ) {
    final List<BookingModel> matched = bookings
        .where((BookingModel booking) => matchesFilter(booking, filter))
        .toList();
    matched.sort((BookingModel a, BookingModel b) {
      if (filter == 'cancelled') {
        return b.startAt.compareTo(a.startAt);
      }
      return a.startAt.compareTo(b.startAt);
    });
    return matched;
  }

  static List<AdminBookingDateGroup> grouped(
    List<BookingModel> bookings, {
    String? timeZone,
    DateTime? now,
  }) {
    final List<AdminBookingDateGroup> groups = <AdminBookingDateGroup>[];
    for (final BookingModel booking in bookings) {
      final String label = DateTimeUtils.formatGroupDate(
        booking.startAt,
        now: now,
        timeZone: timeZone,
      );
      if (groups.isEmpty || groups.last.label != label) {
        groups.add(
          AdminBookingDateGroup(
            label: label,
            bookings: <BookingModel>[booking],
          ),
        );
      } else {
        groups.last.bookings.add(booking);
      }
    }
    return groups;
  }

  static List<BookingModel> needsClose(
    List<BookingModel> bookings, {
    DateTime? now,
  }) {
    final DateTime instant = now ?? DateTimeUtils.nowUtc();
    return bookings
        .where(
          (BookingModel booking) =>
              booking.status == BookingStatus.confirmed &&
              booking.endAt.isBefore(instant),
        )
        .toList()
      ..sort(
        (BookingModel a, BookingModel b) => a.endAt.compareTo(b.endAt),
      );
  }

  static bool occupiesSlot(BookingModel booking) {
    return booking.status == BookingStatus.requested ||
        booking.status == BookingStatus.awaitingPayment ||
        booking.status == BookingStatus.pendingVerification ||
        booking.status == BookingStatus.confirmed;
  }

  static String? walkInConflict({
    required String roomId,
    required DateTime startAt,
    required int hours,
    required List<BookingModel> bookings,
    required List<ScheduleBlockModel> blocks,
  }) {
    final DateTime startUtc = startAt.toUtc();
    final DateTime endUtc = startUtc.add(Duration(hours: hours));
    if (AvailabilityUtils.overlapsAnyBlock(
      blocks: blocks,
      roomId: roomId,
      startAt: startUtc,
      endAt: endUtc,
    )) {
      return 'That room is blocked for the selected time.';
    }
    for (final BookingModel booking in bookings) {
      if (booking.roomId != roomId || !occupiesSlot(booking)) continue;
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
}
