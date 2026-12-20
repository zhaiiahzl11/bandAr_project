import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/utils/notification_alerts.dart';

class SettingsController extends ChangeNotifier {
  static const String _notificationsKey = 'bandar_notifications_enabled';
  static const String _languageKey = 'bandar_language';
  static const String _alertPrefix = 'bandar_alert_';

  bool _ready = false;
  bool _notificationsEnabled = true;
  String _language = 'en';
  final Map<String, bool> _alertGroups = <String, bool>{
    for (final String group in NotificationAlertGroup.musicianGroups) group: true,
  };

  bool get isReady => _ready;
  bool get notificationsEnabled => _notificationsEnabled;
  String get language => _language;

  Locale get locale =>
      _language == 'fil' ? const Locale('fil') : const Locale('en');

  bool alertGroupEnabled(String group) => _alertGroups[group] ?? true;

  bool allowsAlert(String type) {
    if (!_notificationsEnabled) return false;
    if (type.trim().isEmpty) return true;
    return alertGroupEnabled(NotificationAlertGroup.groupFor(type));
  }

  Future<void> load() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      _notificationsEnabled = prefs.getBool(_notificationsKey) ?? true;
      _language = prefs.getString(_languageKey) ?? 'en';
      for (final String group in NotificationAlertGroup.musicianGroups) {
        _alertGroups[group] = prefs.getBool('$_alertPrefix$group') ?? true;
      }
    } catch (_) {
      _notificationsEnabled = true;
      _language = 'en';
      for (final String group in NotificationAlertGroup.musicianGroups) {
        _alertGroups[group] = true;
      }
    } finally {
      _ready = true;
      notifyListeners();
    }
  }

  Future<void> setNotificationsEnabled(bool value) async {
    if (_notificationsEnabled == value) return;
    _notificationsEnabled = value;
    notifyListeners();
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_notificationsKey, value);
    } catch (_) {}
  }

  Future<void> setAlertGroupEnabled(String group, bool value) async {
    if (!NotificationAlertGroup.musicianGroups.contains(group)) return;
    if (alertGroupEnabled(group) == value) return;
    _alertGroups[group] = value;
    notifyListeners();
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setBool('$_alertPrefix$group', value);
    } catch (_) {}
  }

  Future<void> setLanguage(String value) async {
    final String next = value == 'fil' ? 'fil' : 'en';
    if (_language == next) return;
    _language = next;
    notifyListeners();
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setString(_languageKey, next);
    } catch (_) {}
  }
}
