import '../constants/app_constants.dart';
import '../constants/firestore_collections.dart';
import '../../models/booking_model.dart';
import '../../models/studio_report_model.dart';

/// Analytics derived only from stored booking and payment fields.
abstract final class StudioAnalytics {
  static bool isConfirmed(BookingModel booking) {
    return booking.status == BookingStatus.confirmed ||
        booking.status == BookingStatus.completed;
  }

  static bool isPending(BookingModel booking) {
    return booking.status == BookingStatus.pendingVerification ||
        booking.status == BookingStatus.requested;
  }

  static bool isCancelled(BookingModel booking) {
    return booking.status == BookingStatus.cancelled ||
        booking.status == BookingStatus.declined ||
        booking.status == BookingStatus.noShow;
  }

  /// Revenue counts only payments the studio has successfully verified.
  static bool isVerifiedPayment(BookingModel booking) {
    final String? status = booking.paymentStatus;
    if (status == PaymentStatus.verified || status == PaymentStatus.succeeded) {
      return true;
    }
    // Older confirmed records stored payment on the booking before paymentStatus.
    if (status == null &&
        booking.paidAt != null &&
        (booking.status == BookingStatus.confirmed ||
            booking.status == BookingStatus.completed ||
            booking.status == BookingStatus.cancelled)) {
      return true;
    }
    return false;
  }

  static bool isPendingPayment(BookingModel booking) {
    return booking.paymentStatus == PaymentStatus.pendingVerification ||
        booking.status == BookingStatus.pendingVerification;
  }

  static double verifiedAmount(BookingModel booking) {
    if (!isVerifiedPayment(booking)) return 0;
    final double kept = booking.total - booking.refundAmount;
    return kept < 0 ? 0 : kept;
  }

  static StudioAnalyticsSnapshot fromBookings(
    List<BookingModel> bookings, {
    DateTime? now,
    int trendDays = 14,
  }) {
    final DateTime today = now ?? DateTime.now();
    final DateTime startDay = DateTime(
      today.year,
      today.month,
      today.day,
    ).subtract(Duration(days: trendDays - 1));

    int confirmed = 0;
    int pending = 0;
    int cancelled = 0;
    int paid = 0;
    int pendingPayments = 0;
    double revenue = 0;

    final Map<String, int> counts = <String, int>{};
    for (int i = 0; i < trendDays; i++) {
      final DateTime day = startDay.add(Duration(days: i));
      counts[_dayKey(day)] = 0;
    }

    for (final BookingModel booking in bookings) {
      if (isConfirmed(booking)) confirmed += 1;
      if (isPending(booking)) pending += 1;
      if (isCancelled(booking)) cancelled += 1;
      if (isVerifiedPayment(booking)) {
        paid += 1;
        revenue += verifiedAmount(booking);
      }
      if (isPendingPayment(booking)) pendingPayments += 1;

      final DateTime stamp = booking.createdAt ?? booking.startAt;
      final String key = _dayKey(stamp);
      if (counts.containsKey(key)) {
        counts[key] = counts[key]! + 1;
      }
    }

    final List<BookingTrendPoint> trends = <BookingTrendPoint>[
      for (int i = 0; i < trendDays; i++)
        BookingTrendPoint(
          day: startDay.add(Duration(days: i)),
          count: counts[_dayKey(startDay.add(Duration(days: i)))] ?? 0,
        ),
    ];

    final Map<int, int> peakHours = <int, int>{};
    for (int hour = 0; hour < 24; hour++) {
      peakHours[hour] = 0;
    }
    for (final BookingModel booking in bookings) {
      if (!isConfirmed(booking) && booking.status != BookingStatus.noShow) {
        continue;
      }
      final int hour = booking.startAt.toLocal().hour;
      peakHours[hour] = (peakHours[hour] ?? 0) + 1;
    }
    final List<PeakHourPoint> hours =
        peakHours.entries
            .where((MapEntry<int, int> entry) => entry.value > 0)
            .map(
              (MapEntry<int, int> entry) =>
                  PeakHourPoint(hour: entry.key, count: entry.value),
            )
            .toList()
          ..sort(
            (PeakHourPoint a, PeakHourPoint b) => b.count.compareTo(a.count),
          );

    final DateTime dayStart = DateTime(today.year, today.month, today.day);
    final DateTime dayEnd = dayStart.add(const Duration(days: 1));
    final List<BookingModel> todaySessions = bookings
        .where(
          (BookingModel booking) =>
              (booking.status == BookingStatus.confirmed ||
                  booking.status == BookingStatus.completed) &&
              !booking.startAt.toLocal().isBefore(dayStart) &&
              booking.startAt.toLocal().isBefore(dayEnd),
        )
        .toList();
    final double todayEarnings = todaySessions.fold<double>(
      0,
      (double sum, BookingModel booking) => sum + verifiedAmount(booking),
    );

    return StudioAnalyticsSnapshot(
      totalBookings: bookings.length,
      confirmedBookings: confirmed,
      pendingBookings: pending,
      cancelledBookings: cancelled,
      paidTransactions: paid,
      pendingPayments: pendingPayments,
      totalRevenue: revenue,
      trends: trends,
      peakHours: hours.take(5).toList(),
      todaySessions: todaySessions,
      todayEarnings: todayEarnings,
    );
  }

