/// Named route paths for go_router.
abstract final class AppRoutes {
  static const String splash = '/';
  static const String designSystem = '/design-system';
  static const String onboarding = '/onboarding';
  static const String login = '/login';
  static const String register = '/register';
  static const String forgotPassword = '/forgot-password';
  static const String verifyEmail = '/verify-email';
  static const String bootstrapSuperAdmin = '/bootstrap-super-admin';

  static const String musicianHome = '/musician';

  /// Legacy path; redirects to [musicianHome], which is Browse Studios.
  static const String musicianBrowse = '/musician/browse';
  static const String musicianStudio = '/musician/studio/:studioId';
  static const String musicianBook = '/musician/book/:studioId/:roomId';
  static const String musicianPayment = '/musician/payment/:bookingId';
  static const String musicianConfirm = '/musician/confirm/:bookingId';
  static const String musicianBookings = '/musician/bookings';
  static const String musicianBookingDetail = '/musician/bookings/:bookingId';
  static const String musicianProfile = '/musician/profile';
  static const String musicianProfileEdit = '/musician/edit-profile';
  static const String musicianSettings = '/musician/settings';

  static const String adminHome = '/admin';
  static const String adminStudio = '/admin/studio';
  static const String adminStudioProfile = '/admin/studio/profile';
  static const String adminStudioRooms = '/admin/studio/rooms';
  static const String adminStudioSchedule = '/admin/studio/schedule';
  static const String adminStudioReviews = '/admin/studio/reviews';
  static const String adminStudioLocation = '/admin/studio/location';
  static const String adminStudioPhotos = '/admin/studio/photos';
  static const String adminStudioBlocks = '/admin/studio/blocks';
  static const String adminStudioPolicies = '/admin/studio/policies';
  static const String adminStudioBookingMode = '/admin/studio/booking-mode';
  static const String adminRooms = '/admin/rooms';
  static const String adminSchedule = '/admin/schedule';
  static const String adminBookings = '/admin/bookings';
  static const String adminBookingsPending = '/admin/bookings/pending';
  static const String adminBookingsConfirmed = '/admin/bookings/confirmed';
  static const String adminBookingsCancelled = '/admin/bookings/cancelled';
  static const String adminBookingsAll = '/admin/bookings/all';
  static const String adminReports = '/admin/reports';
  static const String adminInsights = '/admin/insights';
  static const String adminCalendar = '/admin/calendar';
  static const String adminSettings = '/admin/settings';

  static String adminStudioPath({String section = 'profile'}) {
    if (section == 'rooms') return adminStudioRooms;
    if (section == 'schedule') return adminStudioSchedule;
    if (section == 'reviews') return adminStudioReviews;
    return adminStudioProfile;
  }

  static const String superAdminHome = '/super-admin';
  static const String superAdminStudios = '/super-admin/studios';
  static const String superAdminUsers = '/super-admin/users';
  static const String superAdminSettings = '/super-admin/settings';
  static const String superAdminReports = '/super-admin/reports';
  static const String superAdminModeration = '/super-admin/moderation';

  static String studioPath(
    String studioId, {
    bool book = false,
    String? roomId,
  }) {
    if (book) {
      return bookPath(studioId, roomId);
    }
    if (roomId == null || roomId.isEmpty) {
      return '/musician/studio/$studioId';
    }
    return Uri(
      path: '/musician/studio/$studioId',
      queryParameters: <String, String>{'roomId': roomId},
    ).toString();
  }

  static String bookPath(String studioId, [String? roomId]) {
    final String id = (roomId == null || roomId.trim().isEmpty)
        ? 'any'
        : roomId.trim();
    return '/musician/book/$studioId/$id';
  }

  static String paymentPath(String bookingId) => '/musician/payment/$bookingId';

  static String confirmPath(String bookingId) => '/musician/confirm/$bookingId';

  static String bookingDetailPath(String bookingId) =>
      '/musician/bookings/$bookingId';
}
