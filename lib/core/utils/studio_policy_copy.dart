/// Owner-facing copy for cancellation and peak pricing.
abstract final class StudioPolicyCopy {
  static String cancellationPreview({
    required int noticeHours,
    required double refundPercent,
  }) {
    final int refund = refundPercent.round().clamp(0, 100);
    final String after = refund <= 0 ? 'no refund' : '$refund% refund';
    if (noticeHours <= 0) {
      return refund >= 100
          ? 'Full refund whenever the booking is cancelled.'
          : '$refund% refund whenever the booking is cancelled.';
    }
    return 'Full refund if cancelled ${noticeHours}h before; $after after.';
  }

  static int percentFromMultiplier(double multiplier) {
    final double safe = multiplier <= 0 ? 1 : multiplier;
    return ((safe - 1) * 100).round();
  }

  static double multiplierFromPercent(int percent) {
    return 1 + (percent / 100);
  }
}
