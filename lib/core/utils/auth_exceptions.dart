import 'package:firebase_auth/firebase_auth.dart';

abstract final class AuthExceptionMapper {
  static String messageOf(Object error) {
    if (error is FirebaseAuthException) {
      switch (error.code) {
        case 'invalid-email':
          return 'Enter a valid email address.';
        case 'user-disabled':
          return 'This account has been disabled.';
        case 'user-not-found':
        case 'wrong-password':
        case 'invalid-credential':
          return 'Incorrect email or password.';
        case 'email-already-in-use':
          return 'An account already exists with this email.';
        case 'weak-password':
          return 'Password must be at least 8 characters.';
        case 'too-many-requests':
          return 'Too many attempts. Try again later.';
        case 'network-request-failed':
          return 'Network error. Check your connection.';
        case 'requires-recent-login':
          return 'Please sign in again to continue.';
        case 'operation-not-allowed':
          return 'Email/password sign-in is not enabled for this project.';
        default:
          return 'Authentication failed. Please try again.';
      }
    }

    final String text = error.toString().toLowerCase();
    if (text.contains('permission-denied') || text.contains('unauthorized')) {
      return 'You do not have permission to perform this action.';
    }
    if (text.contains('object-not-found') ||
        text.contains('object does not exist') ||
        text.contains('httpresult: 404') ||
        text.contains('"code": 404') ||
        text.contains('bucket does not exist') ||
        text.contains('storage/bucket-not-found')) {
      return 'Image upload is not available right now. Try again in a moment.';
    }
    if (text.contains('storage/unauthorized') ||
        text.contains('storage/retry-limit-exceeded') ||
        text.contains('cloudinary')) {
      return 'Image upload was blocked. Try a smaller JPEG or PNG under 5MB.';
    }
    if (text.contains('unavailable') ||
        text.contains('network') ||
        text.contains('offline') ||
        text.contains('failed-host-lookup')) {
      return 'You appear to be offline. Check your connection and try again.';
    }
    return 'Something went wrong. Please try again.';
  }
}

class AuthFailure implements Exception {
  AuthFailure(this.message);

  final String message;

  @override
  String toString() => message;
}
