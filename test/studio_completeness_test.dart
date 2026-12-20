import 'package:bandar_project/core/utils/studio_completeness.dart';
import 'package:bandar_project/models/room_model.dart';
import 'package:bandar_project/models/studio_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('missing studio starts onboarding at zero rooms and profile', () {
    final StudioCompleteness completeness = StudioCompleteness.from();
    expect(completeness.percent, 0);
    expect(completeness.remaining, isNotEmpty);
  });

  test('complete studio with an active room reaches 100 percent', () {
    const StudioModel studio = StudioModel(
      id: 's1',
      ownerId: 'o1',
      name: 'Novice',
      address: '123 Street',
      city: 'Manila',
      contactNumber: '09171234567',
      description: 'Rehearsal rooms',
      houseRules: 'No food on the kit',
      cancellationPolicy: '24h notice',
      status: 'approved',
      imageUrls: <String>['https://example.com/a.jpg'],
      weeklyHours: <String, Map<String, String>>{
        'mon': <String, String>{'open': '10:00', 'close': '22:00'},
      },
      latitude: 14.5,
      longitude: 121.0,
    );
    const RoomModel room = RoomModel(
      id: 'r1',
      studioId: 's1',
      name: 'Room A',
      capacity: 5,
      hourlyRate: 500,
    );

    final StudioCompleteness completeness = StudioCompleteness.from(
      studio: studio,
      rooms: const <RoomModel>[room],
    );
    expect(completeness.percent, 100);
    expect(completeness.isComplete, isTrue);
  });
}
