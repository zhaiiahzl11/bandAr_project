import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';

import '../core/constants/app_constants.dart';
import '../core/constants/firestore_collections.dart';
import '../core/utils/auth_exceptions.dart';
import '../models/booking_model.dart';
import '../models/dispute_model.dart';
import '../models/user_model.dart';
import 'audit_repository.dart';

class DisputeRepository {
  DisputeRepository({
    FirebaseFirestore? firestore,
    FirebaseFunctions? functions,
    AuditRepository? auditRepository,
  }) : _firestore = firestore ?? FirebaseFirestore.instance,
       _functions =
           functions ??
           FirebaseFunctions.instanceFor(region: 'asia-southeast1'),
       _audit = auditRepository ?? AuditRepository(firestore: firestore);

  final FirebaseFirestore _firestore;
  final FirebaseFunctions _functions;
  final AuditRepository _audit;

  CollectionReference<Map<String, dynamic>> get _disputes =>
      _firestore.collection(FirestoreCollections.disputes);

  Stream<List<DisputeModel>> watchAll() {
    return _disputes.snapshots().map((
      QuerySnapshot<Map<String, dynamic>> snap,
    ) {
      final List<DisputeModel> items = snap.docs
          .map(DisputeModel.fromDoc)
          .toList();
      items.sort((DisputeModel a, DisputeModel b) {
        final DateTime aTime =
            a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final DateTime bTime =
            b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        return bTime.compareTo(aTime);
      });
      return items;
    });
  }

  Future<void> open({
    required UserModel actor,
    required BookingModel booking,
    required String reason,
  }) async {
    final String text = reason.trim();
    if (text.isEmpty) {
      throw AuthFailure('A dispute reason is required.');
    }
    if (text.length > 800) {
      throw AuthFailure('Reason is too long.');
    }
    final bool isMusician = actor.isMusician && booking.musicianId == actor.uid;
    final bool isOwner = actor.isAdmin && booking.ownerId == actor.uid;
    if (!isMusician && !isOwner) {
      throw AuthFailure('You can only dispute your own booking.');
    }

    try {
      await _functions.httpsCallable('openBookingDispute').call(
        <String, dynamic>{'bookingId': booking.id, 'reason': text},
      );
    } on FirebaseFunctionsException catch (error) {
      if (!_isCallableUnavailable(error)) {
        throw AuthFailure(error.message ?? 'Could not open the dispute.');
      }
      final QuerySnapshot<Map<String, dynamic>> existing = await _disputes
          .where('bookingId', isEqualTo: booking.id)
          .where('status', isEqualTo: DisputeStatus.open)
          .limit(1)
          .get();
      if (existing.docs.isNotEmpty) {
        throw AuthFailure('This booking already has an open dispute.');
      }
      await _disputes.add(<String, dynamic>{
        'bookingId': booking.id,
        'studioId': booking.studioId,
        'studioName': booking.studioName,
        'musicianId': booking.musicianId,
        'ownerId': booking.ownerId ?? '',
        'openedBy': actor.uid,
        'openedByRole': actor.role,
        'reason': text,
        'status': DisputeStatus.open,
        'resolution': '',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (error) {
      if (error is AuthFailure) rethrow;
      throw AuthFailure(AuthExceptionMapper.messageOf(error));
    }
  }

  Future<void> resolve({
    required UserModel actor,
    required DisputeModel dispute,
    required String status,
    required String resolution,
  }) async {
    if (!actor.isSuperAdmin || !actor.isActive) {
      throw AuthFailure('Only an active Super Admin can resolve disputes.');
    }
    if (status != DisputeStatus.resolved && status != DisputeStatus.dismissed) {
      throw AuthFailure('Choose resolve or dismiss.');
    }
    final String text = resolution.trim();
    if (text.isEmpty) {
      throw AuthFailure('A resolution note is required.');
    }

    try {
      await _functions.httpsCallable('resolveBookingDispute').call(
        <String, dynamic>{
          'disputeId': dispute.id,
          'status': status,
          'resolution': text,
        },
      );
    } on FirebaseFunctionsException catch (error) {
      if (!_isCallableUnavailable(error)) {
        throw AuthFailure(error.message ?? 'Could not update the dispute.');
      }
      await _disputes.doc(dispute.id).update(<String, dynamic>{
        'status': status,
        'resolution': text,
        'resolvedBy': actor.uid,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      await _audit.record(
        type: 'resolveBookingDispute',
        actorUid: actor.uid,
        bookingId: dispute.bookingId,
        studioId: dispute.studioId,
        status: status,
        reason: text,
      );
    } catch (error) {
      if (error is AuthFailure) rethrow;
      throw AuthFailure(AuthExceptionMapper.messageOf(error));
    }
  }

  bool _isCallableUnavailable(FirebaseFunctionsException error) {
    final String code = error.code.toLowerCase();
    return code == 'not-found' ||
        code == 'unimplemented' ||
        code == 'unavailable';
  }
}
