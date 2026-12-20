/// Contiguous single-room hourly slot selection helpers for the booking grid.
abstract final class SlotSelectionUtils {
  /// Returns true when [hours] is a non-empty contiguous set for one booking.
  static bool isContiguousHours(Iterable<int> hours) {
    final List<int> sorted = hours.toSet().toList()..sort();
    if (sorted.isEmpty) return false;
    for (int i = 1; i < sorted.length; i++) {
      if (sorted[i] != sorted[i - 1] + 1) return false;
    }
    return true;
  }

  /// Applies a tap on [hour] for [roomId] against the current selection.
  ///
  /// Rules:
  /// - empty selection → select that room/hour
  /// - different room → replace selection with that room/hour
  /// - same room → toggle hour if the resulting set stays contiguous
  /// - toggling the last selected hour clears the selection
  static SlotSelection applyTap({
    required SlotSelection current,
    required String roomId,
    required int hour,
  }) {
    if (current.isEmpty || current.roomId != roomId) {
      return SlotSelection(roomId: roomId, hours: <int>{hour});
    }

    final Set<int> next = Set<int>.from(current.hours);
    if (next.contains(hour)) {
      next.remove(hour);
      if (next.isEmpty) return SlotSelection.empty;
      if (!isContiguousHours(next)) {
        return current;
      }
      return SlotSelection(roomId: roomId, hours: next);
    }

    next.add(hour);
    if (!isContiguousHours(next)) {
      return current;
    }
    return SlotSelection(roomId: roomId, hours: next);
  }
}

class SlotSelection {
  const SlotSelection({required this.roomId, required this.hours});

  static const SlotSelection empty = SlotSelection(
    roomId: null,
    hours: <int>{},
  );

  final String? roomId;
  final Set<int> hours;

  bool get isEmpty => roomId == null || hours.isEmpty;
  bool get isNotEmpty => !isEmpty;

  int get startHour {
    final List<int> sorted = hours.toList()..sort();
    return sorted.first;
  }

  int get endHourExclusive {
    final List<int> sorted = hours.toList()..sort();
    return sorted.last + 1;
  }

  int get durationHours => hours.length;
}
