import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/utils/firestore_parsers.dart';

class ReviewModel {
  const ReviewModel({
    required this.id,
    required this.studioId,
    required this.bookingId,
    required this.musicianId,
    required this.musicianName,
    required this.rating,
    required this.comment,
    this.createdAt,
    this.ownerReply = '',
    this.ownerRepliedAt,
    this.hidden = false,
  });

  final String id;
  final String studioId;
  final String bookingId;
  final String musicianId;
  final String musicianName;
  final int rating;
  final String comment;
  final DateTime? createdAt;
  final String ownerReply;
  final DateTime? ownerRepliedAt;
  final bool hidden;

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'studioId': studioId,
      'bookingId': bookingId,
      'musicianId': musicianId,
      'musicianName': musicianName,
      'rating': rating,
      'comment': comment,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }

  factory ReviewModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final Map<String, dynamic> map = doc.data() ?? <String, dynamic>{};
    return ReviewModel(
      id: doc.id,
      studioId: map['studioId'] as String? ?? '',
      bookingId: map['bookingId'] as String? ?? '',
      musicianId: map['musicianId'] as String? ?? '',
      musicianName: map['musicianName'] as String? ?? '',
      rating: FirestoreParsers.readInt(map['rating'], 5).clamp(1, 5),
      comment: map['comment'] as String? ?? '',
      createdAt: FirestoreParsers.readTimestamp(map['createdAt']),
      ownerReply: map['ownerReply'] as String? ?? '',
      ownerRepliedAt: FirestoreParsers.readTimestamp(map['ownerRepliedAt']),
      hidden: map['hidden'] as bool? ?? false,
    );
  }
}
