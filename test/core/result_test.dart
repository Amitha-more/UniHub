import 'package:flutter_test/flutter_test.dart';
import 'package:unihub_frontend/core/result.dart';
import 'package:unihub_frontend/core/errors/app_exception.dart';

void main() {
  test('Success holds data and maps', () {
    final r = const Success<int>(2);
    expect(r.isSuccess, true);
    expect(r.getOrNull(), 2);
    final mapped = r.map((v) => v * 2) as Success<int>;
    expect(mapped.data, 4);
  });

  test('Failure holds error and fold works', () {
    final e = const NetworkException('offline');
    final r = Failure<int>(e);
    expect(r.isFailure, true);
    expect(r.errorOrNull(), e);
    final msg = r.fold((err) => err.message, (data) => 'ok');
    expect(msg, 'offline');
  });
}
