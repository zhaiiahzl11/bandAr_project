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

class ForgotPasswordView extends StatefulWidget {
  const ForgotPasswordView({super.key});

  @override
  State<ForgotPasswordView> createState() => _ForgotPasswordViewState();
}

class _ForgotPasswordViewState extends State<ForgotPasswordView> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final AuthController auth = context.read<AuthController>();
    auth.clearMessages();
    if (!_formKey.currentState!.validate()) return;

    final bool ok = await auth.sendPasswordReset(
      email: _emailController.text.trim(),
    );
    if (!mounted) return;

    final String? message = auth.infoMessage ?? auth.errorMessage;
    if (message != null) {
      showAppToast(
        context,
        message,
        kind: ok ? ToastKind.success : ToastKind.error,
      );
    }
    if (ok) {
      context.go(AppRoutes.login);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AuthController auth = context.watch<AuthController>();

    return AuthScaffold(
      title: 'Reset password',
      subtitle: 'Enter the email for your BandAr account. We will send a reset link if the account exists.',
      onBack: () => context.go(AppRoutes.login),
      child: Form(
        key: _formKey,
        child: Column(
          children: <Widget>[
            AppTextField(
              controller: _emailController,
              label: 'Email',
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.done,
              prefixIcon: Icons.mail_outline_rounded,
              autofillHints: const <String>[AutofillHints.email],
              validator: Validators.email,
              onFieldSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: AppSpacing.lg),
            AppButton(
              label: 'Send reset link',
              isLoading: auth.isSubmitting,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}
