import 'package:bandar_project/core/theme/app_theme.dart';
import 'package:bandar_project/core/widgets/app_bottom_sheet.dart';
import 'package:bandar_project/models/room_model.dart';
import 'package:bandar_project/views/admin/widgets/admin_ui.dart';
import 'package:bandar_project/views/admin/widgets/room_editor_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void _noop(int index) {}

void main() {
  test('studio section paths stay inside the Studio module', () {
    expect(adminStudioSectionFromQuery(null), AdminStudioSection.profile);
    expect(adminStudioSectionFromQuery('rooms'), AdminStudioSection.rooms);
    expect(
      adminStudioSectionFromQuery('schedule'),
      AdminStudioSection.schedule,
    );
    expect(adminStudioSectionFromQuery('profile'), AdminStudioSection.profile);
    expect(adminStudioSectionFromQuery('reviews'), AdminStudioSection.reviews);
  });

  testWidgets('studio module shows Studio Profile, Schedule, and Rooms', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: AdminModuleHeader(
            title: 'Studio',
            sections: const <String>[
              'Studio Profile',
              'Studio Schedule',
              'Studio Rooms',
            ],
            selectedIndex: 0,
            onSelect: (_) {},
            actions: const <Widget>[Text('Add room')],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Studio'), findsOneWidget);
    expect(find.text('Studio Profile'), findsOneWidget);
    expect(find.text('Studio Rooms'), findsOneWidget);
    expect(find.text('Studio Schedule'), findsOneWidget);
    expect(find.text('Add room'), findsOneWidget);
    expect(find.text('Home'), findsNothing);
    expect(find.text('Bookings'), findsNothing);
  });

  testWidgets('home and bookings headers use the same module title style', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(
          body: Column(
            children: [
              AdminModuleHeader(
                title: 'Home',
                sections: <String>['Analytics Dashboard', 'Reports Generation'],
                selectedIndex: 0,
                onSelect: _noop,
              ),
              AdminModuleHeader(
                title: 'Bookings',
                sections: <String>[
                  'Pending',
                  'Confirmed',
                  'Cancelled',
                  'All Bookings',
                ],
                selectedIndex: 0,
                onSelect: _noop,
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Analytics Dashboard'), findsOneWidget);
    expect(find.text('Reports Generation'), findsOneWidget);
    expect(find.text('Bookings'), findsOneWidget);
    expect(find.text('Pending'), findsOneWidget);
    expect(find.text('Confirmed'), findsOneWidget);
    expect(find.text('Cancelled'), findsOneWidget);
    expect(find.text('All Bookings'), findsOneWidget);
    expect(find.text('Studio Rooms'), findsNothing);
    expect(find.text('Add room'), findsNothing);
  });

  testWidgets('add room dialog validates fields and can be cancelled', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Builder(
          builder: (BuildContext context) {
            return TextButton(
              onPressed: () {
                showAppBottomSheet<void>(
                  context: context,
                  builder: (_) => const RoomEditorDialog(),
                );
              },
              child: const Text('Open'),
            );
          },
        ),
      ),
    );

    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    expect(find.text('Add room'), findsOneWidget);
    expect(find.text('Save'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextFormField, 'Capacity'), '0');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Room name is required'), findsOneWidget);
    expect(find.text('Enter a capacity of at least 1'), findsOneWidget);
    expect(find.text('Hourly rate is required'), findsOneWidget);
    expect(find.text('Add room'), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Add room'), findsNothing);
  });

  testWidgets('edit room dialog prefills the existing room', (
    WidgetTester tester,
  ) async {
    const RoomModel room = RoomModel(
      id: 'room-1',
      studioId: 'studio-1',
      name: 'Rehearsal A',
      capacity: 6,
      hourlyRate: 450,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(body: RoomEditorDialog(room: room)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Edit room'), findsOneWidget);
    expect(find.text('Rehearsal A'), findsOneWidget);
    expect(find.text('6'), findsOneWidget);
    expect(find.text('450'), findsOneWidget);
    expect(find.text('Save'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);
  });
}
