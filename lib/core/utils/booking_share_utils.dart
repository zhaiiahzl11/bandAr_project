import 'package:url_launcher/url_launcher.dart';
import 'package:share_plus/share_plus.dart';

import '../../models/booking_model.dart';
import '../constants/app_constants.dart';
import 'date_time_utils.dart';

/// Calendar links and share copy for a musician booking.
abstract final class BookingShareUtils {
  static String shareText(BookingModel booking) {
    final String when = DateTimeUtils.formatStudioDateTime(booking.startAt);
    final String status = switch (booking.status) {
      BookingStatus.requested => 'Request sent',
      BookingStatus.awaitingPayment => 'Hold awaiting payment',
      BookingStatus.pendingVerification => 'Payment pending verification',
      BookingStatus.confirmed => 'Confirmed',
      _ => booking.status,
    };
    return 'BandAr session at ${booking.studioName}\n'
        '${booking.roomName} · ${booking.studioCity}\n'
        '$when · ${booking.hours} hr\n'
        '$status';
  }

  static Uri calendarUri(BookingModel booking) {
    String stamp(DateTime value) {
      final DateTime utc = value.toUtc();
      String two(int n) => n.toString().padLeft(2, '0');
      return '${utc.year}${two(utc.month)}${two(utc.day)}T'
          '${two(utc.hour)}${two(utc.minute)}${two(utc.second)}Z';
    }

    return Uri.https(
      'calendar.google.com',
      '/calendar/render',
      <String, String>{
        'action': 'TEMPLATE',
        'text': '${booking.studioName} · ${booking.roomName}',
        'dates': '${stamp(booking.startAt)}/${stamp(booking.endAt)}',
        'details': shareText(booking),
        'location': '${booking.studioName}, ${booking.studioCity}',
      },
    );
  }

  static Future<void> share(BookingModel booking) {
    return SharePlus.instance.share(
      ShareParams(text: shareText(booking), subject: 'BandAr session'),
    );
  }

  static Future<bool> addToCalendar(BookingModel booking) {
    return launchUrl(
      calendarUri(booking),
      mode: LaunchMode.externalApplication,
    );
  }
}
