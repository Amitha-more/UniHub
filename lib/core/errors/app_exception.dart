import 'dart:async';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';

/// Base application exception with optional original [cause] and [stackTrace].
abstract class AppException implements Exception {
  final String message;
  final Object? cause;
  final StackTrace? stackTrace;
  final Map<String, Object?> context;

  const AppException(
    this.message, {
    this.cause,
    this.stackTrace,
    this.context = const {},
  });

  @override
  String toString() => '$runtimeType: $message';

  static AppException from(Object error, [StackTrace? st, Map<String, Object?> ctx = const {}]) {
    if (error is AppException) return error;

    // Firebase Auth
    if (error is FirebaseAuthException) {
      switch (error.code) {
        case 'user-not-found':
        case 'wrong-password':
        case 'invalid-credential':
          return const AuthException('Invalid credentials.');
        case 'user-disabled':
          return const AuthException('Account disabled.');
        case 'too-many-requests':
          return const ServerException('Too many requests. Please try again later.');
        case 'network-request-failed':
          return const NetworkException('Network error. Check your connection.');
        default:
          return UnexpectedException('Auth error: ${error.code}', cause: error, stackTrace: st, context: ctx);
      }
    }

    // Firebase Core/Firestore/Storage
    if (error is FirebaseException) {
      switch (error.code) {
        case 'permission-denied':
          return const PermissionDeniedException('You do not have permission to perform this action.');
        case 'not-found':
          return const NotFoundException('Requested resource was not found.');
        case 'unavailable':
        case 'aborted':
          return const ServerException('Service unavailable. Please try again.');
        case 'deadline-exceeded':
          return const NetworkException('Request timed out.');
        default:
          return UnexpectedException('Firebase error: ${error.code}', cause: error, stackTrace: st, context: ctx);
      }
    }

    // Common platform/network errors
    if (error is TimeoutException) {
      return const NetworkException('Request timed out.');
    }
    if (error is SocketException) {
      return const NetworkException('No internet connection.');
    }
    if (error is PlatformException) {
      return UnexpectedException('Platform error: ${error.code}', cause: error, stackTrace: st, context: ctx);
    }
    if (error is FormatException) {
      return const ValidationException('Received malformed data.');
    }

    return UnexpectedException('Unexpected error occurred.', cause: error, stackTrace: st, context: ctx);
  }
}

class NetworkException extends AppException {
  const NetworkException(super.message, {super.cause, super.stackTrace, super.context});
}

class ServerException extends AppException {
  const ServerException(super.message, {super.cause, super.stackTrace, super.context});
}

class AuthException extends AppException {
  const AuthException(super.message, {super.cause, super.stackTrace, super.context});
}

class PermissionDeniedException extends AppException {
  const PermissionDeniedException(super.message, {super.cause, super.stackTrace, super.context});
}

class NotFoundException extends AppException {
  const NotFoundException(super.message, {super.cause, super.stackTrace, super.context});
}

class ValidationException extends AppException {
  const ValidationException(super.message, {super.cause, super.stackTrace, super.context});
}

class UnexpectedException extends AppException {
  const UnexpectedException(super.message, {super.cause, super.stackTrace, super.context});
}
