import 'package:bandar_project/core/design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('design system widgets render in light and dark themes', (
    WidgetTester tester,
  ) async {
    for (final ThemeData theme in <ThemeData>[AppTheme.light, AppTheme.dark]) {
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: <Widget>[
                  AppButton(label: 'Continue', onPressed: () {}),
                  const StatusBadge(status: 'confirmed'),
                  const EmptyState(
                    title: 'Nothing here',
                    message: 'Try another filter.',
                    actionLabel: 'Reset',
                  ),
                  const ErrorState(
                    title: 'Could not load',
                    message: 'Check your connection.',
                  ),
                  const AppAvatar(name: 'Ada Lovelace'),
                  const RatingStars(value: 4),
                  const AppStepper(
                    steps: <String>['Slot', 'Pay'],
                    currentIndex: 1,
                  ),
                  AppCalendar(
                    month: DateTime(2026, 12),
                    selected: DateTime(2026, 12, 20),
                    onSelect: (_) {},
                  ),
                  TimeSlotPicker(
                    hours: const <int>[10, 11],
                    stateOf: (int hour) => hour == 10
                        ? TimeSlotState.selected
                        : TimeSlotState.available,
                    onSelect: (_) {},
                  ),
                  const PermissionDeniedState(),
                ],
              ),
            ),
          ),
        ),
      );
      expect(find.text('Continue'), findsOneWidget);
      expect(find.text('Confirmed'), findsOneWidget);
      expect(find.text('Nothing here'), findsOneWidget);
      expect(find.text('Could not load'), findsOneWidget);
      expect(find.text('AL'), findsOneWidget);
      expect(find.text('Permission needed'), findsOneWidget);
    }
  });

  testWidgets('dialog and toast services show shared feedback', (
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
                      DialogService.confirm(
                        context: context,
                        title: 'Leave',
                        message: 'Go back?',
                      );
                    },
                    child: const Text('Open confirm'),
                  ),
                  TextButton(
                    onPressed: () {
                      ToastService.success(context, 'Saved');
                    },
                    child: const Text('Show toast'),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open confirm'));
    await tester.pumpAndSettle();
    expect(find.text('Leave'), findsOneWidget);
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Show toast'));
    await tester.pump();
    expect(find.text('Saved'), findsOneWidget);
  });

  testWidgets('info toast stays readable on the dark theme', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
          body: Builder(
            builder: (BuildContext context) {
              return TextButton(
                onPressed: () {
                  ToastService.info(context, 'Report generated.');
                },
                child: const Text('Show info'),
              );
            },
          ),
        ),
      ),
    );

    await tester.tap(find.text('Show info'));
    await tester.pump();
    final Text toast = tester.widget<Text>(find.text('Report generated.'));
    expect(toast.style?.color, BandArColors.dark.toastInfoFg);
    expect(toast.style?.color, isNot(BandArColors.dark.toastInfoBg));
  });
}
