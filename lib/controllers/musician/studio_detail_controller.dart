import 'package:flutter/foundation.dart';

import '../../core/constants/app_constants.dart';
import '../../core/utils/auth_exceptions.dart';
import '../../models/recently_viewed_studio.dart';
import '../../models/review_model.dart';
import '../../models/room_model.dart';
import '../../models/studio_model.dart';
import '../../repositories/favorite_repository.dart';
import '../../repositories/recently_viewed_repository.dart';
import '../../repositories/review_repository.dart';
import '../../repositories/studio_repository.dart';

class StudioDetailController extends ChangeNotifier {
  StudioDetailController({
    StudioRepository? studioRepository,
    ReviewRepository? reviewRepository,
    FavoriteRepository? favoriteRepository,
    RecentlyViewedRepository? recentlyViewedRepository,
  }) : _studios = studioRepository ?? StudioRepository(),
       _reviews = reviewRepository ?? ReviewRepository(),
       _favorites = favoriteRepository ?? FavoriteRepository(),
       _recentlyViewed = recentlyViewedRepository ?? RecentlyViewedRepository();

  final StudioRepository _studios;
  final ReviewRepository _reviews;
  final FavoriteRepository _favorites;
  final RecentlyViewedRepository _recentlyViewed;

  bool isLoading = false;
  String? errorMessage;
  StudioModel? studio;
  List<RoomModel> rooms = <RoomModel>[];
  List<ReviewModel> reviews = <ReviewModel>[];
  bool isFavorite = false;
  String? musicianId;

  Future<void> load(String studioId, {String? musicianId}) async {
    this.musicianId = musicianId;
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final StudioModel? found = await _studios.getStudioById(studioId);
      if (found == null || found.status != StudioStatus.approved) {
        throw AuthFailure('Studio is unavailable.');
      }
      studio = found;
      rooms = await _studios.getRoomsForStudio(studioId);
      if (rooms.isEmpty) {
        rooms = (await _studios.getRoomsForStudio(
          studioId,
          activeOnly: false,
        )).where((RoomModel r) => r.isActive).toList();
      }
      try {
        reviews = await _reviews.getForStudio(studioId);
      } catch (_) {
        reviews = <ReviewModel>[];
      }
      if (musicianId != null && musicianId.isNotEmpty) {
        try {
          isFavorite = await _favorites.isFavorite(
            musicianId: musicianId,
            studioId: studioId,
          );
        } catch (_) {
          isFavorite = false;
        }
      }
      try {
        await _recentlyViewed.record(
          RecentlyViewedStudio(
            id: found.id,
            name: found.name,
            city: found.city,
            coverUrl: found.coverImageUrl,
          ),
        );
      } catch (_) {}
    } on AuthFailure catch (error) {
      errorMessage = error.message;
      studio = null;
      rooms = <RoomModel>[];
      reviews = <ReviewModel>[];
    } catch (error) {
      errorMessage = AuthExceptionMapper.messageOf(error);
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> toggleFavorite() async {
    final StudioModel? current = studio;
    final String? uid = musicianId;
    if (current == null || uid == null || uid.isEmpty) return;
    final bool next = !isFavorite;
    isFavorite = next;
    notifyListeners();
    try {
      await _favorites.setFavorite(
        musicianId: uid,
        studioId: current.id,
        favorite: next,
      );
    } catch (error) {
      isFavorite = !next;
      errorMessage = AuthExceptionMapper.messageOf(error);
      notifyListeners();
    }
  }
}
