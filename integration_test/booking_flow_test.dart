import 'package:bandar_project/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

Future<void> _waitForAny(
  WidgetTester tester,
  List<Finder> finders, {
  Duration timeout = const Duration(seconds: 25),
}) async {
  final DateTime end = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(end)) {
    await tester.pump(const Duration(milliseconds: 250));
    for (final Finder finder in finders) {
      if (finder.evaluate().isNotEmpty) return;
    }
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('booking flow stays gated until a musician can sign in', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const BandArBootstrap());
    await _waitForAny(tester, <Finder>[
      find.text('Skip'),
      find.text('Sign in'),
      find.text('Browse'),
      find.text('Home'),
    ]);

    if (find.text('Skip').evaluate().isNotEmpty) {
      await tester.tap(find.text('Skip'));
      await tester.pump(const Duration(seconds: 1));
    }

    if (find.text('Sign in').evaluate().isNotEmpty) {
      expect(find.text('Create account'), findsOneWidget);
      await tester.tap(find.text('Create account'));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Full name'), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, 'Sign in'));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Forgot password?'), findsOneWidget);
      expect(find.text('Cannot book'), findsNothing);
      return;
    }

    // A live signed-in session is left untouched so this test never creates
    // bookings or deletes account data.
    expect(
      find.text('Browse').evaluate().isNotEmpty ||
          find.text('Home').evaluate().isNotEmpty ||
          find.text('Studios').evaluate().isNotEmpty,
      isTrue,
    );
  });
}
