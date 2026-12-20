abstract final class FirestoreCollections {
  static const String users = 'users';
  static const String studios = 'studios';
  static const String rooms = 'rooms';
  static const String scheduleBlocks = 'scheduleBlocks';
  static const String bookings = 'bookings';
  static const String payments = 'payments';
  static const String slotLocks = 'slotLocks';
  static const String platform = 'platform';
  static const String platformMetaDoc = 'meta';
  static const String platformSettingsDoc = 'settings';
  static const String notifications = 'notifications';
  static const String favorites = 'favorites';
  static const String reviews = 'reviews';
  static const String reviewReports = 'reviewReports';
  static const String disputes = 'disputes';
  static const String auditLogs = 'auditLogs';
}

abstract final class NotificationType {
  static const String paymentApproved = 'paymentApproved';
  static const String paymentRejected = 'paymentRejected';
  static const String bookingAccepted = 'bookingAccepted';
  static const String bookingRejected = 'bookingRejected';
  static const String requestAccepted = 'requestAccepted';
  static const String requestDeclined = 'requestDeclined';
  static const String sessionReminder = 'sessionReminder';
  static const String noShow = 'noShow';
  static const String reviewReply = 'reviewReply';
  static const String bookingRequested = 'bookingRequested';
  static const String bookingCreated = 'bookingCreated';
  static const String paymentSubmitted = 'paymentSubmitted';
  static const String bookingCancelled = 'bookingCancelled';
  static const String ownerSessionReminder = 'ownerSessionReminder';
}

abstract final class PaymentStatus {
  static const String pendingVerification = 'pendingVerification';
  static const String verified = 'verified';
  static const String rejected = 'rejected';

  /// Legacy paid status from earlier payment records.
  static const String succeeded = 'succeeded';
  static const String declined = 'declined';
}

abstract final class PaymentMethod {
  static const String gcash = 'gcash';
  static const String maya = 'maya';
  static const String cash = 'cash';
  static const String cashSimulation = 'cashSimulation';
  static const String gcashSimulation = 'gcashSimulation';
  static const String cardSimulation = 'cardSimulation';

  static String label(String method) {
    switch (method) {
      case gcash:
      case gcashSimulation:
        return 'GCash';
      case maya:
        return 'Maya';
      case cash:
      case cashSimulation:
        return 'Cash';
      case cardSimulation:
        return 'Card';
      default:
        return method;
    }
  }

  static bool isOnline(String method) => method == gcash || method == maya;
}
