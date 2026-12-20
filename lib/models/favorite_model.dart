import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/utils/firestore_parsers.dart';

class FavoriteModel {
  const FavoriteModel({
    required this.id,
    required this.musicianId,
    required this.studioId,
    this.createdAt,
  });

  final String id;
  final String musicianId;
  final String studioId;
  final DateTime? createdAt;

  static String docId(String musicianId, String studioId) =>
      '${musicianId}_$studioId';

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'musicianId': musicianId,
      'studioId': studioId,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }

  factory FavoriteModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final Map<String, dynamic> map = doc.data() ?? <String, dynamic>{};
    return FavoriteModel(
      id: doc.id,
      musicianId: map['musicianId'] as String? ?? '',
      studioId: map['studioId'] as String? ?? '',
      createdAt: FirestoreParsers.readTimestamp(map['createdAt']),
    );
  }
}
