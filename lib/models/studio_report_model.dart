import 'booking_model.dart';

class StudioReportModel {
  const StudioReportModel({
    required this.start,
    required this.end,
    required this.confirmedCount,
    required this.completedCount,
    required this.cancelledCount,
    required this.amountPaid,
    required this.bookings,
    this.totalCount = 0,
    this.pendingCount = 0,
    this.paidCount = 0,
    this.pendingPaymentCount = 0,
  });

  final DateTime start;
  final DateTime end;
  final int confirmedCount;
  final int completedCount;
  final int cancelledCount;
  final double amountPaid;
  final List<BookingModel> bookings;
  final int totalCount;
  final int pendingCount;
  final int paidCount;
  final int pendingPaymentCount;
}
