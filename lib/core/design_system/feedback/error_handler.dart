import 'dart:async';

import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../utils/auth_exceptions.dart';
import 'toast_service.dart';

/// Maps, logs, and surfaces errors without leaking raw backend text.
abstract final class AppErrorHandler {
  static bool get _crashlyticsSupported {
    if (kIsWeb) return false;
    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
  }

  static Future<void> initialize() async {
    FlutterError.onError = (FlutterErrorDetails details) {
      FlutterError.presentError(details);
      unawaited(record(details.exception, details.stack ?? StackTrace.current));
    };
    PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
      unawaited(record(error, stack, fatal: true));
      return true;
    };
    if (_crashlyticsSupported) {
      await FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(
        !kDebugMode,
      );
    }
  }

  static String messageOf(Object error) => AuthExceptionMapper.messageOf(error);

  static Future<void> record(
    Object error,
    StackTrace stack, {
    bool fatal = false,
  }) async {
    debugPrint('BandAr error: $error\n$stack');
    if (!_crashlyticsSupported) return;
    try {
      await FirebaseCrashlytics.instance.recordError(
        error,
        stack,
        fatal: fatal,
      );
    } catch (_) {
      // Crashlytics is optional on unsupported hosts and during tests.
    }
  }

  static void show(BuildContext context, Object error, {StackTrace? stack}) {
    unawaited(record(error, stack ?? StackTrace.current));
    if (!context.mounted) return;
    ToastService.error(context, messageOf(error));
  }
}
