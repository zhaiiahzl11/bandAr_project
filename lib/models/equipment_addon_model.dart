class EquipmentAddonModel {
  const EquipmentAddonModel({
    required this.id,
    required this.name,
    required this.fee,
  });

  final String id;
  final String name;
  final double fee;

  Map<String, dynamic> toMap() {
    return <String, dynamic>{'id': id, 'name': name, 'fee': fee};
  }

  factory EquipmentAddonModel.fromMap(Map<String, dynamic> map) {
    return EquipmentAddonModel(
      id: map['id'] as String? ?? '',
      name: map['name'] as String? ?? '',
      fee: (map['fee'] as num?)?.toDouble() ?? 0,
    );
  }
}
