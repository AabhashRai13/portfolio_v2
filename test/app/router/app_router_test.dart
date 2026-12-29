import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:my_portfolio/app/router/app_router.dart';
import 'package:my_portfolio/core/resources/styles/theme.dart';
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
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    return router;
  }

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

  testWidgets('pages open without a transition', (tester) async {
    await pumpAt(tester, '/game/bunk');
    final route = ModalRoute.of(
      tester.element(find.byType(NeonProtocolPage)),
    )!;
    expect(route.settings, isA<NoTransitionPage<void>>());
    expect(route.transitionDuration, Duration.zero);
  });
}
