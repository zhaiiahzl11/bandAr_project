import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants/app_constants.dart';
import '../core/constants/firestore_collections.dart';
import '../core/utils/auth_exceptions.dart';
import '../core/utils/date_time_utils.dart';
import '../core/utils/firestore_parsers.dart';
import '../models/booking_model.dart';
import '../models/payment_model.dart';
import 'booking_repository.dart';
import 'notification_repository.dart';
import 'studio_repository.dart';

class PaymentRepository {
  PaymentRepository({
    FirebaseFirestore? firestore,
    BookingRepository? bookingRepository,
    StudioRepository? studioRepository,
  }) : _firestore = firestore ?? FirebaseFirestore.instance,
       _bookings = bookingRepository ?? BookingRepository(),
       _studios = studioRepository ?? StudioRepository();

  final FirebaseFirestore _firestore;
  final BookingRepository _bookings;
  final StudioRepository _studios;
  final NotificationRepository _notifications = NotificationRepository();

  Future<String?> _studioTimeZone(String studioId) async {
    final studio = await _studios.getStudioById(studioId);
    return studio?.timezone;
  }

  CollectionReference<Map<String, dynamic>> get _payments =>
      _firestore.collection(FirestoreCollections.payments);

  Future<PaymentModel?> getByBookingId(String bookingId) async {
    final QuerySnapshot<Map<String, dynamic>> snap = await _payments
        .where('bookingId', isEqualTo: bookingId)
        .get();
    if (snap.docs.isEmpty) return null;
    final List<PaymentModel> payments = snap.docs
        .map(PaymentModel.fromDoc)
        .toList();
    payments.sort((PaymentModel a, PaymentModel b) {
      final DateTime aTime =
          a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final DateTime bTime =
          b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      return bTime.compareTo(aTime);
    });
    return payments.first;
  }

  Future<PaymentModel?> getById(String paymentId) async {
    final DocumentSnapshot<Map<String, dynamic>> snap = await _payments
        .doc(paymentId)
        .get();
    if (!snap.exists) return null;
    return PaymentModel.fromDoc(snap);
  }

