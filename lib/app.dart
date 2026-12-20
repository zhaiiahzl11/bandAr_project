import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'controllers/admin/admin_booking_controller.dart';
import 'controllers/admin/admin_studio_controller.dart';
import 'controllers/auth_controller.dart';
import 'controllers/offline_controller.dart';
import 'controllers/onboarding_controller.dart';
import 'controllers/settings_controller.dart';
import 'controllers/super_admin/super_admin_controller.dart';
import 'controllers/theme_controller.dart';
import 'core/constants/app_constants.dart';
import 'core/design_system/feedback/toast_service.dart';
import 'core/services/app_router.dart';
import 'core/services/push_notification_service.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/offline_banner.dart';
import 'repositories/auth_repository.dart';
import 'repositories/booking_repository.dart';
import 'repositories/payment_repository.dart';
import 'repositories/platform_repository.dart';
import 'repositories/storage_repository.dart';
import 'repositories/studio_repository.dart';
import 'repositories/user_repository.dart';

class BandArApp extends StatefulWidget {
  const BandArApp({super.key});

  @override
  State<BandArApp> createState() => _BandArAppState();
}

class _BandArAppState extends State<BandArApp> {
  late final UserRepository _userRepository;
  late final AuthRepository _authRepository;
  late final StudioRepository _studioRepository;
  late final BookingRepository _bookingRepository;
  late final PaymentRepository _paymentRepository;
  late final PlatformRepository _platformRepository;
  late final StorageRepository _storageRepository;
  late final AuthController _authController;
  late final AdminStudioController _adminStudioController;
  late final AdminBookingController _adminBookingController;
  late final SuperAdminController _superAdminController;
  late final ThemeController _themeController;
  late final OfflineController _offlineController;
  late final OnboardingController _onboardingController;
  late final SettingsController _settingsController;
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _userRepository = UserRepository();
    _authRepository = AuthRepository(userRepository: _userRepository);
    _studioRepository = StudioRepository();
    _bookingRepository = BookingRepository(studioRepository: _studioRepository);
    _paymentRepository = PaymentRepository(
      bookingRepository: _bookingRepository,
    );
    _platformRepository = PlatformRepository();
    _storageRepository = StorageRepository();
    _authController = AuthController(authRepository: _authRepository);
    _adminStudioController = AdminStudioController(
      studioRepository: _studioRepository,
      storageRepository: _storageRepository,
    );
    _adminBookingController = AdminBookingController(
      bookingRepository: _bookingRepository,
    );
    _superAdminController = SuperAdminController(
      authRepository: _authRepository,
      userRepository: _userRepository,
      studioRepository: _studioRepository,
      bookingRepository: _bookingRepository,
      platformRepository: _platformRepository,
    );
    _themeController = ThemeController()..load();
    _offlineController = OfflineController()..start();
    _onboardingController = OnboardingController()..load();
    _settingsController = SettingsController()..load();
    _authController.settingsController = _settingsController;
    PushNotificationService
        .instance
        .onForegroundMessage = (RemoteMessage message) {
      final BuildContext? navContext =
          _router.routerDelegate.navigatorKey.currentContext;
      if (navContext == null) return;
      final String type = message.data['type'] ?? '';
      if (!_settingsController.allowsAlert(type)) return;
      final String title =
          message.notification?.title ?? message.data['title'] ?? 'BandAr';
      final String body =
          message.notification?.body ?? message.data['body'] ?? '';
      ToastService.show(navContext, body.isEmpty ? title : '$title · $body');
    };
    _authController.onSignedOut = () {
      _superAdminController.stopWatching();
    };
    _router = createAppRouter(_authController, _onboardingController);
  }

  @override
  void dispose() {
    _authController.dispose();
    _adminStudioController.dispose();
    _adminBookingController.dispose();
    _superAdminController.dispose();
    _themeController.dispose();
    _offlineController.dispose();
    _onboardingController.dispose();
    _settingsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<UserRepository>.value(value: _userRepository),
        Provider<AuthRepository>.value(value: _authRepository),
        Provider<StudioRepository>.value(value: _studioRepository),
        Provider<BookingRepository>.value(value: _bookingRepository),
        Provider<PaymentRepository>.value(value: _paymentRepository),
        Provider<PlatformRepository>.value(value: _platformRepository),
        Provider<StorageRepository>.value(value: _storageRepository),
        ChangeNotifierProvider<AuthController>.value(value: _authController),
        ChangeNotifierProvider<AdminStudioController>.value(
          value: _adminStudioController,
        ),
        ChangeNotifierProvider<AdminBookingController>.value(
          value: _adminBookingController,
        ),
        ChangeNotifierProvider<SuperAdminController>.value(
          value: _superAdminController,
        ),
        ChangeNotifierProvider<ThemeController>.value(value: _themeController),
        ChangeNotifierProvider<OfflineController>.value(
          value: _offlineController,
        ),
        ChangeNotifierProvider<OnboardingController>.value(
          value: _onboardingController,
        ),
        ChangeNotifierProvider<SettingsController>.value(
          value: _settingsController,
        ),
      ],
      child: Consumer3<ThemeController, AuthController, SettingsController>(
        builder:
            (
              BuildContext context,
              ThemeController theme,
              AuthController auth,
              SettingsController settings,
              Widget? _,
            ) {
              return MaterialApp.router(
                title: AppConstants.appName,
                debugShowCheckedModeBanner: false,
                theme: AppTheme.light,
                darkTheme: AppTheme.dark,
                themeMode: theme.themeMode,
                locale: settings.locale,
                supportedLocales: const <Locale>[Locale('en'), Locale('fil')],
                localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
                  GlobalMaterialLocalizations.delegate,
                  GlobalWidgetsLocalizations.delegate,
                  GlobalCupertinoLocalizations.delegate,
                ],
                routerConfig: _router,
                builder: (BuildContext context, Widget? child) {
                  return Column(
                    children: [
                      const OfflineBanner(),
                      Expanded(child: child ?? const SizedBox.shrink()),
                    ],
                  );
                },
              );
            },
      ),
    );
  }
}
