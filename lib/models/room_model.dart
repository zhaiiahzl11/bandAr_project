import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/utils/firestore_parsers.dart';
import 'equipment_addon_model.dart';

class RoomModel {
  const RoomModel({
    required this.id,
    required this.studioId,
    required this.name,
    required this.capacity,
    required this.hourlyRate,
    this.description,
    this.equipmentAddons = const <EquipmentAddonModel>[],
    this.imageUrl,
    this.isActive = true,
    this.blockHours = 0,
    this.blockRate = 0,
  });

  final String id;
  final String studioId;
  final String name;
  final int capacity;
  final double hourlyRate;
  final String? description;
  final List<EquipmentAddonModel> equipmentAddons;
  final String? imageUrl;
  final bool isActive;
  final int blockHours;
  final double blockRate;

  Map<String, dynamic> toMap({bool forCreate = false}) {
    final Map<String, dynamic> data = <String, dynamic>{
      'studioId': studioId,
      'name': name,
      'capacity': capacity,
      'hourlyRate': hourlyRate,
      'description': description ?? '',
      'equipmentAddons': equipmentAddons
          .map((EquipmentAddonModel e) => e.toMap())
          .toList(),
      'imageUrl': imageUrl,
      'isActive': isActive,
      'blockHours': blockHours,
      'blockRate': blockRate,
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (forCreate) {
      data['createdAt'] = FieldValue.serverTimestamp();
    }
    return data;
  }

  factory RoomModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final Map<String, dynamic> map = doc.data() ?? <String, dynamic>{};
    final List<dynamic> rawAddons =
        (map['equipmentAddons'] as List<dynamic>?) ?? <dynamic>[];
    return RoomModel(
      id: doc.id,
      studioId: map['studioId'] as String? ?? '',
      name: map['name'] as String? ?? '',
      capacity: FirestoreParsers.readInt(map['capacity'], 1),
      hourlyRate: FirestoreParsers.readDouble(map['hourlyRate']),
      description: map['description'] as String? ?? '',
      equipmentAddons: rawAddons
          .whereType<Map>()
          .map(
            (Map item) => EquipmentAddonModel.fromMap(
              item.map((dynamic k, dynamic v) => MapEntry(k.toString(), v)),
            ),
          )
          .toList(),
      imageUrl: map['imageUrl'] as String?,
      isActive: map['isActive'] as bool? ?? true,
      blockHours: FirestoreParsers.readInt(map['blockHours']),
      blockRate: FirestoreParsers.readDouble(map['blockRate']),
    );
  }
}
