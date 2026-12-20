import 'package:bandar_project/core/constants/app_constants.dart';
import 'package:bandar_project/core/utils/admin_calendar.dart';
import 'package:bandar_project/models/booking_model.dart';
import 'package:bandar_project/models/schedule_block_model.dart';
import 'package:bandar_project/models/studio_model.dart';
import 'package:flutter_test/flutter_test.dart';

StudioModel _studio() {
  return const StudioModel(
    id: 's1',
    ownerId: 'o1',
    name: 'Novice',
    address: 'Street',
    city: 'Manila',
    contactNumber: '0917',
    houseRules: 'Rules',
    cancellationPolicy: 'Policy',
    status: StudioStatus.approved,
    weeklyHours: <String, Map<String, String>>{
      'mon': <String, String>{
        'open': '10:00',
        'close': '22:00',
        'closed': 'false',
      },
      'sun': <String, String>{
        'open': '10:00',
        'close': '22:00',
        'closed': 'true',
      },
    },
  );
}

BookingModel _booking({
  required String id,
  required String status,
  required DateTime startAt,
  String source = 'app',
  String musicianId = 'm1',
  String name = 'Yuki',
}) {
  return BookingModel(
    id: id,
    musicianId: musicianId,
    musicianName: name,
    studioId: 's1',
    studioName: 'Novice',
    studioCity: 'Manila',
    roomId: 'r1',
    roomName: 'A',
    startAt: startAt,
    endAt: startAt.add(const Duration(hours: 1)),
    hours: 1,
    hourlyRate: 200,
    roomCharge: 200,
    addonFees: 0,
    platformFee: 0,
    total: 200,
    status: status,
    source: source,
  );
}

void main() {
  test('week view starts on Monday and day view stays on the anchor', () {
    final DateTime sunday = DateTime(2026, 12, 20);
    expect(AdminCalendar.weekStart(sunday), DateTime(2026, 12, 14));
    expect(
      AdminCalendar.visibleDays(anchor: sunday, weekView: false),
      <DateTime>[sunday],
    );
    expect(
      AdminCalendar.visibleDays(anchor: sunday, weekView: true).length,
      7,
    );
  });

  test('slot kinds distinguish confirmed, walk-in, pending, blocked, and closed', () {
    final StudioModel studio = _studio();
    final DateTime monday = DateTime(2026, 12, 21);
    final DateTime tenAmUtc = DateTime.utc(2026, 12, 21, 2);

    expect(
      AdminCalendar.slot(
        studio: studio,
        roomId: 'r1',
        day: monday,
        hour: 10,
        bookings: <BookingModel>[
          _booking(
            id: 'c1',
            status: BookingStatus.confirmed,
            startAt: tenAmUtc,
          ),
        ],
        blocks: const <ScheduleBlockModel>[],
      ).kind,
      AdminCalendarSlotKind.confirmed,
    );
    expect(
      AdminCalendar.slot(
        studio: studio,
        roomId: 'r1',
        day: monday,
        hour: 10,
        bookings: <BookingModel>[
          _booking(
            id: 'w1',
            status: BookingStatus.confirmed,
            startAt: tenAmUtc,
            source: 'walkIn',
            musicianId: 'walk-in',
            name: 'Cash guest',
          ),
        ],
        blocks: const <ScheduleBlockModel>[],
      ).kind,
      AdminCalendarSlotKind.walkIn,
    );
    expect(
      AdminCalendar.slot(
        studio: studio,
        roomId: 'r1',
        day: monday,
        hour: 10,
        bookings: <BookingModel>[
          _booking(
            id: 'p1',
            status: BookingStatus.pendingVerification,
            startAt: tenAmUtc,
          ),
        ],
        blocks: const <ScheduleBlockModel>[],
      ).kind,
      AdminCalendarSlotKind.pending,
    );
    expect(
      AdminCalendar.slot(
        studio: studio,
        roomId: 'r1',
        day: monday,
        hour: 10,
        bookings: const <BookingModel>[],
        blocks: <ScheduleBlockModel>[
          ScheduleBlockModel(
            id: 'b1',
            studioId: 's1',
            roomId: 'r1',
            startAt: tenAmUtc,
            endAt: tenAmUtc.add(const Duration(hours: 1)),
            reason: 'Maintenance',
          ),
        ],
      ).label,
      'Maintenance',
    );
    expect(
      AdminCalendar.slot(
        studio: studio,
        roomId: 'r1',
        day: DateTime(2026, 12, 20),
        hour: 10,
        bookings: const <BookingModel>[],
        blocks: const <ScheduleBlockModel>[],
      ).kind,
      AdminCalendarSlotKind.closed,
    );
  });

  test('range conflict and multi-hour selection stay on open windows', () {
    final DateTime start = DateTime.utc(2026, 12, 21, 2);
    expect(
      AdminCalendar.rangeConflict(
        roomId: 'r1',
        startAt: start,
        endAt: start.add(const Duration(hours: 2)),
        bookings: <BookingModel>[
          _booking(
            id: 'c1',
            status: BookingStatus.confirmed,
            startAt: start,
          ),
        ],
        blocks: const <ScheduleBlockModel>[],
      ),
      contains('Yuki'),
    );
    expect(AdminCalendar.hoursBetween(15, 13), <int>[13, 14, 15]);
    expect(
      AdminCalendar.nowMinutes(
        day: DateTime(2026, 12, 20),
        timeZone: 'Asia/Manila',
        now: DateTime.utc(2026, 12, 20, 13, 15),
      ),
      21 * 60 + 15,
    );
  });
}
