import 'package:bandar_project/controllers/auth_controller.dart';
import 'package:bandar_project/controllers/onboarding_controller.dart';
import 'package:bandar_project/core/constants/app_routes.dart';
import 'package:bandar_project/core/services/app_router.dart';
import 'package:bandar_project/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'bandar_onboarding_complete': true,
    });
  });

  testWidgets('signed-out booking flow starts at sign in', (
    WidgetTester tester,
  ) async {
    final AuthController auth = AuthController.signedOutForTest();
    final OnboardingController onboarding = OnboardingController();
    await onboarding.load();
    final GoRouter router = createAppRouter(auth, onboarding);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthController>.value(value: auth),
          ChangeNotifierProvider<OnboardingController>.value(value: onboarding),
        ],
        child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
      ),
    );
    await tester.binding.setSurfaceSize(const Size(420, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    await tester.pumpAndSettle();

    expect(find.text('Sign in'), findsWidgets);
    expect(find.text('Create account'), findsOneWidget);

    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();
    expect(find.text('Full name'), findsOneWidget);
    expect(find.text('Create account'), findsWidgets);

    final Finder signInLink = find.widgetWithText(TextButton, 'Sign in');
    await tester.ensureVisible(signInLink);
    await tester.tap(signInLink);
    await tester.pumpAndSettle();
    expect(find.text('Forgot password?'), findsOneWidget);

    router.go(AppRoutes.bookPath('studio-1', 'room-1'));
    await tester.pumpAndSettle();
    expect(find.text('Forgot password?'), findsOneWidget);
    expect(find.text('Cannot book'), findsNothing);
  });

  testWidgets('incomplete onboarding stays ahead of the booking flow', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final AuthController auth = AuthController.signedOutForTest();
    final OnboardingController onboarding = OnboardingController();
    await onboarding.load();
    final GoRouter router = createAppRouter(auth, onboarding);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthController>.value(value: auth),
          ChangeNotifierProvider<OnboardingController>.value(value: onboarding),
        ],
        child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    await tester.pumpAndSettle();

    expect(find.text('Find a room that fits'), findsOneWidget);
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    expect(find.text('Sign in'), findsWidgets);

    router.go('/musician/book/studio-1/room-1');
    await tester.pumpAndSettle();
    expect(find.text('Forgot password?'), findsOneWidget);
  });
}
