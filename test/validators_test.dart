import 'package:flutter_test/flutter_test.dart';
import 'package:trust_me_bro/data/repositories/validators.dart';

void main() {
  test('valid email passes', () {
    expect(Validators.email('student@example.com'), isNull);
  });

  test('invalid email fails', () {
    expect(Validators.email('not-an-email'), isNotNull);
  });

  test('strong password passes', () {
    expect(Validators.password('Password1'), isNull);
  });

  test('weak password fails', () {
    expect(Validators.password('password'), isNotNull);
  });
}
