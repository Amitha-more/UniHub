import 'dart:async';

import 'errors/app_exception.dart';
import 'result.dart';

Future<Result<T>> safeFuture<T>(Future<T> Function() op, {Map<String, Object?> context = const {}}) async {
  try {
    final data = await op();
    return Success<T>(data);
  } catch (e, st) {
    return Failure<T>(AppException.from(e, st, context));
  }
}

/// Convert a stream of T into a stream of Result<T> capturing errors as Failure.
Stream<Result<T>> toResultStream<T>(Stream<T> source, {Map<String, Object?> Function(T value)? contextForValue}) async* {
  try {
    await for (final value in source) {
      yield Success<T>(value);
    }
  } catch (e, st) {
    yield Failure<T>(AppException.from(e, st));
  }
}

/// Map a Future<T> to a Future<T> with timeout and mapped AppException on timeout.
Future<T> withTimeout<T>(Future<T> future, Duration duration) {
  return future.timeout(duration, onTimeout: () => throw const NetworkException('Request timed out.'));
}
