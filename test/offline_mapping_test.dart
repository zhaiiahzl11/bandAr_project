import 'package:bandar_project/core/utils/auth_exceptions.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('network and unavailable errors map to an offline message', () {
    expect(
      AuthExceptionMapper.messageOf(Exception('unavailable')),
      contains('offline'),
    );
    expect(
      AuthExceptionMapper.messageOf(Exception('network-request-failed')),
      contains('offline'),
    );
  });
}
