import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants/app_constants.dart';
import '../core/utils/firestore_parsers.dart';

class DisputeModel {
  const DisputeModel({
    required this.id,
    required this.bookingId,
    required this.studioId,
    required this.studioName,
    required this.musicianId,
    required this.ownerId,
    required this.openedBy,
    required this.openedByRole,
    required this.reason,
    required this.status,
    this.resolution = '',
    this.createdAt,
    this.updatedAt,
    this.resolvedBy,
  });

  final String id;
  final String bookingId;
  final String studioId;
  final String studioName;
  final String musicianId;
  final String ownerId;
  final String openedBy;
  final String openedByRole;
  final String reason;
  final String status;
  final String resolution;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final String? resolvedBy;

  bool get isOpen => status == DisputeStatus.open;

  factory DisputeModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final Map<String, dynamic> map = doc.data() ?? <String, dynamic>{};
    return DisputeModel(
      id: doc.id,
      bookingId: map['bookingId'] as String? ?? '',
      studioId: map['studioId'] as String? ?? '',
      studioName: map['studioName'] as String? ?? '',
      musicianId: map['musicianId'] as String? ?? '',
      ownerId: map['ownerId'] as String? ?? '',
      openedBy: map['openedBy'] as String? ?? '',
      openedByRole: map['openedByRole'] as String? ?? '',
      reason: map['reason'] as String? ?? '',
      status: map['status'] as String? ?? DisputeStatus.open,
      resolution: map['resolution'] as String? ?? '',
      createdAt: FirestoreParsers.readTimestamp(map['createdAt']),
      updatedAt: FirestoreParsers.readTimestamp(map['updatedAt']),
      resolvedBy: map['resolvedBy'] as String?,
    );
  }
}
