import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../controllers/auth_controller.dart';
import '../../controllers/theme_controller.dart';
import '../constants/app_routes.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// Consistent page title row used across musician / admin / super-admin homes.
class AppPageHeader extends StatelessWidget {
  const AppPageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.showSignOut = false,
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final bool showSignOut;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: textTheme.headlineSmall),
              if (subtitle != null && subtitle!.trim().isNotEmpty) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(subtitle!, style: textTheme.bodyMedium),
              ],
            ],
          ),
        ),
        ?trailing,
        if (showSignOut) ...const [ThemeModeIconButton(), SignOutIconButton()],
      ],
    );
  }
}

class SignOutIconButton extends StatelessWidget {
  const SignOutIconButton({super.key});

  @override
  Widget build(BuildContext context) {
    final AuthController auth = context.watch<AuthController>();
    return IconButton(
      tooltip: 'Sign out',
      onPressed: auth.isSubmitting ? null : () => signOutAndGoLogin(context),
      icon: const Icon(Icons.logout_rounded),
      color: context.bandar.ink,
    );
  }
}

class ThemeModeIconButton extends StatelessWidget {
  const ThemeModeIconButton({super.key});

  @override
  Widget build(BuildContext context) {
    final ThemeController theme = context.watch<ThemeController>();
    return IconButton(
      tooltip: 'Theme: ${theme.label}',
      onPressed: theme.cycle,
      icon: Icon(theme.icon),
      color: context.bandar.ink,
    );
  }
}

/// Appearance + account footer shared by all roles.
class AccountSignOutSection extends StatelessWidget {
  const AccountSignOutSection({super.key});

  @override
  Widget build(BuildContext context) {
    final AuthController auth = context.watch<AuthController>();
    final ThemeController theme = context.watch<ThemeController>();
    final TextTheme textTheme = Theme.of(context).textTheme;
    final BandArColors colors = context.bandar;
    final String name = auth.currentUser?.name.trim().isNotEmpty == true
        ? auth.currentUser!.name
        : 'Signed in';
    final String email = auth.currentUser?.email ?? '';
    final String role = auth.currentUser?.role ?? '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Divider(color: colors.border, height: AppSpacing.xl),
        Text('Appearance', style: textTheme.titleMedium),
        const SizedBox(height: AppSpacing.sm),
        SegmentedButton<AppThemePreference>(
          segments: const <ButtonSegment<AppThemePreference>>[
            ButtonSegment<AppThemePreference>(
              value: AppThemePreference.system,
              label: Text('System'),
              icon: Icon(
                Icons.brightness_auto_rounded,
                size: AppSpacing.iconSm,
              ),
            ),
            ButtonSegment<AppThemePreference>(
              value: AppThemePreference.light,
              label: Text('Light'),
              icon: Icon(Icons.light_mode_rounded, size: AppSpacing.iconSm),
            ),
            ButtonSegment<AppThemePreference>(
              value: AppThemePreference.dark,
              label: Text('Dark'),
              icon: Icon(Icons.dark_mode_rounded, size: AppSpacing.iconSm),
            ),
          ],
          selected: <AppThemePreference>{theme.preference},
          onSelectionChanged: (Set<AppThemePreference> next) {
            if (next.isNotEmpty) {
              theme.setPreference(next.first);
            }
          },
          style: ButtonStyle(
            foregroundColor: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.selected)) {
                return AppColors.orangeDeep;
              }
              return colors.ink;
            }),
            backgroundColor: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.selected)) {
                return colors.accentSoft;
              }
              return colors.elevated;
            }),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text('Account', style: textTheme.titleMedium),
        const SizedBox(height: AppSpacing.sm),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: colors.elevated,
            borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            border: Border.all(color: colors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(name, style: textTheme.titleSmall),
              if (email.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.xxs),
                Text(email, style: textTheme.bodySmall),
              ],
              if (role.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  role,
                  style: textTheme.labelSmall?.copyWith(
                    color: AppColors.orangeHot,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        SizedBox(
          width: double.infinity,
          height: AppSpacing.buttonHeight,
          child: OutlinedButton.icon(
            onPressed: auth.isSubmitting
                ? null
                : () => signOutAndGoLogin(context),
            icon: const Icon(Icons.logout_rounded, size: AppSpacing.iconSm),
            label: const Text('Sign out'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.danger,
              side: const BorderSide(color: AppColors.danger),
            ),
          ),
        ),
      ],
    );
  }
}

Future<void> signOutAndGoLogin(BuildContext context) async {
  final AuthController auth = context.read<AuthController>();
  await auth.logout();
  if (context.mounted) {
    context.go(AppRoutes.login);
  }
}
