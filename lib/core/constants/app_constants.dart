/// App-wide constants that are not role-specific.
abstract final class AppConstants {
  static const String appName = 'BandAr';
  static const String appTagline = 'Band Studio Finder & Booking';
  static const String logoAsset = 'assets/images/bandar_logo.jpg';
  static const Duration splashDuration = Duration(milliseconds: 2200);
  static const int minPasswordLength = 8;
  static const int listPageSize = 20;
}

abstract final class UserRoles {
  static const String musician = 'musician';
  static const String admin = 'admin';
  static const String superAdmin = 'superAdmin';
}

abstract final class AccountStatus {
  static const String active = 'active';
  static const String suspended = 'suspended';
  static const String banned = 'banned';
  static const String closed = 'closed';
}

abstract final class DisputeStatus {
  static const String open = 'open';
  static const String resolved = 'resolved';
  static const String dismissed = 'dismissed';
}

abstract final class ReviewReportStatus {
  static const String open = 'open';
  static const String dismissed = 'dismissed';
  static const String actioned = 'actioned';
}

abstract final class StudioStatus {
  static const String pending = 'pending';
  static const String approved = 'approved';
  static const String rejected = 'rejected';
  static const String suspended = 'suspended';
}

abstract final class BookingStatus {
  static const String requested = 'requested';
  static const String awaitingPayment = 'awaitingPayment';
  static const String pendingVerification = 'pendingVerification';
  static const String paymentRejected = 'paymentRejected';
  static const String confirmed = 'confirmed';
  static const String completed = 'completed';
  static const String cancelled = 'cancelled';
  static const String declined = 'declined';
  static const String expired = 'expired';
  static const String noShow = 'noShow';
}

abstract final class BookingMode {
  static const String instant = 'instant';
  static const String request = 'request';
}

/// Server + client booking engine constraints.
abstract final class BookingEngineConstants {
  static const int minHours = 1;
  static const int maxHours = 12;
  static const Duration holdTtl = Duration(minutes: 15);
  static const String holdTtlLabel = '15 minutes';
  static const Duration requestTtl = Duration(hours: 24);
  static const String requestTtlLabel = '24 hours';
}
