import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum AppThemePreference { system, light, dark }

class ThemeController extends ChangeNotifier {
  ThemeController();

  static const String _prefsKey = 'bandar_theme_preference';

  AppThemePreference _preference = AppThemePreference.system;
  bool _ready = false;

  AppThemePreference get preference => _preference;
  bool get isReady => _ready;

  ThemeMode get themeMode {
    switch (_preference) {
      case AppThemePreference.light:
        return ThemeMode.light;
      case AppThemePreference.dark:
        return ThemeMode.dark;
      case AppThemePreference.system:
        return ThemeMode.system;
    }
  }

  Future<void> load() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final String? raw = prefs.getString(_prefsKey);
      _preference = _fromStorage(raw);
    } catch (_) {
      // Plugin not ready yet (needs full rebuild) or storage unavailable.
      _preference = AppThemePreference.system;
    } finally {
      _ready = true;
      notifyListeners();
    }
  }

  Future<void> setPreference(AppThemePreference value) async {
    if (_preference == value) return;
    _preference = value;
    notifyListeners();
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefsKey, value.name);
    } catch (_) {
      // Keep in-memory preference even if persistence fails.
    }
  }

  Future<void> cycle() async {
    const List<AppThemePreference> order = <AppThemePreference>[
      AppThemePreference.system,
      AppThemePreference.light,
      AppThemePreference.dark,
    ];
    final int index = order.indexOf(_preference);
    await setPreference(order[(index + 1) % order.length]);
  }

  String get label {
    switch (_preference) {
      case AppThemePreference.system:
        return 'System';
      case AppThemePreference.light:
        return 'Light';
      case AppThemePreference.dark:
        return 'Dark';
    }
  }

  IconData get icon {
    switch (_preference) {
      case AppThemePreference.system:
        return Icons.brightness_auto_rounded;
      case AppThemePreference.light:
        return Icons.light_mode_rounded;
      case AppThemePreference.dark:
        return Icons.dark_mode_rounded;
    }
  }

  AppThemePreference _fromStorage(String? raw) {
    switch (raw) {
      case 'light':
        return AppThemePreference.light;
      case 'dark':
        return AppThemePreference.dark;
      case 'system':
      default:
        return AppThemePreference.system;
    }
  }
}
