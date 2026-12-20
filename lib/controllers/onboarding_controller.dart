import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class OnboardingController extends ChangeNotifier {
  static const String _prefsKey = 'bandar_onboarding_complete';

  bool _ready = false;
  bool _complete = false;

  bool get isReady => _ready;
  bool get isComplete => _complete;

  Future<void> load() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      _complete = prefs.getBool(_prefsKey) ?? false;
    } catch (_) {
      _complete = false;
    } finally {
      _ready = true;
      notifyListeners();
    }
  }

  Future<void> complete() async {
    _complete = true;
    notifyListeners();
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_prefsKey, true);
    } catch (_) {
      // Keep the in-memory flag even if persistence fails.
    }
  }
}
