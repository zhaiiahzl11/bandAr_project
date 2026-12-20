/// Result returned by a [PaymentGateway] after attempting a charge.
class PaymentResult {
  const PaymentResult({
    required this.success,
    required this.provider,
    required this.method,
    required this.amount,
    this.providerReference,
    this.failureReason,
    this.isDemo = false,
  });

  final bool success;
  final String provider;
  final String method;
  final double amount;
  final String? providerReference;
  final String? failureReason;
  final bool isDemo;
}
