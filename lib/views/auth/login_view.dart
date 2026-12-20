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

class LoginView extends StatefulWidget {
  const LoginView({super.key});

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final AuthController auth = context.read<AuthController>();
    auth.clearMessages();
    if (!_formKey.currentState!.validate()) return;

    final bool ok = await auth.login(
      email: _emailController.text.trim(),
      password: _passwordController.text,
    );

    if (!mounted) return;
    if (!ok && auth.errorMessage != null) {
      showAppToast(context, auth.errorMessage!, kind: ToastKind.error);
      return;
    }
    if (ok) {
      context.go(
        auth.needsEmailVerification
            ? AppRoutes.verifyEmail
            : auth.homeRouteForCurrentUser,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final AuthController auth = context.watch<AuthController>();

    return AuthScaffold(
      title: 'Sign in',
      subtitle: 'Book rehearsal rooms or manage your studio.',
      footer: Column(
        children: <Widget>[
          TextButton(
            onPressed: () => context.push(AppRoutes.register),
            child: const Text('Create account'),
          ),
          if (auth.bootstrapAvailable)
            TextButton(
              onPressed: () => context.push(AppRoutes.bootstrapSuperAdmin),
              child: const Text('First-time Super Admin setup'),
            ),
        ],
      ),
      child: Form(
        key: _formKey,
        child: Column(
          children: <Widget>[
            AppTextField(
              controller: _emailController,
              label: 'Email',
              hint: 'you@email.com',
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              prefixIcon: Icons.mail_outline_rounded,
              autofillHints: const <String>[AutofillHints.email],
              validator: Validators.email,
            ),
            const AppFormGap(),
            AppTextField(
              controller: _passwordController,
              label: 'Password',
              obscureText: auth.obscureLoginPassword,
              textInputAction: TextInputAction.done,
              prefixIcon: Icons.lock_outline_rounded,
              autofillHints: const <String>[AutofillHints.password],
              onToggleObscure: auth.toggleLoginPasswordVisibility,
              validator: Validators.password,
              onFieldSubmitted: (_) => _submit(),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => context.push(AppRoutes.forgotPassword),
                child: const Text('Forgot password?'),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            AppButton(
              label: 'Sign in',
              isLoading: auth.isSubmitting,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}
