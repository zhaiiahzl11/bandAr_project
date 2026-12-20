import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants/app_constants.dart';
import '../core/utils/firestore_parsers.dart';

class StudioModel {
  const StudioModel({
    required this.id,
    required this.ownerId,
    required this.name,
    required this.address,
    required this.city,
    required this.contactNumber,
    this.description,
    required this.houseRules,
    required this.cancellationPolicy,
    required this.status,
    this.imageUrls = const <String>[],
    this.cancellationHoursNotice = 24,
    this.refundPercent = 0,
    this.weeklyHours = const <String, Map<String, String>>{},
    this.timezone = 'Asia/Manila',
    this.bookingMode = BookingMode.instant,
    this.latitude,
    this.longitude,
    this.averageRating = 0,
    this.reviewCount = 0,
    this.peakStartHour = 18,
    this.peakEndHour = 22,
    this.peakMultiplier = 1,
    this.offPeakMultiplier = 1,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String ownerId;
  final String name;
  final String address;
  final String city;
  final String contactNumber;
  final String? description;
  final String houseRules;
  final String cancellationPolicy;
  final String status;
  final List<String> imageUrls;
  final int cancellationHoursNotice;
  final double refundPercent;

  /// weekday key -> {open: "09:00", close: "22:00"}
  final Map<String, Map<String, String>> weeklyHours;

  /// IANA-like studio timezone. Existing docs without this field default to Asia/Manila.
  final String timezone;

  /// Missing values default to instant so current studios keep the hold flow.
  final String bookingMode;
  final double? latitude;
  final double? longitude;
  final double averageRating;
  final int reviewCount;
  final int peakStartHour;
  final int peakEndHour;
  final double peakMultiplier;
  final double offPeakMultiplier;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  double multiplierForHour(int hour) {
    final double peak = peakMultiplier <= 0 ? 1 : peakMultiplier;
    final double offPeak = offPeakMultiplier <= 0 ? 1 : offPeakMultiplier;
    if (peakStartHour == peakEndHour) return offPeak;
    final bool inPeak = peakStartHour < peakEndHour
        ? hour >= peakStartHour && hour < peakEndHour
        : hour >= peakStartHour || hour < peakEndHour;
    return inPeak ? peak : offPeak;
  }

  bool get isApproved => status == StudioStatus.approved;
  bool get isPending => status == StudioStatus.pending;
  bool get isRequestToBook => bookingMode == BookingMode.request;
  bool get hasCoordinates => latitude != null && longitude != null;

  String? get coverImageUrl => imageUrls.isEmpty ? null : imageUrls.first;

  StudioModel copyWith({
    String? name,
    String? address,
    String? city,
    String? contactNumber,
    String? description,
    String? houseRules,
    String? cancellationPolicy,
    String? status,
    List<String>? imageUrls,
    int? cancellationHoursNotice,
    double? refundPercent,
    Map<String, Map<String, String>>? weeklyHours,
    String? timezone,
    String? bookingMode,
    double? latitude,
    double? longitude,
    double? averageRating,
    int? reviewCount,
    int? peakStartHour,
    int? peakEndHour,
    double? peakMultiplier,
    double? offPeakMultiplier,
  }) {
    return StudioModel(
      id: id,
      ownerId: ownerId,
      name: name ?? this.name,
      address: address ?? this.address,
      city: city ?? this.city,
      contactNumber: contactNumber ?? this.contactNumber,
      description: description ?? this.description,
      houseRules: houseRules ?? this.houseRules,
      cancellationPolicy: cancellationPolicy ?? this.cancellationPolicy,
      status: status ?? this.status,
      imageUrls: imageUrls ?? this.imageUrls,
      cancellationHoursNotice:
          cancellationHoursNotice ?? this.cancellationHoursNotice,
      refundPercent: refundPercent ?? this.refundPercent,
      weeklyHours: weeklyHours ?? this.weeklyHours,
      timezone: timezone ?? this.timezone,
      bookingMode: bookingMode ?? this.bookingMode,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      averageRating: averageRating ?? this.averageRating,
      reviewCount: reviewCount ?? this.reviewCount,
      peakStartHour: peakStartHour ?? this.peakStartHour,
      peakEndHour: peakEndHour ?? this.peakEndHour,
      peakMultiplier: peakMultiplier ?? this.peakMultiplier,
      offPeakMultiplier: offPeakMultiplier ?? this.offPeakMultiplier,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  Map<String, dynamic> toMap({bool forCreate = false}) {
    final Map<String, dynamic> data = <String, dynamic>{
      'ownerId': ownerId,
      'name': name,
      'address': address,
      'city': city,
      'contactNumber': contactNumber,
      'description': description ?? '',
      'houseRules': houseRules,
      'cancellationPolicy': cancellationPolicy,
      'status': status,
      'imageUrls': imageUrls,
      'cancellationHoursNotice': cancellationHoursNotice,
      'refundPercent': refundPercent,
      'weeklyHours': weeklyHours,
      'timezone': timezone,
      'bookingMode': bookingMode,
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
      'peakStartHour': peakStartHour,
      'peakEndHour': peakEndHour,
      'peakMultiplier': peakMultiplier,
      'offPeakMultiplier': offPeakMultiplier,
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (forCreate) {
      data['averageRating'] = averageRating;
      data['reviewCount'] = reviewCount;
      data['createdAt'] = FieldValue.serverTimestamp();
    }
    return data;
  }

  factory StudioModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final Map<String, dynamic> map = doc.data() ?? <String, dynamic>{};
    final Map<String, dynamic> rawHours =
        (map['weeklyHours'] as Map<String, dynamic>?) ?? <String, dynamic>{};
    final Map<String, Map<String, String>> weeklyHours =
        <String, Map<String, String>>{};
    rawHours.forEach((String key, dynamic value) {
      if (value is Map) {
        weeklyHours[key] = value.map(
          (dynamic k, dynamic v) => MapEntry(k.toString(), v.toString()),
        );
      }
    });

    return StudioModel(
      id: doc.id,
      ownerId: map['ownerId'] as String? ?? '',
      name: map['name'] as String? ?? '',
      address: map['address'] as String? ?? '',
      city: map['city'] as String? ?? '',
      contactNumber: map['contactNumber'] as String? ?? '',
      description: map['description'] as String? ?? '',
      houseRules: map['houseRules'] as String? ?? '',
      cancellationPolicy: map['cancellationPolicy'] as String? ?? '',
      status: map['status'] as String? ?? StudioStatus.pending,
      imageUrls: FirestoreParsers.readStringList(map['imageUrls']),
      cancellationHoursNotice: FirestoreParsers.readInt(
        map['cancellationHoursNotice'],
        24,
      ),
      refundPercent: FirestoreParsers.readDouble(map['refundPercent']),
      weeklyHours: weeklyHours,
      timezone: (map['timezone'] as String?)?.trim().isNotEmpty == true
          ? map['timezone'] as String
          : 'Asia/Manila',
      bookingMode: (map['bookingMode'] as String?) == BookingMode.request
          ? BookingMode.request
          : BookingMode.instant,
      latitude: map['latitude'] is num
          ? (map['latitude'] as num).toDouble()
          : null,
      longitude: map['longitude'] is num
          ? (map['longitude'] as num).toDouble()
          : null,
      averageRating: FirestoreParsers.readDouble(map['averageRating']),
      reviewCount: FirestoreParsers.readInt(map['reviewCount']),
      peakStartHour: FirestoreParsers.readInt(
        map['peakStartHour'],
        18,
      ).clamp(0, 23),
      peakEndHour: FirestoreParsers.readInt(
        map['peakEndHour'],
        22,
      ).clamp(0, 23),
      peakMultiplier: () {
        final double value = FirestoreParsers.readDouble(
          map['peakMultiplier'],
          1,
        );
        return value <= 0 ? 1.0 : value;
      }(),
      offPeakMultiplier: () {
        final double value = FirestoreParsers.readDouble(
          map['offPeakMultiplier'],
          1,
        );
        return value <= 0 ? 1.0 : value;
      }(),
      createdAt: FirestoreParsers.readTimestamp(map['createdAt']),
      updatedAt: FirestoreParsers.readTimestamp(map['updatedAt']),
    );
  }
}