  /// Submits GCash/Maya proof. Never marks the payment paid.
  Future<PaymentModel> submitOnlinePayment({
    required BookingModel booking,
    required String method,
    required String referenceNumber,
    required String proofUrl,
  }) async {
    if (!PaymentMethod.isOnline(method)) {
      throw AuthFailure('Online bookings must be paid with GCash or Maya.');
    }
    final String reference = referenceNumber.trim();
    if (reference.length < 4) {
      throw AuthFailure('Enter the payment reference number.');
    }
    if (!proofUrl.startsWith('https://')) {
      throw AuthFailure('Upload a screenshot of the payment transaction.');
    }

    final BookingModel? latestBooking = await _bookings.getById(booking.id);
    if (latestBooking == null) {
      throw AuthFailure('Booking not found.');
    }
    if (!latestBooking.awaitsPaymentProof) {
      throw AuthFailure('This booking is not waiting for payment proof.');
    }
    if (latestBooking.status == BookingStatus.awaitingPayment &&
        latestBooking.isHoldExpired) {
      await _bookings.expireHold(latestBooking);
      throw AuthFailure(
        'This booking hold expired (${BookingEngineConstants.holdTtlLabel}). '
        'Please book again.',
      );
    }

    final DocumentReference<Map<String, dynamic>> paymentRef = _payments.doc();
    final DocumentReference<Map<String, dynamic>> bookingRef = _bookings
        .bookingsRef
        .doc(booking.id);
    final List<String> lockIds = _bookings.lockIdsForRange(
      roomId: latestBooking.roomId,
      startAt: latestBooking.startAt,
      hours: latestBooking.hours,
      timeZone: await _studioTimeZone(latestBooking.studioId),
    );

    try {
      await _firestore.runTransaction((Transaction transaction) async {
        final DocumentSnapshot<Map<String, dynamic>> bookingSnap =
            await transaction.get(bookingRef);
        if (!bookingSnap.exists) {
          throw AuthFailure('Booking no longer exists.');
        }
        final BookingModel latest = BookingModel.fromDoc(bookingSnap);
        if (!latest.awaitsPaymentProof) {
          throw AuthFailure('This booking is not waiting for payment proof.');
        }
        if (latest.status == BookingStatus.awaitingPayment &&
            latest.isHoldExpired) {
          throw AuthFailure('This booking hold expired. Please book again.');
        }

        final DateTime now = DateTimeUtils.nowUtc();
        for (final String lockId in lockIds) {
          final DocumentSnapshot<Map<String, dynamic>> lockSnap =
              await transaction.get(
                _firestore
                    .collection(FirestoreCollections.slotLocks)
                    .doc(lockId),
              );
          if (!lockSnap.exists) continue;
          final Map<String, dynamic> lock =
              lockSnap.data() ?? <String, dynamic>{};
          final String? existingBookingId = lock['bookingId'] as String?;
          final DateTime? lockExpires = FirestoreParsers.readTimestamp(
            lock['expiresAt'],
          );
          final bool heldByOther =
              existingBookingId != null &&
              existingBookingId != latest.id &&
              lockExpires != null &&
              lockExpires.isAfter(now);
          if (heldByOther) {
            throw AuthFailure(
              'That time slot is no longer available. Please book again.',
            );
          }
        }

        transaction.set(
          paymentRef,
          PaymentModel(
            id: paymentRef.id,
            bookingId: latest.id,
            musicianId: latest.musicianId,
            ownerId: latest.ownerId,
            studioId: latest.studioId,
            amount: latest.total,
            method: method,
            status: PaymentStatus.pendingVerification,
            referenceNumber: reference,
            proofUrl: proofUrl,
            source: 'online',
          ).toMap(forCreate: true),
        );

        transaction.update(bookingRef, <String, dynamic>{
          'status': BookingStatus.pendingVerification,
          'paymentId': paymentRef.id,
          'paymentStatus': PaymentStatus.pendingVerification,
          'paymentMethod': method,
          'paymentReference': reference,
          'paymentProofUrl': proofUrl,
          'paymentRejectionReason': null,
          'holdExpiresAt': Timestamp.fromDate(latest.endAt.toUtc()),
          'updatedAt': FieldValue.serverTimestamp(),
        });

        for (final String lockId in lockIds) {
          transaction.set(
            _firestore.collection(FirestoreCollections.slotLocks).doc(lockId),
            <String, dynamic>{
              'bookingId': latest.id,
              'roomId': latest.roomId,
              'studioId': latest.studioId,
              'musicianId': latest.musicianId,
              'startAt': Timestamp.fromDate(latest.startAt.toUtc()),
              'endAt': Timestamp.fromDate(latest.endAt.toUtc()),
              'expiresAt': Timestamp.fromDate(latest.endAt.toUtc()),
              'confirmed': false,
              'updatedAt': FieldValue.serverTimestamp(),
            },
            SetOptions(merge: true),
          );
        }
      });
    } on AuthFailure {
      rethrow;
    } catch (error) {
      throw AuthFailure(AuthExceptionMapper.messageOf(error));
    }

    final DocumentSnapshot<Map<String, dynamic>> snap = await paymentRef.get();
    final BookingModel? updatedBooking = await _bookings.getById(booking.id);
    if (updatedBooking != null) {
      await _notifications.notifyOwnerPaymentSubmitted(updatedBooking);
    }
    return PaymentModel.fromDoc(snap);
  }

