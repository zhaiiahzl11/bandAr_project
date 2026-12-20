import 'package:bandar_project/core/constants/app_constants.dart';
import 'package:bandar_project/core/utils/refund_utils.dart';
import 'package:bandar_project/models/booking_model.dart';
import 'package:bandar_project/models/studio_model.dart';
import 'package:flutter_test/flutter_test.dart';

BookingModel _booking({
  required DateTime startAt,
  String status = 'confirmed',
}) {
  return BookingModel(
    id: 'b1',
    musicianId: 'm1',
    musicianName: 'Musician',
    studioId: 's1',
    studioName: 'Studio',
    studioCity: 'Manila',
    roomId: 'r1',
    roomName: 'Room A',
    ownerId: 'o1',
    startAt: startAt,
    endAt: startAt.add(const Duration(hours: 2)),
    hours: 2,
    hourlyRate: 200,
    roomCharge: 400,
    addonFees: 0,
    platformFee: 0,
    total: 400,
    status: status,
  );
}

StudioModel _studio({int notice = 24, double percent = 50}) {
  return StudioModel(
    id: 's1',
    ownerId: 'o1',
    name: 'Studio',
    address: 'Addr',
    city: 'Manila',
    contactNumber: '09',
    houseRules: '',
    cancellationPolicy: '',
    status: 'approved',
    cancellationHoursNotice: notice,
    refundPercent: percent,
  );
}

void main() {
  final DateTime now = DateTime.utc(2026, 12, 20, 4);

  test('confirmed cancel inside notice window refunds nothing', () {
    final double refund = RefundUtils.musicianCancelRefund(
      booking: _booking(startAt: now.add(const Duration(hours: 12))),
      studio: _studio(),
      now: now,
    );
    expect(refund, 0);
  });

  test('confirmed cancel outside notice window uses studio percent', () {
    final double refund = RefundUtils.musicianCancelRefund(
      booking: _booking(startAt: now.add(const Duration(hours: 48))),
      studio: _studio(),
      now: now,
    );
    expect(refund, 200);
  });

  test('unpaid cancel never refunds', () {
    final double refund = RefundUtils.musicianCancelRefund(
      booking: _booking(
        startAt: now.add(const Duration(hours: 48)),
        status: BookingStatus.awaitingPayment,
      ),
      studio: _studio(),
      now: now,
    );
    expect(refund, 0);
  });
}
