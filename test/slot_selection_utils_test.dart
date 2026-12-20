import 'package:bandar_project/core/utils/slot_selection_utils.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SlotSelectionUtils.isContiguousHours', () {
    test('accepts a single hour', () {
      expect(SlotSelectionUtils.isContiguousHours(<int>[10]), isTrue);
    });

    test('accepts contiguous hours', () {
      expect(SlotSelectionUtils.isContiguousHours(<int>[8, 9, 10]), isTrue);
    });

    test('rejects gaps', () {
      expect(SlotSelectionUtils.isContiguousHours(<int>[8, 10]), isFalse);
    });

    test('rejects empty', () {
      expect(SlotSelectionUtils.isContiguousHours(<int>[]), isFalse);
    });
  });

  group('SlotSelectionUtils.applyTap', () {
    test('starts a new selection', () {
      final SlotSelection next = SlotSelectionUtils.applyTap(
        current: SlotSelection.empty,
        roomId: 'r1',
        hour: 9,
      );
      expect(next.roomId, 'r1');
      expect(next.hours, <int>{9});
      expect(next.durationHours, 1);
    });

    test('extends contiguous selection on same room', () {
      final SlotSelection current = const SlotSelection(
        roomId: 'r1',
        hours: <int>{9},
      );
      final SlotSelection next = SlotSelectionUtils.applyTap(
        current: current,
        roomId: 'r1',
        hour: 10,
      );
      expect(next.hours, <int>{9, 10});
      expect(next.startHour, 9);
      expect(next.endHourExclusive, 11);
    });

    test('rejects non-contiguous extension', () {
      final SlotSelection current = const SlotSelection(
        roomId: 'r1',
        hours: <int>{9},
      );
      final SlotSelection next = SlotSelectionUtils.applyTap(
        current: current,
        roomId: 'r1',
        hour: 11,
      );
      expect(next.hours, <int>{9});
    });

    test('switching rooms replaces selection', () {
      final SlotSelection current = const SlotSelection(
        roomId: 'r1',
        hours: <int>{9, 10},
      );
      final SlotSelection next = SlotSelectionUtils.applyTap(
        current: current,
        roomId: 'r2',
        hour: 14,
      );
      expect(next.roomId, 'r2');
      expect(next.hours, <int>{14});
    });

    test('toggling last hour clears selection', () {
      final SlotSelection current = const SlotSelection(
        roomId: 'r1',
        hours: <int>{9},
      );
      final SlotSelection next = SlotSelectionUtils.applyTap(
        current: current,
        roomId: 'r1',
        hour: 9,
      );
      expect(next.isEmpty, isTrue);
    });
  });
}
