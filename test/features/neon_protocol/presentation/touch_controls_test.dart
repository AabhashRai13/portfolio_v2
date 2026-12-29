import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/hunter_profile.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/level_definition.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/hunter.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/controllers/neon_protocol_controller.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/views/neon_protocol_game_view.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/widgets/touch_controls.dart';
import 'package:vector_math/vector_math.dart' show Vector2;

import '../../../helpers/site_test_harness.dart';
import '../helpers/fake_pointer_lock.dart';
import '../helpers/game_font.dart';
import '../helpers/loaded_game.dart';
import '../helpers/test_levels.dart';
import '../helpers/test_session.dart';

const _alwaysShown = ['Move', 'Creep', 'Run', 'Pause'];
const _phone = Size(327, 660);

final LevelDefinition _doorAhead = levelOf(['######', '#PD.X#', '######']);

void main() {
  setUpAll(loadGameFont);

  late NeonProtocolController controller;
  late FakePointerLock lock;

  Future<void> show(
    WidgetTester tester, {
    LevelDefinition? level,
    Size size = _phone,
  }) async {
    setViewSize(tester, size);
    controller = sessionOf([level ?? levelOf(openField)]);
    addTearDown(controller.dispose);
    lock = FakePointerLock();
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: NeonProtocolGameView(controller: controller, pointerLock: lock),
      ),
    );
    controller.startNewGame();
    await letGameLoad(tester);
  }

  Finder control(String label) => find.bySemanticsLabel(label);

  Future<TestGesture> touch(WidgetTester tester, String label) =>
      tester.startGesture(tester.getCenter(control(label)));

  testWidgets('moving and creeping with two fingers', (tester) async {
    await show(tester);
    final left = await touch(tester, 'Move');
    await left.moveBy(const Offset(0, -28));
    expect(controller.intent.forward, closeTo(0.5, 0.01));
    final right = await touch(tester, 'Creep');
    expect(controller.intent.creep, isTrue);
    await left.moveBy(const Offset(0, -200));
    expect(controller.intent.forward, 1);
    expect(controller.intent.creep, isTrue);

    await left.up();
    expect(controller.intent.forward, 0);
    expect(controller.intent.creep, isTrue);
    await right.up();
    expect(controller.intent.creep, isFalse);
  });

  testWidgets('a third finger looks around meanwhile', (tester) async {
    await show(tester);
    final left = await touch(tester, 'Move');
    final right = await touch(tester, 'Run');
    final look = await tester.startGesture(const Offset(160, 200));
    await look.moveBy(const Offset(40, 0));
    expect(controller.intent.turn, closeTo(0.1, 1e-9));
    expect(controller.intent.run, isTrue);
    expect(lock.requests, 0);
    for (final finger in [left, right, look]) {
      await finger.up();
    }
  });

  testWidgets('a thumb that slides off a button lets it go', (tester) async {
    await show(tester);
    final thumb = await touch(tester, 'Run');
    await thumb.moveBy(const Offset(4, 4));
    expect(controller.intent.run, isTrue);
    await thumb.moveBy(const Offset(-80, 0));
    expect(controller.intent.run, isFalse);
    await thumb.up();
  });

  testWidgets('a cancelled touch lets go', (tester) async {
    await show(tester);
    final run = await touch(tester, 'Run');
    final stick = await touch(tester, 'Move');
    await stick.moveBy(const Offset(20, 0));
    final look = await tester.startGesture(const Offset(160, 200));
    await run.cancel();
    await stick.cancel();
    await look.cancel();
    expect(controller.intent.run, isFalse);
    expect(controller.intent.strafe, 0);

    final again = await tester.startGesture(const Offset(160, 200));
    await again.moveBy(const Offset(40, 0));
    expect(controller.intent.turn, closeTo(0.1, 1e-9));
    await again.up();
  });

  testWidgets('Throw shows only while there is a ball', (tester) async {
    await show(tester);
    expect(control('Throw'), findsNothing);
    controller.world!.player.balls = 1;
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump();
    final thumb = await touch(tester, 'Throw');
    await tester.pump(const Duration(milliseconds: 16));
    expect(controller.world!.aimedThrow, isNotNull);
    expect(controller.world!.balls, isEmpty);
    await thumb.up();
    await tester.pump(const Duration(milliseconds: 16));
    expect(controller.world!.balls, hasLength(1));
    await tester.pump();
    expect(control('Throw'), findsNothing);
  });

  group('the thumb that holds Throw', () {
    Future<TestGesture> takeAim(WidgetTester tester) async {
      await show(tester);
      controller.world!.player.balls = 1;
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pump();
      final thumb = await touch(tester, 'Throw');
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pump();
      return thumb;
    }

    testWidgets('turns the view, and throws where it is lifted', (
      tester,
    ) async {
      final thumb = await takeAim(tester);
      final before = controller.world!.player.angle;
      await thumb.moveBy(const Offset(-120, 0));
      await tester.pump(const Duration(milliseconds: 16));
      expect(controller.world!.player.angle, closeTo(before - 0.3, 1e-9));
      expect(controller.world!.aimedThrow, isNotNull);
      await thumb.up();
      await tester.pump(const Duration(milliseconds: 16));
      expect(controller.world!.balls, hasLength(1));
    });

    testWidgets('throws nothing once the other has put the ball away', (
      tester,
    ) async {
      expect(control('Put it away'), findsNothing);
      final thumb = await takeAim(tester);
      final other = await touch(tester, 'Put it away');
      await other.up();
      await tester.pump(const Duration(milliseconds: 16));
      expect(controller.world!.aimedThrow, isNull);
      await thumb.up();
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pump();
      expect(controller.world!.balls, isEmpty);
      expect(controller.world!.player.balls, 1);
      expect(control('Put it away'), findsNothing);
    });

    testWidgets('throws nothing when the touch is cancelled', (tester) async {
      final thumb = await takeAim(tester);
      await thumb.cancel();
      await tester.pump(const Duration(milliseconds: 16));
      expect(controller.intent.aim, isFalse);
      expect(controller.world!.balls, isEmpty);
    });
  });

  testWidgets('Marbles and Duster show only while he has some', (tester) async {
    await show(tester);
    expect(control('Marbles'), findsNothing);
    expect(control('Duster'), findsNothing);
    controller.world!.player
      ..marbles = 1
      ..dusters = 1;
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump();
    final spill = await touch(tester, 'Marbles');
    final lob = await touch(tester, 'Duster');
    await tester.pump(const Duration(milliseconds: 16));
    expect(controller.world!.marbles, hasLength(1));
    expect(controller.world!.dusters, hasLength(1));
    await spill.up();
    await lob.up();
    await tester.pump();
    expect(control('Marbles'), findsNothing);
    expect(control('Duster'), findsNothing);
  });

  testWidgets('Shove shows only with somebody at arm’s length', (tester) async {
    await show(tester);
    expect(control('Shove'), findsNothing);
    final world = controller.world!;
    final rival = Hunter(
      profile: HunterProfile.moose,
      position: world.player.position + Vector2(0.8, 0),
      grid: world.grid,
    )..restSeconds = 60;
    world.hunters.add(rival);
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump();
    final push = await touch(tester, 'Shove');
    await tester.pump(const Duration(milliseconds: 16));
    expect(rival.isReeling, isTrue);
    await push.up();
    await tester.pump();
    expect(control('Shove'), findsNothing);
  });

  testWidgets('Shove takes no other button’s place', (tester) async {
    await show(tester);
    final world = controller.world!;
    world.player
      ..balls = 1
      ..marbles = 1
      ..dusters = 1;
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump();
    Map<String, Rect> places() => {
      for (final label in ['Throw', 'Marbles', 'Duster'])
        label: tester.getRect(control(label)),
    };
    final placesWithoutShove = places();
    world.hunters.add(
      Hunter(
        profile: HunterProfile.moose,
        position: world.player.position + Vector2(0.8, 0),
        grid: world.grid,
      )..restSeconds = 60,
    );
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump();
    expect(control('Shove'), findsOneWidget);
    expect(places(), placesWithoutShove);
  });

  testWidgets('Crawl keeps him down until it is touched again', (tester) async {
    await show(tester);
    await (await touch(tester, 'Crawl')).up();
    expect(controller.intent.crawl, isTrue);
    await (await touch(tester, 'Crawl')).up();
    expect(controller.intent.crawl, isFalse);
  });

  testWidgets('Use shows only beside something to use', (tester) async {
    await show(tester);
    expect(control('Use'), findsNothing);

    await tester.pumpWidget(const SizedBox());
    await show(tester, level: _doorAhead);
    expect(control('Use'), findsOneWidget);
    final tap = await touch(tester, 'Use');
    await tester.pump(const Duration(milliseconds: 16));
    expect(controller.world!.grid.doors.single.isOpening, isTrue);
    await tap.up();
    await tester.pump();
    expect(control('Use'), findsNothing);
  });

  testWidgets('Pause takes the controls away until play goes on', (
    tester,
  ) async {
    await show(tester);
    final tap = await touch(tester, 'Pause');
    await tester.pump();
    expect(controller.screen, GameScreen.paused);
    expect(find.byType(TouchControls), findsNothing);
    await tap.moveBy(const Offset(90, 0));
    await tap.up();
    expect(tester.takeException(), isNull);

    controller.resume();
    await tester.pump();
    expect(find.byType(TouchControls), findsOneWidget);
  });

  testWidgets(
    'on a desktop they appear with the first touch',
    (tester) async {
      await show(tester);
      final mouse = await tester.startGesture(
        const Offset(160, 200),
        kind: PointerDeviceKind.mouse,
      );
      await mouse.up();
      await tester.pump();
      expect(find.byType(TouchControls), findsNothing);
      final finger = await tester.startGesture(const Offset(160, 200));
      await finger.up();
      await tester.pump();
      expect(find.byType(TouchControls), findsOneWidget);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.macOS),
  );

  for (final size in const [
    Size(272, 400),
    _phone,
    Size(720, 900),
    Size(764, 260),
  ]) {
    testWidgets('controls are roomy and apart at $size', (tester) async {
      await show(tester, level: _doorAhead, size: size);
      controller.world!.player
        ..balls = 1
        ..marbles = 1
        ..dusters = 1;
      controller.intent.aim = true;
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pump();
      expect(tester.takeException(), isNull);
      final areas = {
        for (final label in [
          ..._alwaysShown,
          'Throw',
          'Put it away',
          'Marbles',
          'Duster',
          'Use',
        ])
          label: tester.getRect(control(label)),
      };
      final screen = (Offset.zero & size).deflate(12);
      for (final MapEntry(key: label, value: area) in areas.entries) {
        expect(area.shortestSide, greaterThanOrEqualTo(48), reason: label);
        expect(screen.expandToInclude(area), screen, reason: label);
        for (final MapEntry(key: other, value: otherArea) in areas.entries) {
          if (other == label) continue;
          expect(area.overlaps(otherArea), isFalse, reason: '$label, $other');
        }
      }
    });
  }

  testWidgets('controls stay clear of a notch', (tester) async {
    await show(tester);
    final before = tester.getRect(control('Move'));
    tester.view.padding = const FakeViewPadding(left: 50, bottom: 34);
    await tester.pump();
    final after = tester.getRect(control('Move'));
    expect(after.left, 50);
    expect(after.bottom, _phone.height - 34);
    expect(after, isNot(before));
  });
}
