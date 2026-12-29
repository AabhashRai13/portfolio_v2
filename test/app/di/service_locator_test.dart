import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/app/di/service_locator.dart';
import 'package:my_portfolio/features/newsletter/presentation/controllers/newsletter_controller.dart';

void main() {
  setUp(getIt.reset);
  tearDown(getIt.reset);

  test('Firebase-backed controllers build before Firebase is up', () {
    setupDependencies();

    expect(getIt.get<NewsletterController>, returnsNormally);
  });
}
