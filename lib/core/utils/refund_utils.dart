import '../../models/booking_model.dart';
import '../../models/studio_model.dart';
import '../constants/app_constants.dart';
import 'date_time_utils.dart';

/// Cancellation refund math shared by the client fallback.
/// Owner/studio cancels always record 0. Musicians get the studio policy
/// only when a confirmed session is cancelled with enough notice.
abstract final class RefundUtils {
  static double musicianCancelRefund({
    required BookingModel booking,
    required StudioModel studio,
    DateTime? now,
  }) {
    if (booking.status != BookingStatus.confirmed) return 0;
    final DateTime clock = now ?? DateTimeUtils.nowUtc();
    final int noticeMs = studio.cancellationHoursNotice * 3600000;
    if (booking.startAt.toUtc().difference(clock.toUtc()).inMilliseconds <
        noticeMs) {
      return 0;
    }
    return booking.total * (studio.refundPercent / 100);
  }
}
