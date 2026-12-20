import 'package:bandar_project/core/constants/app_constants.dart';
import 'package:bandar_project/core/services/payment/demo_payment_adapter.dart';
import 'package:bandar_project/models/user_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Privilege invariants', () {
    test('profile update map echoes role/status but is intended for unchanged writes', () {
      const UserModel user = UserModel(
        uid: 'u1',
        name: 'Ada',
        email: 'ada@example.com',
        mobileNumber: '0900',
        role: UserRoles.musician,
        status: AccountStatus.active,
        createdBy: 'self',
      );

      final Map<String, dynamic> patch = user.toProfileUpdateMap();
      expect(patch['role'], UserRoles.musician);
      expect(patch['status'], AccountStatus.active);
      expect(patch.containsKey('name'), isTrue);
      expect(patch.containsKey('photoUrl'), isTrue);
      // Callers must not invent a new role/status; rules reject diffs.
      expect(patch['role'], isNot(UserRoles.superAdmin));
      expect(patch['status'], isNot(AccountStatus.suspended));
    });

    test(
      'demo payment adapter cannot silently confirm without success flag',
      () async {
        final DemoPaymentAdapter adapter = DemoPaymentAdapter();
        final declined = await adapter.charge(
          bookingId: 'b1',
          musicianId: 'm1',
          amount: 100,
          method: PaymentMethodLabels.gcash,
          metadata: <String, dynamic>{'simulateSuccess': false},
        );
        expect(declined.success, isFalse);
        expect(declined.isDemo, isTrue);
      },
    );
  });
}

/// Local labels so this test does not depend on firestore_collections import churn.
abstract final class PaymentMethodLabels {
  static const String gcash = 'gcashSimulation';
}
