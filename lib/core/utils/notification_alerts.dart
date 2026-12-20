import 'package:flutter/material.dart';

import '../constants/firestore_collections.dart';
import '../../models/notification_model.dart';
import 'date_time_utils.dart';

/// Local alert groups. These stay on the device and do not change Firestore.
abstract final class NotificationAlertGroup {
  static const String requests = 'requests';
  static const String payments = 'payments';
  static const String cancellations = 'cancellations';
  static const String reminders = 'reminders';
  static const String reviews = 'reviews';

  static const List<String> ownerGroups = <String>[
    requests,
    payments,
    cancellations,
    reminders,
  ];

  static const List<String> musicianGroups = <String>[
    requests,
    payments,
    cancellations,
    reminders,
    reviews,
  ];

  static String groupFor(String type) {
    switch (type) {
      case NotificationType.bookingRequested:
      case NotificationType.bookingCreated:
      case NotificationType.bookingAccepted:
      case NotificationType.bookingRejected:
      case NotificationType.requestAccepted:
      case NotificationType.requestDeclined:
        return requests;
      case NotificationType.paymentApproved:
      case NotificationType.paymentRejected:
      case NotificationType.paymentSubmitted:
        return payments;
      case NotificationType.bookingCancelled:
      case NotificationType.noShow:
        return cancellations;
      case NotificationType.sessionReminder:
      case NotificationType.ownerSessionReminder:
        return reminders;
      case NotificationType.reviewReply:
        return reviews;
      default:
        return requests;
    }
  }

  static IconData iconFor(String type) {
    switch (type) {
      case NotificationType.paymentApproved:
      case NotificationType.paymentSubmitted:
        return Icons.payments_outlined;
      case NotificationType.paymentRejected:
        return Icons.money_off_outlined;
      case NotificationType.bookingRequested:
      case NotificationType.bookingCreated:
        return Icons.event_available_outlined;
      case NotificationType.bookingAccepted:
      case NotificationType.requestAccepted:
        return Icons.check_circle_outline;
      case NotificationType.bookingRejected:
      case NotificationType.requestDeclined:
        return Icons.cancel_outlined;
      case NotificationType.bookingCancelled:
        return Icons.event_busy_outlined;
      case NotificationType.sessionReminder:
      case NotificationType.ownerSessionReminder:
        return Icons.schedule_outlined;
      case NotificationType.noShow:
        return Icons.person_off_outlined;
      case NotificationType.reviewReply:
        return Icons.star_outline;
      default:
        return Icons.notifications_outlined;
    }
  }

  static String labelKey(String group) {
    switch (group) {
      case payments:
        return 'alertPayments';
      case cancellations:
        return 'alertCancellations';
      case reminders:
        return 'alertReminders';
      case reviews:
        return 'alertReviews';
      case requests:
      default:
        return 'alertRequests';
    }
  }
}

class NotificationDayGroup {
  const NotificationDayGroup({required this.label, required this.items});

  final String label;
  final List<NotificationModel> items;
}

List<NotificationDayGroup> groupNotificationsByDay(
  List<NotificationModel> items, {
  DateTime? now,
}) {
  final List<NotificationDayGroup> groups = <NotificationDayGroup>[];
  for (final NotificationModel item in items) {
    final String label = item.createdAt == null
        ? 'Today'
        : DateTimeUtils.formatGroupDate(item.createdAt!, now: now);
    if (groups.isEmpty || groups.last.label != label) {
      groups.add(
        NotificationDayGroup(label: label, items: <NotificationModel>[item]),
      );
    } else {
      groups.last.items.add(item);
    }
  }
  return groups;
}
