/// Local snapshot of a studio the musician opened recently.
class RecentlyViewedStudio {
  const RecentlyViewedStudio({
    required this.id,
    required this.name,
    required this.city,
    this.coverUrl,
  });

  final String id;
  final String name;
  final String city;
  final String? coverUrl;

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'name': name,
      'city': city,
      'coverUrl': coverUrl ?? '',
    };
  }

  factory RecentlyViewedStudio.fromMap(Map<String, dynamic> map) {
    final String cover = (map['coverUrl'] as String? ?? '').trim();
    return RecentlyViewedStudio(
      id: map['id'] as String? ?? '',
      name: map['name'] as String? ?? '',
      city: map['city'] as String? ?? '',
      coverUrl: cover.isEmpty ? null : cover,
    );
  }
}
