import 'package:flutter_test/flutter_test.dart';
import 'package:unihub_frontend/core/errors/app_exception.dart';
import 'package:unihub_frontend/utils/error_to_message.dart';

void main() {
  test('NetworkException maps to friendly message', () {
    final m = errorToMessage(const NetworkException(''));
    expect(m.contains('Network'), true);
  });

  test('ValidationException prefers provided message', () {
    final m = errorToMessage(const ValidationException('Invalid input'));
    expect(m, 'Invalid input');
  });
}
