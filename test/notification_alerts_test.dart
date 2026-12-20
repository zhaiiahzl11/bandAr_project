import 'package:bandar_project/core/constants/firestore_collections.dart';
import 'package:bandar_project/core/utils/notification_alerts.dart';
import 'package:bandar_project/models/notification_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('alert groups and icons follow the notice type', () {
    expect(
      NotificationAlertGroup.groupFor(NotificationType.paymentSubmitted),
      NotificationAlertGroup.payments,
    );
    expect(
      NotificationAlertGroup.groupFor(NotificationType.ownerSessionReminder),
      NotificationAlertGroup.reminders,
    );
    expect(
      NotificationAlertGroup.iconFor(NotificationType.bookingCancelled),
      isNot(NotificationAlertGroup.iconFor(NotificationType.paymentApproved)),
    );
  });

  test('inbox notices group under day headers', () {
    final DateTime now = DateTime.utc(2026, 12, 20, 13);
    final List<NotificationDayGroup> groups = groupNotificationsByDay(
      <NotificationModel>[
        NotificationModel(
          id: 'a',
          musicianId: 'm',
          ownerId: 'o',
          bookingId: 'b1',
          type: NotificationType.bookingRequested,
          title: 'New request',
          message: 'Yuki asked for a slot.',
          read: false,
          createdAt: DateTime.utc(2026, 12, 20, 10),
        ),
        NotificationModel(
          id: 'b',
          musicianId: 'm',
          ownerId: 'o',
          bookingId: 'b2',
          type: NotificationType.paymentSubmitted,
          title: 'Payment proof',
          message: 'Yuki sent payment.',
          read: true,
          createdAt: DateTime.utc(2026, 12, 19, 1),
        ),
      ],
      now: now,
    );

    expect(groups, hasLength(2));
    expect(groups.first.label, 'Today');
    expect(groups.last.label, 'Yesterday');
    expect(groups.first.items.single.id, 'a');
  });
}
