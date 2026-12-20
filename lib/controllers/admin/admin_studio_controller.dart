import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../../core/constants/app_constants.dart';
import '../../core/utils/auth_exceptions.dart';
import '../../models/equipment_addon_model.dart';
import '../../models/room_model.dart';
import '../../models/schedule_block_model.dart';
import '../../models/studio_model.dart';
import '../../repositories/storage_repository.dart';
import '../../repositories/studio_repository.dart';

class AdminStudioController extends ChangeNotifier {
  AdminStudioController({
    StudioRepository? studioRepository,
    StorageRepository? storageRepository,
  }) : _studios = studioRepository ?? StudioRepository(),
       _storage = storageRepository ?? StorageRepository();

  final StudioRepository _studios;
  final StorageRepository _storage;

  StreamSubscription<StudioModel?>? _studioSub;
  StreamSubscription<List<RoomModel>>? _roomsSub;

  bool isLoading = true;
  bool isSubmitting = false;
  String? errorMessage;
  String? infoMessage;

  StudioModel? studio;
  List<RoomModel> rooms = <RoomModel>[];
  List<ScheduleBlockModel> blocks = <ScheduleBlockModel>[];

  String? _ownerId;

  Future<void> watchOwner(String ownerId, {bool showLoading = true}) async {
    _ownerId = ownerId;
    if (showLoading) {
      isLoading = true;
      notifyListeners();
    }

    await _studioSub?.cancel();
    await _roomsSub?.cancel();

    _studioSub = _studios
        .watchStudioForOwner(ownerId)
        .listen(
          (StudioModel? value) async {
            studio = value;
            isLoading = false;
            errorMessage = null;
            notifyListeners();
            if (value != null) {
              await _roomsSub?.cancel();
              _roomsSub = _studios.watchRooms(value.id).listen((
                List<RoomModel> list,
              ) {
                rooms = list;
                notifyListeners();
              });
              await refreshBlocks();
            } else {
              rooms = <RoomModel>[];
              blocks = <ScheduleBlockModel>[];
              notifyListeners();
            }
          },
          onError: (Object error) {
            errorMessage = AuthExceptionMapper.messageOf(error);
            isLoading = false;
            notifyListeners();
          },
        );
  }

  Future<void> refresh() async {
    final String? ownerId = _ownerId;
    if (ownerId == null) return;
    await watchOwner(ownerId, showLoading: false);
  }

  Future<void> refreshBlocks() async {
    if (studio == null) return;
    try {
      blocks = await _studios.getAllScheduleBlocks(studio!.id);
      notifyListeners();
    } catch (error) {
      errorMessage = AuthExceptionMapper.messageOf(error);
      notifyListeners();
    }
  }

  Future<bool> createOrUpdateProfile({
    required String name,
    required String address,
    required String city,
    required String contactNumber,
    String description = '',
    required String houseRules,
    required String cancellationPolicy,
    required int cancellationHoursNotice,
    required double refundPercent,
    String bookingMode = BookingMode.instant,
    double? latitude,
    double? longitude,
    int peakStartHour = 18,
    int peakEndHour = 22,
    double peakMultiplier = 1,
    double offPeakMultiplier = 1,
  }) async {
    if (_ownerId == null) return false;
    isSubmitting = true;
    errorMessage = null;
    infoMessage = null;
    notifyListeners();

    try {
      if (studio == null) {
        studio = await _studios.createStudio(
          ownerId: _ownerId!,
          name: name,
          address: address,
          city: city,
          contactNumber: contactNumber,
          description: description,
          houseRules: houseRules,
          cancellationPolicy: cancellationPolicy,
          cancellationHoursNotice: cancellationHoursNotice,
          refundPercent: refundPercent,
        );
        studio = await _studios.updateStudioProfile(
          studio: studio!.copyWith(
            bookingMode: bookingMode,
            latitude: latitude,
            longitude: longitude,
            peakStartHour: peakStartHour,
            peakEndHour: peakEndHour,
            peakMultiplier: peakMultiplier,
            offPeakMultiplier: offPeakMultiplier,
          ),
          ownerId: _ownerId!,
        );
        infoMessage = 'Studio saved as Pending Approval. Musicians will see it after Super Admin approval.';
      } else {
        studio = await _studios.updateStudioProfile(
          studio: studio!.copyWith(
            name: name,
            address: address,
            city: city,
            contactNumber: contactNumber,
            description: description,
            houseRules: houseRules,
            cancellationPolicy: cancellationPolicy,
            cancellationHoursNotice: cancellationHoursNotice,
            refundPercent: refundPercent,
            bookingMode: bookingMode,
            latitude: latitude,
            longitude: longitude,
            peakStartHour: peakStartHour,
            peakEndHour: peakEndHour,
            peakMultiplier: peakMultiplier,
            offPeakMultiplier: offPeakMultiplier,
          ),
          ownerId: _ownerId!,
        );
        infoMessage = studio!.status == StudioStatus.pending
            ? 'Profile updated. Studio is still pending Super Admin approval.'
            : 'Studio profile updated.';
      }
      return true;
    } on AuthFailure catch (error) {
      errorMessage = error.message;
      return false;
    } catch (error) {
      errorMessage = AuthExceptionMapper.messageOf(error);
      return false;
    } finally {
      isSubmitting = false;
      notifyListeners();
    }
  }

