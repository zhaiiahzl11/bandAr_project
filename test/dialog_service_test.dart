import 'package:bandar_project/core/design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('destructive confirm shows impact and type-to-confirm', (
    WidgetTester tester,
  ) async {
    bool? confirmed;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: Builder(
            builder: (BuildContext context) {
              return TextButton(
                onPressed: () async {
                  confirmed = await DialogService.destructiveConfirm(
                    context: context,
                    title: 'Close account',
                    message: 'This marks the account closed.',
                    impact: 'Booking history stays on file.',
                    typeToConfirm: 'CLOSE',
                    holdToConfirm: false,
                    confirmLabel: 'Close',
                  );
                },
                child: const Text('Open destructive'),
              );
            },
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open destructive'));
    await tester.pumpAndSettle();
    expect(find.text('Close account'), findsOneWidget);
    expect(find.text('Booking history stays on file.'), findsOneWidget);

    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(find.text('Close account'), findsOneWidget);
    expect(confirmed, isNull);

    await tester.enterText(find.byType(TextField), 'CLOSE');
    await tester.pump();
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(confirmed, isTrue);
  });

  testWidgets('hold-to-confirm destructive dialog waits for the hold', (
    WidgetTester tester,
  ) async {
    bool? confirmed;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
          body: Builder(
            builder: (BuildContext context) {
              return TextButton(
                onPressed: () async {
                  confirmed = await DialogService.destructiveConfirm(
                    context: context,
                    title: 'Remove room',
                    message: 'This cannot be undone from this screen.',
                    confirmLabel: 'Remove',
                  );
                },
                child: const Text('Open hold'),
              );
            },
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open hold'));
    await tester.pumpAndSettle();
    expect(find.text('Hold Remove to confirm.'), findsOneWidget);

    await tester.tap(find.text('Remove'));
    await tester.pump();
    expect(confirmed, isNull);
    expect(find.text('Remove room'), findsOneWidget);

    final TestGesture gesture = await tester.startGesture(
      tester.getCenter(find.text('Remove')),
    );
    await tester.pump(AppMotion.holdToConfirm);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(confirmed, isTrue);
  });

  testWidgets('reason sheet returns a trimmed reason', (
    WidgetTester tester,
  ) async {
    String? reason;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: Builder(
            builder: (BuildContext context) {
              return TextButton(
                onPressed: () async {
                  reason = await DialogService.reason(
                    context: context,
                    title: 'Reject payment',
                    confirmLabel: 'Reject',
                    hint: 'What should the musician fix?',
                  );
                },
                child: const Text('Open reason'),
              );
            },
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open reason'));
    await tester.pumpAndSettle();
    expect(find.text('Reject payment'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '  Blurry proof  ');
    await tester.tap(find.text('Reject'));
    await tester.pumpAndSettle();
    expect(reason, 'Blurry proof');
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('info and success dialogs use shared close actions', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: Builder(
            builder: (BuildContext context) {
              return Column(
                children: <Widget>[
                  TextButton(
                    onPressed: () {
                      DialogService.info(
                        context: context,
                        title: 'Studio pending',
                        message: 'Approval is still in review.',
                      );
                    },
                    child: const Text('Open info'),
                  ),
                  TextButton(
                    onPressed: () {
                      DialogService.success(
                        context: context,
                        title: 'Hold created',
                        message: 'Pay within 15 minutes.',
                      );
                    },
                    child: const Text('Open success'),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open info'));
    await tester.pumpAndSettle();
    expect(find.text('Studio pending'), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Open success'));
    await tester.pumpAndSettle();
    expect(find.text('Hold created'), findsOneWidget);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.text('Hold created'), findsNothing);
  });
}
