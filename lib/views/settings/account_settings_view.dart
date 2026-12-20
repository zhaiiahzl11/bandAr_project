import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../controllers/auth_controller.dart';
import '../../controllers/settings_controller.dart';
import '../../controllers/theme_controller.dart';
import '../../core/constants/app_routes.dart';
import '../../core/design_system/design_system.dart';
import '../../core/l10n/app_copy.dart';
import '../../core/utils/notification_alerts.dart';
import '../../models/user_model.dart';
import '../shell/app_page_scaffold.dart';

class AccountSettingsView extends StatelessWidget {
  const AccountSettingsView({
    super.key,
    this.onBack,
    this.showEditProfile = false,
    this.embedded = false,
  });

  final VoidCallback? onBack;
  final bool showEditProfile;
  final bool embedded;

  @override
  Widget build(BuildContext context) {
    final ThemeController theme = context.watch<ThemeController>();
    final SettingsController settings = context.watch<SettingsController>();
    final AuthController auth = context.watch<AuthController>();
    final UserModel? user = auth.currentUser;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final List<String> alertGroups = user?.isMusician == true
        ? NotificationAlertGroup.musicianGroups
        : NotificationAlertGroup.ownerGroups;

    final List<Widget> children = <Widget>[
      if (!embedded) ...<Widget>[
        if (onBack != null)
          AppBackHeader(title: AppCopy.t(context, 'settings'), onBack: onBack!)
        else
          Text(AppCopy.t(context, 'settings'), style: textTheme.headlineSmall),
        const SizedBox(height: AppSpacing.lg),
      ],
      _SettingsGroup(
        title: AppCopy.t(context, 'appearance'),
        child: AppSegmentedControl<AppThemePreference>(
          selected: theme.preference,
          onChanged: theme.setPreference,
          segments: <ButtonSegment<AppThemePreference>>[
            ButtonSegment<AppThemePreference>(
              value: AppThemePreference.system,
              label: Text(AppCopy.t(context, 'system')),
            ),
            ButtonSegment<AppThemePreference>(
              value: AppThemePreference.light,
              label: Text(AppCopy.t(context, 'light')),
            ),
            ButtonSegment<AppThemePreference>(
              value: AppThemePreference.dark,
              label: Text(AppCopy.t(context, 'dark')),
            ),
          ],
        ),
      ),
      const SizedBox(height: AppSpacing.lg),
      _SettingsGroup(
        title: AppCopy.t(context, 'language'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            AppSegmentedControl<String>(
              selected: settings.language,
              onChanged: settings.setLanguage,
              segments: <ButtonSegment<String>>[
                ButtonSegment<String>(
                  value: 'en',
                  label: Text(AppCopy.t(context, 'english')),
                ),
                ButtonSegment<String>(
                  value: 'fil',
                  label: Text(AppCopy.t(context, 'filipino')),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              AppCopy.t(context, 'languageHint'),
              style: textTheme.bodySmall,
            ),
          ],
        ),
      ),
      const SizedBox(height: AppSpacing.lg),
      _SettingsGroup(
        title: AppCopy.t(context, 'notifications'),
        child: Column(
          children: <Widget>[
            _ToggleRow(
              title: AppCopy.t(context, 'bookingAlerts'),
              subtitle: AppCopy.t(context, 'bookingAlertsHint'),
              value: settings.notificationsEnabled,
              onChanged: (bool value) async {
                await settings.setNotificationsEnabled(value);
                if (!context.mounted) return;
                await auth.applyNotificationPreference(value);
              },
            ),
            const Divider(height: AppSpacing.lg),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                AppCopy.t(context, 'alertsHint'),
                style: textTheme.bodySmall,
              ),
            ),
            for (final String group in alertGroups)
              _ToggleRow(
                title: AppCopy.t(
                  context,
                  NotificationAlertGroup.labelKey(group),
                ),
                value: settings.alertGroupEnabled(group),
                onChanged: settings.notificationsEnabled
                    ? (bool value) =>
                          settings.setAlertGroupEnabled(group, value)
                    : null,
              ),
          ],
        ),
      ),
      const SizedBox(height: AppSpacing.lg),
      _SettingsGroup(
        title: AppCopy.t(context, 'account'),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        child: Column(
          children: <Widget>[
            if (auth.needsEmailVerification)
              AppNavRow(
                icon: Icons.mark_email_unread_outlined,
                label: AppCopy.t(context, 'verifyEmail'),
                onTap: () => context.go(AppRoutes.verifyEmail),
              ),
            if (showEditProfile)
              AppNavRow(
                icon: Icons.edit_outlined,
                label: AppCopy.t(context, 'editProfile'),
                onTap: () => context.push(AppRoutes.musicianProfileEdit),
              ),
            AppNavRow(
              icon: Icons.logout_rounded,
              label: AppCopy.t(context, 'signOut'),
              onTap: () async {
                final bool confirmed = await DialogService.confirm(
                  context: context,
                  title: AppCopy.t(context, 'signOut'),
                  message: 'Sign out of your BandAr account?',
                  confirmLabel: AppCopy.t(context, 'signOut'),
                );
                if (!confirmed || !context.mounted) return;
                await auth.logout();
                if (context.mounted) context.go(AppRoutes.login);
              },
            ),
          ],
        ),
      ),
      const SizedBox(height: AppSpacing.xl),
      Align(
        child: AppButton(
          label: AppCopy.t(context, 'deleteAccount'),
          variant: AppButtonVariant.text,
          expanded: false,
          onPressed: () => _deleteAccount(context),
        ),
      ),
    ];
    if (embedded) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      );
    }
    return AppPageScaffold(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.pageGutter,
          AppSpacing.sm,
          AppSpacing.pageGutter,
          AppSpacing.xl,
        ),
        children: children,
      ),
    );
  }

  Future<void> _deleteAccount(BuildContext context) async {
    final bool confirmed = await DialogService.destructiveConfirm(
      context: context,
      title: 'Delete account',
      message:
          'Your sign-in will be closed. Booking history stays on record and is not erased.',
      confirmLabel: 'Delete',
      impact: 'You will not be able to sign in with this account again.',
      typeToConfirm: 'DELETE',
    );
    if (!confirmed || !context.mounted) return;

    final TextEditingController password = TextEditingController();
    final String? entered = await DialogService.formSheet<String>(
      context: context,
      title: 'Confirm password',
      builder: (BuildContext sheetContext) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            AppTextField(
              controller: password,
              label: 'Password',
              obscureText: true,
            ),
            const Spacer(),
            AppButton(
              label: 'Close account',
              variant: AppButtonVariant.destructive,
              onPressed: () => Navigator.pop(sheetContext, password.text),
            ),
          ],
        );
      },
    );
    password.dispose();
    if (entered == null || entered.isEmpty || !context.mounted) return;

    final AuthController auth = context.read<AuthController>();
    final bool ok = await auth.closeAccount(password: entered);
    if (!context.mounted) return;
    if (!ok) {
      ToastService.show(
        context,
        auth.errorMessage ?? 'Could not close this account.',
        kind: ToastKind.error,
      );
      return;
    }
    ToastService.show(context, 'Account closed.', kind: ToastKind.success);
    context.go(AppRoutes.login);
  }
}

class _SettingsGroup extends StatelessWidget {
  const _SettingsGroup({
    required this.title,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.md),
  });

  final String title;
  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(title, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: AppSpacing.sm),
        AppCard(padding: padding, child: child),
      ],
    );
  }
}

class _ToggleRow extends StatelessWidget {
  const _ToggleRow({
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(title, style: textTheme.titleSmall),
                if (subtitle != null) ...<Widget>[
                  const SizedBox(height: AppSpacing.xxs),
                  Text(subtitle!, style: textTheme.bodySmall),
                ],
              ],
            ),
          ),
          Switch(value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}
