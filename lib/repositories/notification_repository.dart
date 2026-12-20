import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:cloud_functions/cloud_functions.dart';

import '../core/constants/app_constants.dart';
import '../core/constants/firestore_collections.dart';
import '../core/utils/date_time_utils.dart';
import '../models/booking_model.dart';
import '../models/notification_model.dart';
import '../models/user_model.dart';

class NotificationRepository {
  NotificationRepository({
    FirebaseFirestore? firestore,
    FirebaseFunctions? functions,
  }) : _firestore = firestore ?? FirebaseFirestore.instance,
       _functions =
           functions ??
           FirebaseFunctions.instanceFor(region: 'asia-southeast1');

  final FirebaseFirestore _firestore;
  final FirebaseFunctions _functions;

  static const int inboxLimit = 80;

  CollectionReference<Map<String, dynamic>> get notifications =>
      _firestore.collection(FirestoreCollections.notifications);

  Stream<List<NotificationModel>> watchForMusician(
    String musicianId, {
    int? limit,
  }) {
    return _watchQuery(
      notifications.where('musicianId', isEqualTo: musicianId),
      limit: limit ?? inboxLimit,
    );
  }

  Stream<List<NotificationModel>> watchForRecipient(
    String recipientUid, {
    int? limit,
  }) {
    return _watchQuery(
      notifications.where('recipientUid', isEqualTo: recipientUid),
      limit: limit ?? inboxLimit,
    );
  }

  Stream<List<NotificationModel>> watchInbox(UserModel user, {int? limit}) {
    if (user.isMusician) {
      return watchForMusician(user.uid, limit: limit);
    }
    return watchForRecipient(user.uid, limit: limit);
  }

  Stream<List<NotificationModel>> _watchQuery(
    Query<Map<String, dynamic>> query, {
    required int limit,
  }) {
    return query
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map(
          (QuerySnapshot<Map<String, dynamic>> snap) =>
              snap.docs.map(NotificationModel.fromDoc).toList(),
        );
  }

  Future<void> markRead(String notificationId) async {
    await notifications.doc(notificationId).update(<String, dynamic>{
      'read': true,
    });
  }

  Future<void> markAllRead(List<NotificationModel> items) async {
    final List<NotificationModel> unread = items
        .where((NotificationModel item) => !item.read)
        .toList();
    if (unread.isEmpty) return;
    final WriteBatch batch = _firestore.batch();
    for (final NotificationModel item in unread) {
      batch.update(notifications.doc(item.id), <String, dynamic>{'read': true});
    }
    await batch.commit();
  }

  static bool shouldNotify(BookingModel booking) {
    final String musicianId = booking.musicianId.trim();
    return musicianId.isNotEmpty && musicianId != 'walk-in';
  }

