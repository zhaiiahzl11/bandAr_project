import 'package:bandar_project/core/constants/app_constants.dart';
import 'package:bandar_project/models/booking_model.dart';
import 'package:flutter_test/flutter_test.dart';

BookingModel _booking({required String status, DateTime? holdExpiresAt}) {
  final DateTime start = DateTime.now().add(const Duration(days: 1));
  return BookingModel(
    id: 'b1',
    musicianId: 'm1',
    musicianName: 'Musician',
    studioId: 's1',
    studioName: 'Studio',
    studioCity: 'Manila',
    roomId: 'r1',
    roomName: 'Room A',
    startAt: start,
    endAt: start.add(const Duration(hours: 2)),
    hours: 2,
    hourlyRate: 500,
    roomCharge: 1000,
    addonFees: 0,
    platformFee: 50,
    total: 1050,
    status: status,
    holdExpiresAt: holdExpiresAt,
  );
}

void main() {
  group('BookingModel hold occupation', () {
    test('active unpaid hold occupies the slot', () {
      final BookingModel booking = _booking(
        status: BookingStatus.awaitingPayment,
        holdExpiresAt: DateTime.now().add(const Duration(minutes: 10)),
      );
      expect(booking.isHoldExpired, isFalse);
      expect(booking.occupiesSlot, isTrue);
    });

    test('expired unpaid hold does not occupy the slot', () {
      final BookingModel booking = _booking(
        status: BookingStatus.awaitingPayment,
        holdExpiresAt: DateTime.now().subtract(const Duration(minutes: 1)),
      );
      expect(booking.isHoldExpired, isTrue);
      expect(booking.occupiesSlot, isFalse);
    });

    test('confirmed booking occupies the slot', () {
      final BookingModel booking = _booking(
        status: BookingStatus.confirmed,
        holdExpiresAt: DateTime.now().add(const Duration(hours: 30)),
      );
      expect(booking.occupiesSlot, isTrue);
    });

    test('payment pending verification still occupies the slot', () {
      final BookingModel booking = _booking(
        status: BookingStatus.pendingVerification,
        holdExpiresAt: DateTime.now().subtract(const Duration(minutes: 1)),
      );
      expect(booking.occupiesSlot, isTrue);
    });

    test('rejected payment releases the slot', () {
      final BookingModel booking = _booking(
        status: BookingStatus.paymentRejected,
      );
      expect(booking.occupiesSlot, isFalse);
      expect(booking.awaitsPaymentProof, isTrue);
    });

    test('pending verification is pending, not booked', () {
      final BookingModel booking = _booking(
        status: BookingStatus.pendingVerification,
      );
      expect(booking.isPendingSlot, isTrue);
      expect(booking.isBookedSlot, isFalse);
    });

    test('active request-to-book hold occupies the slot', () {
      final BookingModel booking = _booking(
        status: BookingStatus.requested,
        holdExpiresAt: DateTime.now().add(const Duration(hours: 12)),
      );
      expect(booking.isHoldExpired, isFalse);
      expect(booking.occupiesSlot, isTrue);
      expect(booking.canCancel, isTrue);
    });

    test('expired request-to-book hold does not occupy the slot', () {
      final BookingModel booking = _booking(
        status: BookingStatus.requested,
        holdExpiresAt: DateTime.now().subtract(const Duration(minutes: 1)),
      );
      expect(booking.isHoldExpired, isTrue);
      expect(booking.occupiesSlot, isFalse);
    });

    test('started confirmed sessions can be marked no-show', () {
      final DateTime start = DateTime.now().subtract(
        const Duration(minutes: 5),
      );
      final BookingModel booking = BookingModel(
        id: 'b1',
        musicianId: 'm1',
        musicianName: 'Musician',
        studioId: 's1',
        studioName: 'Studio',
        studioCity: 'Manila',
        roomId: 'r1',
        roomName: 'Room A',
        startAt: start,
        endAt: start.add(const Duration(hours: 2)),
        hours: 2,
        hourlyRate: 500,
        roomCharge: 1000,
        addonFees: 0,
        platformFee: 50,
        total: 1050,
        status: BookingStatus.confirmed,
      );
      expect(booking.canMarkNoShow, isTrue);
      expect(booking.occupiesSlot, isTrue);
    });

    test('no-show bookings are past and rebookable', () {
      final BookingModel booking = _booking(status: BookingStatus.noShow);
      expect(booking.isPast, isTrue);
      expect(booking.canRebook, isTrue);
      expect(booking.occupiesSlot, isFalse);
      expect(booking.canMarkNoShow, isFalse);
    });
  });
}
