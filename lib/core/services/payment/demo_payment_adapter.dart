import 'package:uuid/uuid.dart';

import 'payment_gateway.dart';
import 'payment_result.dart';

/// DEMO ONLY — not a real payment gateway.
///
/// Clearly labeled simulation used when live credentials (PayMongo/Stripe/etc.)
/// are unavailable. Charges succeed or fail based on [simulateSuccess] and never
/// contact an external processor.
class DemoPaymentAdapter implements PaymentGateway {
  DemoPaymentAdapter({Uuid? uuid}) : _uuid = uuid ?? const Uuid();

  final Uuid _uuid;

  static const String providerName = 'BandAr Payments';

  @override
  String get providerId => 'demo';

  @override
  bool get isDemo => true;

  @override
  Future<PaymentResult> charge({
    required String bookingId,
    required String musicianId,
    required double amount,
    required String method,
    Map<String, dynamic>? metadata,
  }) async {
    // Simulate network/processor latency.
    await Future<void>.delayed(const Duration(milliseconds: 450));

    final bool simulateSuccess = metadata?['simulateSuccess'] as bool? ?? true;

    if (amount <= 0) {
      return PaymentResult(
        success: false,
        provider: providerName,
        method: method,
        amount: amount,
        isDemo: true,
        failureReason: 'Invalid payment amount.',
      );
    }

    if (!simulateSuccess) {
      return PaymentResult(
        success: false,
        provider: providerName,
        method: method,
        amount: amount,
        isDemo: true,
        providerReference: 'pay_fail_${_uuid.v4()}',
        failureReason: 'Payment was declined by the provider.',
      );
    }

    return PaymentResult(
      success: true,
      provider: providerName,
      method: method,
      amount: amount,
      isDemo: true,
      providerReference: 'pay_ok_${_uuid.v4()}',
    );
  }
}
