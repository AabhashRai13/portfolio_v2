import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:my_portfolio/app/di/service_locator.dart';
import 'package:my_portfolio/app/navigation/site_navigation.dart';
import 'package:my_portfolio/app/navigation/site_page.dart';
import 'package:my_portfolio/app/router/app_router.dart';
import 'package:my_portfolio/core/resources/styles/theme.dart';
import 'package:my_portfolio/features/landing/presentation/controllers/landing_grid_view_model.dart';
import 'package:my_portfolio/features/landing/presentation/widgets/landing_widget_grid.dart';
import 'package:my_portfolio/features/marriage/data/guest_store.dart';
import 'package:my_portfolio/features/marriage/domain/repositories/marriage_table_repository.dart';
import 'package:my_portfolio/features/marriage/presentation/controllers/marriage_table_controller.dart';
import 'package:my_portfolio/features/marriage/presentation/views/games_page.dart';
import 'package:my_portfolio/features/marriage/presentation/views/marriage_lobby_page.dart';
import 'package:my_portfolio/features/marriage/presentation/views/marriage_table_page.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/views/neon_protocol_page.dart';
import 'package:my_portfolio/features/projects/presentation/views/all_projects_page.dart';
import 'package:my_portfolio/features/projects/presentation/views/work_page.dart';
import 'package:my_portfolio/features/projects/presentation/widgets/project_carousel.dart';

import '../../features/marriage/marriage_fakes.dart';
import '../../helpers/site_test_harness.dart';

FakeMarriageTable registerMarriageFakes() {
  final table = FakeMarriageTable();
  final guest = memoryGuest(name: 'Asha');
  getIt
    ..registerSingleton<MarriageTableRepository>(table)
    ..registerSingleton<GuestStore>(guest)
    ..registerFactoryParam<MarriageTableController, String, void>(
      (tableId, _) => MarriageTableController(
        repository: table,
        guest: guest,
        tableId: tableId,
      ),
    );
  return table;
}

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

  String? pageTitle(WidgetTester tester) =>
      tester.widget<Text>(find.byKey(SitePage.titleKey)).data;

  testWidgets('/ shows the landing', (tester) async {
    await pumpAt(tester, '/');
    expect(find.bySemanticsLabel('AABHASH RAI'), findsOneWidget);
    expect(find.byKey(SitePage.titleKey), findsNothing);
  });

  testWidgets('/work shows the work page', (tester) async {
    await pumpAt(tester, '/work');
    expect(find.byType(WorkPage), findsOneWidget);
  });

  testWidgets('/work/all shows every project', (tester) async {
    await pumpAt(tester, '/work/all');
    expect(find.byType(AllProjectsPage), findsOneWidget);

    // The Work page sits unbuilt beneath it; its carousel must not try to
    // rotate a PageView that does not exist yet.
    await tester.pump(ProjectCarousel.autoplayInterval * 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('/game/bunk shows the game page', (tester) async {
    await pumpAt(tester, '/game/bunk');
    expect(find.byType(NeonProtocolPage), findsOneWidget);
  });

  testWidgets('/game shows the shelf of games', (tester) async {
    await pumpAt(tester, '/game');
    expect(find.byType(GamesPage), findsOneWidget);
    expect(find.text('MARRIAGE'), findsOneWidget);
  });

  testWidgets('/game/marriage is where a table is opened', (tester) async {
    registerMarriageFakes();
    await pumpAt(tester, '/game/marriage');
    expect(find.byType(MarriageLobbyPage), findsOneWidget);
    expect(find.text('Open a table'), findsOneWidget);
  });

  testWidgets('/game/marriage/<id> is a table', (tester) async {
    final table = registerMarriageFakes();
    await pumpAt(tester, '/game/marriage/table1');
    table.views.add(tableView(status: 'lobby'));
    await tester.pump();
    await tester.pump();

    expect(find.byType(MarriageTablePage), findsOneWidget);
    expect(find.text('Deal the cards'), findsOneWidget);
  });

  testWidgets('the game is no longer under /work', (tester) async {
    await pumpAt(tester, '/work/neon-protocol');
    expect(find.byType(NeonProtocolPage), findsNothing);
  });

  testWidgets('/about shows the about page', (tester) async {
    await pumpAt(tester, '/about');
    expect(pageTitle(tester), 'ABOUT');
  });

  testWidgets('/contact opens the panel over the landing', (tester) async {
    await pumpAt(tester, '/contact');
    expect(find.text('Send message'), findsOneWidget);
    expect(
      find.bySemanticsLabel('I HELP FOUNDERS & TECH TEAMS BUILD MOBILE APPS'),
      findsOneWidget,
    );
  });

  testWidgets('widget navigation and back have no page transition', (
    tester,
  ) async {
    final router = await pumpAt(tester, '/');
    await tester.pump(const Duration(seconds: 2));

    final tile = find.byKey(LandingWidgetGrid.keyFor(SiteSection.work));
    await tester.tap(tile);
    // The tile's beat before its page, then the page is shown in one frame.
    await tester.pump(LandingGridViewModel.openDelay);
    await tester.pump();
    final route = ModalRoute.of(tester.element(find.byType(WorkPage)))!;
    expect(route.settings, isA<NoTransitionPage<void>>());
    expect(route.transitionDuration, Duration.zero);
    expect(route.reverseTransitionDuration, Duration.zero);
    expect(route.animation!.isCompleted, isTrue);

    router.pop();
    await tester.pump();
    expect(find.bySemanticsLabel('AABHASH RAI'), findsOneWidget);
    expect(find.byKey(SitePage.titleKey), findsNothing);
  });

  // The URL the browser shows, as the router reports it.
  String reportedPath(GoRouter router) =>
      router.routeInformationProvider.value.uri.path;

  testWidgets('a tile puts its page in the address bar; back restores it', (
    tester,
  ) async {
    final router = await pumpAt(tester, '/');
    await tester.pump(const Duration(seconds: 2));

    await tester.tap(find.byKey(LandingWidgetGrid.keyFor(SiteSection.work)));
    await tester.pump(LandingGridViewModel.openDelay);
    await tester.pump();
    expect(reportedPath(router), '/work');

    router.pop();
    await tester.pump();
    expect(reportedPath(router), '/');
  });

  testWidgets('"Explore all projects" puts /work/all in the address bar', (
    tester,
  ) async {
    final router = await pumpAt(tester, '/work');
    await tester.pump(const Duration(seconds: 2));

    final link = find.text('Explore all projects');
    await tester.ensureVisible(link);
    await tester.pump();
    await tester.tap(link);
    await tester.pump();
    expect(find.byType(AllProjectsPage), findsOneWidget);
    expect(reportedPath(router), '/work/all');
  });

  testWidgets('top bar link opens without a transition', (tester) async {
    await pumpAt(tester, '/about');
    await tester.pump(const Duration(seconds: 2));

    final link = find.text('Work').last;
    await tester.ensureVisible(link);
    await tester.pump();
    await tester.tap(link);
    await tester.pump();
    final route = ModalRoute.of(tester.element(find.byType(WorkPage)))!;
    expect(route.transitionDuration, Duration.zero);
    expect(route.animation!.isCompleted, isTrue);
  });
}
