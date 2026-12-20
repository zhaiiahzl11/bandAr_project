import 'payment_result.dart';

/// Abstraction over a payment provider.
///
/// Production adapters (PayMongo, Stripe, etc.) implement this interface.
/// When real gateway credentials are unavailable, use [DemoPaymentAdapter].
abstract class PaymentGateway {
  String get providerId;

  /// Whether this adapter is a non-production / demo implementation.
  bool get isDemo;

  Future<PaymentResult> charge({
    required String bookingId,
    required String musicianId,
    required double amount,
    required String method,
    Map<String, dynamic>? metadata,
  });
}
