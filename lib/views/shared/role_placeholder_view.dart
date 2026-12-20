import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/auth_controller.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/app_background.dart';
import '../../core/widgets/app_page_header.dart';
import '../../core/widgets/primary_button.dart';

/// Temporary home shell for each role until feature phases land.
class RolePlaceholderView extends StatelessWidget {
  const RolePlaceholderView({
    super.key,
    required this.roleLabel,
    required this.roleKey,
  });

  final String roleLabel;
  final String roleKey;

  @override
  Widget build(BuildContext context) {
    final AuthController auth = context.watch<AuthController>();
    final String name = auth.currentUser?.name ?? 'User';

    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              AppPageHeader(
                title: '$roleLabel home',
                subtitle:
                    'Welcome, $name. Feature screens for this role will arrive in later phases.',
                showSignOut: true,
              ),
              const SizedBox(height: AppSpacing.lg),
              PrimaryButton(
                label: 'Refresh session',
                isLoading: auth.isSubmitting,
                onPressed: () async {
                  await auth.initialize(force: true);
                },
              ),
              const AccountSignOutSection(),
            ],
          ),
        ),
      ),
    );
  }
}
