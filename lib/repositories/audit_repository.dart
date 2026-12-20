import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../core/constants/firestore_collections.dart';
import '../models/audit_log_model.dart';

class AuditRepository {
  AuditRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _logs =>
      _firestore.collection(FirestoreCollections.auditLogs);

  Stream<List<AuditLogModel>> watchRecent({int limit = 80}) {
    return _logs
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map(
          (QuerySnapshot<Map<String, dynamic>> snap) =>
              snap.docs.map(AuditLogModel.fromDoc).toList(),
        );
  }

  /// Client fallback writer used when Cloud Functions are not deployed.
  /// Failures are ignored so the privileged action itself still completes
  /// if live rules have not been redeployed yet.
  Future<void> record({
    required String type,
    required String actorUid,
    String? targetUid,
    String? studioId,
    String? bookingId,
    String? status,
    String? reason,
  }) async {
    try {
      await _logs.add(<String, dynamic>{
        'type': type,
        'actorUid': actorUid,
        'targetUid': ?targetUid,
        'studioId': ?studioId,
        'bookingId': ?bookingId,
        'status': ?status,
        if (reason != null && reason.trim().isNotEmpty) 'reason': reason.trim(),
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (error) {
      debugPrint('Audit log was not recorded: $error');
    }
  }
}
