import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../controllers/settings_controller.dart';
import '../../controllers/super_admin/super_admin_controller.dart';
import '../../core/l10n/app_copy.dart';
import '../shell/app_shell.dart';

class SuperAdminShellView extends StatefulWidget {
  const SuperAdminShellView({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  State<SuperAdminShellView> createState() => _SuperAdminShellViewState();
}

class _SuperAdminShellViewState extends State<SuperAdminShellView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<SuperAdminController>().startWatching();
    });
  }

  @override
  Widget build(BuildContext context) {
    final String language = context.watch<SettingsController>().language;
    return AppShell(
      navigationShell: widget.navigationShell,
      roleLabel: 'Platform admin',
      useRail: true,
      destinations: <AppShellDestination>[
        AppShellDestination(
          icon: Icons.dashboard_outlined,
          selectedIcon: Icons.dashboard_rounded,
          label: AppCopy.of(language, 'home'),
        ),
        AppShellDestination(
          icon: Icons.apartment_outlined,
          selectedIcon: Icons.apartment_rounded,
          label: AppCopy.of(language, 'studios'),
        ),
        AppShellDestination(
          icon: Icons.people_outline,
          selectedIcon: Icons.people_rounded,
          label: AppCopy.of(language, 'users'),
        ),
        AppShellDestination(
          icon: Icons.gavel_outlined,
          selectedIcon: Icons.gavel_rounded,
          label: AppCopy.of(language, 'moderate'),
        ),
        AppShellDestination(
          icon: Icons.tune_outlined,
          selectedIcon: Icons.tune_rounded,
          label: AppCopy.of(language, 'settings'),
        ),
      ],
    );
  }
}
