import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';

import '../core/constants/app_constants.dart';
import '../core/constants/firestore_collections.dart';
import '../core/utils/auth_exceptions.dart';
import '../core/utils/availability_utils.dart';
import '../core/utils/date_time_utils.dart';
import '../core/utils/firestore_parsers.dart';
import '../core/utils/pricing_utils.dart';
import '../core/utils/refund_utils.dart';
import '../models/booking_model.dart';
import '../models/equipment_addon_model.dart';
import '../models/room_model.dart';
import '../models/schedule_block_model.dart';
import '../models/slot_occupancy.dart';
import '../models/studio_model.dart';
import '../models/user_model.dart';
import 'notification_repository.dart';
import 'platform_repository.dart';
import 'studio_repository.dart';

class BookingRepository {
  BookingRepository({
    FirebaseFirestore? firestore,
    FirebaseFunctions? functions,
    StudioRepository? studioRepository,
    PlatformRepository? platformRepository,
  }) : _firestore = firestore ?? FirebaseFirestore.instance,
       _functions =
           functions ??
           FirebaseFunctions.instanceFor(region: 'asia-southeast1'),
       _studios = studioRepository ?? StudioRepository(),
       _platform = platformRepository ?? PlatformRepository();

  final FirebaseFirestore _firestore;
  final FirebaseFunctions _functions;
  final StudioRepository _studios;
  final PlatformRepository _platform;

  CollectionReference<Map<String, dynamic>> get bookingsRef =>
      _firestore.collection(FirestoreCollections.bookings);

  CollectionReference<Map<String, dynamic>> get _bookings => bookingsRef;

  CollectionReference<Map<String, dynamic>> get _slotLocks =>
      _firestore.collection(FirestoreCollections.slotLocks);

  Stream<List<BookingModel>> watchMusicianBookings(
    String musicianId, {
    int? limit,
  }) {
    Query<Map<String, dynamic>> query = _bookings
        .where('musicianId', isEqualTo: musicianId)
        .orderBy('startAt', descending: true);
    if (limit != null && limit > 0) {
      query = query.limit(limit);
    }
    return query.snapshots().map(
      (QuerySnapshot<Map<String, dynamic>> snap) =>
          snap.docs.map(BookingModel.fromDoc).toList(),
    );
  }

  Stream<List<BookingModel>> watchOwnerBookings(String ownerId, {int? limit}) {
    Query<Map<String, dynamic>> query = _bookings
        .where('ownerId', isEqualTo: ownerId)
        .orderBy('startAt', descending: true);
    if (limit != null && limit > 0) {
      query = query.limit(limit);
    }
    return query.snapshots().map(
      (QuerySnapshot<Map<String, dynamic>> snap) =>
          snap.docs.map(BookingModel.fromDoc).toList(),
    );
  }

