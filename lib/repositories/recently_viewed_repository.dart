import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/recently_viewed_studio.dart';

/// Device-local recently viewed studios. No Firestore schema change.
class RecentlyViewedRepository {
  RecentlyViewedRepository({this.maxItems = 8});

  static const String storageKey = 'recently_viewed_studios';

  final int maxItems;

  Future<List<RecentlyViewedStudio>> load() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String raw = prefs.getString(storageKey) ?? '[]';
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is! List) return <RecentlyViewedStudio>[];
      return decoded
          .whereType<Map>()
          .map(
            (Map item) =>
                RecentlyViewedStudio.fromMap(Map<String, dynamic>.from(item)),
          )
          .where((RecentlyViewedStudio studio) => studio.id.isNotEmpty)
          .toList();
    } catch (_) {
      return <RecentlyViewedStudio>[];
    }
  }

  Future<List<RecentlyViewedStudio>> record(RecentlyViewedStudio studio) async {
    if (studio.id.trim().isEmpty) return load();
    final List<RecentlyViewedStudio> current = await load();
    final List<RecentlyViewedStudio> next = <RecentlyViewedStudio>[
      studio,
      ...current.where((RecentlyViewedStudio item) => item.id != studio.id),
    ].take(maxItems).toList();
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      storageKey,
      jsonEncode(
        next.map((RecentlyViewedStudio item) => item.toMap()).toList(),
      ),
    );
    return next;
  }
}
