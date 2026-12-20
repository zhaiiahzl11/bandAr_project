import 'package:flutter/material.dart';

import 'dialog_service.dart';

/// Asks before leaving a dirty form.
Future<bool> confirmDiscardUnsavedChanges(BuildContext context) {
  return DialogService.confirm(
    context: context,
    title: 'Discard changes?',
    message: 'You have unsaved changes. Leave without saving?',
    cancelLabel: 'Keep editing',
    confirmLabel: 'Discard',
  );
}

class UnsavedChangesGuard extends StatelessWidget {
  const UnsavedChangesGuard({
    super.key,
    required this.child,
    this.isDirty = true,
  });

  final Widget child;
  final bool isDirty;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !isDirty,
      onPopInvokedWithResult: (bool didPop, Object? result) async {
        if (didPop || !isDirty) return;
        final bool discard = await confirmDiscardUnsavedChanges(context);
        if (discard && context.mounted) {
          Navigator.of(context).pop(result);
        }
      },
      child: child,
    );
  }
}
