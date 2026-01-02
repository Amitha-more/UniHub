import 'package:flutter_test/flutter_test.dart';
import 'package:unihub_frontend/core/safe_execute.dart';
import 'package:unihub_frontend/core/result.dart';
import 'package:unihub_frontend/core/errors/app_exception.dart';

void main() {
  test('safeFuture returns Success for ok futures', () async {
    final res = await safeFuture(() async => 5);
    expect(res is Success<int>, true);
    expect(res.getOrNull(), 5);
  });

  test('safeFuture returns Failure for thrown errors', () async {
    final res = await safeFuture<int>(() async {
      throw Exception('boom');
    });
    expect(res is Failure<int>, true);
    final err = (res as Failure<int>).error;
    expect(err is UnexpectedException, true);
  });
}
