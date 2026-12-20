import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../controllers/auth_controller.dart';
import '../../core/constants/app_routes.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_ui.dart';
import 'auth_scaffold.dart';

class VerifyEmailView extends StatelessWidget {
  const VerifyEmailView({super.key});

  @override
  Widget build(BuildContext context) {
    final AuthController auth = context.watch<AuthController>();
    final String email = auth.currentUser?.email ?? 'your email';

    return AuthScaffold(
      title: 'Verify your email',
      subtitle:
          'We sent a verification link to $email. Open it, then come back here.',
      child: Column(
        children: <Widget>[
          AppButton(
            label: 'I have verified',
            isLoading: auth.isSubmitting,
            onPressed: () async {
              final bool ok = await auth.reloadEmailVerification();
              if (!context.mounted) return;
              if (ok) {
                context.go(auth.homeRouteForCurrentUser);
                return;
              }
              showAppToast(
                context,
                auth.errorMessage ?? 'Email is not verified yet.',
                kind: ToastKind.error,
              );
            },
          ),
          const SizedBox(height: AppSpacing.sm),
          AppButton(
            label: 'Resend email',
            variant: AppButtonVariant.secondary,
            onPressed: auth.isSubmitting
                ? null
                : () async {
                    final bool ok = await auth.sendEmailVerification();
                    if (!context.mounted) return;
                    showAppToast(
                      context,
                      ok
                          ? (auth.infoMessage ?? 'Verification email sent.')
                          : (auth.errorMessage ?? 'Could not send email.'),
                      kind: ok ? ToastKind.success : ToastKind.error,
                    );
                  },
          ),
          const SizedBox(height: AppSpacing.sm),
          AppButton(
            label: 'Sign out',
            variant: AppButtonVariant.text,
            onPressed: () async {
              await auth.logout();
              if (context.mounted) context.go(AppRoutes.login);
            },
          ),
        ],
      ),
    );
  }
}
