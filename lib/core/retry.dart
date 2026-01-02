import 'dart:math';
import 'dart:async';

import 'errors/app_exception.dart';

/// Retry an async [operation] with exponential backoff on transient errors.
/// - Retries on NetworkException and ServerException only by default.
/// - Jitter prevents thundering herd.
Future<T> retry<T>(
  Future<T> Function() operation, {
  int maxAttempts = 3,
  Duration baseDelay = const Duration(milliseconds: 300),
  bool Function(AppException e)? shouldRetry,
}) async {
  int attempt = 0;
  AppException? lastError;
  final rand = Random();

  shouldRetry ??= (e) => e is NetworkException || e is ServerException;

  while (attempt < maxAttempts) {
    try {
      return await operation();
    } catch (e, st) {
      final appEx = AppException.from(e, st);
      if (!shouldRetry(appEx) || attempt == maxAttempts - 1) {
        // rethrow as AppException to keep consistency
        throw appEx;
      }
      lastError = appEx;
      attempt++;
      final delayMs = baseDelay.inMilliseconds * pow(2, attempt - 1);
      final jitter = rand.nextInt(150);
      await Future.delayed(Duration(milliseconds: delayMs.toInt() + jitter));
    }
  }
  // Should never hit here, but keep type safety
  throw lastError ?? const UnexpectedException('Retry failed without error');
}
