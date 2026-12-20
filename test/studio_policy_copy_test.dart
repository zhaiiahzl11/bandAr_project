import 'package:bandar_project/core/utils/studio_policy_copy.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('cancellation preview names the notice window and later refund', () {
    expect(
      StudioPolicyCopy.cancellationPreview(
        noticeHours: 24,
        refundPercent: 20,
      ),
      'Full refund if cancelled 24h before; 20% refund after.',
    );
  });

  test('peak percent maps to and from the stored multiplier', () {
    expect(StudioPolicyCopy.percentFromMultiplier(1.2), 20);
    expect(StudioPolicyCopy.multiplierFromPercent(20), 1.2);
  });
}
