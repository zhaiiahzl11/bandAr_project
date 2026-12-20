import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';

import '../core/constants/firestore_collections.dart';
import '../core/utils/auth_exceptions.dart';
import '../core/constants/app_constants.dart';
import '../models/booking_model.dart';
import '../models/review_model.dart';
import '../models/review_report_model.dart';
import '../models/studio_model.dart';
import '../models/user_model.dart';
import 'audit_repository.dart';
import 'notification_repository.dart';

class ReviewRepository {
  ReviewRepository({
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

  CollectionReference<Map<String, dynamic>> get _reviews =>
      _firestore.collection(FirestoreCollections.reviews);

  CollectionReference<Map<String, dynamic>> get _reports =>
      _firestore.collection(FirestoreCollections.reviewReports);

  Future<List<ReviewModel>> getForStudio(
    String studioId, {
    bool includeHidden = false,
  }) async {
    final QuerySnapshot<Map<String, dynamic>> snap = await _reviews
        .where('studioId', isEqualTo: studioId)
        .get();
    final List<ReviewModel> reviews = snap.docs
        .map(ReviewModel.fromDoc)
        .where((ReviewModel review) => includeHidden || !review.hidden)
        .toList();
    reviews.sort((ReviewModel a, ReviewModel b) {
      final DateTime aTime =
          a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final DateTime bTime =
          b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      return bTime.compareTo(aTime);
    });
    return reviews;
  }

  Future<ReviewModel?> getForBooking(String bookingId) async {
    final DocumentSnapshot<Map<String, dynamic>> snap = await _reviews
        .doc(bookingId)
        .get();
    if (!snap.exists) return null;
    return ReviewModel.fromDoc(snap);
  }

  Future<ReviewModel> submit({
    required UserModel musician,
    required BookingModel booking,
    required int rating,
    required String comment,
  }) async {
    if (booking.musicianId != musician.uid) {
      throw AuthFailure('You can only review your own completed session.');
    }
    if (!booking.canReview) {
      throw AuthFailure(
        'Reviews are available after the session is completed.',
      );
    }
    final int stars = rating.clamp(1, 5);
    final String text = comment.trim();
    if (text.length > 800) {
      throw AuthFailure('Review comment is too long.');
    }

    try {
      await _functions.httpsCallable('submitStudioReview').call(
        <String, dynamic>{
          'bookingId': booking.id,
          'rating': stars,
          'comment': text,
        },
      );
    } on FirebaseFunctionsException catch (error) {
      if (!_isCallableUnavailable(error)) {
        throw AuthFailure(error.message ?? 'Could not submit the review.');
      }
      final DocumentSnapshot<Map<String, dynamic>> existing = await _reviews
          .doc(booking.id)
          .get();
      if (existing.exists) {
        throw AuthFailure('This session already has a review.');
      }
      await _reviews
          .doc(booking.id)
          .set(
            ReviewModel(
              id: booking.id,
              studioId: booking.studioId,
              bookingId: booking.id,
              musicianId: musician.uid,
              musicianName: musician.name,
              rating: stars,
              comment: text,
            ).toMap(),
          );
    } catch (error) {
      if (error is AuthFailure) rethrow;
      throw AuthFailure(AuthExceptionMapper.messageOf(error));
    }

    final ReviewModel? created = await getForBooking(booking.id);
    if (created == null) {
      throw AuthFailure('Review could not be loaded.');
    }
    return created;
  }

  Future<void> reply({
    required StudioModel studio,
    required String ownerId,
    required ReviewModel review,
    required String reply,
  }) async {
    if (studio.ownerId != ownerId) {
      throw AuthFailure('You can only reply to reviews for your studio.');
    }
    final String text = reply.trim();
    if (text.isEmpty) {
      throw AuthFailure('A reply is required.');
    }
    if (text.length > 800) {
      throw AuthFailure('Reply is too long.');
    }

    try {
      await _functions.httpsCallable('replyToStudioReview').call(
        <String, dynamic>{'reviewId': review.id, 'reply': text},
      );
    } on FirebaseFunctionsException catch (error) {
      if (!_isCallableUnavailable(error)) {
        throw AuthFailure(error.message ?? 'Could not save the reply.');
      }
      await _reviews.doc(review.id).update(<String, dynamic>{
        'ownerReply': text,
        'ownerRepliedAt': FieldValue.serverTimestamp(),
      });
      try {
        await NotificationRepository().createReviewReply(
          musicianId: review.musicianId,
          ownerId: ownerId,
          bookingId: review.bookingId,
          studioName: studio.name,
          reply: text,
        );
      } catch (_) {}
    }
  }

  Stream<List<ReviewReportModel>> watchReports() {
    return _reports.snapshots().map((QuerySnapshot<Map<String, dynamic>> snap) {
      final List<ReviewReportModel> items = snap.docs
          .map(ReviewReportModel.fromDoc)
          .toList();
      items.sort((ReviewReportModel a, ReviewReportModel b) {
        final DateTime aTime =
            a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final DateTime bTime =
            b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        return bTime.compareTo(aTime);
      });
      return items;
    });
  }

  Future<void> report({
    required UserModel actor,
    required ReviewModel review,
    required String reason,
  }) async {
    if (!actor.isMusician && !actor.isAdmin) {
      throw AuthFailure('Only musicians and studio owners can report reviews.');
    }
    if (review.musicianId == actor.uid) {
      throw AuthFailure('You cannot report your own review.');
    }
    final String text = reason.trim();
    if (text.isEmpty) {
      throw AuthFailure('A report reason is required.');
    }
    if (text.length > 800) {
      throw AuthFailure('Reason is too long.');
    }

    try {
      await _functions.httpsCallable('reportStudioReview').call(
        <String, dynamic>{'reviewId': review.id, 'reason': text},
      );
    } on FirebaseFunctionsException catch (error) {
      if (!_isCallableUnavailable(error)) {
        throw AuthFailure(error.message ?? 'Could not report the review.');
      }
      final String reportId = '${review.id}_${actor.uid}';
      final DocumentSnapshot<Map<String, dynamic>> existing = await _reports
          .doc(reportId)
          .get();
      if (existing.exists) {
        throw AuthFailure('You already reported this review.');
      }
      await _reports.doc(reportId).set(<String, dynamic>{
        'reviewId': review.id,
        'studioId': review.studioId,
        'reporterId': actor.uid,
        'reason': text,
        'status': ReviewReportStatus.open,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (error) {
      if (error is AuthFailure) rethrow;
      throw AuthFailure(AuthExceptionMapper.messageOf(error));
    }
  }

  Future<void> moderate({
    required UserModel actor,
    required ReviewModel review,
    required String action,
  }) async {
    if (!actor.isSuperAdmin || !actor.isActive) {
      throw AuthFailure('Only an active Super Admin can moderate reviews.');
    }
    if (action != 'hide' && action != 'restore' && action != 'dismiss') {
      throw AuthFailure('Choose hide, restore, or dismiss.');
    }

    try {
      await _functions.httpsCallable('moderateStudioReview').call(
        <String, dynamic>{'reviewId': review.id, 'action': action},
      );
    } on FirebaseFunctionsException catch (error) {
      if (!_isCallableUnavailable(error)) {
        throw AuthFailure(error.message ?? 'Could not moderate the review.');
      }
      if (action == 'hide' || action == 'restore') {
        await _reviews.doc(review.id).update(<String, dynamic>{
          'hidden': action == 'hide',
          'moderatedBy': actor.uid,
          'moderatedAt': FieldValue.serverTimestamp(),
        });
        await _refreshStudioRating(review.studioId);
      }
      final QuerySnapshot<Map<String, dynamic>> reports = await _reports
          .where('reviewId', isEqualTo: review.id)
          .where('status', isEqualTo: ReviewReportStatus.open)
          .get();
      final String nextStatus = action == 'dismiss'
          ? ReviewReportStatus.dismissed
          : ReviewReportStatus.actioned;
      for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
          in reports.docs) {
        await doc.reference.update(<String, dynamic>{
          'status': nextStatus,
          'moderatedBy': actor.uid,
          'moderatedAt': FieldValue.serverTimestamp(),
        });
      }
      await _audit.record(
        type: 'moderateStudioReview',
        actorUid: actor.uid,
        studioId: review.studioId,
        status: action,
      );
    } catch (error) {
      if (error is AuthFailure) rethrow;
      throw AuthFailure(AuthExceptionMapper.messageOf(error));
    }
  }

  Future<void> _refreshStudioRating(String studioId) async {
    final QuerySnapshot<Map<String, dynamic>> snap = await _reviews
        .where('studioId', isEqualTo: studioId)
        .get();
    double total = 0;
    int count = 0;
    for (final QueryDocumentSnapshot<Map<String, dynamic>> doc in snap.docs) {
      final ReviewModel review = ReviewModel.fromDoc(doc);
      if (review.hidden) continue;
      total += review.rating;
      count += 1;
    }
    await _firestore
        .collection(FirestoreCollections.studios)
        .doc(studioId)
        .update(<String, dynamic>{
          'averageRating': count == 0 ? 0 : total / count,
          'reviewCount': count,
          'updatedAt': FieldValue.serverTimestamp(),
        });
  }

  bool _isCallableUnavailable(FirebaseFunctionsException error) {
    final String code = error.code.toLowerCase();
    return code == 'not-found' ||
        code == 'unimplemented' ||
        code == 'unavailable';
  }
}
