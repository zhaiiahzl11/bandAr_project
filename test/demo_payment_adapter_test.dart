import 'package:bandar_project/core/services/payment/demo_payment_adapter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DemoPaymentAdapter', () {
    late DemoPaymentAdapter adapter;

    setUp(() {
      adapter = DemoPaymentAdapter();
    });

    test('is explicitly marked as demo', () {
      expect(adapter.isDemo, isTrue);
      expect(adapter.providerId, 'demo');
    });

    test('confirms only when simulateSuccess is true', () async {
      final ok = await adapter.charge(
        bookingId: 'b1',
        musicianId: 'm1',
        amount: 500,
        method: 'gcashSimulation',
        metadata: <String, dynamic>{'simulateSuccess': true},
      );
      expect(ok.success, isTrue);
      expect(ok.isDemo, isTrue);
      expect(ok.providerReference, isNotNull);
    });

    test('declines when simulateSuccess is false', () async {
      final fail = await adapter.charge(
        bookingId: 'b1',
        musicianId: 'm1',
        amount: 500,
        method: 'cardSimulation',
        metadata: <String, dynamic>{'simulateSuccess': false},
      );
      expect(fail.success, isFalse);
      expect(fail.failureReason, isNotNull);
    });

    test('rejects non-positive amounts', () async {
      final fail = await adapter.charge(
        bookingId: 'b1',
        musicianId: 'm1',
        amount: 0,
        method: 'cashSimulation',
      );
      expect(fail.success, isFalse);
    });
  });
}
