import 'package:flutter/material.dart';

import 'app_ui.dart';

/// Shared confirmation entry point.
abstract final class ConfirmDialog {
  static Future<bool> show({
    required BuildContext context,
    required String title,
    required String message,
    String cancelLabel = 'Cancel',
    String confirmLabel = 'Confirm',
    bool destructive = false,
  }) {
    return showAppConfirmDialog(
      context: context,
      title: title,
      message: message,
      cancelLabel: cancelLabel,
      confirmLabel: confirmLabel,
      destructive: destructive,
    );
  }
}
