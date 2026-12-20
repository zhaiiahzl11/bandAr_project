import 'package:bandar_project/core/utils/availability_utils.dart';
import 'package:bandar_project/core/utils/date_time_utils.dart';
import 'package:bandar_project/models/schedule_block_model.dart';
import 'package:bandar_project/models/studio_model.dart';
import 'package:flutter_test/flutter_test.dart';

DateTime _manila(int year, int month, int day, int hour) {
  return DateTimeUtils.studioLocalToUtc(
    year: year,
    month: month,
    day: day,
    hour: hour,
  );
}

void main() {
  group('AvailabilityUtils.isWithinOpenHours', () {
    final StudioModel studio = StudioModel(
      id: 's1',
      ownerId: 'o1',
      name: 'Studio',
      address: 'Addr',
      city: 'Manila',
      contactNumber: '09',
      houseRules: '',
      cancellationPolicy: '',
      status: 'approved',
      weeklyHours: <String, Map<String, String>>{
        'mon': <String, String>{'open': '09:00', 'close': '21:00'},
      },
    );

    test('accepts a slot fully inside open hours', () {
      final DateTime start = _manila(2026, 3, 9, 10); // Monday
      final DateTime end = _manila(2026, 3, 9, 12);
      expect(
        AvailabilityUtils.isWithinOpenHours(
          studio: studio,
          startAt: start,
          endAt: end,
        ),
        isTrue,
      );
    });

    test('rejects a slot that ends after close', () {
      final DateTime start = _manila(2026, 3, 9, 20);
      final DateTime end = _manila(2026, 3, 9, 22);
      expect(
        AvailabilityUtils.isWithinOpenHours(
          studio: studio,
          startAt: start,
          endAt: end,
        ),
        isFalse,
      );
    });

    test('rejects multi-day bookings', () {
      final DateTime start = _manila(2026, 3, 9, 20);
      final DateTime end = _manila(2026, 3, 10, 1);
      expect(
        AvailabilityUtils.isWithinOpenHours(
          studio: studio,
          startAt: start,
          endAt: end,
        ),
        isFalse,
      );
    });

    test('rejects a slot on a closed weekday', () {
      final StudioModel closedMonday = StudioModel(
        id: 's1',
        ownerId: 'o1',
        name: 'Studio',
        address: 'Addr',
        city: 'Manila',
        contactNumber: '09',
        houseRules: '',
        cancellationPolicy: '',
        status: 'approved',
        weeklyHours: <String, Map<String, String>>{
          'mon': <String, String>{
            'open': '09:00',
            'close': '21:00',
            'closed': 'true',
          },
        },
      );
      expect(
        AvailabilityUtils.isWithinOpenHours(
          studio: closedMonday,
          startAt: _manila(2026, 3, 9, 10),
          endAt: _manila(2026, 3, 9, 12),
        ),
        isFalse,
      );
    });

    test('falls back to default hours when weekday is unset', () {
      final DateTime start = _manila(2026, 3, 10, 10); // Tuesday
      final DateTime end = _manila(2026, 3, 10, 12);
      expect(
        AvailabilityUtils.isWithinOpenHours(
          studio: studio,
          startAt: start,
          endAt: end,
        ),
        isTrue,
      );
    });
  });

  group('AvailabilityUtils.overlapsAnyBlock', () {
    final List<ScheduleBlockModel> blocks = <ScheduleBlockModel>[
      ScheduleBlockModel(
        id: 'b1',
        studioId: 's1',
        roomId: 'r1',
        startAt: DateTime(2026, 3, 9, 13),
        endAt: DateTime(2026, 3, 9, 15),
        reason: 'Maintenance',
      ),
    ];

    test('detects overlapping blocked schedule', () {
      expect(
        AvailabilityUtils.overlapsAnyBlock(
          blocks: blocks,
          roomId: 'r1',
          startAt: DateTime(2026, 3, 9, 14),
          endAt: DateTime(2026, 3, 9, 16),
        ),
        isTrue,
      );
    });

    test('ignores blocks for other rooms', () {
      expect(
        AvailabilityUtils.overlapsAnyBlock(
          blocks: blocks,
          roomId: 'r2',
          startAt: DateTime(2026, 3, 9, 14),
          endAt: DateTime(2026, 3, 9, 16),
        ),
        isFalse,
      );
    });
  });

  group('AvailabilityUtils.overlapsAnyBookingWindow', () {
    test('detects partial overlap', () {
      expect(
        AvailabilityUtils.overlapsAnyBookingWindow(
          startAt: DateTime(2026, 3, 9, 10),
          endAt: DateTime(2026, 3, 9, 12),
          existingStart: DateTime(2026, 3, 9, 11),
          existingEnd: DateTime(2026, 3, 9, 13),
        ),
        isTrue,
      );
    });

    test('allows adjacent non-overlapping windows', () {
      expect(
        AvailabilityUtils.overlapsAnyBookingWindow(
          startAt: DateTime(2026, 3, 9, 10),
          endAt: DateTime(2026, 3, 9, 12),
          existingStart: DateTime(2026, 3, 9, 12),
          existingEnd: DateTime(2026, 3, 9, 14),
        ),
        isFalse,
      );
    });
  });

  group('DateTimeUtils.lockStampToUtc', () {
    test('rebuilds a Manila hour lock as a UTC instant', () {
      final DateTime? start = DateTimeUtils.lockStampToUtc('roomA_2026030910');
      expect(start, DateTime.utc(2026, 3, 9, 2));
    });
  });
}
