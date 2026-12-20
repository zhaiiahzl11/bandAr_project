import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../core/constants/app_constants.dart';
import '../core/constants/app_routes.dart';
import '../core/services/push_notification_service.dart';
import 'settings_controller.dart';
import '../core/utils/auth_exceptions.dart';
import '../models/user_model.dart';
import '../repositories/auth_repository.dart';

class AuthController extends ChangeNotifier {
  AuthController({AuthRepository? authRepository}) : _detached = false {
    _authRepository = authRepository ?? AuthRepository();
    _authSub = _authRepository.authStateChanges().listen(_onAuthChanged);
  }

  /// Signed-out controller that never talks to Firebase. Widget tests only.
  @visibleForTesting
  AuthController.signedOutForTest() : _detached = true, _isInitializing = false;

  late final AuthRepository _authRepository;
  final bool _detached;
  StreamSubscription<User?>? _authSub;

  bool _isInitializing = true;
  bool _isSubmitting = false;
  String? _errorMessage;
  String? _infoMessage;
  UserModel? _currentUser;
  bool _bootstrapAvailable = false;

  bool _obscureLoginPassword = true;
  bool _obscureRegisterPassword = true;
  bool _obscureConfirmPassword = true;

  bool get isInitializing => _isInitializing;
  bool get isSubmitting => _isSubmitting;
  String? get errorMessage => _errorMessage;
  String? get infoMessage => _infoMessage;
  UserModel? get currentUser => _currentUser;
  bool get isAuthenticated => _currentUser != null;
  bool get bootstrapAvailable => _bootstrapAvailable;
  bool get needsEmailVerification =>
      isAuthenticated && !_detached && !_authRepository.isEmailVerified;

  SettingsController? settingsController;

  bool get obscureLoginPassword => _obscureLoginPassword;
  bool get obscureRegisterPassword => _obscureRegisterPassword;
  bool get obscureConfirmPassword => _obscureConfirmPassword;

  String get homeRouteForCurrentUser {
    final UserModel? user = _currentUser;
    if (user == null) return AppRoutes.login;
    switch (user.role) {
      case UserRoles.admin:
        return AppRoutes.adminHome;
      case UserRoles.superAdmin:
        return AppRoutes.superAdminHome;
      case UserRoles.musician:
      default:
        return AppRoutes.musicianHome;
    }
  }

  Future<void>? _initializeFuture;

  Future<void> initialize({bool force = false}) {
    if (force) {
      _initializeFuture = null;
    }
    return _initializeFuture ??= _initializeInternal();
  }

  Future<void> _initializeInternal() async {
    if (_detached) {
      _isInitializing = false;
      notifyListeners();
      return;
    }

    _isInitializing = true;
    notifyListeners();

    try {
      _bootstrapAvailable = await _authRepository.isBootstrapAvailable();
      final User? firebaseUser = _authRepository.currentUser;
      if (firebaseUser != null) {
        _currentUser = await _authRepository.loadCurrentProfile();
        if (_currentUser != null) {
          unawaited(_syncPush(_currentUser!));
        }
      } else {
        _currentUser = null;
      }
    } on AuthFailure catch (error) {
      _currentUser = null;
      await _authRepository.logout();
      _errorMessage = error.message;
    } catch (error) {
      _currentUser = null;
      _errorMessage = AuthExceptionMapper.messageOf(error);
    } finally {
      _isInitializing = false;
      notifyListeners();
    }
  }

  void toggleLoginPasswordVisibility() {
    _obscureLoginPassword = !_obscureLoginPassword;
    notifyListeners();
  }

  void toggleRegisterPasswordVisibility() {
    _obscureRegisterPassword = !_obscureRegisterPassword;
    notifyListeners();
  }

  void toggleConfirmPasswordVisibility() {
    _obscureConfirmPassword = !_obscureConfirmPassword;
    notifyListeners();
  }

  void clearMessages() {
    if (_errorMessage == null && _infoMessage == null) return;
    _errorMessage = null;
    _infoMessage = null;
    notifyListeners();
  }

  Future<bool> login({required String email, required String password}) async {
    return _runAuthAction(() async {
      _currentUser = await _authRepository.login(
        email: email,
        password: password,
      );
      _bootstrapAvailable = false;
    });
  }

  Future<bool> registerMusician({
    required String name,
    required String email,
    required String mobileNumber,
    required String password,
  }) async {
    return _runAuthAction(() async {
      _currentUser = await _authRepository.registerMusician(
        name: name,
        email: email,
        mobileNumber: mobileNumber,
        password: password,
      );
    });
  }

  Future<bool> sendPasswordReset({required String email}) async {
    return _runAuthAction(() async {
      await _authRepository.sendPasswordResetEmail(email);
      _infoMessage =
          'Password reset email sent. Check your inbox for the next steps.';
    });
  }

