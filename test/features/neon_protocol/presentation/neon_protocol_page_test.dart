import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:my_portfolio/app/di/service_locator.dart';
import 'package:my_portfolio/app/navigation/site_top_bar.dart';
import 'package:my_portfolio/app/router/app_router.dart';
import 'package:my_portfolio/core/resources/styles/theme.dart';
import 'package:my_portfolio/core/services/app_launch_service.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/controllers/neon_protocol_controller.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/game_title.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/views/neon_protocol_game_view.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/views/neon_protocol_page.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/widgets/game_corner_button.dart';

import '../../../helpers/site_test_harness.dart';
import '../helpers/fake_game.dart';
import '../helpers/fake_pointer_lock.dart';
import '../helpers/fake_sound_player.dart';
import '../helpers/loaded_game.dart';
import '../helpers/test_levels.dart';
import '../helpers/test_session.dart';

const _desktop = Size(1440, 900);
const _phone = Size(375, 812);

void main() {
  late int starts;

  setUp(() async {
    await registerSiteFakes();
    starts = 0;
  });

  Widget page() => NeonProtocolPage(
    gameBuilder: (_, _) => FakeGame(onStart: () => starts++),
  );

  final game = find.byType(FakeGame);
  final expand = find.byTooltip('Expand');
  final collapse = find.byTooltip('Collapse');
  final back = find.text('Back to work');

  Future<void> show(WidgetTester tester, Size size) async {
    setViewSize(tester, size);
    await pumpRouted(tester, page());
  }

  Future<void> press(WidgetTester tester, Finder button) async {
    await tester.tap(button, kind: PointerDeviceKind.mouse);
    await tester.pumpAndSettle();
  }

  testWidgets('expanding and collapsing keep the same game', (tester) async {
    await show(tester, _desktop);
    final state = tester.state(game);
    final embedded = tester.getSize(game);
    expect(find.byType(SiteTopBar), findsOneWidget);
    expect(embedded.width, tester.getSize(find.byType(SiteTopBar)).width);
    expect(embedded.width, lessThanOrEqualTo(1080));
    expect(embedded.aspectRatio, lessThanOrEqualTo(16 / 9));

    await press(tester, expand);
    expect(tester.getSize(game), _desktop);
    expect(find.byType(SiteTopBar), findsNothing);
    expect(back, findsNothing);

    await press(tester, collapse);
    expect(tester.getSize(game), embedded);
    expect(tester.state(game), same(state));
    expect(starts, 1);
  });

  testWidgets('a low window keeps the game no wider than 16:9', (tester) async {
    await show(tester, const Size(1440, 600));
    expect(tester.getSize(game).aspectRatio, moreOrLessEquals(16 / 9));
  });

  testWidgets('the title is a heading and the way back a link', (tester) async {
    await show(tester, _desktop);
    expect(
      tester.getSemantics(find.text(gameTitle.toUpperCase())),
      isSemantics(isHeader: true),
    );
    expect(
      tester.getSemantics(back),
      isSemantics(isLink: true, hasTapAction: true),
    );
  });

  for (final window in const [_phone, Size(844, 390)]) {
    testWidgets('a $window phone starts expanded and can collapse', (
      tester,
    ) async {
      await show(tester, window);
      expect(tester.getSize(game), window);
      expect(back, findsNothing);

      await press(tester, collapse);
      expect(back, findsOneWidget);
      expect(starts, 1);
    });
  }

  testWidgets('the expanded game keeps out of the notch', (tester) async {
    tester.view.padding = const FakeViewPadding(top: 47, bottom: 34);
    await show(tester, _phone);
    expect(tester.getRect(game), const Rect.fromLTRB(0, 47, 375, 812 - 34));
    expect(tester.getRect(collapse).top, 47 + GameCornerButton.margin);
  });

  for (final size in const [_phone, Size(768, 1024), _desktop]) {
    testWidgets('fits $size in both modes', (tester) async {
      await show(tester, size);
      for (var mode = 0; mode < 2; mode++) {
        final toggle = find.byType(GameCornerButton);
        expect(
          tester.getRect(toggle),
          tester.getTopLeft(game) +
                  const Offset(
                    GameCornerButton.margin,
                    GameCornerButton.margin,
                  ) &
              const Size.square(GameCornerButton.size),
        );
        await press(tester, toggle);
        expect(tester.takeException(), isNull);
      }
    });
  }

  group('the way back', () {
    testWidgets('leads to the work page when nothing is behind', (
      tester,
    ) async {
      await show(tester, _desktop);
      await press(tester, back);
      _expectOpenedWork();
    });

    testWidgets('leads to the work page from a deep link', (tester) async {
      setViewSize(tester, _desktop);
      final router = AppRouter.createRouter(
        initialLocation: '/game/bunk',
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(theme: kLightTheme, routerConfig: router),
      );
      await tester.pump(const Duration(milliseconds: 600));
      await tester.tap(back);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      _expectOpenedWork();
    });

    testWidgets('leads to the page that opened the game', (tester) async {
      setViewSize(tester, _desktop);
      final router = GoRouter(
        routes: [
          GoRoute(path: '/', builder: (_, _) => const Text('the opener')),
          GoRoute(path: '/game', builder: (_, _) => page()),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(theme: kLightTheme, routerConfig: router),
      );
      router.push<void>('/game').ignore();
      await tester.pumpAndSettle();
      await press(tester, back);
      expect(find.text('the opener'), findsOneWidget);
    });
  });

  testWidgets('a game opened over another takes its place', (tester) async {
    setViewSize(tester, _desktop);
    final router = GoRouter(
      routes: [GoRoute(path: '/', builder: (_, _) => page())],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(theme: kLightTheme, routerConfig: router),
    );
    await tester.pumpAndSettle();
    final first = tester.state(game);

    router.push<void>('/').ignore();
    await tester.pumpAndSettle();
    expect(first.mounted, isFalse);
    expect(find.byType(FakeGame, skipOffstage: false), findsOneWidget);
    expect(starts, 2);

    router.pop();
    await tester.pumpAndSettle();
    expect(game, findsOneWidget);
    expect(starts, 3);
  });

  group('while a level is played', () {
    late NeonProtocolController controller;

    Future<void> showPlaying(WidgetTester tester) async {
      setViewSize(tester, _desktop);
      controller = sessionOf([levelOf(openField)]);
      addTearDown(controller.dispose);
      await pumpRouted(
        tester,
        NeonProtocolPage(
          gameBuilder: (_, isPlaying) => NeonProtocolGameView(
            controller: controller,
            pointerLock: FakePointerLock(),
            soundPlayer: FakeSoundPlayer(),
            isPlaying: isPlaying,
          ),
        ),
        settle: false,
      );
      await letGameLoad(tester);
      await tester.tap(find.text('Play'), kind: PointerDeviceKind.mouse);
      await tester.pump();
    }

    Future<void> clickBack(WidgetTester tester) async {
      await tester.tapAt(
        tester.getCenter(back),
        kind: PointerDeviceKind.mouse,
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
    }

    testWidgets('a stray click on the header does not end it', (tester) async {
      await showPlaying(tester);
      controller
        ..pause()
        ..resume();
      await tester.pump();
      await clickBack(tester);
      expect(find.byType(NeonProtocolPage), findsOneWidget);
      expect(controller.screen, GameScreen.playing);
    });

    testWidgets('pausing makes the header work again', (tester) async {
      await showPlaying(tester);
      controller.pause();
      await tester.pump();
      await clickBack(tester);
      _expectOpenedWork();
    });
  });

  testWidgets('expanding during play keeps the run and the mouse', (
    tester,
  ) async {
    setViewSize(tester, _desktop);
    final controller = sessionOf([levelOf(openField)]);
    addTearDown(controller.dispose);
    final lock = FakePointerLock(grants: true);
    await pumpRouted(
      tester,
      NeonProtocolPage(
        gameBuilder: (_, _) => NeonProtocolGameView(
          controller: controller,
          pointerLock: lock,
          soundPlayer: FakeSoundPlayer(),
        ),
      ),
      settle: false,
    );
    await letGameLoad(tester);
    await tester.tap(find.text('Play'), kind: PointerDeviceKind.mouse);
    await tester.pump();
    final world = controller.world;

    for (final toggle in [expand, collapse]) {
      await tester.tap(toggle, kind: PointerDeviceKind.mouse);
      await tester.pump();
      await tester.pump();
      expect(controller.screen, GameScreen.playing);
      expect(controller.intent.throwBall, isFalse);
      expect(controller.world, same(world));
      expect(lock.isLocked, isTrue);
      expect(lock.requests, 1);
    }
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));
}

void _expectOpenedWork() {
  final launch = getIt<AppLaunchService>() as FakeLaunchService;
  expect(launch.opened, ['/work']);
}
