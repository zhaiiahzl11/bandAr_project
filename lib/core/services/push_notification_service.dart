import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../../firebase_options.dart';
import '../../models/user_model.dart';
import '../../repositories/user_repository.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
}

/// Registers FCM tokens for the signed-in user. In-app Firestore notices stay
/// the source of truth; push is best-effort when the app is backgrounded.
class PushNotificationService {
  PushNotificationService._();

  static final PushNotificationService instance = PushNotificationService._();

  final UserRepository _users = UserRepository();
  StreamSubscription<String>? _tokenSub;
  StreamSubscription<RemoteMessage>? _foregroundSub;
  StreamSubscription<RemoteMessage>? _openedSub;
  UserModel? _user;
  String? _token;
  bool _handlerReady = false;
  void Function(RemoteMessage message)? onForegroundMessage;
  void Function(RemoteMessage message)? onOpenedMessage;

  bool get _supported {
    if (kIsWeb) return false;
    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
  }

  Future<void> ensureBackgroundHandler() async {
    if (!_supported || _handlerReady) return;
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
    _handlerReady = true;
  }

  Future<void> register(UserModel user) async {
    if (!_supported) return;
    _user = user;
    try {
      await ensureBackgroundHandler();
      final FirebaseMessaging messaging = FirebaseMessaging.instance;
      await messaging.requestPermission(alert: true, badge: true, sound: true);
      await messaging.setForegroundNotificationPresentationOptions(
        alert: false,
        badge: true,
        sound: false,
      );
      // Functions still send classic FCM registration tokens. The newer FID
      // register() API is off by default and would disable getToken().
      // ignore: deprecated_member_use
      final String? token = await messaging.getToken();
      if (token != null && token.isNotEmpty) {
        await _saveToken(user, token);
      }
      await _tokenSub?.cancel();
      // ignore: deprecated_member_use
      _tokenSub = messaging.onTokenRefresh.listen((String next) {
        final UserModel? current = _user;
        if (current == null) return;
        unawaited(_saveToken(current, next));
      });
      await _foregroundSub?.cancel();
      _foregroundSub = FirebaseMessaging.onMessage.listen((
        RemoteMessage message,
      ) {
        onForegroundMessage?.call(message);
      });
      await _openedSub?.cancel();
      _openedSub = FirebaseMessaging.onMessageOpenedApp.listen((
        RemoteMessage message,
      ) {
        onOpenedMessage?.call(message);
      });
    } catch (_) {
      // Push is optional; in-app notices still work.
    }
  }

  Future<void> unregister() async {
    final UserModel? user = _user;
    final String? token = _token;
    _user = null;
    await _tokenSub?.cancel();
    _tokenSub = null;
    await _foregroundSub?.cancel();
    _foregroundSub = null;
    await _openedSub?.cancel();
    _openedSub = null;
    if (!_supported || user == null || token == null || token.isEmpty) {
      _token = null;
      return;
    }
    try {
      await _users.removeFcmToken(user, token);
    } catch (_) {}
    _token = null;
  }

  Future<void> _saveToken(UserModel user, String token) async {
    _token = token;
    await _users.addFcmToken(user, token);
  }
}
