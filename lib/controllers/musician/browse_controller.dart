import 'package:flutter/foundation.dart';

import '../../core/utils/auth_exceptions.dart';
import '../../core/utils/availability_utils.dart';
import '../../core/utils/date_time_utils.dart';
import '../../core/utils/geo_utils.dart';
import '../../core/utils/location_utils.dart';
import '../../models/equipment_addon_model.dart';
import '../../models/platform_settings_model.dart';
import '../../models/room_model.dart';
import '../../models/schedule_block_model.dart';
import '../../models/slot_occupancy.dart';
import '../../models/recently_viewed_studio.dart';
import '../../models/studio_model.dart';
import '../../repositories/booking_repository.dart';
import '../../repositories/favorite_repository.dart';
import '../../repositories/platform_repository.dart';
import '../../repositories/recently_viewed_repository.dart';
import '../../repositories/studio_repository.dart';

enum BrowseSort { price, rating, distance }

class StudioSearchResult {
  const StudioSearchResult({
    required this.studio,
    required this.matchingRooms,
    required this.lowestRate,
    this.distanceKm,
    this.isFavorite = false,
  });

  final StudioModel studio;
  final List<RoomModel> matchingRooms;
  final double lowestRate;
  final double? distanceKm;
  final bool isFavorite;
}

class BrowseController extends ChangeNotifier {
  BrowseController({
    StudioRepository? studioRepository,
    BookingRepository? bookingRepository,
    PlatformRepository? platformRepository,
    FavoriteRepository? favoriteRepository,
    RecentlyViewedRepository? recentlyViewedRepository,
  }) : _studios = studioRepository ?? StudioRepository(),
       _bookings = bookingRepository ?? BookingRepository(),
       _platform = platformRepository ?? PlatformRepository(),
       _favorites = favoriteRepository ?? FavoriteRepository(),
       _recentlyViewed = recentlyViewedRepository ?? RecentlyViewedRepository();

  final StudioRepository _studios;
  final BookingRepository _bookings;
  final PlatformRepository _platform;
  final FavoriteRepository _favorites;
  final RecentlyViewedRepository _recentlyViewed;

  bool isLoading = false;
  bool isLocating = false;
  String? errorMessage;
  List<StudioSearchResult> results = <StudioSearchResult>[];
  List<String> availableCities = <String>[];
  PlatformSettingsModel settings = PlatformSettingsModel.empty();
  Set<String> favoriteStudioIds = <String>{};
  List<RecentlyViewedStudio> recentlyViewed = <RecentlyViewedStudio>[];
  String? musicianId;

  DateTime selectedDate = DateTime.now().add(const Duration(days: 1));

  /// Off by default so approved studios still appear before a date chip is set.
  bool dateFilterEnabled = false;
  String city = '';
  String query = '';
  double? maxHourlyRate;
  double? minRating;
  String equipmentQuery = '';
  double? maxDistanceKm;
  int? startHour;
  bool favoritesOnly = false;
  bool showMap = false;
  BrowseSort sort = BrowseSort.price;
  GeoPoint? userLocation;

  Future<void> loadFilters({String? musicianId}) async {
    this.musicianId = musicianId;
    try {
      settings = await _platform.getSettings();
      availableCities = await _studios.getApprovedCities();
      if (musicianId != null && musicianId.isNotEmpty) {
        favoriteStudioIds = await _favorites.studioIdsForMusician(musicianId);
      }
      await reloadRecentlyViewed();
      notifyListeners();
      await search();
    } catch (error) {
      errorMessage = AuthExceptionMapper.messageOf(error);
      notifyListeners();
    }
  }

  void setDate(DateTime date) {
    selectedDate = date;
    dateFilterEnabled = true;
    notifyListeners();
  }

  void clearDateFilter() {
    dateFilterEnabled = false;
    startHour = null;
    notifyListeners();
  }

  void setCity(String value) {
    city = value.trim();
    notifyListeners();
  }

  void setQuery(String value) {
    query = value.trim();
    notifyListeners();
  }

  void setMaxHourlyRate(double? value) {
    maxHourlyRate = value;
    notifyListeners();
  }

  void setMinRating(double? value) {
    minRating = value;
    notifyListeners();
  }

  void setEquipmentQuery(String value) {
    equipmentQuery = value.trim();
    notifyListeners();
  }

  void setMaxDistanceKm(double? value) {
    maxDistanceKm = value;
    notifyListeners();
  }

  void setStartHour(int? value) {
    startHour = value;
    notifyListeners();
  }

  void setFavoritesOnly(bool value) {
    favoritesOnly = value;
    notifyListeners();
  }

