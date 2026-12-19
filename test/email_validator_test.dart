import 'package:campus_bites/presentation/widgets/email_validator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('accepts personal, work and academic email addresses', () {
    for (final email in [
      'guest+orders@gmail.com',
      'guest@hut.co',
      'guest@campus.edu.pk',
    ]) {
      expect(validateEmail(email), isNull);
    }
    for (final invalid in [
      null,
      '',
      'guest',
      'guest@@example.com',
      'a b@hut.co',
    ]) {
      expect(validateEmail(invalid), isNotNull);
    }
  });
}
