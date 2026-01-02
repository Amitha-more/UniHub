import 'package:flutter/material.dart';
import '../core/errors/app_exception.dart';
import '../services/navigation_service.dart';

String errorToMessage(AppException e) {
  switch (e.runtimeType) {
    case NetworkException:
      return e.message.isNotEmpty
          ? e.message
          : 'Network error. Check your connection and try again.';
    case ServerException:
      return e.message.isNotEmpty
          ? e.message
          : 'Service unavailable. Please try again later.';
    case PermissionDeniedException:
      return e.message.isNotEmpty
          ? e.message
          : 'You don\'t have permission to do that.';
    case AuthException:
      return e.message.isNotEmpty
          ? e.message
          : 'You need to sign in to continue.';
    case NotFoundException:
      return e.message.isNotEmpty
          ? e.message
          : 'We couldn\'t find what you\'re looking for.';
    case ValidationException:
      return e.message.isNotEmpty
          ? e.message
          : 'Please check your input and try again.';
    default:
      return e.message.isNotEmpty
          ? e.message
          : 'Something went wrong. Please try again.';
  }
}

void showErrorSnackbar(context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(message), backgroundColor: const Color(0xFFD32F2F)),
  );
}

void showGlobalErrorSnackbar(String message) {
  final ctx = NavigationService.navigatorKey.currentContext;
  if (ctx == null) return; // app not ready
  ScaffoldMessenger.of(ctx).showSnackBar(
    SnackBar(content: Text(message), backgroundColor: const Color(0xFFD32F2F)),
  );
}
