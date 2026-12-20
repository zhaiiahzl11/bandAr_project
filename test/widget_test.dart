import 'package:bandar_project/core/theme/app_theme.dart';
import 'package:bandar_project/core/widgets/bandar_logo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('BandAr logo shows brand mark', (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: const Scaffold(body: Center(child: BandArLogo())),
      ),
    );
    expect(find.text('BandAr'), findsOneWidget);
  });
}
