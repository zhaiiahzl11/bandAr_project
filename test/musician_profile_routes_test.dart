import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  testWidgets('nested parentNavigatorKey routes can 404 from profile', (
    WidgetTester tester,
  ) async {
    final GlobalKey<NavigatorState> rootKey = GlobalKey<NavigatorState>();
    final GoRouter router = GoRouter(
      navigatorKey: rootKey,
      initialLocation: '/musician/profile',
      routes: <RouteBase>[
        StatefulShellRoute.indexedStack(
          builder:
              (
                BuildContext context,
                GoRouterState state,
                StatefulNavigationShell navigationShell,
              ) {
                return Scaffold(body: navigationShell);
              },
          branches: <StatefulShellBranch>[
            StatefulShellBranch(
              routes: <RouteBase>[
                GoRoute(
                  path: '/musician/profile',
                  builder: (BuildContext context, GoRouterState state) {
                    return Column(
                      children: <Widget>[
                        const Text('profile'),
                        TextButton(
                          onPressed: () =>
                              context.push('/musician/profile/edit'),
                          child: const Text('Edit profile'),
                        ),
                      ],
                    );
                  },
                  routes: <RouteBase>[
                    GoRoute(
                      path: 'edit',
                      parentNavigatorKey: rootKey,
                      builder: (BuildContext context, GoRouterState state) {
                        return const Text('edit-page');
                      },
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ],
    );

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit profile'));
    await tester.pumpAndSettle();
    debugPrint(
      'nested parent key edit visible: ${find.text('edit-page').evaluate().isNotEmpty}',
    );
    debugPrint(
      'nested parent key 404: ${find.text('Page Not Found').evaluate().isNotEmpty}',
    );
    debugPrint('nested exception: ${tester.takeException()}');
  });

  testWidgets('top-level edit and settings routes open from profile', (
    WidgetTester tester,
  ) async {
    final GoRouter router = GoRouter(
      initialLocation: '/musician/profile',
      routes: <RouteBase>[
        StatefulShellRoute.indexedStack(
          builder:
              (
                BuildContext context,
                GoRouterState state,
                StatefulNavigationShell navigationShell,
              ) {
                return Scaffold(body: navigationShell);
              },
          branches: <StatefulShellBranch>[
            StatefulShellBranch(
              routes: <RouteBase>[
                GoRoute(
                  path: '/musician/profile',
                  builder: (BuildContext context, GoRouterState state) {
                    return Column(
                      children: <Widget>[
                        const Text('profile'),
                        TextButton(
                          onPressed: () =>
                              context.push('/musician/edit-profile'),
                          child: const Text('Edit profile'),
                        ),
                        TextButton(
                          onPressed: () => context.push('/musician/settings'),
                          child: const Text('Settings'),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ],
        ),
        GoRoute(
          path: '/musician/edit-profile',
          builder: (BuildContext context, GoRouterState state) {
            return const Text('edit-page');
          },
        ),
        GoRoute(
          path: '/musician/settings',
          builder: (BuildContext context, GoRouterState state) {
            return const Text('settings-page');
          },
        ),
      ],
    );

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit profile'));
    await tester.pumpAndSettle();
    expect(find.text('edit-page'), findsOneWidget);
    expect(find.text('Page Not Found'), findsNothing);

    router.pop();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('settings-page'), findsOneWidget);
    expect(find.text('Page Not Found'), findsNothing);
  });
}
