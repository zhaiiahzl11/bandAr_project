import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants/firestore_collections.dart';
import '../core/utils/auth_exceptions.dart';
import '../models/favorite_model.dart';

class FavoriteRepository {
  FavoriteRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _favorites =>
      _firestore.collection(FirestoreCollections.favorites);

  Stream<List<FavoriteModel>> watchForMusician(String musicianId) {
    return _favorites
        .where('musicianId', isEqualTo: musicianId)
        .snapshots()
        .map(
          (QuerySnapshot<Map<String, dynamic>> snap) =>
              snap.docs.map(FavoriteModel.fromDoc).toList(),
        );
  }

  Future<Set<String>> studioIdsForMusician(String musicianId) async {
    final QuerySnapshot<Map<String, dynamic>> snap = await _favorites
        .where('musicianId', isEqualTo: musicianId)
        .get();
    return snap.docs
        .map((QueryDocumentSnapshot<Map<String, dynamic>> doc) {
          return FavoriteModel.fromDoc(doc).studioId;
        })
        .where((String id) => id.isNotEmpty)
        .toSet();
  }

  Future<bool> isFavorite({
    required String musicianId,
    required String studioId,
  }) async {
    final DocumentSnapshot<Map<String, dynamic>> snap = await _favorites
        .doc(FavoriteModel.docId(musicianId, studioId))
        .get();
    return snap.exists;
  }

  Future<void> setFavorite({
    required String musicianId,
    required String studioId,
    required bool favorite,
  }) async {
    final DocumentReference<Map<String, dynamic>> ref = _favorites.doc(
      FavoriteModel.docId(musicianId, studioId),
    );
    try {
      if (favorite) {
        await ref.set(
          FavoriteModel(
            id: ref.id,
            musicianId: musicianId,
            studioId: studioId,
          ).toMap(),
        );
      } else {
        await ref.delete();
      }
    } catch (error) {
      throw AuthFailure(AuthExceptionMapper.messageOf(error));
    }
  }
}