  Future<bool> uploadImage(File file) async {
    if (studio == null || _ownerId == null) {
      errorMessage = 'Create your studio profile before uploading images.';
      notifyListeners();
      return false;
    }
    isSubmitting = true;
    errorMessage = null;
    infoMessage = null;
    notifyListeners();
    try {
      final String url = await _storage.uploadStudioImage(
        ownerId: _ownerId!,
        studioId: studio!.id,
        file: file,
      );
      final List<String> next = <String>[...studio!.imageUrls, url];
      studio = await _studios.updateStudioImages(
        studio: studio!,
        ownerId: _ownerId!,
        imageUrls: next,
      );
      infoMessage = 'Image uploaded.';
      return true;
    } on AuthFailure catch (error) {
      errorMessage = error.message;
      return false;
    } catch (error) {
      errorMessage = AuthExceptionMapper.messageOf(error);
      return false;
    } finally {
      isSubmitting = false;
      notifyListeners();
    }
  }

  Future<bool> reorderImages(List<String> imageUrls) async {
    if (studio == null || _ownerId == null) return false;
    isSubmitting = true;
    errorMessage = null;
    infoMessage = null;
    notifyListeners();
    try {
      studio = await _studios.updateStudioImages(
        studio: studio!,
        ownerId: _ownerId!,
        imageUrls: imageUrls,
      );
      infoMessage = 'Photo order saved. The first photo is the cover.';
      return true;
    } on AuthFailure catch (error) {
      errorMessage = error.message;
      return false;
    } catch (error) {
      errorMessage = AuthExceptionMapper.messageOf(error);
      return false;
    } finally {
      isSubmitting = false;
      notifyListeners();
    }
  }

  Future<bool> removeImage(String url) async {
    if (studio == null || _ownerId == null) return false;
    isSubmitting = true;
    notifyListeners();
    try {
      final List<String> next = studio!.imageUrls
          .where((String item) => item != url)
          .toList();
      studio = await _studios.updateStudioImages(
        studio: studio!,
        ownerId: _ownerId!,
        imageUrls: next,
      );
      await _storage.deleteByUrl(url);
      infoMessage = 'Image removed.';
      return true;
    } on AuthFailure catch (error) {
      errorMessage = error.message;
      return false;
    } catch (error) {
      errorMessage = AuthExceptionMapper.messageOf(error);
      return false;
    } finally {
      isSubmitting = false;
      notifyListeners();
    }
  }

  Future<bool> saveRoom({
    String? roomId,
    required String name,
    required int capacity,
    required double hourlyRate,
    String description = '',
    required List<EquipmentAddonModel> addons,
    bool isActive = true,
    int blockHours = 0,
    double blockRate = 0,
  }) async {
    if (studio == null || _ownerId == null) return false;
    isSubmitting = true;
    errorMessage = null;
    infoMessage = null;
    notifyListeners();
    try {
      await _studios.upsertRoom(
        studio: studio!,
        ownerId: _ownerId!,
        roomId: roomId,
        name: name,
        capacity: capacity,
        hourlyRate: hourlyRate,
        description: description,
        equipmentAddons: addons,
        isActive: isActive,
        blockHours: blockHours,
        blockRate: blockRate,
      );
      infoMessage = roomId == null ? 'Room added.' : 'Room updated.';
      return true;
    } on AuthFailure catch (error) {
      errorMessage = error.message;
      return false;
    } catch (error) {
      errorMessage = AuthExceptionMapper.messageOf(error);
      return false;
    } finally {
      isSubmitting = false;
      notifyListeners();
    }
  }

