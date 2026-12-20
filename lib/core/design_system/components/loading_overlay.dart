import 'package:flutter/material.dart';

import '../feedback/dialog_service.dart';

/// Blocks interaction while a submit is in flight.
abstract final class LoadingOverlay {
  static Future<T> during<T>(
    BuildContext context,
    Future<T> Function() action,
  ) async {
    DialogService.blockingProgress(context);
    try {
      return await action();
    } finally {
      if (context.mounted) {
        Navigator.of(context, rootNavigator: true).pop();
      }
    }
  }
}
