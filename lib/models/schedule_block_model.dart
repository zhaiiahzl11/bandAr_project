import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/utils/firestore_parsers.dart';

class ScheduleBlockModel {
  const ScheduleBlockModel({
    required this.id,
    required this.studioId,
    required this.roomId,
    required this.startAt,
    required this.endAt,
    this.reason = '',
    this.seriesId,
  });

  final String id;
  final String studioId;
  final String roomId;
  final DateTime startAt;
  final DateTime endAt;
  final String reason;
  final String? seriesId;

  bool overlaps(DateTime start, DateTime end) {
    return startAt.isBefore(end) && endAt.isAfter(start);
  }

  factory ScheduleBlockModel.fromDoc(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final Map<String, dynamic> map = doc.data() ?? <String, dynamic>{};
    return ScheduleBlockModel(
      id: doc.id,
      studioId: map['studioId'] as String? ?? '',
      roomId: map['roomId'] as String? ?? '',
      startAt:
          FirestoreParsers.readTimestamp(map['startAt']) ??
          DateTime.now().toUtc(),
      endAt:
          FirestoreParsers.readTimestamp(map['endAt']) ??
          DateTime.now().toUtc(),
      reason: map['reason'] as String? ?? '',
      seriesId: map['seriesId'] as String?,
    );
  }
}
