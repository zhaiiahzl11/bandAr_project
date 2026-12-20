import 'package:bandar_project/core/constants/app_constants.dart';
import 'package:bandar_project/core/utils/admin_booking_list.dart';
import 'package:bandar_project/models/booking_model.dart';
import 'package:bandar_project/models/schedule_block_model.dart';
import 'package:flutter_test/flutter_test.dart';

BookingModel _booking({
  required String id,
  required String status,
  required DateTime startAt,
  String roomId = 'r1',
  String name = 'Alex',
}) {
  return BookingModel(
    id: id,
    musicianId: 'm1',
    musicianName: name,
    studioId: 's1',
    studioName: 'Studio',
    studioCity: 'Manila',
    roomId: roomId,
    roomName: 'Room A',
    startAt: startAt,
    endAt: startAt.add(const Duration(hours: 1)),
    hours: 1,
    hourlyRate: 500,
    roomCharge: 500,
    addonFees: 0,
    platformFee: 0,
    total: 500,
    status: status,
  );
}

void main() {
  test('pending filter includes unpaid holds and payment review', () {
    expect(
      AdminBookingList.matchesFilter(
        _booking(
          id: '1',
          status: BookingStatus.awaitingPayment,
          startAt: DateTime.utc(2026, 12, 21, 2),
        ),
        'pending',
      ),
      isTrue,
    );
    expect(
      AdminBookingList.matchesFilter(
        _booking(
          id: '2',
          status: BookingStatus.confirmed,
          startAt: DateTime.utc(2026, 12, 21, 2),
        ),
        'pending',
      ),
      isFalse,
    );
  });

  test('groups bookings under Today and later date headers', () {
    final DateTime now = DateTime.utc(2026, 12, 20, 11);
    final List<AdminBookingDateGroup> groups = AdminBookingList.grouped(
      <BookingModel>[
        _booking(
          id: '1',
          status: BookingStatus.confirmed,
          startAt: DateTime.utc(2026, 12, 20, 2),
        ),
        _booking(
          id: '2',
          status: BookingStatus.confirmed,
          startAt: DateTime.utc(2026, 12, 21, 2),
        ),
      ],
      now: now,
    );
    expect(groups.map((AdminBookingDateGroup group) => group.label), <String>[
      'Today',
      'Tomorrow',
    ]);
  });

  test('needsClose only returns ended confirmed sessions', () {
    final DateTime now = DateTime.utc(2026, 12, 20, 12);
    final List<BookingModel> closed = AdminBookingList.needsClose(
      <BookingModel>[
        _booking(
          id: 'past',
          status: BookingStatus.confirmed,
          startAt: DateTime.utc(2026, 12, 20, 8),
        ),
        _booking(
          id: 'live',
          status: BookingStatus.confirmed,
          startAt: DateTime.utc(2026, 12, 20, 12),
        ),
      ],
      now: now,
    );
    expect(closed.map((BookingModel booking) => booking.id), <String>['past']);
  });

  test('walk-in conflict detects overlapping bookings and blocks', () {
    final DateTime start = DateTime.utc(2026, 12, 21, 2);
    expect(
      AdminBookingList.walkInConflict(
        roomId: 'r1',
        startAt: start,
        hours: 1,
        bookings: <BookingModel>[
          _booking(
            id: '1',
            status: BookingStatus.confirmed,
            startAt: start,
            name: 'Yuki',
          ),
        ],
        blocks: const <ScheduleBlockModel>[],
      ),
      contains('Yuki'),
    );
    expect(
      AdminBookingList.walkInConflict(
        roomId: 'r1',
        startAt: start,
        hours: 1,
        bookings: const <BookingModel>[],
        blocks: <ScheduleBlockModel>[
          ScheduleBlockModel(
            id: 'b1',
            studioId: 's1',
            roomId: 'r1',
            startAt: start,
            endAt: start.add(const Duration(hours: 1)),
          ),
        ],
      ),
      contains('blocked'),
    );
  });
}
