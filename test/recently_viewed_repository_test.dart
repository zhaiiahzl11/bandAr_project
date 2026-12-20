import 'package:bandar_project/models/recently_viewed_studio.dart';
import 'package:bandar_project/repositories/recently_viewed_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  test('records newest studio first and keeps unique ids', () async {
    final RecentlyViewedRepository repo = RecentlyViewedRepository(maxItems: 3);
    await repo.record(
      const RecentlyViewedStudio(id: 'a', name: 'Alpha', city: 'Manila'),
    );
    await repo.record(
      const RecentlyViewedStudio(id: 'b', name: 'Beta', city: 'Cebu'),
    );
    await repo.record(
      const RecentlyViewedStudio(id: 'a', name: 'Alpha', city: 'Manila'),
    );
    await repo.record(
      const RecentlyViewedStudio(id: 'c', name: 'Gamma', city: 'Davao'),
    );
    await repo.record(
      const RecentlyViewedStudio(id: 'd', name: 'Delta', city: 'Baguio'),
    );

    final List<RecentlyViewedStudio> items = await repo.load();
    expect(items.map((RecentlyViewedStudio item) => item.id).toList(), <String>[
      'd',
      'c',
      'a',
    ]);
  });
}
