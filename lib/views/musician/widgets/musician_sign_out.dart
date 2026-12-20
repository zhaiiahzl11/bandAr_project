import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../controllers/auth_controller.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_ui.dart';

Future<void> confirmMusicianSignOut(BuildContext context) async {
  final bool confirmed = await showAppConfirmDialog(
    context: context,
    title: 'Sign out',
    message: 'Sign out of your BandAr account?',
    confirmLabel: 'Sign out',
  );
  if (!confirmed || !context.mounted) return;

  final AuthController auth = context.read<AuthController>();
  final GoRouter router = GoRouter.of(context);
  try {
    await auth.logout();
    router.go(AppRoutes.login);
  } catch (_) {
    if (!context.mounted) return;
    showAppToast(context, 'Could not sign out. Try again.');
  }
}

class MusicianSignOutButton extends StatelessWidget {
  const MusicianSignOutButton({super.key});

  @override
  Widget build(BuildContext context) {
    final AuthController auth = context.watch<AuthController>();
    return SizedBox(
      width: double.infinity,
      height: AppSpacing.buttonHeight,
      child: OutlinedButton.icon(
        onPressed: auth.isSubmitting
            ? null
            : () => confirmMusicianSignOut(context),
        icon: const Icon(Icons.logout_rounded, size: AppSpacing.iconSm),
        label: const Text('Sign out'),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.danger,
          side: BorderSide(color: AppColors.danger.withValues(alpha: 0.45)),
        ),
      ),
    );
  }
}
