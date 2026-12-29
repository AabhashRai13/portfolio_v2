import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:my_portfolio/app/di/service_locator.dart';
import 'package:my_portfolio/app/navigation/site_navigation.dart';
import 'package:my_portfolio/app/navigation/site_page.dart';
import 'package:my_portfolio/app/router/app_router.dart';
import 'package:my_portfolio/core/resources/styles/theme.dart';
import 'package:my_portfolio/core/services/app_launch_service.dart';
import 'package:my_portfolio/features/landing/presentation/controllers/landing_grid_view_model.dart';
import 'package:my_portfolio/features/landing/presentation/widgets/landing_widget_grid.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/views/neon_protocol_page.dart';

import '../../helpers/site_test_harness.dart';

void main() {
  setUp(registerSiteFakes);

  Future<GoRouter> pumpAt(WidgetTester tester, String location) async {
    setViewSize(tester, const Size(1440, 900));
    final router = AppRouter.createRouter(initialLocation: location);
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(theme: kLightTheme, routerConfig: router),
    );
    // The landing previews intentionally loop, so route tests use a fixed
    // pump instead of waiting for the animation tree to become idle.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    return router;
  }

  testWidgets('/ shows the landing', (tester) async {
    await pumpAt(tester, '/');
    expect(find.bySemanticsLabel('AABHASH RAI'), findsOneWidget);
    expect(find.byKey(SitePage.titleKey), findsNothing);
  });

  testWidgets('/game/bunk shows the game page', (tester) async {
    await pumpAt(tester, '/game/bunk');
    expect(find.byType(NeonProtocolPage), findsOneWidget);
  });

  testWidgets('/game leads to the one game there is', (tester) async {
    final router = await pumpAt(tester, '/game');
    expect(find.byType(NeonProtocolPage), findsOneWidget);
    expect(router.routeInformationProvider.value.uri.path, '/game/bunk');
  });

  testWidgets('the game is no longer under /work', (tester) async {
    await pumpAt(tester, '/work/neon-protocol');
    expect(find.byType(NeonProtocolPage), findsNothing);
  });

  testWidgets('a tile leaves the app for its HTML page', (tester) async {
    await pumpAt(tester, '/');
    await tester.pump(const Duration(seconds: 2));

    await tester.tap(find.byKey(LandingWidgetGrid.keyFor(SiteSection.work)));
    await tester.pump(LandingGridViewModel.openDelay);
    final launch = getIt<AppLaunchService>() as FakeLaunchService;
    expect(launch.opened, ['/work']);
  });

  testWidgets('pages open without a transition', (tester) async {
    await pumpAt(tester, '/game/bunk');
    final route = ModalRoute.of(
      tester.element(find.byType(NeonProtocolPage)),
    )!;
    expect(route.settings, isA<NoTransitionPage<void>>());
    expect(route.transitionDuration, Duration.zero);
  });
}
