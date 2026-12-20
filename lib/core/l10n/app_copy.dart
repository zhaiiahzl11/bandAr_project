import 'package:flutter/widgets.dart';

/// Localization-ready copy. English is the source; Filipino is used when
/// Settings language is `fil`. Missing keys fall back to English.
abstract final class AppCopy {
  static String languageOf(BuildContext context) {
    return Localizations.maybeLocaleOf(context)?.languageCode == 'fil'
        ? 'fil'
        : 'en';
  }

  static String t(BuildContext context, String key) {
    return of(languageOf(context), key);
  }

  static String of(String language, String key) {
    final Map<String, String> table = language == 'fil' ? _fil : _en;
    return table[key] ?? _en[key] ?? key;
  }

  static const Map<String, String> _en = <String, String>{
    'browse': 'Browse',
    'bookings': 'Bookings',
    'profile': 'Profile',
    'home': 'Home',
    'today': 'Today',
    'calendar': 'Calendar',
    'studio': 'Studio',
    'settings': 'Settings',
    'users': 'Users',
    'studios': 'Studios',
    'moderate': 'Moderate',
    'notifications': 'Notifications',
    'markAllRead': 'Mark all read',
    'markRead': 'Mark as read',
    'noNotifications': 'No notifications',
    'notificationEmpty': 'Booking updates and reminders will appear here.',
    'notificationError': 'Could not load notifications.',
    'tryAgain': 'Try again',
    'close': 'Close',
    'signIn': 'Sign in',
    'signOut': 'Sign out',
    'appearance': 'Appearance',
    'bookingAlerts': 'Booking alerts',
    'bookingAlertsHint': 'Push notices for requests and payments',
    'language': 'Language',
    'english': 'English',
    'filipino': 'Filipino',
    'languageHint': 'This switches BandAr labels on navigation, settings, and notifications.',
    'account': 'Account',
    'verifyEmail': 'Verify email',
    'editProfile': 'Edit profile',
    'deleteAccount': 'Delete account',
    'justNow': 'Just now',
    'alertRequests': 'Requests and bookings',
    'alertPayments': 'Payments',
    'alertCancellations': 'Cancellations',
    'alertReminders': 'Session reminders',
    'alertReviews': 'Review replies',
    'alertsHint': 'Choose which booking alerts can notify you.',
    'findStudio': 'Find a studio',
    'upcoming': 'Upcoming',
    'past': 'Past',
    'system': 'System',
    'light': 'Light',
    'dark': 'Dark',
  };

  static const Map<String, String> _fil = <String, String>{
    'browse': 'Maghanap',
    'bookings': 'Mga booking',
    'profile': 'Profile',
    'home': 'Home',
    'today': 'Ngayon',
    'calendar': 'Kalendaryo',
    'studio': 'Studio',
    'settings': 'Settings',
    'users': 'Mga user',
    'studios': 'Mga studio',
    'moderate': 'Moderate',
    'notifications': 'Mga abiso',
    'markAllRead': 'Markahan lahat na nabasa',
    'markRead': 'Markahan na nabasa',
    'noNotifications': 'Walang abiso',
    'notificationEmpty': 'Dito lalabas ang mga update at paalala sa booking.',
    'notificationError': 'Hindi ma-load ang mga abiso.',
    'tryAgain': 'Subukan ulit',
    'close': 'Isara',
    'signIn': 'Mag-sign in',
    'signOut': 'Mag-sign out',
    'appearance': 'Itsura',
    'bookingAlerts': 'Mga alerto sa booking',
    'bookingAlertsHint': 'Push notice para sa request at bayad',
    'language': 'Wika',
    'english': 'English',
    'filipino': 'Filipino',
    'languageHint':
        'Pinapalitan nito ang mga label sa navigation, settings, at mga abiso.',
    'account': 'Account',
    'verifyEmail': 'I-verify ang email',
    'editProfile': 'I-edit ang profile',
    'deleteAccount': 'Burahin ang account',
    'justNow': 'Ngayon lang',
    'alertRequests': 'Mga request at booking',
    'alertPayments': 'Mga bayad',
    'alertCancellations': 'Mga kanselasyon',
    'alertReminders': 'Mga paalala sa session',
    'alertReviews': 'Mga sagot sa review',
    'alertsHint': 'Piliin kung aling alerto sa booking ang puwedeng mag-notify.',
    'findStudio': 'Maghanap ng studio',
    'upcoming': 'Paparating',
    'past': 'Nakaraan',
    'system': 'System',
    'light': 'Light',
    'dark': 'Dark',
  };
}
