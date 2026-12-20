import 'package:bandar_project/core/constants/app_constants.dart';
import 'package:bandar_project/models/user_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('banned accounts are inactive', () {
    const UserModel user = UserModel(
      uid: 'u1',
      name: 'Ada',
      email: 'ada@example.com',
      mobileNumber: '0900',
      role: UserRoles.musician,
      status: AccountStatus.banned,
    );
    expect(user.isActive, isFalse);
  });

  test('suspended accounts stay distinct from banned accounts', () {
    expect(AccountStatus.suspended, isNot(AccountStatus.banned));
    expect(DisputeStatus.open, 'open');
    expect(ReviewReportStatus.actioned, 'actioned');
  });
}
