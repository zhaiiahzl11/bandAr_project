import 'package:flutter/foundation.dart';

import '../../core/utils/auth_exceptions.dart';
import '../../core/utils/date_time_utils.dart';
import '../../core/utils/pricing_utils.dart';
import '../../models/booking_model.dart';
import '../../models/equipment_addon_model.dart';
import '../../models/platform_settings_model.dart';
import '../../models/room_model.dart';
import '../../models/studio_model.dart';
import '../../models/user_model.dart';
import '../../repositories/booking_repository.dart';
import '../../repositories/platform_repository.dart';
import '../../repositories/studio_repository.dart';

class BookingController extends ChangeNotifier {
  BookingController({
    StudioRepository? studioRepository,
    BookingRepository? bookingRepository,
    PlatformRepository? platformRepository,
  }) : _studios = studioRepository ?? StudioRepository(),
       _bookings = bookingRepository ?? BookingRepository(),
       _platform = platformRepository ?? PlatformRepository();

  final StudioRepository _studios;
  final BookingRepository _bookings;
  final PlatformRepository _platform;

  bool isLoading = false;
  bool isSubmitting = false;
  String? errorMessage;

  StudioModel? studio;
  RoomModel? room;
  PlatformSettingsModel settings = PlatformSettingsModel.empty();

  DateTime selectedDate = DateTime.now().add(const Duration(days: 1));
  int startHour = 14;
  int startMinute = 0;
  int hours = 2;
  final Set<String> selectedAddonIds = <String>{};

  double get addonFees {
    if (room == null) return 0;
    return room!.equipmentAddons
        .where((EquipmentAddonModel a) => selectedAddonIds.contains(a.id))
        .fold<double>(0, (double sum, EquipmentAddonModel a) => sum + a.fee);
  }

  double get roomCharge {
    if (studio == null || room == null) return 0;
    final DateTime startAt = DateTimeUtils.combineStudioLocal(
      date: selectedDate,
      hour: startHour,
      minute: startMinute,
      timeZone: studio!.timezone,
    );
    return PricingUtils.roomCharge(
      studio: studio!,
      room: room!,
      startAt: startAt,
      hours: hours,
    );
  }

  /// Platform fee UI/settings are paused; keep charge at 0 for now.
  double get platformFee => 0;

  double get total => roomCharge + addonFees + platformFee;

  List<EquipmentAddonModel> get selectedAddons {
    if (room == null) return <EquipmentAddonModel>[];
    return room!.equipmentAddons
        .where((EquipmentAddonModel a) => selectedAddonIds.contains(a.id))
        .toList();
  }

  Future<void> load({required String studioId, required String roomId}) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();
    try {
      settings = await _platform.getSettings();
      studio = await _studios.getStudioById(studioId);
      room = await _studios.getRoom(studioId: studioId, roomId: roomId);
      if (studio == null || room == null) {
        throw AuthFailure('Room or studio could not be found.');
      }
      if (!studio!.isApproved) {
        throw AuthFailure('This studio is not available for booking.');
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

  void setDate(DateTime date) {
    selectedDate = date;
    notifyListeners();
  }

  void setStartTime({required int hour, required int minute}) {
    startHour = hour;
    startMinute = minute;
    notifyListeners();
  }

  void setHours(int value) {
    hours = value.clamp(1, 12);
    notifyListeners();
  }

  void toggleAddon(String addonId) {
    if (selectedAddonIds.contains(addonId)) {
      selectedAddonIds.remove(addonId);
    } else {
      selectedAddonIds.add(addonId);
    }
    notifyListeners();
  }

  Future<BookingModel?> createBooking(UserModel musician) async {
    if (studio == null || room == null) return null;
    isSubmitting = true;
    errorMessage = null;
    notifyListeners();

    try {
      final DateTime startAt = DateTimeUtils.combineStudioLocal(
        date: selectedDate,
        hour: startHour,
        minute: startMinute,
        timeZone: studio!.timezone,
      );
      final BookingModel booking = await _bookings.createBooking(
        musician: musician,
        studio: studio!,
        room: room!,
        startAt: startAt,
        hours: hours,
        selectedAddons: selectedAddons,
        platformFeePercent: 0,
      );
      return booking;
    } on AuthFailure catch (error) {
      errorMessage = error.message;
      return null;
    } catch (error) {
      errorMessage = AuthExceptionMapper.messageOf(error);
      return null;
    } finally {
      isSubmitting = false;
      notifyListeners();
    }
  }
}
