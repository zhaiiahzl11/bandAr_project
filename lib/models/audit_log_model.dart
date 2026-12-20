import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/utils/firestore_parsers.dart';

class AuditLogModel {
  const AuditLogModel({
    required this.id,
    required this.type,
    this.actorUid,
    this.targetUid,
    this.studioId,
    this.bookingId,
    this.status,
    this.reason,
    this.createdAt,
  });

  final String id;
  final String type;
  final String? actorUid;
  final String? targetUid;
  final String? studioId;
  final String? bookingId;
  final String? status;
  final String? reason;
  final DateTime? createdAt;

  factory AuditLogModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final Map<String, dynamic> map = doc.data() ?? <String, dynamic>{};
    return AuditLogModel(
      id: doc.id,
      type: map['type'] as String? ?? '',
      actorUid: map['actorUid'] as String?,
      targetUid: map['targetUid'] as String?,
      studioId: map['studioId'] as String?,
      bookingId: map['bookingId'] as String?,
      status: map['status'] as String?,
      reason: map['reason'] as String?,
      createdAt: FirestoreParsers.readTimestamp(map['createdAt']),
    );
  }
}
