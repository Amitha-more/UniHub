import 'package:meta/meta.dart';
import 'errors/app_exception.dart';

@immutable
abstract class Result<T> {
  const Result();

  R fold<R>(R Function(AppException error) onFailure, R Function(T data) onSuccess);

  bool get isSuccess => this is Success<T>;
  bool get isFailure => this is Failure<T>;

  T? getOrNull() => this is Success<T> ? (this as Success<T>).data : null;
  AppException? errorOrNull() => this is Failure<T> ? (this as Failure<T>).error : null;

  Result<R> map<R>(R Function(T data) transform) =>
      fold<Result<R>>((e) => Failure<R>(e), (d) => Success<R>(transform(d)));

  Result<R> flatMap<R>(Result<R> Function(T data) transform) =>
      fold<Result<R>>((e) => Failure<R>(e), (d) => transform(d));
}

class Success<T> extends Result<T> {
  final T data;
  const Success(this.data);

  @override
  R fold<R>(R Function(AppException error) onFailure, R Function(T data) onSuccess) => onSuccess(data);
}

class Failure<T> extends Result<T> {
  final AppException error;
  const Failure(this.error);

  @override
  R fold<R>(R Function(AppException error) onFailure, R Function(T data) onSuccess) => onFailure(error);
}
