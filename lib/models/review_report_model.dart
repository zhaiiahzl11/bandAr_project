import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants/app_constants.dart';
import '../core/utils/firestore_parsers.dart';

class ReviewReportModel {
  const ReviewReportModel({
    required this.id,
    required this.reviewId,
    required this.studioId,
    required this.reporterId,
    required this.reason,
    required this.status,
    this.createdAt,
  });

  final String id;
  final String reviewId;
  final String studioId;
  final String reporterId;
  final String reason;
  final String status;
  final DateTime? createdAt;

  bool get isOpen => status == ReviewReportStatus.open;

  factory ReviewReportModel.fromDoc(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final Map<String, dynamic> map = doc.data() ?? <String, dynamic>{};
    return ReviewReportModel(
      id: doc.id,
      reviewId: map['reviewId'] as String? ?? '',
      studioId: map['studioId'] as String? ?? '',
      reporterId: map['reporterId'] as String? ?? '',
      reason: map['reason'] as String? ?? '',
      status: map['status'] as String? ?? ReviewReportStatus.open,
      createdAt: FirestoreParsers.readTimestamp(map['createdAt']),
    );
  }
}
