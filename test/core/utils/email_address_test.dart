import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/core/utils/email_address.dart';

void main() {
  for (final email in const [
    'jane@example.com',
    'jane+news@gmail.com',
    'me@studio.design',
    'first.last@mail.example.co.uk',
  ]) {
    test('accepts $email', () => expect(isEmailAddress(email), isTrue));
  }

  for (final email in const ['', 'jane', 'jane@', 'jane@example', '@b.com']) {
    test('rejects "$email"', () => expect(isEmailAddress(email), isFalse));
  }
}
