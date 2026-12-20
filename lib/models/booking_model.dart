import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants/app_constants.dart';
import '../core/utils/date_time_utils.dart';
import '../core/utils/firestore_parsers.dart';
import 'equipment_addon_model.dart';

class BookingModel {
  const BookingModel({
    required this.id,
    required this.musicianId,
    required this.musicianName,
    required this.studioId,
    required this.studioName,
    required this.studioCity,
    required this.roomId,
    required this.roomName,
    required this.startAt,
    required this.endAt,
    required this.hours,
    required this.hourlyRate,
    required this.roomCharge,
    required this.addonFees,
    required this.platformFee,
    required this.total,
    required this.status,
    this.selectedAddons = const <EquipmentAddonModel>[],
    this.cancellationReason,
    this.refundAmount = 0,
    this.ownerId,
    this.holdExpiresAt,
    this.createdAt,
    this.updatedAt,
    this.paidAt,
    this.paymentId,
    this.paymentStatus,
    this.paymentMethod,
    this.paymentReference,
    this.paymentProofUrl,
    this.paymentRejectionReason,
    this.source,
    this.bandmates = const <String>[],
    this.splitCount = 1,
  });

  final String id;
  final String musicianId;
  final String musicianName;
  final String studioId;
  final String studioName;
  final String studioCity;
  final String roomId;
  final String roomName;
  final DateTime startAt;
  final DateTime endAt;
  final int hours;
  final double hourlyRate;
  final double roomCharge;
  final double addonFees;
  final double platformFee;
  final double total;
  final String status;
  final List<EquipmentAddonModel> selectedAddons;
  final String? cancellationReason;
  final double refundAmount;
  final String? ownerId;
  final DateTime? holdExpiresAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime? paidAt;
  final String? paymentId;
  final String? paymentStatus;
  final String? paymentMethod;
  final String? paymentReference;
  final String? paymentProofUrl;
  final String? paymentRejectionReason;
  final String? source;
  final List<String> bandmates;
  final int splitCount;

  bool get isUpcoming =>
      status == BookingStatus.confirmed &&
      startAt.isAfter(DateTimeUtils.nowUtc());

  bool get isPast =>
      endAt.isBefore(DateTimeUtils.nowUtc()) ||
      status == BookingStatus.completed ||
      status == BookingStatus.cancelled ||
      status == BookingStatus.declined ||
      status == BookingStatus.expired ||
      status == BookingStatus.noShow;

  bool get canManage =>
      status == BookingStatus.confirmed &&
      startAt.isAfter(DateTimeUtils.nowUtc());

  bool get canCancel =>
      canManage ||
      status == BookingStatus.awaitingPayment ||
      status == BookingStatus.paymentRejected ||
      status == BookingStatus.requested;

  bool get canRebook =>
      status == BookingStatus.completed ||
      status == BookingStatus.cancelled ||
      status == BookingStatus.declined ||
      status == BookingStatus.expired ||
      status == BookingStatus.noShow;

  bool get canMarkNoShow =>
      status == BookingStatus.confirmed &&
      !startAt.isAfter(DateTimeUtils.nowUtc());

  bool get canReview =>
      status == BookingStatus.completed &&
      endAt.isBefore(DateTimeUtils.nowUtc());

  bool get isHoldExpired {
    if (status != BookingStatus.awaitingPayment &&
        status != BookingStatus.requested) {
      return false;
    }
    if (holdExpiresAt == null) return false;
    return !holdExpiresAt!.isAfter(DateTimeUtils.nowUtc());
  }

  bool get awaitsPaymentProof =>
      status == BookingStatus.awaitingPayment ||
      status == BookingStatus.paymentRejected;

  /// Submitted or held, still waiting for studio approval.
  bool get isPendingSlot =>
      status == BookingStatus.pendingVerification ||
      (status == BookingStatus.awaitingPayment && !isHoldExpired) ||
      (status == BookingStatus.requested && !isHoldExpired);

  bool get isBookedSlot => status == BookingStatus.confirmed;

  bool get occupiesSlot =>
      status == BookingStatus.confirmed ||
      status == BookingStatus.pendingVerification ||
      (status == BookingStatus.awaitingPayment && !isHoldExpired) ||
      (status == BookingStatus.requested && !isHoldExpired);

  double get splitShare => splitCount <= 1 ? total : total / splitCount;

