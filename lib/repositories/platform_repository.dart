import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants/firestore_collections.dart';
import '../core/utils/auth_exceptions.dart';
import '../models/platform_settings_model.dart';
import 'audit_repository.dart';

class PlatformRepository {
  PlatformRepository({
    FirebaseFirestore? firestore,
    AuditRepository? auditRepository,
  }) : _firestore = firestore ?? FirebaseFirestore.instance,
       _audit = auditRepository ?? AuditRepository(firestore: firestore);

  final FirebaseFirestore _firestore;
  final AuditRepository _audit;

  DocumentReference<Map<String, dynamic>> get _settingsDoc => _firestore
      .collection(FirestoreCollections.platform)
      .doc(FirestoreCollections.platformSettingsDoc);

  Future<PlatformSettingsModel> getSettings() async {
    final DocumentSnapshot<Map<String, dynamic>> snap = await _settingsDoc
        .get();
    if (!snap.exists) return PlatformSettingsModel.empty();
    return PlatformSettingsModel.fromDoc(snap);
  }

  Stream<PlatformSettingsModel> watchSettings() {
    return _settingsDoc.snapshots().map((snap) {
      if (!snap.exists) return PlatformSettingsModel.empty();
      return PlatformSettingsModel.fromDoc(snap);
    });
  }

  Future<PlatformSettingsModel> saveSettings(
    PlatformSettingsModel settings, {
    String? actorUid,
    String auditType = 'updatePlatformSettings',
  }) async {
    if (settings.platformFeePercent < 0 || settings.platformFeePercent > 100) {
      throw AuthFailure('Platform fee must be between 0 and 100.');
    }
    final List<String> cities =
        settings.cities
            .map((String c) => c.trim())
            .where((String c) => c.isNotEmpty)
            .toSet()
            .toList()
          ..sort();

    await _settingsDoc.set(
      settings.copyWith(cities: cities).toMap(),
      SetOptions(merge: true),
    );
    if (actorUid != null && actorUid.isNotEmpty) {
      await _audit.record(type: auditType, actorUid: actorUid);
    }
    return getSettings();
  }
}
