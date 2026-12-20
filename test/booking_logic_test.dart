import 'package:bandar_project/core/constants/app_constants.dart';
import 'package:bandar_project/models/booking_model.dart';
import 'package:flutter_test/flutter_test.dart';

BookingModel _booking({
  required String status,
  DateTime? startAt,
  DateTime? endAt,
  DateTime? holdExpiresAt,
  int splitCount = 1,
  double total = 1050,
}) {
  final DateTime start =
      startAt ?? DateTime.now().toUtc().add(const Duration(days: 1));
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
    endAt: endAt ?? start.add(const Duration(hours: 2)),
    hours: 2,
    hourlyRate: 500,
    roomCharge: 1000,
    addonFees: 0,
    platformFee: 50,
    total: total,
    status: status,
    holdExpiresAt: holdExpiresAt,
    splitCount: splitCount,
  );
}

void main() {
  group('Booking engine constants', () {
    test('sessions stay whole hours between 1 and 12', () {
      expect(BookingEngineConstants.minHours, 1);
      expect(BookingEngineConstants.maxHours, 12);
    });

    test('instant holds last 15 minutes and requests last 24 hours', () {
      expect(BookingEngineConstants.holdTtl, const Duration(minutes: 15));
      expect(BookingEngineConstants.requestTtl, const Duration(hours: 24));
    });
  });

  group('Booking lifecycle helpers', () {
    test('unpaid and requested holds can be cancelled and wait for proof', () {
      final BookingModel awaiting = _booking(
        status: BookingStatus.awaitingPayment,
        holdExpiresAt: DateTime.now().toUtc().add(const Duration(minutes: 10)),
      );
      final BookingModel rejected = _booking(
        status: BookingStatus.paymentRejected,
      );
      final BookingModel requested = _booking(
        status: BookingStatus.requested,
        holdExpiresAt: DateTime.now().toUtc().add(const Duration(hours: 12)),
      );

      expect(awaiting.canCancel, isTrue);
      expect(awaiting.awaitsPaymentProof, isTrue);
      expect(rejected.canCancel, isTrue);
      expect(rejected.awaitsPaymentProof, isTrue);
      expect(requested.canCancel, isTrue);
      expect(requested.awaitsPaymentProof, isFalse);
    });

    test('future confirmed sessions can be cancelled and still occupy', () {
      final BookingModel booking = _booking(status: BookingStatus.confirmed);
      expect(booking.canCancel, isTrue);
      expect(booking.canManage, isTrue);
      expect(booking.isUpcoming, isTrue);
      expect(booking.occupiesSlot, isTrue);
      expect(booking.canRebook, isFalse);
    });

    test('started confirmed sessions cannot be cancelled by the musician', () {
      final DateTime start = DateTime.now().toUtc().subtract(
        const Duration(minutes: 5),
      );
      final BookingModel booking = _booking(
        status: BookingStatus.confirmed,
        startAt: start,
        endAt: start.add(const Duration(hours: 2)),
      );
      expect(booking.canCancel, isFalse);
      expect(booking.canMarkNoShow, isTrue);
    });

    test('terminal statuses are rebookable and do not occupy the slot', () {
      for (final String status in <String>[
        BookingStatus.completed,
        BookingStatus.cancelled,
        BookingStatus.declined,
        BookingStatus.expired,
        BookingStatus.noShow,
      ]) {
        final BookingModel booking = _booking(status: status);
        expect(booking.canRebook, isTrue, reason: status);
        expect(booking.occupiesSlot, isFalse, reason: status);
        expect(booking.canCancel, isFalse, reason: status);
        expect(booking.isPast, isTrue, reason: status);
      }
    });

    test('pending verification occupies the slot and blocks payment retry', () {
      final BookingModel booking = _booking(
        status: BookingStatus.pendingVerification,
      );
      expect(booking.occupiesSlot, isTrue);
      expect(booking.isPendingSlot, isTrue);
      expect(booking.awaitsPaymentProof, isFalse);
      expect(booking.canCancel, isFalse);
    });

    test('completed past sessions can be reviewed', () {
      final DateTime start = DateTime.now().toUtc().subtract(
        const Duration(hours: 4),
      );
      final BookingModel booking = _booking(
        status: BookingStatus.completed,
        startAt: start,
        endAt: start.add(const Duration(hours: 2)),
      );
      expect(booking.canReview, isTrue);
    });

    test('split share divides the total across bandmates', () {
      expect(_booking(status: BookingStatus.confirmed).splitShare, 1050);
      expect(
        _booking(status: BookingStatus.confirmed, splitCount: 3).splitShare,
        350,
      );
    });
  });
}
