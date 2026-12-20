import 'package:cloud_firestore/cloud_firestore.dart';

class NotificationModel {
  const NotificationModel({
    required this.id,
    required this.musicianId,
    required this.ownerId,
    required this.bookingId,
    required this.type,
    required this.title,
    required this.message,
    required this.read,
    this.recipientUid,
    this.paymentId,
    this.createdAt,
  });

  final String id;
  final String musicianId;
  final String ownerId;
  final String bookingId;
  final String type;
  final String title;
  final String message;
  final bool read;
  final String? recipientUid;
  final String? paymentId;
  final DateTime? createdAt;

  /// Inbox owner. Older musician notices omit [recipientUid].
  String get inboxUid {
    final String value = (recipientUid ?? '').trim();
    return value.isEmpty ? musicianId : value;
  }

  bool get isOwnerNotice => inboxUid.isNotEmpty && inboxUid == ownerId;

  factory NotificationModel.fromDoc(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final Map<String, dynamic> map = doc.data() ?? <String, dynamic>{};
    return NotificationModel(
      id: doc.id,
      musicianId: map['musicianId'] as String? ?? '',
      ownerId: map['ownerId'] as String? ?? '',
      bookingId: map['bookingId'] as String? ?? '',
      type: map['type'] as String? ?? '',
      title: map['title'] as String? ?? '',
      message: map['message'] as String? ?? '',
      read: map['read'] as bool? ?? false,
      recipientUid: map['recipientUid'] as String?,
      paymentId: map['paymentId'] as String?,
      createdAt: map['createdAt'] is Timestamp
          ? (map['createdAt'] as Timestamp).toDate()
          : null,
    );
  }
}
