import 'dart:typed_data';

import '../../models/booking_model.dart';
import '../../models/platform_report_model.dart';
import '../../models/studio_report_model.dart';
import '../widgets/status_chip.dart';
import 'date_time_utils.dart';
import 'simple_pdf.dart';

Uint8List studioReportPdf(
  StudioReportModel report, {
  String studioName = 'Studio',
}) {
  final SimplePdf pdf = SimplePdf()
    ..heading('BandAr studio report')
    ..line(studioName, bold: true)
    ..line(
      '${DateTimeUtils.formatDate(report.start)} - ${DateTimeUtils.formatDate(report.end)}',
    )
    ..gap()
    ..subheading('Booking summary')
    ..line('Total bookings: ${report.totalCount}')
    ..line('Confirmed: ${report.confirmedCount}')
    ..line('Pending: ${report.pendingCount}')
    ..line('Cancelled: ${report.cancelledCount}')
    ..line('Completed: ${report.completedCount}')
    ..subheading('Payment summary')
    ..line('Paid transactions: ${report.paidCount}')
    ..line('Pending payments: ${report.pendingPaymentCount}')
    ..line('Verified revenue: ${pdfMoney(report.amountPaid)}', bold: true)
    ..subheading('Bookings in range');

  if (report.bookings.isEmpty) {
    pdf.line('No bookings in this period.');
  } else {
    for (final BookingModel booking in report.bookings) {
      pdf.line(
        '${booking.musicianName} - ${booking.roomName} - '
        '${DateTimeUtils.formatStudioDateTime(booking.startAt)} - '
        '${statusLabel(booking.status)} - ${pdfMoney(booking.total)}',
      );
    }
  }
  return pdf.build();
}

Uint8List platformReportPdf(PlatformReportModel report) {
  final SimplePdf pdf = SimplePdf()
    ..heading('BandAr platform report')
    ..line(
      '${DateTimeUtils.formatDate(report.start)} - ${DateTimeUtils.formatDate(report.end)}',
    )
    ..gap()
    ..subheading('Platform summary')
    ..line('Approved studios: ${report.approvedStudios}')
    ..line('Active musicians: ${report.activeMusicians}')
    ..line('Confirmed / completed bookings: ${report.confirmedBookings}')
    ..line('Amount paid: ${pdfMoney(report.amountPaid)}', bold: true)
    ..line(
      'Platform fee total: ${pdfMoney(report.platformFeeTotal)}',
      bold: true,
    )
    ..subheading('By studio');

  if (report.bookingsByStudio.isEmpty) {
    pdf.line('No paid bookings in this range.');
  } else {
    for (final StudioReportLine line in report.bookingsByStudio.values) {
      pdf.line(
        '${line.studioName} - ${line.bookingCount} booking(s) - '
        'Paid ${pdfMoney(line.amountPaid)} - Fee ${pdfMoney(line.platformFee)}',
      );
    }
  }
  return pdf.build();
}
