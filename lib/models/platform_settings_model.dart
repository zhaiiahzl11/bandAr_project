import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/utils/firestore_parsers.dart';

class PlatformSettingsModel {
  const PlatformSettingsModel({
    this.platformFeePercent = 0,
    this.cities = const <String>[],
  });

  final double platformFeePercent;
  final List<String> cities;

  PlatformSettingsModel copyWith({
    double? platformFeePercent,
    List<String>? cities,
  }) {
    return PlatformSettingsModel(
      platformFeePercent: platformFeePercent ?? this.platformFeePercent,
      cities: cities ?? this.cities,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'platformFeePercent': platformFeePercent,
      'cities': cities,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  factory PlatformSettingsModel.fromDoc(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final Map<String, dynamic> map = doc.data() ?? <String, dynamic>{};
    return PlatformSettingsModel(
      platformFeePercent: FirestoreParsers.readDouble(
        map['platformFeePercent'],
      ),
      cities: FirestoreParsers.readStringList(map['cities']),
    );
  }

  factory PlatformSettingsModel.empty() => const PlatformSettingsModel();
}