  void setSort(BrowseSort value) {
    sort = value;
    notifyListeners();
  }

  void toggleMap() {
    showMap = !showMap;
    notifyListeners();
  }

  void setShowMap(bool value) {
    showMap = value;
    notifyListeners();
  }

  Future<void> reloadRecentlyViewed() async {
    recentlyViewed = await _recentlyViewed.load();
    notifyListeners();
  }

  Future<void> useMyLocation() async {
    isLocating = true;
    notifyListeners();
    userLocation = await LocationUtils.currentPoint();
    isLocating = false;
    if (userLocation == null) {
      errorMessage =
          'Location is unavailable. Distance filters need location permission.';
    } else if (sort == BrowseSort.price && maxDistanceKm != null) {
      sort = BrowseSort.distance;
    }
    notifyListeners();
    await search();
  }

  Future<void> toggleFavorite(String studioId) async {
    final String? uid = musicianId;
    if (uid == null || uid.isEmpty) return;
    final bool next = !favoriteStudioIds.contains(studioId);
    if (next) {
      favoriteStudioIds.add(studioId);
    } else {
      favoriteStudioIds.remove(studioId);
    }
    notifyListeners();
    try {
      await _favorites.setFavorite(
        musicianId: uid,
        studioId: studioId,
        favorite: next,
      );
      if (favoritesOnly) {
        await search();
      } else {
        results = results
            .map(
              (StudioSearchResult result) => StudioSearchResult(
                studio: result.studio,
                matchingRooms: result.matchingRooms,
                lowestRate: result.lowestRate,
                distanceKm: result.distanceKm,
                isFavorite: favoriteStudioIds.contains(result.studio.id),
              ),
            )
            .toList();
        notifyListeners();
      }
    } catch (error) {
      if (next) {
        favoriteStudioIds.remove(studioId);
      } else {
        favoriteStudioIds.add(studioId);
      }
      errorMessage = AuthExceptionMapper.messageOf(error);
      notifyListeners();
    }
  }