  Future<void> approvePayment({
    required BookingModel booking,
    required String ownerId,
  }) async {
    if (booking.ownerId != ownerId) {
      throw AuthFailure('You can only verify payments for your own studio.');
    }
    if (booking.status != BookingStatus.pendingVerification) {
      throw AuthFailure('This payment is not waiting for verification.');
    }
    final String? paymentId = booking.paymentId;
    if (paymentId == null || paymentId.isEmpty) {
      throw AuthFailure('Payment proof was not found for this booking.');
    }

    final DocumentReference<Map<String, dynamic>> paymentRef = _payments.doc(
      paymentId,
    );
    final DocumentReference<Map<String, dynamic>> bookingRef = _bookings
        .bookingsRef
        .doc(booking.id);
    final List<String> lockIds = _bookings.lockIdsForRange(
      roomId: booking.roomId,
      startAt: booking.startAt,
      hours: booking.hours,
      timeZone: await _studioTimeZone(booking.studioId),
    );
    final DocumentReference<Map<String, dynamic>> paymentApprovedRef =
        _notifications.notifications.doc('${paymentId}_paymentApproved');
    final DocumentReference<Map<String, dynamic>> bookingAcceptedRef =
        _notifications.notifications.doc('${paymentId}_bookingAccepted');

    try {
      await _firestore.runTransaction((Transaction transaction) async {
        final DocumentSnapshot<Map<String, dynamic>> bookingSnap =
            await transaction.get(bookingRef);
        final DocumentSnapshot<Map<String, dynamic>> paymentSnap =
            await transaction.get(paymentRef);
        final DocumentSnapshot<Map<String, dynamic>> paymentApprovedSnap =
            await transaction.get(paymentApprovedRef);
        final DocumentSnapshot<Map<String, dynamic>> bookingAcceptedSnap =
            await transaction.get(bookingAcceptedRef);
        final List<DocumentSnapshot<Map<String, dynamic>>> lockSnaps =
            <DocumentSnapshot<Map<String, dynamic>>>[];
        for (final String lockId in lockIds) {
          lockSnaps.add(
            await transaction.get(
              _firestore.collection(FirestoreCollections.slotLocks).doc(lockId),
            ),
          );
        }
        if (!bookingSnap.exists || !paymentSnap.exists) {
          throw AuthFailure('Payment proof was not found for this booking.');
        }
        final BookingModel latest = BookingModel.fromDoc(bookingSnap);
        final PaymentModel payment = PaymentModel.fromDoc(paymentSnap);
        if (latest.ownerId != ownerId) {
          throw AuthFailure(
            'You can only verify payments for your own studio.',
          );
        }
        if (latest.status != BookingStatus.pendingVerification ||
            payment.status != PaymentStatus.pendingVerification) {
          throw AuthFailure('This payment is not waiting for verification.');
        }
        if (payment.amount != latest.total) {
          throw AuthFailure('Payment amount does not match the booking total.');
        }

        transaction.update(paymentRef, <String, dynamic>{
          'status': PaymentStatus.verified,
          'reviewedBy': ownerId,
          'reviewedAt': FieldValue.serverTimestamp(),
          'rejectionReason': null,
        });
        transaction.update(bookingRef, <String, dynamic>{
          'status': BookingStatus.confirmed,
          'paymentStatus': PaymentStatus.verified,
          'paidAt': FieldValue.serverTimestamp(),
          'holdExpiresAt': Timestamp.fromDate(latest.endAt.toUtc()),
          'updatedAt': FieldValue.serverTimestamp(),
        });
        for (int i = 0; i < lockIds.length; i++) {
          final DocumentSnapshot<Map<String, dynamic>> lockSnap = lockSnaps[i];
          if (!lockSnap.exists) continue;
          final String? lockBookingId =
              lockSnap.data()?['bookingId'] as String?;
          if (lockBookingId != latest.id) continue;
          transaction.set(
            _firestore
                .collection(FirestoreCollections.slotLocks)
                .doc(lockIds[i]),
            <String, dynamic>{
              'confirmed': true,
              'expiresAt': Timestamp.fromDate(latest.endAt.toUtc()),
              'updatedAt': FieldValue.serverTimestamp(),
            },
            SetOptions(merge: true),
          );
        }

        if (NotificationRepository.shouldNotify(latest)) {
          if (!paymentApprovedSnap.exists) {
            transaction.set(
              paymentApprovedRef,
              NotificationRepository.payload(
                booking: latest,
                type: NotificationType.paymentApproved,
                title: 'Payment approved',
                message:
                    'Your ${PaymentMethod.label(payment.method)} payment for ${latest.studioName} was verified.',
                paymentId: paymentId,
              ),
            );
          }
          if (!bookingAcceptedSnap.exists) {
            transaction.set(
              bookingAcceptedRef,
              NotificationRepository.payload(
                booking: latest,
                type: NotificationType.bookingAccepted,
                title: 'Booking accepted',
                message:
                    '${latest.studioName} accepted your booking for ${latest.roomName}.',
                paymentId: paymentId,
              ),
            );
          }
        }
      });
    } on AuthFailure {
      rethrow;
    } catch (error) {
      throw AuthFailure(AuthExceptionMapper.messageOf(error));
    }
  }