  Future<bool> bootstrapSuperAdmin({
    required String name,
    required String email,
    required String mobileNumber,
    required String password,
  }) async {
    return _runAuthAction(() async {
      _currentUser = await _authRepository.bootstrapInitialSuperAdmin(
        name: name,
        email: email,
        mobileNumber: mobileNumber,
        password: password,
      );
      _bootstrapAvailable = false;
      _infoMessage = 'Super Admin account created successfully.';
    });
  }

  /// Used by Super Admin user-management screens (later phase-ready).
  Future<bool> provisionAccount({
    required String name,
    required String email,
    required String mobileNumber,
    required String temporaryPassword,
    required String role,
  }) async {
    final UserModel? actor = _currentUser;
    if (actor == null) {
      _errorMessage = 'You must be signed in as Super Admin.';
      notifyListeners();
      return false;
    }

    return _runAuthAction(() async {
      await _authRepository.provisionSecureAccount(
        actor: actor,
        name: name,
        email: email,
        mobileNumber: mobileNumber,
        temporaryPassword: temporaryPassword,
        role: role,
      );
      _infoMessage = 'Account provisioned successfully.';
    });
  }

  void setCurrentUser(UserModel user) {
    _currentUser = user;
    unawaited(_syncPush(user));
    notifyListeners();
  }

  Future<void> applyNotificationPreference(bool enabled) async {
    final UserModel? user = _currentUser;
    if (user == null) return;
    if (enabled) {
      await PushNotificationService.instance.register(user);
    } else {
      await PushNotificationService.instance.unregister();
    }
  }

  Future<bool> sendEmailVerification() {
    return _runAuthAction(() async {
      await _authRepository.sendEmailVerification();
      _infoMessage = 'Verification email sent. Check your inbox.';
    });
  }

  Future<bool> reloadEmailVerification() async {
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final bool verified = await _authRepository.reloadEmailVerification();
      if (!verified) {
        _errorMessage =
            'Email is not verified yet. Open the link, then try again.';
        return false;
      }
      notifyListeners();
      return true;
    } catch (error) {
      _errorMessage = AuthExceptionMapper.messageOf(error);
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<bool> closeAccount({required String password}) async {
    final UserModel? profile = _currentUser;
    if (profile == null) {
      _errorMessage = 'Sign in again to close this account.';
      notifyListeners();
      return false;
    }
    return _runAuthAction(() async {
      await PushNotificationService.instance.unregister();
      await _authRepository.closeAccount(profile: profile, password: password);
      _currentUser = null;
      onSignedOut?.call();
    });
  }

  Future<void> _syncPush(UserModel user) async {
    if (settingsController?.notificationsEnabled == false) {
      await PushNotificationService.instance.unregister();
      return;
    }
    await PushNotificationService.instance.register(user);
  }

  /// Optional hooks so role shells can stop privileged Firestore listeners.
  VoidCallback? onSignedOut;

  Future<void> logout() async {
    if (_detached) {
      _currentUser = null;
      onSignedOut?.call();
      notifyListeners();
      return;
    }

    _isSubmitting = true;
    notifyListeners();
    try {
      await PushNotificationService.instance.unregister();
      await _authRepository.logout();
      _currentUser = null;
      onSignedOut?.call();
      _bootstrapAvailable = await _authRepository.isBootstrapAvailable();
      _errorMessage = null;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<bool> _runAuthAction(Future<void> Function() action) async {
    if (_detached) {
      _errorMessage = 'Authentication is unavailable.';
      notifyListeners();
      return false;
    }

    _isSubmitting = true;
    _errorMessage = null;
    _infoMessage = null;
    notifyListeners();

    try {
      await action();
      final UserModel? user = _currentUser;
      if (user != null) {
        unawaited(_syncPush(user));
      }
      return true;
    } on AuthFailure catch (error) {
      _errorMessage = error.message;
      return false;
    } catch (error) {
      _errorMessage = AuthExceptionMapper.messageOf(error);
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<void> _onAuthChanged(User? user) async {
    if (_isInitializing || _isSubmitting) return;

    if (user == null) {
      if (_currentUser != null) {
        _currentUser = null;
        onSignedOut?.call();
        notifyListeners();
      }
      return;
    }

    if (_currentUser?.uid == user.uid) return;

    try {
      _currentUser = await _authRepository.loadCurrentProfile();
      if (_currentUser != null) {
        unawaited(_syncPush(_currentUser!));
      }
      notifyListeners();
    } on AuthFailure catch (error) {
      await PushNotificationService.instance.unregister();
      await _authRepository.logout();
      _currentUser = null;
      onSignedOut?.call();
      _errorMessage = error.message;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }
}
