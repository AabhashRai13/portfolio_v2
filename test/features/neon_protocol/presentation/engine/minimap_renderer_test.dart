import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_event.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_world.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player_intent.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/minimap_renderer.dart';
import 'package:vector_math/vector_math.dart';

import '../../helpers/rendered_pixels.dart';
import '../../helpers/test_levels.dart';

void main() {
  final hall = [
    '#' * 30,
    '#P${'.' * 27}#',
    for (var i = 0; i < 3; i++) '#${'.' * 28}#',
    '#' * 30,
  ];

  Future<RenderedPixels> view(
    WidgetTester tester,
    MinimapRenderer minimap, {
    Size size = const Size(800, 300),
    GameWorld? world,
  }) => drawn(
    tester,
    size,
    (canvas) => minimap.render(canvas, size, world ?? GameWorld(levelOf(hall))),
  );

  testWidgets('only cells the player has been near are explored', (
    tester,
  ) async {
    final minimap = MinimapRenderer();
    final world = GameWorld(levelOf(hall));
    await view(tester, minimap, world: world);
    expect(minimap.isExplored(7, 1), isTrue);
    expect(minimap.isExplored(8, 1), isFalse);

    world.player.position = Vector2(20.5, 1.5);
    await view(tester, minimap, world: world);
    expect(minimap.isExplored(20, 1), isTrue);
    expect(minimap.isExplored(7, 1), isTrue, reason: 'it is remembered');
    expect(minimap.isExplored(11, 1), isFalse);
  });

  testWidgets('it is 112 px wide, or 88 px on a narrow screen', (
    tester,
  ) async {
    for (final (width, extent) in [(800, 112), (599, 88)]) {
      final pixels = await view(
        tester,
        MinimapRenderer(),
        size: Size(width.toDouble(), 300),
      );
      final right = width - 12;
      expect(pixels.alphaAt(right - 3, 20), greaterThan(0));
      expect(pixels.alphaAt(right - extent + 3, 20), greaterThan(0));
      expect(pixels.alphaAt(right - extent - 3, 20), 0);
      expect(pixels.alphaAt(right - 3, 12 + extent + 3), 0);
    }
  });

  testWidgets('a hidden map still remembers where the player went', (
    tester,
  ) async {
    final minimap = MinimapRenderer()..visible = false;
    final pixels = await view(tester, minimap);
    expect(pixels.bytes, everyElement(0));
    expect(minimap.isExplored(3, 1), isTrue);
  });

  testWidgets('hunters show up only once the player is aware of them', (
    tester,
  ) async {
    Future<int> redAtMan({required double playerAngle}) async {
      const cellsAway = 8;
      final world = GameWorld(
        levelOf(['#' * 11, '#1${'.' * (cellsAway - 1)}P#', '#' * 11]),
      )..player.angle = playerAngle;
      final pixels = await view(tester, MinimapRenderer(), world: world);
      const extent = 112;
      const cell = extent / 18;
      const middleX = 800 - 12 - extent / 2;
      const middleY = 12 + extent / 2;
      return pixels.redAt(
        (middleX - cellsAway * cell).round(),
        middleY.round(),
      );
    }

    final unseen = await redAtMan(playerAngle: 0);
    expect(await redAtMan(playerAngle: math.pi), greaterThan(unseen + 80));
  });

  group('with Moose behind a wall three cells off', () {
    const extent = 112;
    const cell = extent / 18;
    const middleX = 800 - 12 - extent / 2;
    const middleY = 12 + extent / 2;

    GameWorld besideMoose() => GameWorld(
      levelOf(const ['########', '#...P#3#', '########']),
    )..player.angle = math.pi;

    void walk(GameWorld world, {required bool running}) {
      final intent = PlayerIntent()
        ..forward = 1
        ..run = running;
      for (var i = 0; i < 12; i++) {
        world.step(1 / 60, intent);
      }
    }

    testWidgets('his feet draw a ring as wide as they carry, red once '
        'somebody is inside it', (tester) async {
      Future<(int, int)> ringOf(GameWorld world) async {
        final pixels = await view(tester, MinimapRenderer(), world: world);
        final y = (middleY - world.footstepReach * cell).round();
        return (
          pixels.redAt(middleX.round(), y),
          pixels.blueAt(middleX.round(), y),
        );
      }

      final walking = besideMoose();
      walk(walking, running: false);
      final (paleRed, paleBlue) = await ringOf(walking);
      expect(paleBlue, greaterThan(100));
      expect(paleRed - paleBlue, lessThan(40));

      final running = besideMoose();
      walk(running, running: true);
      final (red, blue) = await ringOf(running);
      expect(red - blue, greaterThan(60));
    });

    testWidgets('what he sees is shaded as far as the wall, and no further', (
      tester,
    ) async {
      final world = GameWorld(
        levelOf(const ['###########', '#P..3...#.#', '###########']),
      );
      world.hunters.single.facing = 0;
      final shaded = await view(tester, MinimapRenderer(), world: world);
      world.hunters.single.facing = math.pi / 2;
      final turned = await view(tester, MinimapRenderer(), world: world);
      int lightAt(RenderedPixels pixels, double cells) => pixels.redAt(
        (middleX + cells * cell).round(),
        middleY.round(),
      );

      expect(lightAt(shaded, 5.5), greaterThan(lightAt(turned, 5.5) + 15));
      expect(lightAt(shaded, 8.5), lightAt(turned, 8.5));
    });

    testWidgets('a noise that is not feet spreads once from where it was '
        'made', (tester) async {
      final world = besideMoose();
      final minimap = MinimapRenderer();
      final quiet = await view(tester, minimap, world: world);
      minimap.hear(
        GameEvent(
          GameEventType.noiseMade,
          world.player.position.clone(),
          weight: 4,
        ),
        at: world.elapsed,
      );
      world.elapsed += 0.35;
      final spreading = await view(tester, minimap, world: world);
      expect(spreading.bytes, isNot(quiet.bytes));
      world.elapsed += 1;
      expect((await view(tester, minimap, world: world)).bytes, quiet.bytes);
    });
  });
}
