import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app.dart';
import 'core/design_system/feedback/error_handler.dart';
import 'core/services/push_notification_service.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_spacing.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/error_state.dart';
import 'core/widgets/loading_skeleton.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await runZonedGuarded(
    () async {
      runApp(const BandArBootstrap());
    },
    (Object error, StackTrace stack) {
      unawaited(AppErrorHandler.record(error, stack, fatal: true));
    },
  );
}

/// Paints immediately so Flutter Web is never a blank page while Firebase starts.
class BandArBootstrap extends StatefulWidget {
  const BandArBootstrap({super.key});

  @override
  State<BandArBootstrap> createState() => _BandArBootstrapState();
}

class _BandArBootstrapState extends State<BandArBootstrap> {
  Object? _error;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      await AppErrorHandler.initialize();
      FirebaseFirestore.instance.settings = const Settings(
        persistenceEnabled: true,
        cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
      );
      await PushNotificationService.instance.ensureBackgroundHandler();
      await SystemChrome.setPreferredOrientations(const [
        DeviceOrientation.portraitUp,
      ]);
      SystemChrome.setSystemUIOverlayStyle(
        const SystemUiOverlayStyle(
          statusBarColor: AppColors.transparent,
          statusBarIconBrightness: Brightness.light,
          systemNavigationBarColor: AppColors.charcoal,
          systemNavigationBarIconBrightness: Brightness.light,
        ),
      );
      if (!mounted) return;
      setState(() => _ready = true);
    } catch (error, stack) {
      unawaited(AppErrorHandler.record(error, stack));
      if (!mounted) return;
      setState(() => _error = error);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_ready) return const BandArApp();

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      home: Scaffold(
        backgroundColor: AppColors.charcoal,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: _error == null
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const LoadingSkeleton(lines: 3, card: false),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        'Starting BandAr…',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  )
                : ErrorState(
                    title: 'Could not start BandAr',
                    message: AppErrorHandler.messageOf(_error!),
                    onRetry: () {
                      setState(() => _error = null);
                      _start();
                    },
                  ),
          ),
        ),
      ),
    );
  }
}
