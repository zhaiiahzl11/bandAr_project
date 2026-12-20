import 'package:bandar_project/core/utils/fcm_token_utils.dart';
import 'package:bandar_project/models/user_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('missing fcmTokens parse as empty', () {
    expect(FcmTokenUtils.parse(null), isEmpty);
    expect(FcmTokenUtils.parse('nope'), isEmpty);
  });

  test('add keeps unique tokens and caps the list', () {
    List<String> tokens = <String>[];
    for (int i = 0; i < 10; i++) {
      tokens = FcmTokenUtils.add(tokens, 'token-$i');
    }
    expect(tokens.length, FcmTokenUtils.maxTokens);
    expect(tokens.first, 'token-2');
    expect(tokens.last, 'token-9');
    tokens = FcmTokenUtils.add(tokens, 'token-9');
    expect(tokens.where((String value) => value == 'token-9').length, 1);
  });

  test('remove drops only the matching token', () {
    final List<String> tokens = FcmTokenUtils.remove(<String>[
      'a',
      'b',
      'a',
    ], 'a');
    expect(tokens, <String>['b']);
  });

  test('user docs without fcmTokens still load', () {
    final UserModel user = UserModel.fromMap(<String, dynamic>{
      'uid': 'u1',
      'name': 'Ada',
      'email': 'ada@example.com',
      'mobileNumber': '0900',
      'role': 'musician',
      'status': 'active',
    });
    expect(user.fcmTokens, isEmpty);
    expect(user.isActive, isTrue);
  });
}
