import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../controllers/settings_controller.dart';
import '../../core/constants/app_routes.dart';
import '../../core/l10n/app_copy.dart';
import '../shell/app_shell.dart';

class MusicianShellView extends StatelessWidget {
  const MusicianShellView({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    final String language = context.watch<SettingsController>().language;
    return AppShell(
      navigationShell: navigationShell,
      roleLabel: 'Musician',
      destinations: <AppShellDestination>[
        AppShellDestination(
          icon: Icons.search_rounded,
          label: AppCopy.of(language, 'browse'),
        ),
        AppShellDestination(
          icon: Icons.event_note_outlined,
          selectedIcon: Icons.event_note_rounded,
          label: AppCopy.of(language, 'bookings'),
        ),
        AppShellDestination(
          icon: Icons.person_outline_rounded,
          selectedIcon: Icons.person_rounded,
          label: AppCopy.of(language, 'profile'),
        ),
      ],
    );
  }
}

/// Helper destinations used by the router shell branches.
abstract final class MusicianTabs {
  static const int home = 0;
  static const int browse = 0;
  static const int bookings = 1;
  static const int profile = 2;

  static String locationForIndex(int index) {
    switch (index) {
      case bookings:
        return AppRoutes.musicianBookings;
      case profile:
        return AppRoutes.musicianProfile;
      case home:
      default:
        return AppRoutes.musicianHome;
    }
  }
}
