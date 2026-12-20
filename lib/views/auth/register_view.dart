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

class RegisterView extends StatefulWidget {
  const RegisterView({super.key});

  @override
  State<RegisterView> createState() => _RegisterViewState();
}

class _RegisterViewState extends State<RegisterView> {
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

    final bool ok = await auth.registerMusician(
      name: _nameController.text.trim(),
      email: _emailController.text.trim(),
      mobileNumber: _mobileController.text.trim(),
      password: _passwordController.text,
    );

    if (!mounted) return;
    if (!ok && auth.errorMessage != null) {
      showAppToast(context, auth.errorMessage!, kind: ToastKind.error);
      return;
    }
    if (ok) {
      context.go(AppRoutes.verifyEmail);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AuthController auth = context.watch<AuthController>();

    return AuthScaffold(
      title: 'Create musician account',
      subtitle: 'Public registration is for musicians only. Studio owners are invited by the Super Admin.',
      onBack: () => context.go(AppRoutes.login),
      footer: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: <Widget>[
          const Text('Already have an account?'),
          TextButton(
            onPressed: () => context.go(AppRoutes.login),
            child: const Text('Sign in'),
          ),
        ],
      ),
      child: Form(
        key: _formKey,
        child: Column(
          children: <Widget>[
            AppTextField(
              controller: _nameController,
              label: 'Full name',
              textInputAction: TextInputAction.next,
              prefixIcon: Icons.person_outline_rounded,
              autofillHints: const <String>[AutofillHints.name],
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
              autofillHints: const <String>[AutofillHints.email],
              validator: Validators.email,
            ),
            const AppFormGap(),
            AppTextField(
              controller: _mobileController,
              label: 'Mobile number',
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.next,
              prefixIcon: Icons.phone_outlined,
              autofillHints: const <String>[AutofillHints.telephoneNumber],
              validator: Validators.mobileNumber,
            ),
            const AppFormGap(),
            AppTextField(
              controller: _passwordController,
              label: 'Password',
              helperText: 'At least 8 characters',
              obscureText: auth.obscureRegisterPassword,
              textInputAction: TextInputAction.next,
              prefixIcon: Icons.lock_outline_rounded,
              autofillHints: const <String>[AutofillHints.newPassword],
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
              label: 'Create account',
              isLoading: auth.isSubmitting,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}
