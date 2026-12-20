import 'package:bandar_project/core/constants/app_constants.dart';
import 'package:bandar_project/core/constants/firestore_collections.dart';
import 'package:bandar_project/core/utils/studio_analytics.dart';
import 'package:bandar_project/models/booking_model.dart';
import 'package:flutter_test/flutter_test.dart';

BookingModel _booking({
  required String id,
  required String status,
  String? paymentStatus,
  double total = 500,
  double refundAmount = 0,
  DateTime? paidAt,
  DateTime? createdAt,
}) {
  final DateTime start = DateTime(2026, 12, 10, 14);
  return BookingModel(
    id: id,
    musicianId: 'm1',
    musicianName: 'Alex',
    studioId: 's1',
    studioName: 'Studio',
    studioCity: 'Manila',
    roomId: 'r1',
    roomName: 'Room A',
    startAt: start,
    endAt: start.add(const Duration(hours: 1)),
    hours: 1,
    hourlyRate: 500,
    roomCharge: 500,
    addonFees: 0,
    platformFee: 0,
    total: total,
    status: status,
    paymentStatus: paymentStatus,
    paidAt: paidAt,
    createdAt: createdAt ?? DateTime(2026, 12, 11, 9),
    refundAmount: refundAmount,
  );
}

void main() {
  test('revenue includes only successfully verified payments', () {
    final StudioAnalyticsSnapshot stats = StudioAnalytics.fromBookings(
      <BookingModel>[
        _booking(
          id: '1',
          status: BookingStatus.confirmed,
          paymentStatus: PaymentStatus.verified,
          total: 800,
        ),
        _booking(
          id: '2',
          status: BookingStatus.pendingVerification,
          paymentStatus: PaymentStatus.pendingVerification,
          total: 400,
        ),
        _booking(
          id: '3',
          status: BookingStatus.cancelled,
          paymentStatus: PaymentStatus.verified,
          total: 600,
          refundAmount: 100,
        ),
        _booking(id: '4', status: BookingStatus.awaitingPayment, total: 300),
      ],
      now: DateTime(2026, 12, 11),
    );

    expect(stats.totalBookings, 4);
    expect(stats.confirmedBookings, 1);
    expect(stats.pendingBookings, 1);
    expect(stats.cancelledBookings, 1);
    expect(stats.paidTransactions, 2);
    expect(stats.pendingPayments, 1);
    expect(stats.totalRevenue, 1300);
  });

  test('today sessions, peak hours, and no-show cancellations are counted', () {
    final DateTime todayStart = DateTime(2026, 12, 20, 14);
    final BookingModel today = BookingModel(
      id: 'today',
      musicianId: 'm1',
      musicianName: 'Alex',
      studioId: 's1',
      studioName: 'Studio',
      studioCity: 'Manila',
      roomId: 'r1',
      roomName: 'Room A',
      startAt: todayStart,
      endAt: todayStart.add(const Duration(hours: 1)),
      hours: 1,
      hourlyRate: 500,
      roomCharge: 500,
      addonFees: 0,
      platformFee: 0,
      total: 500,
      status: BookingStatus.confirmed,
      paymentStatus: PaymentStatus.verified,
      paidAt: todayStart,
    );
    final BookingModel noShow = BookingModel(
      id: 'noshow',
      musicianId: 'm1',
      musicianName: 'Alex',
      studioId: 's1',
      studioName: 'Studio',
      studioCity: 'Manila',
      roomId: 'r1',
      roomName: 'Room A',
      startAt: todayStart.subtract(const Duration(days: 1)),
      endAt: todayStart.subtract(const Duration(hours: 23)),
      hours: 1,
      hourlyRate: 500,
      roomCharge: 500,
      addonFees: 0,
      platformFee: 0,
      total: 500,
      status: BookingStatus.noShow,
    );

    final StudioAnalyticsSnapshot stats = StudioAnalytics.fromBookings(
      <BookingModel>[today, noShow],
      now: DateTime(2026, 12, 20, 9),
    );

    expect(stats.todaySessions, hasLength(1));
    expect(stats.todayEarnings, 500);
    expect(stats.cancelledBookings, 1);
    expect(stats.peakHours.first.hour, todayStart.toLocal().hour);
  });

  test('report range presets cover daily, weekly, and monthly windows', () {
    final DateTime now = DateTime(2026, 12, 11); // Friday
    expect(
      reportRangeFor(ReportPeriod.daily, now: now).start,
      DateTime(2026, 12, 11),
    );
    expect(
      reportRangeFor(ReportPeriod.weekly, now: now).start,
      DateTime(2026, 12, 7),
    );
    expect(
      reportRangeFor(ReportPeriod.monthly, now: now).start,
      DateTime(2026, 12, 1),
    );
  });
}
