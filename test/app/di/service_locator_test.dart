import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/app/di/service_locator.dart';
import 'package:my_portfolio/core/services/site_analytics_service.dart';

void main() {
  setUp(getIt.reset);
  tearDown(getIt.reset);

  test('what uses Firebase can be built before Firebase is up', () {
    setupDependencies();

    expect(getIt.get<SiteAnalyticsService>, returnsNormally);
  });
}
