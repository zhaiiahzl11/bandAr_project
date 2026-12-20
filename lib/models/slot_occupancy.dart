import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/utils/date_time_utils.dart';
import '../core/utils/firestore_parsers.dart';

/// Public occupancy window derived from slotLocks. Contains no payment PII.
class SlotOccupancy {
  const SlotOccupancy({
    required this.lockId,
    required this.bookingId,
    required this.roomId,
    required this.startAt,
    required this.endAt,
    required this.expiresAt,
    required this.confirmed,
  });

  final String lockId;
  final String bookingId;
  final String roomId;
  final DateTime startAt;
  final DateTime endAt;
  final DateTime expiresAt;
  final bool confirmed;

  bool get isActive => expiresAt.isAfter(DateTime.now().toUtc());

  bool get isBookedSlot => confirmed;

  bool get isPendingSlot => !confirmed;

  factory SlotOccupancy.fromDoc(
    DocumentSnapshot<Map<String, dynamic>> doc, {
    String? timeZone,
  }) {
    final Map<String, dynamic> map = doc.data() ?? <String, dynamic>{};
    final DateTime? reconstructedStart = DateTimeUtils.lockStampToUtc(
      doc.id,
      timeZone: timeZone,
    );
    final DateTime startAt =
        FirestoreParsers.readTimestamp(map['startAt']) ??
        reconstructedStart ??
        DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
    final DateTime endAt =
        FirestoreParsers.readTimestamp(map['endAt']) ??
        (reconstructedStart?.add(const Duration(hours: 1)) ??
            DateTime.fromMillisecondsSinceEpoch(0, isUtc: true));
    return SlotOccupancy(
      lockId: doc.id,
      bookingId: map['bookingId'] as String? ?? '',
      roomId: map['roomId'] as String? ?? '',
      startAt: startAt,
      endAt: endAt,
      expiresAt:
          FirestoreParsers.readTimestamp(map['expiresAt']) ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      confirmed: map['confirmed'] == true,
    );
  }
}
