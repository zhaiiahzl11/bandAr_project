import 'package:flutter/material.dart';

import '../../widgets/error_state.dart';

class PermissionDeniedState extends StatelessWidget {
  const PermissionDeniedState({
    super.key,
    this.message = 'You do not have permission to view this page.',
    this.onBack,
  });

  final String message;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    return ErrorState(
      title: 'Permission needed',
      message: message,
      icon: Icons.lock_outline_rounded,
      retryLabel: 'Go back',
      onRetry: onBack,
    );
  }
}
