import 'package:bandar_project/controllers/onboarding_controller.dart';
import 'package:bandar_project/controllers/settings_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('onboarding stays incomplete until finished', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final OnboardingController controller = OnboardingController();
    await controller.load();
    expect(controller.isReady, isTrue);
    expect(controller.isComplete, isFalse);
    await controller.complete();
    expect(controller.isComplete, isTrue);
  });

  test('settings persist notification and language choices', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SettingsController controller = SettingsController();
    await controller.load();
    expect(controller.notificationsEnabled, isTrue);
    expect(controller.language, 'en');
    await controller.setNotificationsEnabled(false);
    await controller.setLanguage('fil');
    expect(controller.notificationsEnabled, isFalse);
    expect(controller.language, 'fil');
    expect(controller.locale.languageCode, 'fil');
  });

  test('per-type alert toggles persist on the device', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SettingsController controller = SettingsController();
    await controller.load();
    expect(controller.alertGroupEnabled('payments'), isTrue);
    expect(controller.allowsAlert('paymentSubmitted'), isTrue);
    await controller.setAlertGroupEnabled('payments', false);
    expect(controller.allowsAlert('paymentSubmitted'), isFalse);
    expect(controller.allowsAlert('bookingRequested'), isTrue);

    final SettingsController reloaded = SettingsController();
    await reloaded.load();
    expect(reloaded.alertGroupEnabled('payments'), isFalse);
  });
}
