import 'package:bandar_project/core/l10n/app_copy.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('english copy returns source strings', () {
    expect(AppCopy.of('en', 'notifications'), 'Notifications');
    expect(AppCopy.of('en', 'missing-key'), 'missing-key');
  });

  test('filipino copy translates known keys and falls back to english', () {
    expect(AppCopy.of('fil', 'notifications'), 'Mga abiso');
    expect(AppCopy.of('fil', 'browse'), 'Maghanap');
    expect(AppCopy.of('fil', 'missing-key'), 'missing-key');
  });
}