  Map<String, dynamic> toMap({bool forCreate = false}) {
    final Map<String, dynamic> data = <String, dynamic>{
      'musicianId': musicianId,
      'musicianName': musicianName,
      'studioId': studioId,
      'studioName': studioName,
      'studioCity': studioCity,
      'roomId': roomId,
      'roomName': roomName,
      'ownerId': ownerId,
      'startAt': Timestamp.fromDate(startAt.toUtc()),
      'endAt': Timestamp.fromDate(endAt.toUtc()),
      'hours': hours,
      'hourlyRate': hourlyRate,
      'roomCharge': roomCharge,
      'addonFees': addonFees,
      'platformFee': platformFee,
      'total': total,
      'status': status,
      'selectedAddons': selectedAddons
          .map((EquipmentAddonModel e) => e.toMap())
          .toList(),
      'cancellationReason': cancellationReason,
      'refundAmount': refundAmount,
      'updatedAt': FieldValue.serverTimestamp(),
      if (holdExpiresAt != null)
        'holdExpiresAt': Timestamp.fromDate(holdExpiresAt!.toUtc()),
      if (paidAt != null) 'paidAt': Timestamp.fromDate(paidAt!.toUtc()),
      if (paymentId != null) 'paymentId': paymentId,
      if (paymentStatus != null) 'paymentStatus': paymentStatus,
      if (paymentMethod != null) 'paymentMethod': paymentMethod,
      if (paymentReference != null) 'paymentReference': paymentReference,
      if (paymentProofUrl != null) 'paymentProofUrl': paymentProofUrl,
      if (paymentRejectionReason != null)
        'paymentRejectionReason': paymentRejectionReason,
      if (source != null) 'source': source,
      'bandmates': bandmates,
      'splitCount': splitCount < 1 ? 1 : splitCount,
    };
    if (forCreate) {
      data['createdAt'] = FieldValue.serverTimestamp();
    }
    return data;
  }

  factory BookingModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final Map<String, dynamic> map = doc.data() ?? <String, dynamic>{};
    final List<dynamic> rawAddons =
        (map['selectedAddons'] as List<dynamic>?) ?? <dynamic>[];
    return BookingModel(
      id: doc.id,
      musicianId: map['musicianId'] as String? ?? '',
      musicianName: map['musicianName'] as String? ?? '',
      studioId: map['studioId'] as String? ?? '',
      studioName: map['studioName'] as String? ?? '',
      studioCity: map['studioCity'] as String? ?? '',
      roomId: map['roomId'] as String? ?? '',
      roomName: map['roomName'] as String? ?? '',
      ownerId: map['ownerId'] as String?,
      startAt:
          FirestoreParsers.readTimestamp(map['startAt']) ??
          DateTime.now().toUtc(),
      endAt:
          FirestoreParsers.readTimestamp(map['endAt']) ??
          DateTime.now().toUtc(),
      hours: FirestoreParsers.readInt(map['hours'], 1),
      hourlyRate: FirestoreParsers.readDouble(map['hourlyRate']),
      roomCharge: FirestoreParsers.readDouble(map['roomCharge']),
      addonFees: FirestoreParsers.readDouble(map['addonFees']),
      platformFee: FirestoreParsers.readDouble(map['platformFee']),
      total: FirestoreParsers.readDouble(map['total']),
      status: map['status'] as String? ?? BookingStatus.awaitingPayment,
      selectedAddons: rawAddons
          .whereType<Map>()
          .map(
            (Map item) => EquipmentAddonModel.fromMap(
              item.map((dynamic k, dynamic v) => MapEntry(k.toString(), v)),
            ),
          )
          .toList(),
      cancellationReason: map['cancellationReason'] as String?,
      refundAmount: FirestoreParsers.readDouble(map['refundAmount']),
      holdExpiresAt: FirestoreParsers.readTimestamp(map['holdExpiresAt']),
      createdAt: FirestoreParsers.readTimestamp(map['createdAt']),
      updatedAt: FirestoreParsers.readTimestamp(map['updatedAt']),
      paidAt: FirestoreParsers.readTimestamp(map['paidAt']),
      paymentId: map['paymentId'] as String?,
      paymentStatus: map['paymentStatus'] as String?,
      paymentMethod: map['paymentMethod'] as String?,
      paymentReference: map['paymentReference'] as String?,
      paymentProofUrl: map['paymentProofUrl'] as String?,
      paymentRejectionReason: map['paymentRejectionReason'] as String?,
      source: map['source'] as String?,
      bandmates: FirestoreParsers.readStringList(map['bandmates']),
      splitCount: FirestoreParsers.readInt(map['splitCount'], 1).clamp(1, 12),
    );
  }
}