  Future<List<BookingModel>> getOwnerBookingsInRange({
    required String ownerId,
    required DateTime start,
    required DateTime end,
  }) async {
    final QuerySnapshot<Map<String, dynamic>> snap = await _bookings
        .where('ownerId', isEqualTo: ownerId)
        .where('startAt', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('startAt', isLessThan: Timestamp.fromDate(end))
        .get();
    final List<BookingModel> bookings = snap.docs
        .map(BookingModel.fromDoc)
        .toList();
    bookings.sort((a, b) => b.startAt.compareTo(a.startAt));
    return bookings;
  }

  Future<List<BookingModel>> getPlatformBookingsInRange({
    required DateTime start,
    required DateTime end,
  }) async {
    final QuerySnapshot<Map<String, dynamic>> snap = await _bookings
        .where('startAt', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('startAt', isLessThan: Timestamp.fromDate(end))
        .get();
    final List<BookingModel> bookings = snap.docs
        .map(BookingModel.fromDoc)
        .toList();
    bookings.sort((a, b) => b.startAt.compareTo(a.startAt));
    return bookings;
  }

  Stream<List<BookingModel>> watchAllBookings() {
    return _bookings.snapshots().map((
      QuerySnapshot<Map<String, dynamic>> snap,
    ) {
      final List<BookingModel> bookings = snap.docs
          .map(BookingModel.fromDoc)
          .toList();
      bookings.sort((a, b) => b.startAt.compareTo(a.startAt));
      return bookings;
    });
  }

  Future<BookingModel?> getById(String bookingId) async {
    final DocumentSnapshot<Map<String, dynamic>> snap = await _bookings
        .doc(bookingId)
        .get();
    if (!snap.exists) return null;
    final BookingModel booking = BookingModel.fromDoc(snap);
    if (booking.isHoldExpired) {
      return expireHold(booking);
    }
    return booking;
  }

  Future<List<BookingModel>> getActiveRoomBookings({
    required String roomId,
    required DateTime rangeStart,
    required DateTime rangeEnd,
    String? ownerId,
  }) async {
    Query<Map<String, dynamic>> query = _bookings.where(
      'roomId',
      isEqualTo: roomId,
    );
    if (ownerId != null && ownerId.isNotEmpty) {
      query = query.where('ownerId', isEqualTo: ownerId);
    }
    final QuerySnapshot<Map<String, dynamic>> snap = await query
        .where(
          'status',
          whereIn: <String>[
            BookingStatus.awaitingPayment,
            BookingStatus.pendingVerification,
            BookingStatus.paymentRejected,
            BookingStatus.confirmed,
            BookingStatus.requested,
          ],
        )
        .where('startAt', isLessThan: Timestamp.fromDate(rangeEnd.toUtc()))
        .get();

    return snap.docs
        .map(BookingModel.fromDoc)
        .where(
          (BookingModel b) => b.endAt.isAfter(rangeStart) && b.occupiesSlot,
        )
        .toList();
  }

  Future<List<SlotOccupancy>> getActiveRoomOccupancy({
    required String roomId,
    required DateTime rangeStart,
    required DateTime rangeEnd,
  }) async {
    final QuerySnapshot<Map<String, dynamic>> snap = await _slotLocks
        .where('roomId', isEqualTo: roomId)
        .where(
          'expiresAt',
          isGreaterThan: Timestamp.fromDate(DateTimeUtils.nowUtc()),
        )
        .get();

    return snap.docs
        .map(SlotOccupancy.fromDoc)
        .where(
          (SlotOccupancy slot) =>
              slot.isActive &&
              slot.startAt.isBefore(rangeEnd) &&
              slot.endAt.isAfter(rangeStart),
        )
        .toList();
  }

  List<String> lockIdsForRange({
    required String roomId,
    required DateTime startAt,
    required int hours,
    String? timeZone,
  }) {
    return List<String>.generate(hours, (int index) {
      final DateTime slot = startAt.toUtc().add(Duration(hours: index));
      return '${roomId}_${DateTimeUtils.lockHourStamp(slot, timeZone: timeZone)}';
    });
  }

  /// Prefers Cloud Function `createBookingHold` (server validation).
  /// Falls back to a hardened client Firestore transaction when CF is unavailable.
  Future<BookingModel> createBooking({
    required UserModel musician,
    required StudioModel studio,
    required RoomModel room,
    required DateTime startAt,
    required int hours,
    required List<EquipmentAddonModel> selectedAddons,
    required double platformFeePercent,
    List<String> bandmates = const <String>[],
    int splitCount = 1,
  }) async {
    _validateLocally(
      studio: studio,
      room: room,
      startAt: startAt,
      hours: hours,
    );

    final List<String> cleanedBandmates = bandmates
        .map((String name) => name.trim())
        .where((String name) => name.isNotEmpty)
        .take(11)
        .toList();
    final int people = splitCount.clamp(1, 12);

    try {
      final HttpsCallableResult<dynamic> result = await _functions
          .httpsCallable('createBookingHold')
          .call(<String, dynamic>{
            'studioId': studio.id,
            'roomId': room.id,
            'startAtMs': startAt.toUtc().millisecondsSinceEpoch,
            'hours': hours,
            'selectedAddonIds': selectedAddons
                .map((EquipmentAddonModel a) => a.id)
                .toList(),
            'bandmates': cleanedBandmates,
            'splitCount': people,
          });
      final Map<String, dynamic> data = Map<String, dynamic>.from(
        result.data as Map,
      );
      final String bookingId = data['bookingId'] as String? ?? '';
      if (bookingId.isEmpty) {
        throw AuthFailure('Booking hold was created but no id was returned.');
      }
      final BookingModel? created = await getById(bookingId);
      if (created == null) {
        throw AuthFailure('Booking hold could not be loaded.');
      }
      await NotificationRepository().notifyOwnerBookingCreated(created);
      return created;
    } on FirebaseFunctionsException catch (error) {
      if (_isCallableUnavailable(error)) {
        return _createBookingClientFallback(
          musician: musician,
          studio: studio,
          room: room,
          startAt: startAt,
          hours: hours,
          selectedAddons: selectedAddons,
          platformFeePercent: platformFeePercent,
          bandmates: cleanedBandmates,
          splitCount: people,
        );
      }
      throw AuthFailure(error.message ?? 'Could not create booking hold.');
    } on AuthFailure {
      rethrow;
    } catch (error) {
      throw AuthFailure(AuthExceptionMapper.messageOf(error));
    }
  }

  Future<BookingModel> _createBookingClientFallback({
    required UserModel musician,
    required StudioModel studio,
    required RoomModel room,
    required DateTime startAt,
    required int hours,
    required List<EquipmentAddonModel> selectedAddons,
    required double platformFeePercent,
    List<String> bandmates = const <String>[],
    int splitCount = 1,
  }) async {
    await _assertScheduleClear(
      studio: studio,
      room: room,
      startAt: startAt,
      hours: hours,
    );
    await _assertLocksClear(roomId: room.id, startAt: startAt, hours: hours);

    final DateTime startUtc = startAt.toUtc();
    final DateTime endAt = startUtc.add(Duration(hours: hours));
    final bool requestToBook = studio.isRequestToBook;
    final DateTime holdExpiresAt = DateTimeUtils.nowUtc().add(
      requestToBook
          ? BookingEngineConstants.requestTtl
          : BookingEngineConstants.holdTtl,
    );

    final double addonFees = selectedAddons.fold<double>(
      0,
      (double sum, EquipmentAddonModel item) => sum + item.fee,
    );
    final double roomCharge = PricingUtils.roomCharge(
      studio: studio,
      room: room,
      startAt: startUtc,
      hours: hours,
    );
    final double subtotal = roomCharge + addonFees;
    final double feePercent = await _resolvedPlatformFeePercent(
      platformFeePercent,
    );
    final double platformFee = subtotal * (feePercent / 100);
    final double total = subtotal + platformFee;

    final DocumentReference<Map<String, dynamic>> bookingRef = _bookings.doc();
    final List<String> lockIds = lockIdsForRange(
      roomId: room.id,
      startAt: startUtc,
      hours: hours,
      timeZone: studio.timezone,
    );

    try {
      await _firestore.runTransaction((Transaction transaction) async {
        await _claimLocksInTransaction(
          transaction: transaction,
          lockIds: lockIds,
          bookingId: bookingRef.id,
          roomId: room.id,
          studioId: studio.id,
          musicianId: musician.uid,
          startAt: startUtc,
          endAt: endAt,
          expiresAt: holdExpiresAt,
        );

        final BookingModel booking = BookingModel(
          id: bookingRef.id,
          musicianId: musician.uid,
          musicianName: musician.name,
          studioId: studio.id,
          studioName: studio.name,
          studioCity: studio.city,
          roomId: room.id,
          roomName: room.name,
          ownerId: studio.ownerId,
          startAt: startUtc,
          endAt: endAt,
          hours: hours,
          hourlyRate: room.hourlyRate,
          roomCharge: roomCharge,
          addonFees: addonFees,
          platformFee: platformFee,
          total: total,
          status: requestToBook
              ? BookingStatus.requested
              : BookingStatus.awaitingPayment,
          selectedAddons: selectedAddons,
          holdExpiresAt: holdExpiresAt,
          bandmates: bandmates,
          splitCount: splitCount.clamp(1, 12),
        );

        transaction.set(bookingRef, booking.toMap(forCreate: true));
      });
    } on AuthFailure {
      rethrow;
    } catch (error) {
      throw AuthFailure(AuthExceptionMapper.messageOf(error));
    }

    final BookingModel? created = await getById(bookingRef.id);
    if (created == null) {
      throw AuthFailure('Booking could not be created.');
    }
    await NotificationRepository().notifyOwnerBookingCreated(created);
    return created;
  }

  Future<void> _claimLocksInTransaction({
    required Transaction transaction,
    required List<String> lockIds,
    required String bookingId,
    required String roomId,
    required String studioId,
    required String musicianId,
    required DateTime startAt,
    required DateTime endAt,
    required DateTime expiresAt,
    List<String> skipBookingIds = const <String>[],
  }) async {
    final DateTime now = DateTimeUtils.nowUtc();
    final Set<String> reclaimedBookingIds = <String>{};

    for (final String lockId in lockIds) {
      final DocumentSnapshot<Map<String, dynamic>> lockSnap = await transaction
          .get(_slotLocks.doc(lockId));
      if (!lockSnap.exists) continue;

      final Map<String, dynamic> lock = lockSnap.data() ?? <String, dynamic>{};
      final String? existingBookingId = lock['bookingId'] as String?;
      if (existingBookingId != null &&
          skipBookingIds.contains(existingBookingId)) {
        continue;
      }

      final DateTime? lockExpires = FirestoreParsers.readTimestamp(
        lock['expiresAt'],
      );
      if (lockExpires != null && lockExpires.isAfter(now)) {
        throw AuthFailure('That time slot was just taken. Pick another time.');
      }
      if (existingBookingId != null) {
        reclaimedBookingIds.add(existingBookingId);
      }
    }

    for (final String oldBookingId in reclaimedBookingIds) {
      if (skipBookingIds.contains(oldBookingId)) continue;
      final DocumentSnapshot<Map<String, dynamic>> oldSnap = await transaction
          .get(_bookings.doc(oldBookingId));
      if (!oldSnap.exists) continue;
      final BookingModel old = BookingModel.fromDoc(oldSnap);
      if (old.status == BookingStatus.awaitingPayment ||
          old.status == BookingStatus.requested) {
        transaction.update(_bookings.doc(oldBookingId), <String, dynamic>{
          'status': BookingStatus.expired,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } else if (old.status == BookingStatus.confirmed ||
          old.status == BookingStatus.pendingVerification) {
        throw AuthFailure('That time slot is already booked.');
      }
    }

    for (final String lockId in lockIds) {
      transaction.set(_slotLocks.doc(lockId), <String, dynamic>{
        'bookingId': bookingId,
        'roomId': roomId,
        'studioId': studioId,
        'musicianId': musicianId,
        'startAt': Timestamp.fromDate(startAt.toUtc()),
        'endAt': Timestamp.fromDate(endAt.toUtc()),
        'expiresAt': Timestamp.fromDate(expiresAt.toUtc()),
        'confirmed': false,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
  }

  void _validateLocally({
    required StudioModel studio,
    required RoomModel room,
    required DateTime startAt,
    required int hours,
  }) {
    if (!studio.isApproved) {
      throw AuthFailure('This studio is not available for booking.');
    }
    if (!room.isActive) {
      throw AuthFailure('This room is not currently available.');
    }
    if (hours < BookingEngineConstants.minHours ||
        hours > BookingEngineConstants.maxHours) {
      throw AuthFailure(
        'Booking duration must be between ${BookingEngineConstants.minHours} and ${BookingEngineConstants.maxHours} hours.',
      );
    }
    if (!startAt.toUtc().isAfter(DateTimeUtils.nowUtc())) {
      throw AuthFailure('Choose a future date and time.');
    }
    if (!AvailabilityUtils.isWholeStudioHour(studio, startAt)) {
      throw AuthFailure('Bookings must start on the hour.');
    }

    final DateTime endAt = startAt.toUtc().add(Duration(hours: hours));
    if (!AvailabilityUtils.isWithinOpenHours(
      studio: studio,
      startAt: startAt,
      endAt: endAt,
    )) {
      throw AuthFailure('Selected time is outside studio open hours.');
    }
  }

  Future<void> _assertScheduleClear({
    required StudioModel studio,
    required RoomModel room,
    required DateTime startAt,
    required int hours,
  }) async {
    final DateTime endAt = startAt.add(Duration(hours: hours));
    final List<ScheduleBlockModel> blocks = await _studios.getScheduleBlocks(
      studioId: studio.id,
      roomId: room.id,
      rangeStart: startAt,
      rangeEnd: endAt,
    );
    if (AvailabilityUtils.overlapsAnyBlock(
      blocks: blocks,
      roomId: room.id,
      startAt: startAt,
      endAt: endAt,
    )) {
      throw AuthFailure('That time is blocked by the studio schedule.');
    }
  }

  Future<void> _assertLocksClear({
    required String roomId,
    required DateTime startAt,
    required int hours,
  }) async {
    final DateTime startUtc = startAt.toUtc();
    final DateTime endAt = startUtc.add(Duration(hours: hours));
    final List<SlotOccupancy> overlapping = await getActiveRoomOccupancy(
      roomId: roomId,
      rangeStart: startUtc,
      rangeEnd: endAt,
    );
    if (overlapping.isNotEmpty) {
      throw AuthFailure('That time slot is already booked.');
    }
  }

  Future<double> _resolvedPlatformFeePercent(double requested) async {
    try {
      final settings = await _platform.getSettings();
      return settings.platformFeePercent;
    } catch (_) {
      return requested;
    }
  }

  Future<void> _commitBookingAndLocks({
    required BookingModel booking,
    required Map<String, dynamic> bookingUpdate,
    String? timeZone,
    bool releaseLocks = false,
    Map<String, dynamic>? lockMerge,
  }) async {
    final List<String> lockIds = lockIdsForRange(
      roomId: booking.roomId,
      startAt: booking.startAt,
      hours: booking.hours,
      timeZone: timeZone,
    );
    // Rules evaluate writes against committed data, so lock deletes cannot
    // observe a booking status change from the same batch.
    await _bookings.doc(booking.id).update(bookingUpdate);
    if (!releaseLocks && lockMerge == null) return;

    final WriteBatch batch = _firestore.batch();
    var pending = 0;
    for (final String lockId in lockIds) {
      final DocumentSnapshot<Map<String, dynamic>> snap = await _slotLocks
          .doc(lockId)
          .get();
      if (!snap.exists) continue;
      final String? lockBookingId = snap.data()?['bookingId'] as String?;
      if (lockBookingId != null && lockBookingId != booking.id) continue;
      if (releaseLocks) {
        batch.delete(_slotLocks.doc(lockId));
        pending += 1;
      } else if (lockMerge != null) {
        batch.set(_slotLocks.doc(lockId), lockMerge, SetOptions(merge: true));
        pending += 1;
      }
    }
    if (pending > 0) {
      await batch.commit();
    }
  }

  Future<void> releaseSlotLocks(
    BookingModel booking, {
    String? timeZone,
  }) async {
    final List<String> lockIds = lockIdsForRange(
      roomId: booking.roomId,
      startAt: booking.startAt,
      hours: booking.hours,
      timeZone: timeZone,
    );
    final WriteBatch batch = _firestore.batch();
    for (final String lockId in lockIds) {
      final DocumentSnapshot<Map<String, dynamic>> snap = await _slotLocks
          .doc(lockId)
          .get();
      if (!snap.exists) continue;
      final String? lockBookingId = snap.data()?['bookingId'] as String?;
      if (lockBookingId != null && lockBookingId != booking.id) continue;
      batch.delete(_slotLocks.doc(lockId));
    }
    await batch.commit();
  }

  Future<BookingModel> expireHold(BookingModel booking) async {
    if (booking.status != BookingStatus.awaitingPayment &&
        booking.status != BookingStatus.requested) {
      return booking;
    }
    if (!booking.isHoldExpired) {
      return booking;
    }
    try {
      await _functions.httpsCallable('expireBookingHold').call(
        <String, dynamic>{'bookingId': booking.id},
      );
    } on FirebaseFunctionsException catch (error) {
      if (!_isCallableUnavailable(error)) {
        throw AuthFailure(error.message ?? 'Could not expire the hold.');
      }
      final StudioModel? studio = await _studios.getStudioById(
        booking.studioId,
      );
      await _commitBookingAndLocks(
        booking: booking,
        bookingUpdate: <String, dynamic>{
          'status': BookingStatus.expired,
          'updatedAt': FieldValue.serverTimestamp(),
        },
        timeZone: studio?.timezone,
        releaseLocks: true,
      );
    }
    final DocumentSnapshot<Map<String, dynamic>> snap = await _bookings
        .doc(booking.id)
        .get();
    if (!snap.exists) return booking;
    return BookingModel.fromDoc(snap);
  }

  Future<BookingModel> cancelBooking({
    required BookingModel booking,
    required StudioModel studio,
    required String reason,
  }) async {
    if (!booking.canCancel) {
      throw AuthFailure('This booking cannot be cancelled.');
    }
    if (reason.trim().isEmpty) {
      throw AuthFailure('A cancellation reason is required.');
    }

    try {
      await _functions.httpsCallable('cancelBooking').call(<String, dynamic>{
        'bookingId': booking.id,
        'reason': reason.trim(),
      });
      await NotificationRepository().notifyOwnerBookingCancelled(
        booking: booking,
        reason: reason,
      );
    } on FirebaseFunctionsException catch (error) {
      if (!_isCallableUnavailable(error)) {
        throw AuthFailure(error.message ?? 'Could not cancel the booking.');
      }
      final double refundAmount = RefundUtils.musicianCancelRefund(
        booking: booking,
        studio: studio,
      );

      await _commitBookingAndLocks(
        booking: booking,
        bookingUpdate: <String, dynamic>{
          'status': BookingStatus.cancelled,
          'cancellationReason': reason.trim(),
          'refundAmount': refundAmount,
          'updatedAt': FieldValue.serverTimestamp(),
        },
        timeZone: studio.timezone,
        releaseLocks: true,
      );
      await NotificationRepository().notifyOwnerBookingCancelled(
        booking: booking,
        reason: reason,
      );
    }

    final BookingModel? updated = await getById(booking.id);
    if (updated == null) {
      throw AuthFailure('Could not update the booking.');
    }
    return updated;
  }

  Future<BookingModel> cancelBookingByOwner({
    required BookingModel booking,
    required String ownerId,
    required String reason,
  }) async {
    if (booking.ownerId != ownerId) {
      throw AuthFailure('You can only manage bookings for your own studio.');
    }
    if (booking.status != BookingStatus.confirmed &&
        booking.status != BookingStatus.awaitingPayment &&
        booking.status != BookingStatus.pendingVerification &&
        booking.status != BookingStatus.paymentRejected &&
        booking.status != BookingStatus.requested) {
      throw AuthFailure('Only active bookings can be cancelled.');
    }
    if (reason.trim().isEmpty) {
      throw AuthFailure('A cancellation reason is required.');
    }

    try {
      await _functions.httpsCallable('cancelBooking').call(<String, dynamic>{
        'bookingId': booking.id,
        'reason': reason.trim(),
      });
    } on FirebaseFunctionsException catch (error) {
      if (!_isCallableUnavailable(error)) {
        throw AuthFailure(error.message ?? 'Could not cancel the booking.');
      }
      final StudioModel? studio = await _studios.getStudioById(
        booking.studioId,
      );
      await _commitBookingAndLocks(
        booking: booking,
        bookingUpdate: <String, dynamic>{
          'status': BookingStatus.cancelled,
          'cancellationReason': reason.trim(),
          'refundAmount': 0,
          'updatedAt': FieldValue.serverTimestamp(),
        },
        timeZone: studio?.timezone,
        releaseLocks: true,
      );
      try {
        await NotificationRepository().createBookingRejected(
          booking: booking,
          reason: reason,
        );
      } catch (_) {
        // Booking status is already updated; notification write is best-effort
        // only after the owner action succeeds.
      }
    }

    final BookingModel? updated = await getById(booking.id);
    if (updated == null) {
      throw AuthFailure('Could not cancel the booking.');
    }
    return updated;
  }

  Future<BookingModel> completeBooking({
    required BookingModel booking,
    required String ownerId,
  }) async {
    if (booking.ownerId != ownerId) {
      throw AuthFailure('You can only manage bookings for your own studio.');
    }
    if (booking.status != BookingStatus.confirmed) {
      throw AuthFailure('Only confirmed bookings can be marked completed.');
    }
    if (booking.startAt.isAfter(DateTimeUtils.nowUtc())) {
      throw AuthFailure('A session can be completed only after it starts.');
    }

    try {
      await _functions.httpsCallable('completeBooking').call(<String, dynamic>{
        'bookingId': booking.id,
      });
    } on FirebaseFunctionsException catch (error) {
      if (!_isCallableUnavailable(error)) {
        throw AuthFailure(error.message ?? 'Could not complete the booking.');
      }
      final StudioModel? studio = await _studios.getStudioById(
        booking.studioId,
      );
      await _commitBookingAndLocks(
        booking: booking,
        bookingUpdate: <String, dynamic>{
          'status': BookingStatus.completed,
          'updatedAt': FieldValue.serverTimestamp(),
        },
        timeZone: studio?.timezone,
        releaseLocks: true,
      );
    }

    final BookingModel? updated = await getById(booking.id);
    if (updated == null) {
      throw AuthFailure('Could not complete the booking.');
    }
    return updated;
  }

  Future<BookingModel> rescheduleBooking({
    required BookingModel booking,
    required StudioModel studio,
    required RoomModel room,
    required DateTime newStartAt,
    required int hours,
  }) async {
    if (!booking.canManage) {
      throw AuthFailure('Only upcoming confirmed bookings can be rescheduled.');
    }
    _validateLocally(
      studio: studio,
      room: room,
      startAt: newStartAt,
      hours: hours,
    );

    try {
      await _functions.httpsCallable('rescheduleBooking').call(
        <String, dynamic>{
          'bookingId': booking.id,
          'startAtMs': newStartAt.toUtc().millisecondsSinceEpoch,
          'hours': hours,
        },
      );
      final BookingModel? moved = await getById(booking.id);
      if (moved == null) {
        throw AuthFailure('Could not reschedule the booking.');
      }
      return moved;
    } on FirebaseFunctionsException catch (error) {
      if (!_isCallableUnavailable(error)) {
        throw AuthFailure(error.message ?? 'Could not reschedule the booking.');
      }
    }

    await _assertScheduleClear(
      studio: studio,
      room: room,
      startAt: newStartAt,
      hours: hours,
    );

    final DateTime newStartUtc = newStartAt.toUtc();
    final DateTime newEndAt = newStartUtc.add(Duration(hours: hours));
    final double roomCharge = PricingUtils.roomCharge(
      studio: studio,
      room: room,
      startAt: newStartUtc,
      hours: hours,
    );
    final double addonFees = booking.addonFees;
    final double previousSubtotal = booking.roomCharge + booking.addonFees;
    final double platformFeeRatio = previousSubtotal == 0
        ? 0
        : booking.platformFee / previousSubtotal;
    final double platformFee = (roomCharge + addonFees) * platformFeeRatio;
    final double total = roomCharge + addonFees + platformFee;

    final List<String> oldLocks = lockIdsForRange(
      roomId: booking.roomId,
      startAt: booking.startAt,
      hours: booking.hours,
      timeZone: studio.timezone,
    );
    final List<String> newLocks = lockIdsForRange(
      roomId: room.id,
      startAt: newStartUtc,
      hours: hours,
      timeZone: studio.timezone,
    );

    try {
      await _firestore.runTransaction((Transaction transaction) async {
        final List<DocumentSnapshot<Map<String, dynamic>>> oldLockSnaps =
            <DocumentSnapshot<Map<String, dynamic>>>[];
        for (final String lockId in oldLocks) {
          oldLockSnaps.add(await transaction.get(_slotLocks.doc(lockId)));
        }

        await _claimLocksInTransaction(
          transaction: transaction,
          lockIds: newLocks,
          bookingId: booking.id,
          roomId: room.id,
          studioId: studio.id,
          musicianId: booking.musicianId,
          startAt: newStartUtc,
          endAt: newEndAt,
          expiresAt: newEndAt,
          skipBookingIds: <String>[booking.id],
        );

        for (final DocumentSnapshot<Map<String, dynamic>> lockSnap
            in oldLockSnaps) {
          if (!lockSnap.exists) continue;
          if (newLocks.contains(lockSnap.id)) continue;
          final String? lockBookingId =
              lockSnap.data()?['bookingId'] as String?;
          if (lockBookingId != null && lockBookingId != booking.id) continue;
          transaction.delete(lockSnap.reference);
        }

        transaction.update(_bookings.doc(booking.id), <String, dynamic>{
          'startAt': Timestamp.fromDate(newStartUtc),
          'endAt': Timestamp.fromDate(newEndAt.toUtc()),
          'hours': hours,
          'hourlyRate': room.hourlyRate,
          'roomCharge': roomCharge,
          'platformFee': platformFee,
          'total': total,
          'holdExpiresAt': Timestamp.fromDate(newEndAt.toUtc()),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      });
    } on AuthFailure {
      rethrow;
    } catch (error) {
      throw AuthFailure(AuthExceptionMapper.messageOf(error));
    }

    final BookingModel? updated = await getById(booking.id);
    if (updated == null) {
      throw AuthFailure('Could not reschedule the booking.');
    }
    return updated;
  }

  /// Records a walk-in session paid in cash at the studio.
  /// Cash is admin-only and confirms the booking immediately.
  Future<BookingModel> createWalkInCashBooking({
    required String ownerId,
    required StudioModel studio,
    required RoomModel room,
    required String musicianName,
    required DateTime startAt,
    required int hours,
  }) async {
    if (studio.ownerId != ownerId) {
      throw AuthFailure('You can only record walk-ins for your own studio.');
    }
    if (room.studioId != studio.id) {
      throw AuthFailure('That room does not belong to this studio.');
    }
    if (!room.isActive) {
      throw AuthFailure('This room is not currently available.');
    }
    final String name = musicianName.trim();
    if (name.isEmpty) {
      throw AuthFailure('Walk-in musician name is required.');
    }
    if (hours < BookingEngineConstants.minHours ||
        hours > BookingEngineConstants.maxHours) {
      throw AuthFailure(
        'Booking duration must be between ${BookingEngineConstants.minHours} and ${BookingEngineConstants.maxHours} hours.',
      );
    }

    if (!AvailabilityUtils.isWholeStudioHour(studio, startAt)) {
      throw AuthFailure('Walk-in sessions must start on the hour.');
    }
    final DateTime startUtc = startAt.toUtc();
    final DateTime endAt = startUtc.add(Duration(hours: hours));
    if (!endAt.isAfter(DateTimeUtils.nowUtc())) {
      throw AuthFailure('Choose a walk-in time that has not already ended.');
    }
    if (!AvailabilityUtils.isWithinOpenHours(
      studio: studio,
      startAt: startUtc,
      endAt: endAt,
    )) {
      throw AuthFailure('Selected time is outside studio open hours.');
    }
    await _assertScheduleClear(
      studio: studio,
      room: room,
      startAt: startUtc,
      hours: hours,
    );

    final List<SlotOccupancy> overlapping = await getActiveRoomOccupancy(
      roomId: room.id,
      rangeStart: startUtc,
      rangeEnd: endAt,
    );
    if (overlapping.isNotEmpty) {
      throw AuthFailure('That time slot is already booked.');
    }

    final double roomCharge = PricingUtils.roomCharge(
      studio: studio,
      room: room,
      startAt: startUtc,
      hours: hours,
    );
    final DocumentReference<Map<String, dynamic>> bookingRef = _bookings.doc();
    final DocumentReference<Map<String, dynamic>> paymentRef = _firestore
        .collection(FirestoreCollections.payments)
        .doc();
    final List<String> lockIds = lockIdsForRange(
      roomId: room.id,
      startAt: startUtc,
      hours: hours,
      timeZone: studio.timezone,
    );

    try {
      await _firestore.runTransaction((Transaction transaction) async {
        await _claimLocksInTransaction(
          transaction: transaction,
          lockIds: lockIds,
          bookingId: bookingRef.id,
          roomId: room.id,
          studioId: studio.id,
          musicianId: ownerId,
          startAt: startUtc,
          endAt: endAt,
          expiresAt: endAt,
        );

        final BookingModel booking = BookingModel(
          id: bookingRef.id,
          musicianId: 'walk-in',
          musicianName: name,
          studioId: studio.id,
          studioName: studio.name,
          studioCity: studio.city,
          roomId: room.id,
          roomName: room.name,
          ownerId: ownerId,
          startAt: startUtc,
          endAt: endAt,
          hours: hours,
          hourlyRate: room.hourlyRate,
          roomCharge: roomCharge,
          addonFees: 0,
          platformFee: 0,
          total: roomCharge,
          status: BookingStatus.confirmed,
          holdExpiresAt: endAt,
          paymentId: paymentRef.id,
          paymentStatus: 'verified',
          paymentMethod: 'cash',
          source: 'walkIn',
        );

        transaction.set(bookingRef, <String, dynamic>{
          ...booking.toMap(forCreate: true),
          'paidAt': FieldValue.serverTimestamp(),
        });
        transaction.set(paymentRef, <String, dynamic>{
          'bookingId': bookingRef.id,
          'musicianId': 'walk-in',
          'ownerId': ownerId,
          'studioId': studio.id,
          'amount': roomCharge,
          'method': 'cash',
          'status': 'verified',
          'source': 'walkIn',
          'referenceNumber':
              'CASH-${bookingRef.id.substring(0, 6).toUpperCase()}',
          'isDemo': false,
          'reviewedBy': ownerId,
          'createdAt': FieldValue.serverTimestamp(),
          'reviewedAt': FieldValue.serverTimestamp(),
        });
        for (final String lockId in lockIds) {
          transaction.set(_slotLocks.doc(lockId), <String, dynamic>{
            'confirmed': true,
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
        }
      });
    } on AuthFailure {
      rethrow;
    } catch (error) {
      throw AuthFailure(AuthExceptionMapper.messageOf(error));
    }

    final BookingModel? created = await getById(bookingRef.id);
    if (created == null) {
      throw AuthFailure('Walk-in booking could not be saved.');
    }
    return created;
  }

  Future<BookingModel> markNoShow({
    required BookingModel booking,
    required String ownerId,
  }) async {
    if (booking.ownerId != ownerId) {
      throw AuthFailure('You can only manage bookings for your own studio.');
    }
    if (!booking.canMarkNoShow) {
      throw AuthFailure(
        'Only started confirmed sessions can be marked no-show.',
      );
    }

    try {
      await _functions.httpsCallable('markBookingNoShow').call(
        <String, dynamic>{'bookingId': booking.id},
      );
    } on FirebaseFunctionsException catch (error) {
      if (!_isCallableUnavailable(error)) {
        throw AuthFailure(
          error.message ?? 'Could not mark the booking as no-show.',
        );
      }
      final StudioModel? studio = await _studios.getStudioById(
        booking.studioId,
      );
      await _commitBookingAndLocks(
        booking: booking,
        bookingUpdate: <String, dynamic>{
          'status': BookingStatus.noShow,
          'updatedAt': FieldValue.serverTimestamp(),
        },
        timeZone: studio?.timezone,
        releaseLocks: true,
      );
      try {
        await NotificationRepository().createNoShow(booking: booking);
      } catch (_) {}
    }

    final BookingModel? updated = await getById(booking.id);
    if (updated == null) {
      throw AuthFailure('Could not mark the booking as no-show.');
    }
    return updated;
  }

  Future<BookingModel> respondToBookingRequest({
    required BookingModel booking,
    required String ownerId,
    required String action,
    String reason = '',
  }) async {
    if (booking.ownerId != ownerId) {
      throw AuthFailure('You can only manage bookings for your own studio.');
    }
    if (booking.status != BookingStatus.requested) {
      throw AuthFailure('This booking is not awaiting a request decision.');
    }
    if (action != 'accept' && action != 'decline') {
      throw AuthFailure('Choose accept or decline.');
    }
    if (action == 'decline' && reason.trim().isEmpty) {
      throw AuthFailure('A decline reason is required.');
    }

    try {
      await _functions.httpsCallable('respondToBookingRequest').call(
        <String, dynamic>{
          'bookingId': booking.id,
          'action': action,
          'reason': reason.trim(),
        },
      );
    } on FirebaseFunctionsException catch (error) {
      if (!_isCallableUnavailable(error)) {
        throw AuthFailure(error.message ?? 'Could not update the request.');
      }
      final StudioModel? studio = await _studios.getStudioById(
        booking.studioId,
      );
      if (action == 'accept') {
        final DateTime holdExpiresAt = DateTimeUtils.nowUtc().add(
          BookingEngineConstants.holdTtl,
        );
        await _commitBookingAndLocks(
          booking: booking,
          bookingUpdate: <String, dynamic>{
            'status': BookingStatus.awaitingPayment,
            'holdExpiresAt': Timestamp.fromDate(holdExpiresAt),
            'updatedAt': FieldValue.serverTimestamp(),
          },
          timeZone: studio?.timezone,
          lockMerge: <String, dynamic>{
            'expiresAt': Timestamp.fromDate(holdExpiresAt),
            'updatedAt': FieldValue.serverTimestamp(),
          },
        );
        try {
          await NotificationRepository().createRequestDecision(
            booking: booking,
            accepted: true,
          );
        } catch (_) {}
      } else {
        await _commitBookingAndLocks(
          booking: booking,
          bookingUpdate: <String, dynamic>{
            'status': BookingStatus.declined,
            'cancellationReason': reason.trim(),
            'updatedAt': FieldValue.serverTimestamp(),
          },
          timeZone: studio?.timezone,
          releaseLocks: true,
        );
        try {
          await NotificationRepository().createRequestDecision(
            booking: booking,
            accepted: false,
            reason: reason,
          );
        } catch (_) {}
      }
    }

    final BookingModel? updated = await getById(booking.id);
    if (updated == null) {
      throw AuthFailure('Could not update the request.');
    }
    return updated;
  }

  bool _isCallableUnavailable(FirebaseFunctionsException error) {
    final String code = error.code.toLowerCase();
    return code == 'not-found' ||
        code == 'unimplemented' ||
        code == 'unavailable';
  }
}
