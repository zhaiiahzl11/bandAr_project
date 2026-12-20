import '../constants/app_constants.dart';

abstract final class Validators {
  static String? requiredField(String? value, {String label = 'This field'}) {
    if (value == null || value.trim().isEmpty) {
      return '$label is required';
    }
    return null;
  }

  static String? email(String? value) {
    final String? empty = requiredField(value, label: 'Email');
    if (empty != null) return empty;

    final RegExp pattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (!pattern.hasMatch(value!.trim())) {
      return 'Enter a valid email address';
    }
    return null;
  }

  static String? password(String? value) {
    final String? empty = requiredField(value, label: 'Password');
    if (empty != null) return empty;

    if (value!.length < AppConstants.minPasswordLength) {
      return 'Password must be at least ${AppConstants.minPasswordLength} characters';
    }
    return null;
  }

  static String? mobileNumber(String? value) {
    final String? empty = requiredField(value, label: 'Mobile number');
    if (empty != null) return empty;

    final String digits = value!.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 10 || digits.length > 13) {
      return 'Enter a valid mobile number';
    }
    return null;
  }

  static String? confirmPassword(String? value, String password) {
    final String? empty = requiredField(value, label: 'Confirm password');
    if (empty != null) return empty;
    if (value != password) return 'Passwords do not match';
    return null;
  }
}
