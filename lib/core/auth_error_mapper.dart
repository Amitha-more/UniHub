import 'package:firebase_auth/firebase_auth.dart';

/// Maps FirebaseAuthException codes to friendly, actionable messages.
String mapFirebaseAuthError(Object error) {
  if (error is FirebaseAuthException) {
    switch (error.code) {
      case 'invalid-email':
        return 'Enter a valid email address.';
      case 'user-disabled':
        return 'Your account has been disabled. Please contact support.';
      case 'user-not-found':
        return 'No account found with this email.';
      case 'wrong-password':
        return 'Incorrect password. Try again or reset it.';
      case 'too-many-requests':
        return 'Too many attempts. Please try again in a few minutes.';
      case 'network-request-failed':
        return 'Network error. Check your connection and try again.';
      case 'weak-password':
        return 'Password too weak. Use at least 6 characters with letters and numbers.';
      case 'email-already-in-use':
        return 'This email is already registered. Please log in instead.';
      case 'operation-not-allowed':
        return 'Password sign-in is disabled for this project. Contact support.';
      case 'missing-email':
        return 'Please enter your email.';
      case 'invalid-credential':
        return 'Invalid credentials. Please try again.';
      case 'invalid-verification-code':
        return 'Invalid verification code.';
      case 'invalid-verification-id':
        return 'Invalid verification ID.';
      default:
        return error.message ?? 'Authentication failed. Please try again.';
    }
  }
  return 'Something went wrong. Please try again.';
}
