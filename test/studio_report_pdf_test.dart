import 'dart:convert';

import 'package:bandar_project/core/constants/app_constants.dart';
import 'package:bandar_project/core/utils/simple_pdf.dart';
import 'package:bandar_project/core/utils/studio_report_pdf.dart';
import 'package:bandar_project/models/booking_model.dart';
import 'package:bandar_project/models/platform_report_model.dart';
import 'package:bandar_project/models/studio_report_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('studio report pdf includes summary and booking rows', () {
    final DateTime start = DateTime(2026, 12, 1);
    final StudioReportModel report = StudioReportModel(
      start: start,
      end: DateTime(2026, 12, 20),
      confirmedCount: 1,
      completedCount: 1,
      cancelledCount: 0,
      amountPaid: 2000,
      totalCount: 2,
      paidCount: 2,
      bookings: <BookingModel>[
        BookingModel(
          id: '1',
          musicianId: 'm1',
          musicianName: 'yuki',
          studioId: 's1',
          studioName: 'Novice',
          studioCity: 'Davao City',
          roomId: 'r1',
          roomName: 'A',
          startAt: DateTime.utc(2026, 12, 9, 2),
          endAt: DateTime.utc(2026, 12, 9, 4),
          hours: 2,
          hourlyRate: 200,
          roomCharge: 400,
          addonFees: 0,
          platformFee: 0,
          total: 400,
          status: BookingStatus.completed,
        ),
      ],
    );

    final String pdf = latin1.decode(
      studioReportPdf(report, studioName: 'Novice'),
    );
    expect(pdf.startsWith('%PDF-1.4'), isTrue);
    expect(pdf.contains('%%EOF'), isTrue);
    expect(pdf.contains('BandAr studio report'), isTrue);
    expect(pdf.contains('Novice'), isTrue);
    expect(pdf.contains('Verified revenue: PHP 2,000.00'), isTrue);
    expect(pdf.contains('yuki'), isTrue);
    expect(pdf.contains('Completed'), isTrue);
  });

  test('long studio reports continue on another page', () {
    final List<BookingModel> bookings = List<BookingModel>.generate(40, (
      int index,
    ) {
      return BookingModel(
        id: '$index',
        musicianId: 'm1',
        musicianName: 'Musician $index',
        studioId: 's1',
        studioName: 'Novice',
        studioCity: 'Davao City',
        roomId: 'r1',
        roomName: 'A',
        startAt: DateTime.utc(2026, 12, 9, 2),
        endAt: DateTime.utc(2026, 12, 9, 3),
        hours: 1,
        hourlyRate: 200,
        roomCharge: 200,
        addonFees: 0,
        platformFee: 0,
        total: 200,
        status: BookingStatus.confirmed,
      );
    });
    final String pdf = latin1.decode(
      studioReportPdf(
        StudioReportModel(
          start: DateTime(2026, 12, 1),
          end: DateTime(2026, 12, 20),
          confirmedCount: 40,
          completedCount: 0,
          cancelledCount: 0,
          amountPaid: 0,
          bookings: bookings,
        ),
      ),
    );
    expect(pdf.contains('/Count 2'), isTrue);
    expect(pdf.contains('Musician 39'), isTrue);
  });

  test('platform report pdf includes studio totals', () {
    final String pdf = latin1.decode(
      platformReportPdf(
        PlatformReportModel(
          start: DateTime(2026, 12, 1),
          end: DateTime(2026, 12, 20),
          approvedStudios: 1,
          activeMusicians: 3,
          confirmedBookings: 4,
          amountPaid: 2000,
          platformFeeTotal: 100,
          bookingsByStudio: <String, StudioReportLine>{
            's1': const StudioReportLine(
              studioId: 's1',
              studioName: 'Novice',
              bookingCount: 4,
              amountPaid: 2000,
              platformFee: 100,
            ),
          },
        ),
      ),
    );
    expect(pdf.contains('BandAr platform report'), isTrue);
    expect(pdf.contains('Novice'), isTrue);
    expect(pdfMoney(2000), 'PHP 2,000.00');
  });
}
