import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/auth_controller.dart';
import '../../controllers/musician/profile_controller.dart';
import '../../core/design_system/design_system.dart';
import '../../core/l10n/app_copy.dart';
import '../../models/user_model.dart';
import '../notifications/notification_bell.dart';
import '../shell/app_page_scaffold.dart';
import 'widgets/musician_navigation.dart';
import 'widgets/musician_sign_out.dart';

class MusicianProfileView extends StatefulWidget {
  const MusicianProfileView({super.key});

  @override
  State<MusicianProfileView> createState() => _MusicianProfileViewState();
}

class _MusicianProfileViewState extends State<MusicianProfileView> {
  late final ProfileController _controller;

  @override
  void initState() {
    super.initState();
    _controller = ProfileController();
    WidgetsBinding.instance.addPostFrameCallback((_) => _reloadProfile());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _reloadProfile() async {
    if (!mounted) return;
    final AuthController auth = context.read<AuthController>();
    final UserModel? fresh = await _controller.loadCurrent(auth.currentUser);
    if (!mounted || fresh == null) return;
    auth.setCurrentUser(fresh);
  }

  Future<void> _openEditProfile() async {
    await openMusicianEditProfile(context);
    if (mounted) await _reloadProfile();
  }

  Future<void> _openSettings() async {
    await openMusicianSettings(context);
    if (mounted) await _reloadProfile();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<ProfileController>.value(
      value: _controller,
      child: AppPageScaffold(
        child: Consumer<AuthController>(
          builder: (context, auth, _) {
            final UserModel? user = auth.currentUser;
            final TextTheme textTheme = Theme.of(context).textTheme;
            final String name = user?.name.trim().isNotEmpty == true
                ? user!.name
                : 'Musician';

            return ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.pageGutter,
                AppSpacing.md,
                AppSpacing.pageGutter,
                AppSpacing.xl,
              ),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        AppCopy.t(context, 'profile'),
                        style: textTheme.headlineSmall,
                      ),
                    ),
                    const NotificationBell(),
                    IconButton(
                      tooltip: 'Settings',
                      onPressed: _openSettings,
                      icon: const Icon(Icons.settings_outlined),
                      color: context.bandar.ink,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                Center(
                  child: AppAvatar(
                    imageUrl: user?.photoUrl,
                    name: name,
                    size: AppSpacing.avatar,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  name,
                  textAlign: TextAlign.center,
                  style: textTheme.headlineSmall,
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  user?.email ?? '',
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.lg),
                AppButton(
                  label: 'Edit profile',
                  icon: Icons.edit_outlined,
                  onPressed: _openEditProfile,
                ),
                const SizedBox(height: AppSpacing.xl),
                const AppSectionLabel('Personal'),
                AppInfoRow(label: 'Full name', value: user?.name ?? ''),
                const AppHairline(),
                AppInfoRow(
                  label: 'Mobile number',
                  value: user?.mobileNumber ?? '',
                ),
                const AppHairline(),
                AppInfoRow(label: 'Email', value: user?.email ?? ''),
                const SizedBox(height: AppSpacing.xl),
                const AppSectionLabel('Account'),
                AppNavRow(
                  icon: Icons.settings_outlined,
                  label: 'Settings',
                  onTap: _openSettings,
                ),
                const SizedBox(height: AppSpacing.lg),
                const MusicianSignOutButton(),
              ],
            );
          },
        ),
      ),
    );
  }
}
