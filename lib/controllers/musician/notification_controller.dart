import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/utils/auth_exceptions.dart';
import '../../models/notification_model.dart';
import '../../models/user_model.dart';
import '../../repositories/notification_repository.dart';

class NotificationController extends ChangeNotifier {
  NotificationController({NotificationRepository? repository})
    : _repository = repository ?? NotificationRepository();

  final NotificationRepository _repository;
  StreamSubscription<List<NotificationModel>>? _sub;

  List<NotificationModel> items = <NotificationModel>[];
  String? errorMessage;
  bool isLoading = false;
  UserModel? _user;

  int get unreadCount =>
      items.where((NotificationModel item) => !item.read).length;

  void watch(String musicianId, {bool showLoading = true}) {
    watchUser(
      UserModel(
        uid: musicianId,
        name: '',
        email: '',
        mobileNumber: '',
        role: 'musician',
        status: 'active',
      ),
      showLoading: showLoading,
    );
  }

  void watchUser(UserModel user, {bool showLoading = true}) {
    _user = user;
    if (showLoading) {
      isLoading = true;
      notifyListeners();
    }
    _sub?.cancel();
    _sub = _repository
        .watchInbox(user)
        .listen(
          (List<NotificationModel> values) {
            items = values;
            isLoading = false;
            errorMessage = null;
            notifyListeners();
          },
          onError: (Object error) {
            errorMessage = AuthExceptionMapper.messageOf(error);
            isLoading = false;
            notifyListeners();
          },
        );
  }

  Future<void> refresh() async {
    final UserModel? user = _user;
    if (user == null) return;
    watchUser(user, showLoading: false);
  }

  Future<void> markRead(NotificationModel item) async {
    if (item.read) return;
    try {
      await _repository.markRead(item.id);
    } catch (error) {
      errorMessage = AuthExceptionMapper.messageOf(error);
      notifyListeners();
    }
  }

  Future<void> markAllRead() async {
    try {
      await _repository.markAllRead(items);
    } catch (error) {
      errorMessage = AuthExceptionMapper.messageOf(error);
      notifyListeners();
    }
  }

  void stop() {
    _sub?.cancel();
    _sub = null;
    _user = null;
    items = <NotificationModel>[];
    errorMessage = null;
    isLoading = false;
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
