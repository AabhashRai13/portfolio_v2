import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/app/app.dart';

void main() {
  test('the app keeps the title the page arrives with', () {
    final page = File('web/index.html').readAsStringSync();
    final title = RegExp('<title>(.*?)</title>').firstMatch(page)![1]!;
    expect(PortfolioApp.title, title.replaceAll('&amp;', '&'));
  });

  test('no EmailJS private key reaches the app', () {
    final contactForm = File(
      'lib/features/contact/data/repositories/email_js_contact_repository.dart',
    ).readAsStringSync();
    expect(contactForm, isNot(contains('rivateKey')));
    for (final workflow in Directory('.github/workflows').listSync()) {
      expect(
        File(workflow.path).readAsStringSync(),
        isNot(contains('EMAILJS_PRIVATE_KEY')),
      );
    }
  });
}
