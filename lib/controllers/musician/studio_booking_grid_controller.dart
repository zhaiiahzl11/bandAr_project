import 'package:flutter/foundation.dart';

import '../../core/constants/app_constants.dart';
import '../../core/utils/auth_exceptions.dart';
import '../../core/utils/availability_utils.dart';
import '../../core/utils/date_time_utils.dart';
import '../../core/utils/pricing_utils.dart';
import '../../core/utils/slot_selection_utils.dart';
import '../../models/booking_model.dart';
import '../../models/equipment_addon_model.dart';
import '../../models/slot_occupancy.dart';
import '../../models/platform_settings_model.dart';
import '../../models/room_model.dart';
import '../../models/schedule_block_model.dart';
import '../../models/studio_model.dart';
import '../../models/user_model.dart';
import '../../repositories/booking_repository.dart';
import '../../repositories/platform_repository.dart';
import '../../repositories/studio_repository.dart';

enum SlotCellState { available, pending, booked, selected, closed }

class StudioBookingGridController extends ChangeNotifier {
  StudioBookingGridController({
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
  bool isRefreshingSlots = false;
  bool isSubmitting = false;
  String? errorMessage;
  String? infoMessage;

  StudioModel? studio;
  List<RoomModel> rooms = <RoomModel>[];
  PlatformSettingsModel settings = PlatformSettingsModel.empty();

  DateTime selectedDate = DateTime(
    DateTime.now().year,
    DateTime.now().month,
    DateTime.now().day,
  ).add(const Duration(days: 1));

  /// Hour-of-day start values shown as rows (e.g. 8 means 8→9).
  List<int> slotHours = <int>[];

  /// roomId -> hour -> state
  Map<String, Map<int, SlotCellState>> cellStates =
      <String, Map<int, SlotCellState>>{};

  SlotSelection selection = SlotSelection.empty;
  final Set<String> selectedAddonIds = <String>{};

  String? preferredRoomId;
  List<String> bandmates = <String>[];
  int splitCount = 1;

  RoomModel? get selectedRoom {
    final String? id = selection.roomId ?? preferredRoomId;
    if (id == null) return null;
    for (final RoomModel room in rooms) {
      if (room.id == id) return room;
    }
    return null;
  }

  double get addonFees {
    final RoomModel? room = selectedRoom;
    if (room == null) return 0;
    return room.equipmentAddons
        .where((EquipmentAddonModel a) => selectedAddonIds.contains(a.id))
        .fold<double>(0, (double sum, EquipmentAddonModel a) => sum + a.fee);
  }

  double get roomCharge {
    final StudioModel? currentStudio = studio;
    final RoomModel? room = selectedRoom;
    final DateTime? startAt = selectedStartAt;
    if (currentStudio == null || room == null || startAt == null) {
      return (room?.hourlyRate ?? 0) * selection.durationHours;
    }
    return PricingUtils.roomCharge(
      studio: currentStudio,
      room: room,
      startAt: startAt,
      hours: selection.durationHours,
    );
  }

  double get platformFee =>
      (roomCharge + addonFees) * (settings.platformFeePercent / 100);

  double get total => roomCharge + addonFees + platformFee;

  List<EquipmentAddonModel> get selectedAddons {
    final RoomModel? room = selectedRoom;
    if (room == null) return <EquipmentAddonModel>[];
    return room.equipmentAddons
        .where((EquipmentAddonModel a) => selectedAddonIds.contains(a.id))
        .toList();
  }

  DateTime? get selectedStartAt {
    if (selection.isEmpty) return null;
    return DateTimeUtils.combineStudioLocal(
      date: selectedDate,
      hour: selection.startHour,
      timeZone: studio?.timezone,
    );
  }

  Future<void> load(String studioId, {String? preferredRoomId}) async {
    this.preferredRoomId = preferredRoomId;
    isLoading = true;
    errorMessage = null;
    selection = SlotSelection.empty;
    selectedAddonIds.clear();
    notifyListeners();

    try {
      settings = await _platform.getSettings();
      final StudioModel? found = await _studios.getStudioById(studioId);
      if (found == null || found.status != StudioStatus.approved) {
        throw AuthFailure('Studio is unavailable.');
      }
      studio = found;
      // Firestore `isActive == true` misses docs that never wrote the field.
      rooms = (await _studios.getRoomsForStudio(studioId))
          .where((RoomModel r) => r.isActive)
          .toList();
      if (rooms.isEmpty) {
        rooms = (await _studios.getRoomsForStudio(
          studioId,
          activeOnly: false,
        )).where((RoomModel r) => r.isActive).toList();
      }
      rooms.sort((a, b) => a.name.compareTo(b.name));
      if (rooms.isEmpty) {
        throw AuthFailure('This studio has no active rooms yet.');
      }
      await _rebuildSlots(seekNextOpenDay: true);
      if (this.preferredRoomId != null && this.preferredRoomId!.isNotEmpty) {
        selectRoom(this.preferredRoomId!);
      } else if (rooms.length == 1) {
        selectRoom(rooms.first.id);
      }
    } on AuthFailure catch (error) {
      errorMessage = error.message;
      studio = null;
      rooms = <RoomModel>[];
    } catch (error) {
      errorMessage = AuthExceptionMapper.messageOf(error);
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> setDate(DateTime date, {bool seekNextOpenDay = false}) async {
    selectedDate = DateTime(date.year, date.month, date.day);
    selection = SlotSelection.empty;
    selectedAddonIds.clear();
    await _rebuildSlots(seekNextOpenDay: seekNextOpenDay);
  }

  Future<void> shiftDate(int days) async {
    final DateTime next = selectedDate.add(Duration(days: days));
    final DateTime today = DateTime(
      DateTime.now().year,
      DateTime.now().month,
      DateTime.now().day,
    );
    if (next.isBefore(today)) return;
    await setDate(next);
  }

  bool get hasAnyFreeSlot {
    for (final Map<int, SlotCellState> row in cellStates.values) {
      for (final SlotCellState state in row.values) {
        if (state == SlotCellState.available ||
            state == SlotCellState.selected) {
          return true;
        }
      }
    }
    return false;
  }

  void selectRoom(String roomId) {
    final bool exists = rooms.any((RoomModel room) => room.id == roomId);
    if (!exists) return;
    preferredRoomId = roomId;
    if (selection.roomId != null && selection.roomId != roomId) {
      selection = SlotSelection.empty;
      selectedAddonIds.clear();
      _syncSelectedStates();
    }
    notifyListeners();
  }

  void tapSlot({required String roomId, required int hour}) {
    final SlotCellState? state = cellStates[roomId]?[hour];
    if (state == null ||
        state == SlotCellState.booked ||
        state == SlotCellState.pending ||
        state == SlotCellState.closed) {
      return;
    }
    selection = SlotSelectionUtils.applyTap(
      current: selection,
      roomId: roomId,
      hour: hour,
    );
    if (selection.roomId != roomId) {
      selectedAddonIds.clear();
    }
    _syncSelectedStates();
    notifyListeners();
  }

  void setBandmates(List<String> names) {
    bandmates = names
        .map((String name) => name.trim())
        .where((String name) => name.isNotEmpty)
        .take(11)
        .toList();
    if (splitCount < bandmates.length + 1) {
      splitCount = bandmates.length + 1;
    }
    notifyListeners();
  }

  void setSplitCount(int value) {
    splitCount = value.clamp(1, 12);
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

  void clearSelection() {
    selection = SlotSelection.empty;
    selectedAddonIds.clear();
    _syncSelectedStates();
    notifyListeners();
  }

  Future<BookingModel?> createHold(UserModel musician) async {
    if (studio == null || selectedRoom == null || selection.isEmpty) {
      errorMessage = 'Select a contiguous time range first.';
      notifyListeners();
      return null;
    }
    final DateTime? startAt = selectedStartAt;
    if (startAt == null) return null;

    isSubmitting = true;
    errorMessage = null;
    infoMessage = null;
    notifyListeners();
    try {
      final BookingModel booking = await _bookings.createBooking(
        musician: musician,
        studio: studio!,
        room: selectedRoom!,
        startAt: startAt,
        hours: selection.durationHours,
        selectedAddons: selectedAddons,
        platformFeePercent: settings.platformFeePercent,
        bandmates: bandmates,
        splitCount: splitCount,
      );
      infoMessage = studio!.isRequestToBook
          ? 'Request sent. The studio has ${BookingEngineConstants.requestTtlLabel} to respond.'
          : 'Hold created. Complete payment to confirm.';
      return booking;
    } on AuthFailure catch (error) {
      errorMessage = await _slotConflictMessage(error.message);
      return null;
    } catch (error) {
      errorMessage = await _slotConflictMessage(
        AuthExceptionMapper.messageOf(error),
      );
      return null;
    } finally {
      isSubmitting = false;
      notifyListeners();
    }
  }

  Future<String> _slotConflictMessage(String message) async {
    final String lower = message.toLowerCase();
    final bool conflict =
        lower.contains('taken') ||
        lower.contains('already booked') ||
        lower.contains('no longer available');
    if (!conflict) return message;
    await _buildSlotsForSelectedDate();
    final String? nearest = _nearestFreeStartLabel();
    if (nearest == null) {
      return '$message No nearby free hours remain today.';
    }
    return '$message Nearest free start: $nearest.';
  }

  String? _nearestFreeStartLabel() {
    final String? roomId = selectedRoom?.id ?? selection.roomId;
    if (roomId == null || studio == null) return null;
    final Map<int, SlotCellState>? row = cellStates[roomId];
    if (row == null) return null;
    final int duration = selection.durationHours.clamp(1, 12);
    for (final int hour in slotHours) {
      bool open = true;
      for (int offset = 0; offset < duration; offset++) {
        final SlotCellState? state = row[hour + offset];
        if (state != SlotCellState.available &&
            state != SlotCellState.selected) {
          open = false;
          break;
        }
      }
      if (!open) continue;
      final DateTime startAt = DateTimeUtils.combineStudioLocal(
        date: selectedDate,
        hour: hour,
        timeZone: studio!.timezone,
      );
      return DateTimeUtils.formatStudioTime(
        startAt,
        timeZone: studio!.timezone,
      );
    }
    return null;
  }

  Future<void> _rebuildSlots({bool seekNextOpenDay = false}) async {
    if (studio == null) return;
    isRefreshingSlots = true;
    infoMessage = null;
    notifyListeners();

    try {
      await _buildSlotsForSelectedDate();

      if (seekNextOpenDay && !hasAnyFreeSlot) {
        final DateTime start = selectedDate;
        for (int offset = 1; offset <= 14; offset++) {
          selectedDate = start.add(Duration(days: offset));
          await _buildSlotsForSelectedDate();
          if (hasAnyFreeSlot) {
            infoMessage =
                'Moved to ${DateTimeUtils.formatDate(selectedDate)} — earlier days had no free slots.';
            break;
          }
        }
        if (!hasAnyFreeSlot) {
          selectedDate = start;
          await _buildSlotsForSelectedDate();
          infoMessage = 'No free hours in the next 2 weeks. Save weekly open hours on the studio Schedule screen.';
        }
      }
    } finally {
      isRefreshingSlots = false;
      notifyListeners();
    }
  }

  Future<void> _buildSlotsForSelectedDate() async {
    if (studio == null) return;
    errorMessage = null;

    Map<String, String>? hours =
        studio!.weeklyHours[DateTimeUtils.weekdayKey(selectedDate)];
    if (hours?['closed'] == 'true') {
      slotHours = <int>[];
      cellStates = <String, Map<int, SlotCellState>>{};
      return;
    }
    final int? configuredOpen = DateTimeUtils.parseHmToMinutes(hours?['open']);
    final int? configuredClose = DateTimeUtils.parseHmToMinutes(
      hours?['close'],
    );
    // Demo-friendly fallback when this weekday (or whole schedule) is unset.
    if (configuredOpen == null ||
        configuredClose == null ||
        configuredClose <= configuredOpen) {
      hours = const <String, String>{'open': '10:00', 'close': '22:00'};
    }
    final int? open = DateTimeUtils.parseHmToMinutes(hours?['open']);
    final int? close = DateTimeUtils.parseHmToMinutes(hours?['close']);

    if (open == null || close == null || close <= open) {
      slotHours = <int>[];
      cellStates = <String, Map<int, SlotCellState>>{};
      return;
    }

    final int openHour = open ~/ 60;
    final int closeHour = close ~/ 60;
    // Last bookable start hour is the hour before close.
    slotHours = <int>[for (int h = openHour; h < closeHour; h++) h];

    final DateTime dayStart = DateTimeUtils.combineStudioLocal(
      date: selectedDate,
      hour: openHour,
      timeZone: studio!.timezone,
    );
    final DateTime dayEnd = DateTimeUtils.combineStudioLocal(
      date: selectedDate,
      hour: closeHour,
      timeZone: studio!.timezone,
    );

    final Map<String, Map<int, SlotCellState>> next =
        <String, Map<int, SlotCellState>>{};

    for (final RoomModel room in rooms) {
      final Map<int, SlotCellState> row = <int, SlotCellState>{};
      List<ScheduleBlockModel> blocks = <ScheduleBlockModel>[];
      List<SlotOccupancy> active = <SlotOccupancy>[];
      try {
        blocks = await _studios.getScheduleBlocks(
          studioId: studio!.id,
          roomId: room.id,
          rangeStart: dayStart,
          rangeEnd: dayEnd,
        );
      } catch (error) {
        errorMessage =
            'Could not verify studio blocks (${AuthExceptionMapper.messageOf(error)}).';
        for (final int hour in slotHours) {
          row[hour] = SlotCellState.closed;
        }
        next[room.id] = row;
        continue;
      }
      try {
        active = await _bookings.getActiveRoomOccupancy(
          roomId: room.id,
          rangeStart: dayStart,
          rangeEnd: dayEnd,
        );
      } catch (error) {
        errorMessage =
            'Could not verify existing bookings (${AuthExceptionMapper.messageOf(error)}).';
        for (final int hour in slotHours) {
          row[hour] = SlotCellState.closed;
        }
        next[room.id] = row;
        continue;
      }

      for (final int hour in slotHours) {
        final DateTime startAt = DateTimeUtils.combineStudioLocal(
          date: selectedDate,
          hour: hour,
          timeZone: studio!.timezone,
        );
        final DateTime endAt = startAt.add(const Duration(hours: 1));

        if (!startAt.isAfter(DateTimeUtils.nowUtc())) {
          row[hour] = SlotCellState.closed;
          continue;
        }
        if (!AvailabilityUtils.isWithinOpenHours(
          studio: studio!,
          startAt: startAt,
          endAt: endAt,
        )) {
          row[hour] = SlotCellState.closed;
          continue;
        }
        if (AvailabilityUtils.overlapsAnyBlock(
          blocks: blocks,
          roomId: room.id,
          startAt: startAt,
          endAt: endAt,
        )) {
          row[hour] = SlotCellState.booked;
          continue;
        }
        final List<SlotOccupancy> overlapping = active
            .where(
              (SlotOccupancy slot) =>
                  AvailabilityUtils.overlapsAnyBookingWindow(
                    startAt: startAt,
                    endAt: endAt,
                    existingStart: slot.startAt,
                    existingEnd: slot.endAt,
                  ),
            )
            .toList();
        if (overlapping.any((SlotOccupancy slot) => slot.isBookedSlot)) {
          row[hour] = SlotCellState.booked;
        } else if (overlapping.any(
          (SlotOccupancy slot) => slot.isPendingSlot,
        )) {
          row[hour] = SlotCellState.pending;
        } else {
          row[hour] = SlotCellState.available;
        }
      }
      next[room.id] = row;
    }

    cellStates = next;
    _syncSelectedStates();
  }

  void _syncSelectedStates() {
    for (final MapEntry<String, Map<int, SlotCellState>> roomEntry
        in cellStates.entries) {
      for (final int hour in roomEntry.value.keys.toList()) {
        final SlotCellState current = roomEntry.value[hour]!;
        if (current == SlotCellState.selected) {
          roomEntry.value[hour] = SlotCellState.available;
        }
      }
    }
    if (selection.isEmpty) return;
    final Map<int, SlotCellState>? row = cellStates[selection.roomId];
    if (row == null) return;
    for (final int hour in selection.hours) {
      if (row[hour] == SlotCellState.available) {
        row[hour] = SlotCellState.selected;
      }
    }
  }
}
