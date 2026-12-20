import 'package:bandar_project/core/utils/date_time_utils.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('studio formatter prints Manila wall clock for a UTC instant', () {
    final DateTime instant = DateTime.utc(2026, 12, 12, 2); // 10:00 AM Manila
    expect(DateTimeUtils.formatStudioTime(instant), '10:00 AM');
    expect(DateTimeUtils.formatStudioDateTime(instant), contains('10:00 AM'));
  });

  test('UTC studio timezone keeps the UTC hour', () {
    final DateTime instant = DateTime.utc(2026, 12, 12, 2);
    expect(DateTimeUtils.formatStudioTime(instant, timeZone: 'UTC'), '2:00 AM');
  });

  test('money uses thousands separators and two decimals', () {
    expect(DateTimeUtils.formatMoney(2200), '₱2,200.00');
    expect(DateTimeUtils.formatMoney(200), '₱200.00');
  });

  test('group dates use Today, Tomorrow, and month-day labels', () {
    final DateTime now = DateTime.utc(2026, 12, 20, 11); // 19:00 Manila
    expect(
      DateTimeUtils.formatGroupDate(DateTime.utc(2026, 12, 20, 2), now: now),
      'Today',
    );
    expect(
      DateTimeUtils.formatGroupDate(DateTime.utc(2026, 12, 21, 2), now: now),
      'Tomorrow',
    );
    expect(
      DateTimeUtils.formatGroupDate(DateTime.utc(2026, 12, 12, 2), now: now),
      'Dec 12',
    );
  });
}
