import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants/firestore_collections.dart';
import '../core/utils/firestore_parsers.dart';

class PaymentModel {
  const PaymentModel({
    required this.id,
    required this.bookingId,
    required this.musicianId,
    required this.amount,
    required this.method,
    required this.status,
    this.ownerId,
    this.studioId,
    this.provider,
    this.providerReference,
    this.referenceNumber,
    this.proofUrl,
    this.rejectionReason,
    this.reviewedBy,
    this.source,
    this.isDemo = false,
    this.failureReason,
    this.createdAt,
    this.reviewedAt,
  });

  final String id;
  final String bookingId;
  final String musicianId;
  final double amount;
  final String method;
  final String status;
  final String? ownerId;
  final String? studioId;
  final String? provider;
  final String? providerReference;
  final String? referenceNumber;
  final String? proofUrl;
  final String? rejectionReason;
  final String? reviewedBy;
  final String? source;
  final bool isDemo;
  final String? failureReason;
  final DateTime? createdAt;
  final DateTime? reviewedAt;

  bool get isSucceeded =>
      status == PaymentStatus.verified || status == PaymentStatus.succeeded;

  bool get isPendingVerification => status == PaymentStatus.pendingVerification;

  bool get isRejected => status == PaymentStatus.rejected;

  String get displayReference =>
      (referenceNumber ?? providerReference ?? '').trim();

  Map<String, dynamic> toMap({bool forCreate = false}) {
    final Map<String, dynamic> data = <String, dynamic>{
      'bookingId': bookingId,
      'musicianId': musicianId,
      'amount': amount,
      'method': method,
      'status': status,
      if (ownerId != null) 'ownerId': ownerId,
      if (studioId != null) 'studioId': studioId,
      if (provider != null) 'provider': provider,
      if (providerReference != null) 'providerReference': providerReference,
      if (referenceNumber != null) 'referenceNumber': referenceNumber,
      if (proofUrl != null) 'proofUrl': proofUrl,
      if (rejectionReason != null) 'rejectionReason': rejectionReason,
      if (reviewedBy != null) 'reviewedBy': reviewedBy,
      if (source != null) 'source': source,
      'isDemo': isDemo,
      if (failureReason != null) 'failureReason': failureReason,
    };
    if (forCreate) {
      data['createdAt'] = FieldValue.serverTimestamp();
    }
    return data;
  }

  factory PaymentModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final Map<String, dynamic> map = doc.data() ?? <String, dynamic>{};
    return PaymentModel(
      id: doc.id,
      bookingId: map['bookingId'] as String? ?? '',
      musicianId: map['musicianId'] as String? ?? '',
      amount: FirestoreParsers.readDouble(map['amount']),
      method: map['method'] as String? ?? PaymentMethod.gcash,
      status: map['status'] as String? ?? PaymentStatus.declined,
      ownerId: map['ownerId'] as String?,
      studioId: map['studioId'] as String?,
      provider: map['provider'] as String?,
      providerReference: map['providerReference'] as String?,
      referenceNumber: map['referenceNumber'] as String?,
      proofUrl: map['proofUrl'] as String?,
      rejectionReason: map['rejectionReason'] as String?,
      reviewedBy: map['reviewedBy'] as String?,
      source: map['source'] as String?,
      isDemo: map['isDemo'] as bool? ?? false,
      failureReason: map['failureReason'] as String?,
      createdAt: FirestoreParsers.readTimestamp(map['createdAt']),
      reviewedAt: FirestoreParsers.readTimestamp(map['reviewedAt']),
    );
  }
}