  Future<bool> deleteRoom(String roomId) async {
    if (studio == null || _ownerId == null) return false;
    isSubmitting = true;
    errorMessage = null;
    infoMessage = null;
    notifyListeners();
    try {
      await _studios.deleteRoom(
        studio: studio!,
        ownerId: _ownerId!,
        roomId: roomId,
      );
      infoMessage = 'Room deleted.';
      return true;
    } on AuthFailure catch (error) {
      errorMessage = error.message;
      return false;
    } catch (error) {
      errorMessage = AuthExceptionMapper.messageOf(error);
      return false;
    } finally {
      isSubmitting = false;
      notifyListeners();
    }
  }

  Future<bool> setRoomActive({
    required String roomId,
    required bool isActive,
  }) async {
    if (studio == null || _ownerId == null) return false;
    try {
      await _studios.setRoomActive(
        studio: studio!,
        ownerId: _ownerId!,
        roomId: roomId,
        isActive: isActive,
      );
      return true;
    } on AuthFailure catch (error) {
      errorMessage = error.message;
      notifyListeners();
      return false;
    }
  }

  Future<bool> saveWeeklyHours(
    Map<String, Map<String, String>> weeklyHours,
  ) async {
    if (studio == null || _ownerId == null) return false;
    isSubmitting = true;
    errorMessage = null;
    infoMessage = null;
    notifyListeners();
    try {
      studio = await _studios.updateWeeklyHours(
        studio: studio!,
        ownerId: _ownerId!,
        weeklyHours: weeklyHours,
      );
      infoMessage = 'Weekly hours saved.';
      return true;
    } on AuthFailure catch (error) {
      errorMessage = error.message;
      return false;
    } catch (error) {
      errorMessage = AuthExceptionMapper.messageOf(error);
      return false;
    } finally {
      isSubmitting = false;
      notifyListeners();
    }
  }

  Future<bool> addBlock({
    required String roomId,
    required DateTime startAt,
    required DateTime endAt,
    required String reason,
    bool weekly = false,
    DateTime? weeklyUntil,
  }) async {
    if (studio == null || _ownerId == null) return false;
    isSubmitting = true;
    errorMessage = null;
    infoMessage = null;
    notifyListeners();
    try {
      await _studios.addScheduleBlock(
        studio: studio!,
        ownerId: _ownerId!,
        roomId: roomId,
        startAt: startAt,
        endAt: endAt,
        reason: reason,
        weekly: weekly,
        weeklyUntil: weeklyUntil,
      );
      await refreshBlocks();
      infoMessage = 'Blocked period saved.';
      return true;
    } on AuthFailure catch (error) {
      errorMessage = error.message;
      return false;
    } catch (error) {
      errorMessage = AuthExceptionMapper.messageOf(error);
      return false;
    } finally {
      isSubmitting = false;
      notifyListeners();
    }
  }

  Future<bool> setInstantBook(bool instant) async {
    if (studio == null || _ownerId == null) return false;
    isSubmitting = true;
    errorMessage = null;
    infoMessage = null;
    notifyListeners();
    try {
      studio = await _studios.updateStudioProfile(
        studio: studio!.copyWith(
          bookingMode: instant ? BookingMode.instant : BookingMode.request,
        ),
        ownerId: _ownerId!,
      );
      infoMessage = instant
          ? 'Instant book is on. Musicians can pay right after they confirm.'
          : 'Request to book is on. You accept requests before payment.';
      return true;
    } on AuthFailure catch (error) {
      errorMessage = error.message;
      return false;
    } catch (error) {
      errorMessage = AuthExceptionMapper.messageOf(error);
      return false;
    } finally {
      isSubmitting = false;
      notifyListeners();
    }
  }

  Future<bool> deleteBlock(String blockId) async {
    if (studio == null || _ownerId == null) return false;
    try {
      await _studios.deleteScheduleBlock(
        studio: studio!,
        ownerId: _ownerId!,
        blockId: blockId,
      );
      await refreshBlocks();
      return true;
    } on AuthFailure catch (error) {
      errorMessage = error.message;
      notifyListeners();
      return false;
    }
  }

  @override
  void dispose() {
    _studioSub?.cancel();
    _roomsSub?.cancel();
    super.dispose();
  }
}