  Future<void> rejectPayment({
    required BookingModel booking,
    required String ownerId,
    required String reason,
  }) async {
    if (booking.ownerId != ownerId) {
      throw AuthFailure('You can only verify payments for your own studio.');
    }
    if (booking.status != BookingStatus.pendingVerification) {
      throw AuthFailure('This payment is not waiting for verification.');
    }
    final String trimmed = reason.trim();
    if (trimmed.isEmpty) {
      throw AuthFailure('A rejection reason is required.');
    }
    final String? paymentId = booking.paymentId;
    if (paymentId == null || paymentId.isEmpty) {
      throw AuthFailure('Payment proof was not found for this booking.');
    }

    final DocumentReference<Map<String, dynamic>> paymentRef = _payments.doc(
      paymentId,
    );
    final DocumentReference<Map<String, dynamic>> bookingRef = _bookings
        .bookingsRef
        .doc(booking.id);
    final List<String> lockIds = _bookings.lockIdsForRange(
      roomId: booking.roomId,
      startAt: booking.startAt,
      hours: booking.hours,
      timeZone: await _studioTimeZone(booking.studioId),
    );
    final DocumentReference<Map<String, dynamic>> paymentRejectedRef =
        _notifications.notifications.doc('${paymentId}_paymentRejected');
    final DocumentReference<Map<String, dynamic>> bookingRejectedRef =
        _notifications.notifications.doc('${paymentId}_bookingRejected');

    try {
      await _firestore.runTransaction((Transaction transaction) async {
        final DocumentSnapshot<Map<String, dynamic>> bookingSnap =
            await transaction.get(bookingRef);
        final DocumentSnapshot<Map<String, dynamic>> paymentSnap =
            await transaction.get(paymentRef);
        final DocumentSnapshot<Map<String, dynamic>> paymentRejectedSnap =
            await transaction.get(paymentRejectedRef);
        final DocumentSnapshot<Map<String, dynamic>> bookingRejectedSnap =
            await transaction.get(bookingRejectedRef);
        if (!bookingSnap.exists || !paymentSnap.exists) {
          throw AuthFailure('Payment proof was not found for this booking.');
        }
        final BookingModel latest = BookingModel.fromDoc(bookingSnap);
        final PaymentModel payment = PaymentModel.fromDoc(paymentSnap);
        if (latest.ownerId != ownerId) {
          throw AuthFailure(
            'You can only verify payments for your own studio.',
          );
        }
        if (latest.status != BookingStatus.pendingVerification ||
            payment.status != PaymentStatus.pendingVerification) {
          throw AuthFailure('This payment is not waiting for verification.');
        }

        final List<DocumentSnapshot<Map<String, dynamic>>> lockSnaps =
            <DocumentSnapshot<Map<String, dynamic>>>[];
        for (final String lockId in lockIds) {
          lockSnaps.add(
            await transaction.get(
              _firestore.collection(FirestoreCollections.slotLocks).doc(lockId),
            ),
          );
        }

        transaction.update(paymentRef, <String, dynamic>{
          'status': PaymentStatus.rejected,
          'rejectionReason': trimmed,
          'reviewedBy': ownerId,
          'reviewedAt': FieldValue.serverTimestamp(),
        });
        transaction.update(bookingRef, <String, dynamic>{
          'status': BookingStatus.paymentRejected,
          'paymentStatus': PaymentStatus.rejected,
          'paymentRejectionReason': trimmed,
          'updatedAt': FieldValue.serverTimestamp(),
        });
        for (int i = 0; i < lockIds.length; i++) {
          final DocumentSnapshot<Map<String, dynamic>> lockSnap = lockSnaps[i];
          if (!lockSnap.exists) continue;
          final String? lockBookingId =
              lockSnap.data()?['bookingId'] as String?;
          if (lockBookingId == latest.id) {
            transaction.delete(
              _firestore
                  .collection(FirestoreCollections.slotLocks)
                  .doc(lockIds[i]),
            );
          }
        }

        if (NotificationRepository.shouldNotify(latest)) {
          if (!paymentRejectedSnap.exists) {
            transaction.set(
              paymentRejectedRef,
              NotificationRepository.payload(
                booking: latest,
                type: NotificationType.paymentRejected,
                title: 'Payment rejected',
                message:
                    'Your ${PaymentMethod.label(payment.method)} payment for ${latest.studioName} was rejected. Reason: $trimmed',
                paymentId: paymentId,
              ),
            );
          }
          if (!bookingRejectedSnap.exists) {
            transaction.set(
              bookingRejectedRef,
              NotificationRepository.payload(
                booking: latest,
                type: NotificationType.bookingRejected,
                title: 'Booking rejected',
                message:
                    '${latest.studioName} rejected your booking. Reason: $trimmed',
                paymentId: paymentId,
              ),
            );
          }
        }
      });
    } on AuthFailure {
      rethrow;
    } catch (error) {
      throw AuthFailure(AuthExceptionMapper.messageOf(error));
    }
  }
}
