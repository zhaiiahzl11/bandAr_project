class PlatformReportModel {
  const PlatformReportModel({
    required this.start,
    required this.end,
    required this.approvedStudios,
    required this.activeMusicians,
    required this.confirmedBookings,
    required this.amountPaid,
    required this.platformFeeTotal,
    required this.bookingsByStudio,
  });

  final DateTime start;
  final DateTime end;
  final int approvedStudios;
  final int activeMusicians;
  final int confirmedBookings;
  final double amountPaid;
  final double platformFeeTotal;
  final Map<String, StudioReportLine> bookingsByStudio;
}

class StudioReportLine {
  const StudioReportLine({
    required this.studioId,
    required this.studioName,
    required this.bookingCount,
    required this.amountPaid,
    required this.platformFee,
  });

  final String studioId;
  final String studioName;
  final int bookingCount;
  final double amountPaid;
  final double platformFee;
}

class PlatformDashboardStats {
  const PlatformDashboardStats({
    required this.pendingStudios,
    required this.approvedStudios,
    required this.suspendedStudios,
    required this.activeMusicians,
    required this.activeOwners,
    required this.confirmedBookings,
    this.openDisputes = 0,
    this.openReviewReports = 0,
    this.bannedUsers = 0,
    this.verifiedRevenue = 0,
  });

  final int pendingStudios;
  final int approvedStudios;
  final int suspendedStudios;
  final int activeMusicians;
  final int activeOwners;
  final int confirmedBookings;
  final int openDisputes;
  final int openReviewReports;
  final int bannedUsers;
  final double verifiedRevenue;
}