  static Map<String, dynamic> payload({
    required BookingModel booking,
    required String type,
    required String title,
    required String message,
    String? paymentId,
    String? recipientUid,
  }) {
    final String inbox = (recipientUid ?? booking.musicianId).trim();
    return <String, dynamic>{
      'musicianId': booking.musicianId,
      'ownerId': booking.ownerId ?? '',
      'recipientUid': inbox,
      'bookingId': booking.id,
      'paymentId': paymentId,
      'type': type,
      'title': title,
      'message': message,
      'read': false,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }

  Future<void> _createOnce({
    required String id,
    required Map<String, dynamic> data,
  }) async {
    final DocumentReference<Map<String, dynamic>> ref = notifications.doc(id);
    final DocumentSnapshot<Map<String, dynamic>> existing = await ref.get();
    if (existing.exists) return;
    await ref.set(data);
  }

  Future<void> createBookingRejected({
    required BookingModel booking,
    required String reason,
  }) async {
    if (!shouldNotify(booking)) return;
    final String trimmed = reason.trim();
    await _createOnce(
      id: '${booking.id}_bookingRejected',
      data: payload(
        booking: booking,
        type: NotificationType.bookingRejected,
        title: 'Booking rejected',
        message: trimmed.isEmpty
            ? '${booking.studioName} rejected your booking.'
            : '${booking.studioName} rejected your booking. Reason: $trimmed',
        paymentId: booking.paymentId,
        recipientUid: booking.musicianId,
      ),
    );
  }

  Future<void> createRequestDecision({
    required BookingModel booking,
    required bool accepted,
    String reason = '',
  }) async {
    if (!shouldNotify(booking)) return;
    final String type = accepted
        ? NotificationType.requestAccepted
        : NotificationType.requestDeclined;
    final String trimmed = reason.trim();
    await _createOnce(
      id: '${booking.id}_$type',
      data: payload(
        booking: booking,
        type: type,
        title: accepted ? 'Request accepted' : 'Request declined',
        message: accepted
            ? '${booking.studioName} accepted your request. Complete payment within ${BookingEngineConstants.holdTtlLabel}.'
            : (trimmed.isEmpty
                  ? '${booking.studioName} declined your request.'
                  : '${booking.studioName} declined your request. Reason: $trimmed'),
        paymentId: booking.paymentId,
        recipientUid: booking.musicianId,
      ),
    );
  }

  Future<void> createNoShow({required BookingModel booking}) async {
    if (!shouldNotify(booking)) return;
    await _createOnce(
      id: '${booking.id}_noShow',
      data: payload(
        booking: booking,
        type: NotificationType.noShow,
        title: 'Marked as no-show',
        message: '${booking.studioName} marked your session as a no-show.',
        paymentId: booking.paymentId,
        recipientUid: booking.musicianId,
      ),
    );
  }

  Future<void> createReviewReply({
    required String musicianId,
    required String ownerId,
    required String bookingId,
    required String studioName,
    required String reply,
  }) async {
    if (musicianId.trim().isEmpty || musicianId == 'walk-in') return;
    await _createOnce(
      id: '${bookingId}_reviewReply',
      data: <String, dynamic>{
        'musicianId': musicianId,
        'ownerId': ownerId,
        'recipientUid': musicianId,
        'bookingId': bookingId,
        'paymentId': null,
        'type': NotificationType.reviewReply,
        'title': 'Studio replied to your review',
        'message': '$studioName replied: $reply',
        'read': false,
        'createdAt': FieldValue.serverTimestamp(),
      },
    );
  }

  Future<void> createOwnerNotice({
    required BookingModel booking,
    required String type,
    required String title,
    required String message,
  }) async {
    final String ownerId = (booking.ownerId ?? '').trim();
    if (ownerId.isEmpty) return;
    try {
      await _createOnce(
        id: '${booking.id}_owner_$type',
        data: payload(
          booking: booking,
          type: type,
          title: title,
          message: message,
          paymentId: booking.paymentId,
          recipientUid: ownerId,
        ),
      );
    } catch (_) {
      // Owner inbox writes are best-effort when Functions are undeployed.
    }
  }

  Future<void> notifyOwnerBookingCreated(BookingModel booking) {
    final bool request = booking.status == BookingStatus.requested;
    return createOwnerNotice(
      booking: booking,
      type: request
          ? NotificationType.bookingRequested
          : NotificationType.bookingCreated,
      title: request ? 'New booking request' : 'New booking hold',
      message: request
          ? '${booking.musicianName} requested ${booking.roomName} at ${booking.studioName}.'
          : '${booking.musicianName} held ${booking.roomName} at ${booking.studioName}.',
    );
  }

  Future<void> notifyOwnerPaymentSubmitted(BookingModel booking) {
    return createOwnerNotice(
      booking: booking,
      type: NotificationType.paymentSubmitted,
      title: 'Payment submitted',
      message:
          '${booking.musicianName} submitted payment for ${booking.studioName}. Review the proof.',
    );
  }

  Future<void> notifyOwnerBookingCancelled({
    required BookingModel booking,
    required String reason,
  }) {
    final String trimmed = reason.trim();
    return createOwnerNotice(
      booking: booking,
      type: NotificationType.bookingCancelled,
      title: 'Booking cancelled',
      message: trimmed.isEmpty
          ? '${booking.musicianName} cancelled a session at ${booking.studioName}.'
          : '${booking.musicianName} cancelled a session at ${booking.studioName}. Reason: $trimmed',
    );
  }

  Future<void> syncSessionReminders({
    required String musicianId,
    required List<BookingModel> bookings,
  }) async {
    try {
      await _functions.httpsCallable('syncMusicianSessionReminders').call();
      return;
    } on FirebaseFunctionsException catch (error) {
      final String code = error.code.toLowerCase();
      if (code != 'not-found' &&
          code != 'unimplemented' &&
          code != 'unavailable') {
        return;
      }
    } catch (_) {
      // Fall through to the client reminder writer.
    }

    final DateTime now = DateTimeUtils.nowUtc();
    final DateTime soon = now.add(const Duration(hours: 24));
    for (final BookingModel booking in bookings) {
      if (booking.musicianId != musicianId) continue;
      if (booking.status != BookingStatus.confirmed) continue;
      if (!booking.startAt.isAfter(now) || booking.startAt.isAfter(soon)) {
        continue;
      }
      try {
        await _createOnce(
          id: '${booking.id}_sessionReminder',
          data: payload(
            booking: booking,
            type: NotificationType.sessionReminder,
            title: 'Session reminder',
            message:
                '${booking.studioName} starts ${DateTimeUtils.formatStudioDateTime(booking.startAt)}.',
            paymentId: booking.paymentId,
            recipientUid: musicianId,
          ),
        );
      } catch (_) {
        // Reminder write is best-effort if rules or network block it.
      }
    }
  }

  Future<void> syncOwnerSessionReminders({
    required String ownerId,
    required List<BookingModel> bookings,
  }) async {
    final DateTime now = DateTimeUtils.nowUtc();
    final DateTime soon = now.add(const Duration(hours: 24));
    for (final BookingModel booking in bookings) {
      if ((booking.ownerId ?? '') != ownerId) continue;
      if (booking.status != BookingStatus.confirmed) continue;
      if (!booking.startAt.isAfter(now) || booking.startAt.isAfter(soon)) {
        continue;
      }
      await createOwnerNotice(
        booking: booking,
        type: NotificationType.ownerSessionReminder,
        title: 'Upcoming session',
        message:
            '${booking.musicianName} is booked in ${booking.roomName} ${DateTimeUtils.formatStudioDateTime(booking.startAt)}.',
      );
    }
  }
}
