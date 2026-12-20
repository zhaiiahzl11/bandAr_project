import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';

import '../core/constants/app_constants.dart';
import '../core/constants/firestore_collections.dart';
import '../core/utils/auth_exceptions.dart';
import '../models/equipment_addon_model.dart';
import '../models/room_model.dart';
import '../models/schedule_block_model.dart';
import '../models/studio_model.dart';
import 'audit_repository.dart';
import 'booking_repository.dart';

class StudioRepository {
  StudioRepository({
    FirebaseFirestore? firestore,
    FirebaseFunctions? functions,
    this._bookingRepository,
    AuditRepository? auditRepository,
  }) : _firestore = firestore ?? FirebaseFirestore.instance,
       _functions =
           functions ??
           FirebaseFunctions.instanceFor(region: 'asia-southeast1'),
       _audit = auditRepository ?? AuditRepository(firestore: firestore);

  final FirebaseFirestore _firestore;
  final FirebaseFunctions _functions;
  final BookingRepository? _bookingRepository;
  final AuditRepository _audit;

  CollectionReference<Map<String, dynamic>> get _studios =>
      _firestore.collection(FirestoreCollections.studios);

  Stream<List<StudioModel>> watchAllStudios() {
    return _studios.snapshots().map((QuerySnapshot<Map<String, dynamic>> snap) {
      final List<StudioModel> studios = snap.docs
          .map(StudioModel.fromDoc)
          .toList();
      studios.sort(
        (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
      );
      return studios;
    });
  }

  Future<List<StudioModel>> getAllStudios() async {
    final QuerySnapshot<Map<String, dynamic>> snap = await _studios.get();
    return snap.docs.map(StudioModel.fromDoc).toList();
  }

  Future<StudioModel> setStudioStatus({
    required String studioId,
    required String status,
    String? reason,
    required String actorUid,
  }) async {
    final Set<String> allowed = <String>{
      StudioStatus.pending,
      StudioStatus.approved,
      StudioStatus.rejected,
      StudioStatus.suspended,
    };
    if (!allowed.contains(status)) {
      throw AuthFailure('Invalid studio status.');
    }

    try {
      await _functions.httpsCallable('setStudioStatus').call(<String, dynamic>{
        'studioId': studioId,
        'status': status,
        'reason': reason,
      });
    } on FirebaseFunctionsException catch (error) {
      final String code = error.code.toLowerCase();
      final bool unavailable =
          code == 'not-found' ||
          code == 'unimplemented' ||
          code == 'unavailable';
      if (!unavailable) {
        throw AuthFailure(error.message ?? 'Could not update studio status.');
      }
      // Client fallback when Cloud Functions are not deployed.
      await _studios.doc(studioId).update(<String, dynamic>{
        'status': status,
        'statusReason': reason,
        'statusChangedBy': actorUid,
        'statusChangedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      await _audit.record(
        type: 'setStudioStatus',
        actorUid: actorUid,
        studioId: studioId,
        status: status,
        reason: reason,
      );
    }

    final StudioModel? updated = await getStudioById(studioId);
    if (updated == null) {
      throw AuthFailure('Studio was not found after status update.');
    }
    return updated;
  }

  Future<List<StudioModel>> getApprovedStudios({
    String? city,
    int? limit,
    DocumentSnapshot<Map<String, dynamic>>? startAfter,
  }) async {
    Query<Map<String, dynamic>> query = _studios.where(
      'status',
      isEqualTo: StudioStatus.approved,
    );
    if (city != null && city.trim().isNotEmpty) {
      query = query.where('city', isEqualTo: city.trim());
    }
    if (startAfter != null) {
      query = query.startAfterDocument(startAfter);
    }
    if (limit != null && limit > 0) {
      query = query.limit(limit);
    }
    final QuerySnapshot<Map<String, dynamic>> snap = await query.get();
    return snap.docs.map(StudioModel.fromDoc).toList();
  }

  Future<StudioModel?> getStudioById(String studioId) async {
    final DocumentSnapshot<Map<String, dynamic>> snap = await _studios
        .doc(studioId)
        .get();
    if (!snap.exists) return null;
    return StudioModel.fromDoc(snap);
  }

  Stream<StudioModel?> watchStudio(String studioId) {
    return _studios.doc(studioId).snapshots().map((snap) {
      if (!snap.exists) return null;
      return StudioModel.fromDoc(snap);
    });
  }

  Future<StudioModel?> getStudioForOwner(String ownerId) async {
    final QuerySnapshot<Map<String, dynamic>> snap = await _studios
        .where('ownerId', isEqualTo: ownerId)
        .limit(1)
        .get();
    if (snap.docs.isEmpty) return null;
    return StudioModel.fromDoc(snap.docs.first);
  }

  Stream<StudioModel?> watchStudioForOwner(String ownerId) {
    return _studios
        .where('ownerId', isEqualTo: ownerId)
        .limit(1)
        .snapshots()
        .map((QuerySnapshot<Map<String, dynamic>> snap) {
          if (snap.docs.isEmpty) return null;
          return StudioModel.fromDoc(snap.docs.first);
        });
  }

  Future<StudioModel> createStudio({
    required String ownerId,
    required String name,
    required String address,
    required String city,
    required String contactNumber,
    String description = '',
    required String houseRules,
    required String cancellationPolicy,
    int cancellationHoursNotice = 24,
    double refundPercent = 0,
    Map<String, Map<String, String>> weeklyHours =
        const <String, Map<String, String>>{},
  }) async {
    final StudioModel? existing = await getStudioForOwner(ownerId);
    if (existing != null) {
      throw AuthFailure('You already have a studio profile.');
    }
    if (name.trim().isEmpty || city.trim().isEmpty) {
      throw AuthFailure('Studio name and city are required.');
    }

    final DocumentReference<Map<String, dynamic>> ref = _studios.doc();
    final StudioModel studio = StudioModel(
      id: ref.id,
      ownerId: ownerId,
      name: name.trim(),
      address: address.trim(),
      city: city.trim(),
      contactNumber: contactNumber.trim(),
      description: description.trim(),
      houseRules: houseRules.trim(),
      cancellationPolicy: cancellationPolicy.trim(),
      status: StudioStatus.pending,
      cancellationHoursNotice: cancellationHoursNotice,
      refundPercent: refundPercent,
      weeklyHours: weeklyHours.isEmpty ? _defaultWeeklyHours() : weeklyHours,
    );
    await ref.set(studio.toMap(forCreate: true));
    return studio;
  }

  Future<StudioModel> updateStudioProfile({
    required StudioModel studio,
    required String ownerId,
  }) async {
    _ensureOwner(studio, ownerId);
    if (studio.name.trim().isEmpty || studio.city.trim().isEmpty) {
      throw AuthFailure('Studio name and city are required.');
    }
    await _studios.doc(studio.id).update(studio.toMap());
    final StudioModel? updated = await getStudioById(studio.id);
    if (updated == null) {
      throw AuthFailure('Could not update studio profile.');
    }
    return updated;
  }

  Future<StudioModel> updateStudioImages({
    required StudioModel studio,
    required String ownerId,
    required List<String> imageUrls,
  }) async {
    _ensureOwner(studio, ownerId);
    await _studios.doc(studio.id).update(<String, dynamic>{
      'imageUrls': imageUrls,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    final StudioModel? updated = await getStudioById(studio.id);
    if (updated == null) {
      throw AuthFailure('Could not update studio images.');
    }
    return updated;
  }

  Future<StudioModel> updateWeeklyHours({
    required StudioModel studio,
    required String ownerId,
    required Map<String, Map<String, String>> weeklyHours,
  }) async {
    _ensureOwner(studio, ownerId);
    await _studios.doc(studio.id).update(<String, dynamic>{
      'weeklyHours': weeklyHours,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    final StudioModel? updated = await getStudioById(studio.id);
    if (updated == null) {
      throw AuthFailure('Could not update schedule hours.');
    }
    return updated;
  }

  Future<List<RoomModel>> getRoomsForStudio(
    String studioId, {
    bool activeOnly = true,
  }) async {
    Query<Map<String, dynamic>> query = _studios
        .doc(studioId)
        .collection(FirestoreCollections.rooms);
    if (activeOnly) {
      query = query.where('isActive', isEqualTo: true);
    }
    final QuerySnapshot<Map<String, dynamic>> snap = await query.get();
    final List<RoomModel> rooms = snap.docs.map(RoomModel.fromDoc).toList();
    rooms.sort((a, b) => a.name.compareTo(b.name));
    return rooms;
  }

  Stream<List<RoomModel>> watchRooms(String studioId) {
    return _studios
        .doc(studioId)
        .collection(FirestoreCollections.rooms)
        .snapshots()
        .map((QuerySnapshot<Map<String, dynamic>> snap) {
          final List<RoomModel> rooms = snap.docs
              .map(RoomModel.fromDoc)
              .toList();
          rooms.sort((a, b) => a.name.compareTo(b.name));
          return rooms;
        });
  }

  Future<RoomModel?> getRoom({
    required String studioId,
    required String roomId,
  }) async {
    final DocumentSnapshot<Map<String, dynamic>> snap = await _studios
        .doc(studioId)
        .collection(FirestoreCollections.rooms)
        .doc(roomId)
        .get();
    if (!snap.exists) return null;
    return RoomModel.fromDoc(snap);
  }

  Future<RoomModel> upsertRoom({
    required StudioModel studio,
    required String ownerId,
    String? roomId,
    required String name,
    required int capacity,
    required double hourlyRate,
    String description = '',
    required List<EquipmentAddonModel> equipmentAddons,
    String? imageUrl,
    bool isActive = true,
    int blockHours = 0,
    double blockRate = 0,
  }) async {
    _ensureOwner(studio, ownerId);
    if (name.trim().isEmpty) {
      throw AuthFailure('Room name is required.');
    }
    if (capacity < 1) {
      throw AuthFailure('Capacity must be at least 1.');
    }
    if (hourlyRate <= 0) {
      throw AuthFailure('Hourly rate must be greater than zero.');
    }

    final CollectionReference<Map<String, dynamic>> roomsRef = _studios
        .doc(studio.id)
        .collection(FirestoreCollections.rooms);
    final DocumentReference<Map<String, dynamic>> ref = roomId == null
        ? roomsRef.doc()
        : roomsRef.doc(roomId);

    final RoomModel room = RoomModel(
      id: ref.id,
      studioId: studio.id,
      name: name.trim(),
      capacity: capacity,
      hourlyRate: hourlyRate,
      description: description.trim(),
      equipmentAddons: equipmentAddons,
      imageUrl: imageUrl,
      isActive: isActive,
      blockHours: blockHours < 0 ? 0 : blockHours,
      blockRate: blockRate < 0 ? 0 : blockRate,
    );

    await ref.set(
      room.toMap(forCreate: roomId == null),
      SetOptions(merge: true),
    );
    final RoomModel? saved = await getRoom(studioId: studio.id, roomId: ref.id);
    if (saved == null) {
      throw AuthFailure('Could not save room.');
    }
    return saved;
  }

  Future<void> deleteRoom({
    required StudioModel studio,
    required String ownerId,
    required String roomId,
  }) async {
    _ensureOwner(studio, ownerId);
    final QuerySnapshot<Map<String, dynamic>> ownerBookings = await _firestore
        .collection(FirestoreCollections.bookings)
        .where('ownerId', isEqualTo: ownerId)
        .get();
    final bool hasActive = ownerBookings.docs.any((doc) {
      final Map<String, dynamic> data = doc.data();
      if (data['roomId'] != roomId) return false;
      final String status = data['status'] as String? ?? '';
      return status == BookingStatus.awaitingPayment ||
          status == BookingStatus.pendingVerification ||
          status == BookingStatus.paymentRejected ||
          status == BookingStatus.confirmed ||
          status == BookingStatus.requested;
    });
    if (hasActive) {
      throw AuthFailure(
        'This room still has active bookings. Cancel or complete them first.',
      );
    }
    await _studios
        .doc(studio.id)
        .collection(FirestoreCollections.rooms)
        .doc(roomId)
        .delete();
  }

  Future<void> setRoomActive({
    required StudioModel studio,
    required String ownerId,
    required String roomId,
    required bool isActive,
  }) async {
    _ensureOwner(studio, ownerId);
    await _studios
        .doc(studio.id)
        .collection(FirestoreCollections.rooms)
        .doc(roomId)
        .update(<String, dynamic>{
          'isActive': isActive,
          'updatedAt': FieldValue.serverTimestamp(),
        });
  }

  Future<List<ScheduleBlockModel>> getScheduleBlocks({
    required String studioId,
    required String roomId,
    required DateTime rangeStart,
    required DateTime rangeEnd,
  }) async {
    final QuerySnapshot<Map<String, dynamic>> snap = await _studios
        .doc(studioId)
        .collection(FirestoreCollections.scheduleBlocks)
        .where('roomId', isEqualTo: roomId)
        .where('startAt', isLessThan: Timestamp.fromDate(rangeEnd.toUtc()))
        .get();

    return snap.docs
        .map(ScheduleBlockModel.fromDoc)
        .where((ScheduleBlockModel block) => block.endAt.isAfter(rangeStart))
        .toList();
  }

  Future<List<ScheduleBlockModel>> getAllScheduleBlocks(String studioId) async {
    final QuerySnapshot<Map<String, dynamic>> snap = await _studios
        .doc(studioId)
        .collection(FirestoreCollections.scheduleBlocks)
        .orderBy('startAt')
        .get();
    return snap.docs.map(ScheduleBlockModel.fromDoc).toList();
  }

  Future<ScheduleBlockModel> addScheduleBlock({
    required StudioModel studio,
    required String ownerId,
    required String roomId,
    required DateTime startAt,
    required DateTime endAt,
    required String reason,
    bool weekly = false,
    DateTime? weeklyUntil,
  }) async {
    _ensureOwner(studio, ownerId);
    if (!endAt.isAfter(startAt)) {
      throw AuthFailure('Block end time must be after the start time.');
    }

    final List<(DateTime, DateTime)> windows = <(DateTime, DateTime)>[
      (startAt.toUtc(), endAt.toUtc()),
    ];
    if (weekly) {
      final DateTime until =
          (weeklyUntil ?? startAt.add(const Duration(days: 56))).toUtc();
      DateTime cursorStart = startAt.toUtc().add(const Duration(days: 7));
      DateTime cursorEnd = endAt.toUtc().add(const Duration(days: 7));
      while (!cursorStart.isAfter(until) && windows.length < 16) {
        windows.add((cursorStart, cursorEnd));
        cursorStart = cursorStart.add(const Duration(days: 7));
        cursorEnd = cursorEnd.add(const Duration(days: 7));
      }
    }

    final BookingRepository bookings =
        _bookingRepository ?? BookingRepository(studioRepository: this);
    for (final (DateTime windowStart, DateTime windowEnd) in windows) {
      final active = await bookings.getActiveRoomOccupancy(
        roomId: roomId,
        rangeStart: windowStart,
        rangeEnd: windowEnd,
      );
      if (active.isNotEmpty) {
        throw AuthFailure(
          'Cannot block this period. It overlaps an existing booking or hold.',
        );
      }
    }

    final String seriesId = weekly
        ? _studios
              .doc(studio.id)
              .collection(FirestoreCollections.scheduleBlocks)
              .doc()
              .id
        : '';
    ScheduleBlockModel? first;
    for (final (DateTime windowStart, DateTime windowEnd) in windows) {
      final DocumentReference<Map<String, dynamic>> ref = _studios
          .doc(studio.id)
          .collection(FirestoreCollections.scheduleBlocks)
          .doc();
      await ref.set(<String, dynamic>{
        'studioId': studio.id,
        'roomId': roomId,
        'startAt': Timestamp.fromDate(windowStart),
        'endAt': Timestamp.fromDate(windowEnd),
        'reason': reason.trim(),
        if (seriesId.isNotEmpty) 'seriesId': seriesId,
        'createdAt': FieldValue.serverTimestamp(),
      });
      first ??= ScheduleBlockModel.fromDoc(await ref.get());
    }
    return first!;
  }

  Future<void> deleteScheduleBlock({
    required StudioModel studio,
    required String ownerId,
    required String blockId,
  }) async {
    _ensureOwner(studio, ownerId);
    await _studios
        .doc(studio.id)
        .collection(FirestoreCollections.scheduleBlocks)
        .doc(blockId)
        .delete();
  }

  Future<List<String>> getApprovedCities() async {
    final List<StudioModel> studios = await getApprovedStudios();
    final Set<String> cities = studios
        .map((StudioModel s) => s.city.trim())
        .where((String c) => c.isNotEmpty)
        .toSet();
    final List<String> sorted = cities.toList()..sort();
    return sorted;
  }

  void _ensureOwner(StudioModel studio, String ownerId) {
    if (studio.ownerId != ownerId) {
      throw AuthFailure('You can only manage your own studio.');
    }
  }

  Map<String, Map<String, String>> _defaultWeeklyHours() {
    const Map<String, String> day = <String, String>{
      'open': '10:00',
      'close': '22:00',
    };
    return <String, Map<String, String>>{
      'mon': Map<String, String>.from(day),
      'tue': Map<String, String>.from(day),
      'wed': Map<String, String>.from(day),
      'thu': Map<String, String>.from(day),
      'fri': Map<String, String>.from(day),
      'sat': Map<String, String>.from(day),
      'sun': Map<String, String>.from(day),
    };
  }
}
