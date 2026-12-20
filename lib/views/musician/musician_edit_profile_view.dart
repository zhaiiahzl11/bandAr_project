import 'dart:typed_data';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/auth_controller.dart';
import '../../controllers/musician/profile_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_background.dart';
import '../../core/widgets/app_ui.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/primary_button.dart';
import '../../core/widgets/secondary_button.dart';
import '../../models/user_model.dart';
import 'widgets/musician_navigation.dart';

class MusicianEditProfileView extends StatefulWidget {
  const MusicianEditProfileView({super.key});

  @override
  State<MusicianEditProfileView> createState() =>
      _MusicianEditProfileViewState();
}

class _MusicianEditProfileViewState extends State<MusicianEditProfileView> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _mobileController;
  late final ProfileController _controller;
  Uint8List? _pendingPhotoBytes;
  String? _pendingPhotoName;

  @override
  void initState() {
    super.initState();
    final UserModel? user = context.read<AuthController>().currentUser;
    _nameController = TextEditingController(text: user?.name ?? '');
    _mobileController = TextEditingController(text: user?.mobileNumber ?? '');
    _controller = ProfileController();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _mobileController.dispose();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final ({Uint8List bytes, String filename})? picked = await _controller
        .pickPhoto();
    if (!mounted) return;
    if (picked == null) {
      final String? message = _controller.errorMessage;
      if (message != null) {
        showAppToast(context, message);
      }
      return;
    }
    setState(() {
      _pendingPhotoBytes = picked.bytes;
      _pendingPhotoName = picked.filename;
    });
  }

  Future<void> _save() async {
    final AuthController auth = context.read<AuthController>();
    final UserModel? current = auth.currentUser;
    if (current == null) return;
    if (!_formKey.currentState!.validate()) return;

    final UserModel? updated = await _controller.updateProfile(
      current: current,
      name: _nameController.text,
      mobileNumber: _mobileController.text,
      photoBytes: _pendingPhotoBytes,
      photoFilename: _pendingPhotoName,
    );
    if (!mounted) return;
    if (updated != null) {
      auth.setCurrentUser(updated);
      showAppToast(context, 'Profile updated.');
      closeMusicianPage(context);
      return;
    }
    final String? message = _controller.errorMessage;
    if (message != null) {
      showAppToast(context, message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final UserModel? user = context.watch<AuthController>().currentUser;
    return ChangeNotifierProvider<ProfileController>.value(
      value: _controller,
      child: Scaffold(
        body: AppBackground(
          plain: true,
          child: SafeArea(
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.pageGutter,
                  AppSpacing.sm,
                  AppSpacing.pageGutter,
                  AppSpacing.xl,
                ),
                children: [
                  AppBackHeader(
                    title: 'Edit profile',
                    onBack: () => closeMusicianPage(context),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Center(
                    child: _EditableAvatar(
                      user: user,
                      pendingBytes: _pendingPhotoBytes,
                      onTap: _pickPhoto,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Center(
                    child: TextButton(
                      onPressed: _pickPhoto,
                      child: const Text('Change photo'),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppTextField(
                    controller: _nameController,
                    label: 'Full name',
                    textInputAction: TextInputAction.next,
                    validator: (value) =>
                        Validators.requiredField(value, label: 'Full name'),
                  ),
                  const AppFormGap(),
                  AppTextField(
                    controller: _mobileController,
                    label: 'Mobile number',
                    keyboardType: TextInputType.phone,
                    textInputAction: TextInputAction.done,
                    validator: Validators.mobileNumber,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Consumer<ProfileController>(
                    builder: (context, controller, _) {
                      return Column(
                        children: [
                          PrimaryButton(
                            label: 'Save changes',
                            isLoading: controller.isSubmitting,
                            onPressed: controller.isSubmitting ? null : _save,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          SecondaryButton(
                            label: 'Cancel',
                            onPressed: controller.isSubmitting
                                ? null
                                : () => closeMusicianPage(context),
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _EditableAvatar extends StatelessWidget {
  const _EditableAvatar({
    required this.user,
    required this.pendingBytes,
    required this.onTap,
  });

  final UserModel? user;
  final Uint8List? pendingBytes;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final BandArColors colors = context.bandar;
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: AppSpacing.avatarLg,
        height: AppSpacing.avatarLg,
        child: Stack(
          children: [
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: colors.soft,
                ),
                child: ClipOval(child: _image(context)),
              ),
            ),
            Positioned(
              right: 0,
              bottom: 0,
              child: Container(
                width: AppSpacing.cameraBadge,
                height: AppSpacing.cameraBadge,
                decoration: BoxDecoration(
                  color: AppColors.orange,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: colors.canvas,
                    width: AppSpacing.strokeThick,
                  ),
                ),
                child: const Icon(
                  Icons.camera_alt_rounded,
                  size: AppSpacing.iconSm,
                  color: AppColors.textOnOrange,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _image(BuildContext context) {
    if (pendingBytes != null) {
      return Image.memory(
        pendingBytes!,
        fit: BoxFit.cover,
        width: AppSpacing.avatarLg,
        height: AppSpacing.avatarLg,
      );
    }
    if (user?.hasPhoto == true) {
      return CachedNetworkImage(
        imageUrl: user!.photoUrl!,
        fit: BoxFit.cover,
        width: AppSpacing.avatarLg,
        height: AppSpacing.avatarLg,
      );
    }
    final String name = user?.name.trim() ?? '';
    final String initial = name.isEmpty
        ? 'M'
        : name.substring(0, 1).toUpperCase();
    return ColoredBox(
      color: context.bandar.soft,
      child: Center(
        child: Text(initial, style: Theme.of(context).textTheme.headlineSmall),
      ),
    );
  }
}
