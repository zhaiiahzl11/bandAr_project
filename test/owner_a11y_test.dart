import 'package:bandar_project/core/design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('owner controls stay usable at compact width and large text', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(320, 720);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              children: <Widget>[
                AppSegmentedControl<String>(
                  selected: 'cancelled',
                  onChanged: (_) {},
                  segments: const <ButtonSegment<String>>[
                    ButtonSegment<String>(
                      value: 'pending',
                      label: Text('Pending'),
                    ),
                    ButtonSegment<String>(
                      value: 'confirmed',
                      label: Text('Confirmed'),
                    ),
                    ButtonSegment<String>(
                      value: 'cancelled',
                      label: Text('Cancelled'),
                    ),
                    ButtonSegment<String>(value: 'all', label: Text('All')),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                const KpiWrap(
                  children: <Widget>[
                    KpiCard(label: 'Today', value: 2200, money: true),
                    KpiCard(label: 'This week', value: 4400, money: true),
                    KpiCard(label: 'Upcoming', value: 3),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                AppButton(label: 'Walk-in', onPressed: () {}),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Cancelled'), findsOneWidget);
    expect(find.text('₱2,200.00'), findsOneWidget);

    final Size walkIn = tester.getSize(find.byType(AppButton));
    expect(walkIn.height, greaterThanOrEqualTo(AppSpacing.touchTarget));
  });
}
