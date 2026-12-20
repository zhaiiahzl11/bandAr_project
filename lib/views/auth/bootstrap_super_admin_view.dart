import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../controllers/auth_controller.dart';
import '../../core/constants/app_routes.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/app_ui.dart';
import 'auth_scaffold.dart';

/// One-time secure setup screen for the first Super Admin.
class BootstrapSuperAdminView extends StatefulWidget {
  const BootstrapSuperAdminView({super.key});

  @override
  State<BootstrapSuperAdminView> createState() =>
      _BootstrapSuperAdminViewState();
}

class _BootstrapSuperAdminViewState extends State<BootstrapSuperAdminView> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _mobileController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _mobileController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final AuthController auth = context.read<AuthController>();
    auth.clearMessages();
    if (!_formKey.currentState!.validate()) return;

    final bool ok = await auth.bootstrapSuperAdmin(
      name: _nameController.text.trim(),
      email: _emailController.text.trim(),
      mobileNumber: _mobileController.text.trim(),
      password: _passwordController.text,
    );

    if (!mounted) return;
    final String? message = auth.errorMessage ?? auth.infoMessage;
    if (message != null) {
      showAppToast(
        context,
        message,
        kind: ok ? ToastKind.success : ToastKind.error,
      );
    }
    if (ok) {
      context.go(
        auth.needsEmailVerification
            ? AppRoutes.verifyEmail
            : AppRoutes.superAdminHome,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final AuthController auth = context.watch<AuthController>();

    return AuthScaffold(
      title: 'First Super Admin',
      subtitle: 'This setup is available only once. After creation, studio owner and additional Super Admin accounts must be provisioned by a Super Admin.',
      onBack: () => context.go(AppRoutes.login),
      child: Form(
        key: _formKey,
        child: Column(
          children: <Widget>[
            AppTextField(
              controller: _nameController,
              label: 'Full name',
              textInputAction: TextInputAction.next,
              prefixIcon: Icons.person_outline_rounded,
              validator: (String? value) =>
                  Validators.requiredField(value, label: 'Full name'),
            ),
            const AppFormGap(),
            AppTextField(
              controller: _emailController,
              label: 'Email',
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              prefixIcon: Icons.mail_outline_rounded,
              validator: Validators.email,
            ),
            const AppFormGap(),
            AppTextField(
              controller: _mobileController,
              label: 'Mobile number',
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.next,
              prefixIcon: Icons.phone_outlined,
              validator: Validators.mobileNumber,
            ),
            const AppFormGap(),
            AppTextField(
              controller: _passwordController,
              label: 'Password',
              obscureText: auth.obscureRegisterPassword,
              textInputAction: TextInputAction.next,
              prefixIcon: Icons.lock_outline_rounded,
              onToggleObscure: auth.toggleRegisterPasswordVisibility,
              validator: Validators.password,
            ),
            const AppFormGap(),
            AppTextField(
              controller: _confirmController,
              label: 'Confirm password',
              obscureText: auth.obscureConfirmPassword,
              textInputAction: TextInputAction.done,
              prefixIcon: Icons.lock_outline_rounded,
              onToggleObscure: auth.toggleConfirmPasswordVisibility,
              validator: (String? value) =>
                  Validators.confirmPassword(value, _passwordController.text),
              onFieldSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: AppSpacing.lg),
            AppButton(
              label: 'Create Super Admin',
              isLoading: auth.isSubmitting,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}
