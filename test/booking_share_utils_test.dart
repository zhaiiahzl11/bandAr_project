import 'package:bandar_project/core/utils/booking_share_utils.dart';
import 'package:bandar_project/models/booking_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('calendar uri uses utc stamps and studio details', () {
    final DateTime start = DateTime.utc(2026, 12, 21, 2);
    final BookingModel booking = BookingModel(
      id: 'b1',
      musicianId: 'm1',
      musicianName: 'Musician',
      studioId: 's1',
      studioName: 'Novice',
      studioCity: 'Manila',
      roomId: 'r1',
      roomName: 'Room A',
      startAt: start,
      endAt: start.add(const Duration(hours: 2)),
      hours: 2,
      hourlyRate: 200,
      roomCharge: 400,
      addonFees: 0,
      platformFee: 0,
      total: 400,
      status: 'confirmed',
    );

    final Uri uri = BookingShareUtils.calendarUri(booking);
    expect(uri.host, 'calendar.google.com');
    expect(uri.queryParameters['action'], 'TEMPLATE');
    expect(uri.queryParameters['text'], 'Novice · Room A');
    expect(uri.queryParameters['dates'], '20261221T020000Z/20261221T040000Z');
    expect(BookingShareUtils.shareText(booking), contains('Novice'));
    expect(BookingShareUtils.shareText(booking), contains('Confirmed'));
  });
}
