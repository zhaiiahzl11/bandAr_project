import 'package:bandar_project/core/theme/app_theme.dart';
import 'package:bandar_project/core/widgets/paged_separated_list.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('paged list shows load more until the last page', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
          body: PagedSeparatedList(
            itemCount: 25,
            pageSize: 10,
            separatorBuilder: (BuildContext context, int index) =>
                const SizedBox(height: 4),
            itemBuilder: (BuildContext context, int index) {
              return SizedBox(height: 24, child: Text('Row $index'));
            },
          ),
        ),
      ),
    );

    expect(find.text('Row 0'), findsOneWidget);
    expect(find.text('Row 10'), findsNothing);
    expect(find.textContaining('Load more'), findsOneWidget);

    await tester.tap(find.textContaining('Load more'));
    await tester.pump();

    expect(find.text('Row 10'), findsOneWidget);
    expect(find.text('Row 20'), findsNothing);
  });
}
