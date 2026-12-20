import '../../models/room_model.dart';
import '../../models/studio_model.dart';

class StudioCompletenessItem {
  const StudioCompletenessItem({
    required this.label,
    required this.done,
    required this.hint,
  });

  final String label;
  final bool done;
  final String hint;
}

class StudioCompleteness {
  const StudioCompleteness({required this.items});

  final List<StudioCompletenessItem> items;

  int get doneCount =>
      items.where((StudioCompletenessItem item) => item.done).length;

  int get totalCount => items.length;

  double get ratio => totalCount == 0 ? 0 : doneCount / totalCount;

  int get percent => (ratio * 100).round();

  bool get isComplete => doneCount == totalCount && totalCount > 0;

  List<StudioCompletenessItem> get remaining =>
      items.where((StudioCompletenessItem item) => !item.done).toList();

  static StudioCompleteness from({
    StudioModel? studio,
    List<RoomModel> rooms = const <RoomModel>[],
  }) {
    if (studio == null) {
      return const StudioCompleteness(
        items: <StudioCompletenessItem>[
          StudioCompletenessItem(
            label: 'Studio profile',
            done: false,
            hint: 'Create the studio profile to start onboarding.',
          ),
        ],
      );
    }

    final bool hasHours = studio.weeklyHours.values.any(
      (Map<String, String> day) =>
          day['closed'] == 'true' ||
          ((day['open'] ?? '').isNotEmpty && (day['close'] ?? '').isNotEmpty),
    );

    return StudioCompleteness(
      items: <StudioCompletenessItem>[
        StudioCompletenessItem(
          label: 'Studio details',
          done:
              studio.name.trim().isNotEmpty &&
              studio.address.trim().isNotEmpty &&
              studio.city.trim().isNotEmpty &&
              studio.contactNumber.trim().isNotEmpty,
          hint: 'Add the studio name, address, city, and contact number.',
        ),
        StudioCompletenessItem(
          label: 'Description',
          done: (studio.description ?? '').trim().isNotEmpty,
          hint: 'Write a short studio description for musicians.',
        ),
        StudioCompletenessItem(
          label: 'Photos',
          done: studio.imageUrls.isNotEmpty,
          hint: 'Upload at least one studio photo.',
        ),
        StudioCompletenessItem(
          label: 'House rules',
          done: studio.houseRules.trim().isNotEmpty,
          hint: 'Publish house rules.',
        ),
        StudioCompletenessItem(
          label: 'Cancellation policy',
          done: studio.cancellationPolicy.trim().isNotEmpty,
          hint: 'Publish the cancellation policy.',
        ),
        StudioCompletenessItem(
          label: 'Weekly hours',
          done: hasHours,
          hint: 'Set recurring open hours.',
        ),
        StudioCompletenessItem(
          label: 'Map location',
          done: studio.hasCoordinates,
          hint: 'Pin the studio on the map so musicians can find you.',
        ),
        StudioCompletenessItem(
          label: 'Rooms',
          done: rooms.any((RoomModel room) => room.isActive),
          hint: 'Add at least one active room.',
        ),
      ],
    );
  }
}