  Future<void> search() async {
    isLoading = true;
    errorMessage = null;
    results = <StudioSearchResult>[];
    notifyListeners();

    try {
      final List<StudioModel> studios = await _studios.getApprovedStudios(
        city: city.isEmpty ? null : city,
      );
      final List<StudioSearchResult> matched = <StudioSearchResult>[];
      final String q = query.toLowerCase();
      final String equipment = equipmentQuery.toLowerCase();

      for (final StudioModel studio in studios) {
        if (favoritesOnly && !favoriteStudioIds.contains(studio.id)) {
          continue;
        }
        if (minRating != null && studio.averageRating < minRating!) {
          continue;
        }
        if (q.isNotEmpty) {
          final bool hits =
              studio.name.toLowerCase().contains(q) ||
              studio.city.toLowerCase().contains(q) ||
              studio.address.toLowerCase().contains(q);
          if (!hits) continue;
        }

        List<RoomModel> rooms = await _studios.getRoomsForStudio(
          studio.id,
          activeOnly: true,
        );
        if (rooms.isEmpty) {
          rooms = await _studios.getRoomsForStudio(
            studio.id,
            activeOnly: false,
          );
          rooms = rooms.where((RoomModel r) => r.isActive).toList();
        }

        List<RoomModel> candidateRooms = rooms.where((RoomModel room) {
          if (maxHourlyRate != null && room.hourlyRate > maxHourlyRate!) {
            return false;
          }
          if (equipment.isEmpty) return true;
          final bool roomHit =
              room.name.toLowerCase().contains(equipment) ||
              (room.description ?? '').toLowerCase().contains(equipment);
          final bool addonHit = room.equipmentAddons.any(
            (EquipmentAddonModel addon) =>
                addon.name.toLowerCase().contains(equipment),
          );
          return roomHit || addonHit;
        }).toList();

        if (candidateRooms.isEmpty) continue;

        if (dateFilterEnabled) {
          candidateRooms = await _roomsFreeOnDate(
            studio: studio,
            rooms: candidateRooms,
            date: selectedDate,
            requiredHour: startHour,
          );
          if (candidateRooms.isEmpty) continue;
        }

        candidateRooms.sort((a, b) => a.hourlyRate.compareTo(b.hourlyRate));
        final GeoPoint? studioPoint = GeoUtils.studioPoint(studio);
        final double? distance = userLocation != null && studioPoint != null
            ? GeoUtils.distanceKm(userLocation!, studioPoint)
            : null;
        if (maxDistanceKm != null) {
          if (distance == null || distance > maxDistanceKm!) continue;
        }

        matched.add(
          StudioSearchResult(
            studio: studio,
            matchingRooms: candidateRooms,
            lowestRate: candidateRooms.first.hourlyRate,
            distanceKm: distance,
            isFavorite: favoriteStudioIds.contains(studio.id),
          ),
        );
      }

      matched.sort((StudioSearchResult a, StudioSearchResult b) {
        switch (sort) {
          case BrowseSort.rating:
            final int rating = b.studio.averageRating.compareTo(
              a.studio.averageRating,
            );
            if (rating != 0) return rating;
            return a.lowestRate.compareTo(b.lowestRate);
          case BrowseSort.distance:
            final double aDist = a.distanceKm ?? double.infinity;
            final double bDist = b.distanceKm ?? double.infinity;
            final int distance = aDist.compareTo(bDist);
            if (distance != 0) return distance;
            return a.lowestRate.compareTo(b.lowestRate);
          case BrowseSort.price:
            return a.lowestRate.compareTo(b.lowestRate);
        }
      });
      results = matched;
      if (results.isEmpty && studios.isNotEmpty) {
        errorMessage = dateFilterEnabled
            ? 'Approved studios were found, but none match that date/time and filters. Tap Clear all to list all approved studios.'
            : 'Approved studios exist, but none match the current filters.';
      }
    } on AuthFailure catch (error) {
      errorMessage = error.message;
    } catch (error) {
      errorMessage = AuthExceptionMapper.messageOf(error);
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  /// A room matches if it has at least one free 1-hour slot inside open hours.
  Future<List<RoomModel>> _roomsFreeOnDate({
    required StudioModel studio,
    required List<RoomModel> rooms,
    required DateTime date,
    int? requiredHour,
  }) async {
    final Map<String, String>? hours =
        studio.weeklyHours[DateTimeUtils.weekdayKey(date)];
    if (hours?['closed'] == 'true') return <RoomModel>[];
    final int? open = DateTimeUtils.parseHmToMinutes(hours?['open']);
    final int? close = DateTimeUtils.parseHmToMinutes(hours?['close']);
    if (open == null || close == null || close <= open + 60) {
      return <RoomModel>[];
    }

    final int openHour = open ~/ 60;
    final int lastStartHour = (close ~/ 60) - 1;
    if (lastStartHour < openHour) return <RoomModel>[];

    final DateTime dayStart = DateTimeUtils.combineStudioLocal(
      date: date,
      hour: openHour,
      timeZone: studio.timezone,
    );
    final DateTime dayEnd = DateTimeUtils.combineStudioLocal(
      date: date,
      hour: close ~/ 60,
      timeZone: studio.timezone,
    );

    final List<RoomModel> free = <RoomModel>[];
    for (final RoomModel room in rooms) {
      List<ScheduleBlockModel> blocks;
      List<SlotOccupancy> active;
      try {
        blocks = await _studios.getScheduleBlocks(
          studioId: studio.id,
          roomId: room.id,
          rangeStart: dayStart,
          rangeEnd: dayEnd,
        );
        active = await _bookings.getActiveRoomOccupancy(
          roomId: room.id,
          rangeStart: dayStart,
          rangeEnd: dayEnd,
        );
      } catch (_) {
        continue;
      }

      bool hasSlot = false;
      final int firstHour = requiredHour ?? openHour;
      final int lastHour = requiredHour ?? lastStartHour;
      for (int hour = firstHour; hour <= lastHour; hour++) {
        if (hour < openHour || hour > lastStartHour) continue;
        final DateTime startAt = DateTimeUtils.combineStudioLocal(
          date: date,
          hour: hour,
          timeZone: studio.timezone,
        );
        final DateTime endAt = startAt.add(const Duration(hours: 1));
        if (!startAt.isAfter(DateTimeUtils.nowUtc())) continue;
        if (!AvailabilityUtils.isWithinOpenHours(
          studio: studio,
          startAt: startAt,
          endAt: endAt,
        )) {
          continue;
        }
        if (AvailabilityUtils.overlapsAnyBlock(
          blocks: blocks,
          roomId: room.id,
          startAt: startAt,
          endAt: endAt,
        )) {
          continue;
        }
        final bool taken = active.any(
          (slot) => AvailabilityUtils.overlapsAnyBookingWindow(
            startAt: startAt,
            endAt: endAt,
            existingStart: slot.startAt,
            existingEnd: slot.endAt,
          ),
        );
        if (!taken) {
          hasSlot = true;
          break;
        }
      }
      if (hasSlot) free.add(room);
    }
    return free;
  }
}