  static StudioReportModel buildReport({
    required DateTime start,
    required DateTime end,
    required List<BookingModel> bookings,
  }) {
    int confirmed = 0;
    int completed = 0;
    int cancelled = 0;
    int pending = 0;
    int paid = 0;
    int pendingPayments = 0;
    double revenue = 0;

    for (final BookingModel booking in bookings) {
      if (booking.status == BookingStatus.confirmed) confirmed += 1;
      if (booking.status == BookingStatus.completed) completed += 1;
      if (isCancelled(booking)) cancelled += 1;
      if (isPending(booking)) pending += 1;
      if (isVerifiedPayment(booking)) {
        paid += 1;
        revenue += verifiedAmount(booking);
      }
      if (isPendingPayment(booking)) pendingPayments += 1;
    }

    return StudioReportModel(
      start: start,
      end: end,
      totalCount: bookings.length,
      confirmedCount: confirmed + completed,
      completedCount: completed,
      cancelledCount: cancelled,
      pendingCount: pending,
      paidCount: paid,
      pendingPaymentCount: pendingPayments,
      amountPaid: revenue,
      bookings: bookings,
    );
  }

  static String _dayKey(DateTime value) =>
      '${value.year}-${value.month}-${value.day}';
}

class StudioAnalyticsSnapshot {
  const StudioAnalyticsSnapshot({
    required this.totalBookings,
    required this.confirmedBookings,
    required this.pendingBookings,
    required this.cancelledBookings,
    required this.paidTransactions,
    required this.pendingPayments,
    required this.totalRevenue,
    required this.trends,
    this.peakHours = const <PeakHourPoint>[],
    this.todaySessions = const <BookingModel>[],
    this.todayEarnings = 0,
  });

  final int totalBookings;
  final int confirmedBookings;
  final int pendingBookings;
  final int cancelledBookings;
  final int paidTransactions;
  final int pendingPayments;
  final double totalRevenue;
  final List<BookingTrendPoint> trends;
  final List<PeakHourPoint> peakHours;
  final List<BookingModel> todaySessions;
  final double todayEarnings;
}

class PeakHourPoint {
  const PeakHourPoint({required this.hour, required this.count});

  final int hour;
  final int count;
}

class BookingTrendPoint {
  const BookingTrendPoint({required this.day, required this.count});

  final DateTime day;
  final int count;
}

enum ReportPeriod { daily, weekly, monthly, custom }

class ReportDateRange {
  const ReportDateRange({required this.start, required this.end});

  final DateTime start;
  final DateTime end;
}

ReportDateRange reportRangeFor(
  ReportPeriod period, {
  DateTime? now,
  DateTime? customStart,
  DateTime? customEnd,
}) {
  final DateTime current = now ?? DateTime.now();
  final DateTime today = DateTime(current.year, current.month, current.day);
  switch (period) {
    case ReportPeriod.daily:
      return ReportDateRange(start: today, end: today);
    case ReportPeriod.weekly:
      final DateTime monday = today.subtract(
        Duration(days: today.weekday - DateTime.monday),
      );
      return ReportDateRange(start: monday, end: today);
    case ReportPeriod.monthly:
      return ReportDateRange(
        start: DateTime(today.year, today.month, 1),
        end: today,
      );
    case ReportPeriod.custom:
      final DateTime start =
          customStart ?? today.subtract(const Duration(days: 30));
      final DateTime end = customEnd ?? today;
      return ReportDateRange(
        start: DateTime(start.year, start.month, start.day),
        end: DateTime(end.year, end.month, end.day),
      );
  }
}

String studioReportCsv(StudioReportModel report) {
  final StringBuffer buffer = StringBuffer()
    ..writeln('BandAr studio report')
    ..writeln('From,${report.start.toIso8601String()}')
    ..writeln('To,${report.end.toIso8601String()}')
    ..writeln('Total bookings,${report.totalCount}')
    ..writeln('Confirmed,${report.confirmedCount}')
    ..writeln('Pending,${report.pendingCount}')
    ..writeln('Cancelled,${report.cancelledCount}')
    ..writeln('Completed,${report.completedCount}')
    ..writeln('Paid transactions,${report.paidCount}')
    ..writeln('Pending payments,${report.pendingPaymentCount}')
    ..writeln('Verified revenue,${report.amountPaid.toStringAsFixed(2)}')
    ..writeln()
    ..writeln(
      'Musician,Room,Start,End,Hours,Booking status,Payment status,Payment method,Reference,Total,Refund',
    );

  for (final BookingModel booking in report.bookings) {
    buffer.writeln(
      <String>[
        _csv(booking.musicianName),
        _csv(booking.roomName),
        booking.startAt.toIso8601String(),
        booking.endAt.toIso8601String(),
        '${booking.hours}',
        booking.status,
        booking.paymentStatus ?? '',
        booking.paymentMethod ?? '',
        _csv(booking.paymentReference ?? ''),
        booking.total.toStringAsFixed(2),
        booking.refundAmount.toStringAsFixed(2),
      ].join(','),
    );
  }
  return buffer.toString();
}

String _csv(String value) {
  final String escaped = value.replaceAll('"', '""');
  if (escaped.contains(',') ||
      escaped.contains('"') ||
      escaped.contains('\n')) {
    return '"$escaped"';
  }
  return escaped;
}
