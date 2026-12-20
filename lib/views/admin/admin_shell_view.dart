import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../controllers/admin/admin_booking_controller.dart';
import '../../controllers/admin/admin_studio_controller.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/settings_controller.dart';
import '../../core/l10n/app_copy.dart';
import '../shell/app_shell.dart';

class AdminShellView extends StatefulWidget {
  const AdminShellView({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  State<AdminShellView> createState() => _AdminShellViewState();
}

class _AdminShellViewState extends State<AdminShellView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final String? uid = context.read<AuthController>().currentUser?.uid;
      if (uid == null) return;
      context.read<AdminStudioController>().watchOwner(uid);
      context.read<AdminBookingController>().watchOwner(uid);
    });
  }

  @override
  Widget build(BuildContext context) {
    final String language = context.watch<SettingsController>().language;
    return AppShell(
      navigationShell: widget.navigationShell,
      roleLabel: 'Studio management',
      useRail: true,
      destinations: <AppShellDestination>[
        AppShellDestination(
          label: AppCopy.of(language, 'today'),
          icon: Icons.wb_sunny_outlined,
          selectedIcon: Icons.wb_sunny_rounded,
        ),
        AppShellDestination(
          label: AppCopy.of(language, 'calendar'),
          icon: Icons.calendar_month_outlined,
          selectedIcon: Icons.calendar_month_rounded,
        ),
        AppShellDestination(
          label: AppCopy.of(language, 'bookings'),
          icon: Icons.event_note_outlined,
          selectedIcon: Icons.event_note_rounded,
        ),
        AppShellDestination(
          label: AppCopy.of(language, 'studio'),
          icon: Icons.apartment_outlined,
          selectedIcon: Icons.apartment_rounded,
        ),
      ],
    );
  }
}
