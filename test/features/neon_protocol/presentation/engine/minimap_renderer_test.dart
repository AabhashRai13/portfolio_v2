import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_event.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_world.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player_intent.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/game_palette.dart';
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
    bool isStill = true,
  }) => drawn(
    tester,
    size,
    (canvas) => minimap.render(
      canvas,
      size,
      world ?? GameWorld(levelOf(hall)),
      isStill: isStill,
    ),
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

  testWidgets('it is as wide as the screen has room for', (tester) async {
    for (final (width, height, extent) in [
      (800, 600, 156),
      (800, 300, 112),
      (599, 600, 96),
    ]) {
      final pixels = await view(
        tester,
        MinimapRenderer(),
        size: Size(width.toDouble(), height.toDouble()),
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
      // Out of earshot, but still on the map.
      const cellsAway = 7.3;
      final world = GameWorld(
        levelOf(['#' * 11, '#3${'.' * 7}P#', '#' * 11]),
      )..player.angle = playerAngle;
      world.hunters.single.position =
          world.player.position - Vector2(cellsAway, 0);
      final pixels = await view(tester, MinimapRenderer(), world: world);
      const extent = 112;
      const cell = extent / 16;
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

  group('the way the player looks', () {
    /// The ball of light in it is the keys, four cells east of him.
    GameWorld withKeys({required double looking}) => GameWorld(
      levelOf(const [
        '###########',
        '#.........#',
        '#.........#',
        '#.........#',
        '#P...k....#',
        '#.........#',
        '#.........#',
        '#.........#',
        '###########',
      ]),
    )..player.angle = looking;

    Future<bool> showsKeysAt(
      WidgetTester tester,
      GameWorld world, {
      required double right,
      required double down,
      bool isStill = false,
    }) async {
      final pixels = await view(
        tester,
        MinimapRenderer(),
        world: world,
        isStill: isStill,
      );
      const cell = 112 / 16;
      final x = (800 - 12 - 56 + right * cell).round();
      final y = (12 + 56 + down * cell).round();
      return pixels.redAt(x, y) > 180 && pixels.blueAt(x, y) < 120;
    }

    testWidgets('is up on the map, which turns with him', (tester) async {
      final ahead = withKeys(looking: 0);
      expect(await showsKeysAt(tester, ahead, right: 0, down: -4), isTrue);
      final onHisLeft = withKeys(looking: math.pi / 2);
      expect(await showsKeysAt(tester, onHisLeft, right: -4, down: 0), isTrue);
    });

    testWidgets('leaves a still map with north at its top', (tester) async {
      final world = withKeys(looking: math.pi / 2);
      expect(
        await showsKeysAt(tester, world, right: 4, down: 0, isStill: true),
        isTrue,
      );
    });
  });

  testWidgets('what he is after is marked on the rim while the map does not '
      'reach it', (tester) async {
    final world = GameWorld(
      levelOf(['#' * 24, '#P${'.' * 20}k#', '#' * 24]),
    );
    final pixels = await view(tester, MinimapRenderer(), world: world);
    const rim = 800 - 12 - 9;
    const middle = 12 + 56;
    expect(pixels.redAt(rim, middle), greaterThan(180));
    expect(pixels.blueAt(rim, middle), lessThan(120));
    expect(pixels.redAt(800 - 12 - 112 + 9, middle), lessThan(120));
  });

  testWidgets('a teacher and a boy have marks of different colours', (
    tester,
  ) async {
    Future<int> markOf(String hunter) async {
      final world = GameWorld(
        levelOf(['#' * 14, '#P...$hunter.......#', '#' * 14]),
      )..player.angle = 0;
      final pixels = await view(tester, MinimapRenderer(), world: world);
      const cell = 112 / 16;
      return pixels.at((800 - 12 - 56 + 4 * cell).round(), 12 + 56);
    }

    int rgba(Color color) =>
        (color.toARGB32() << 8 | color.toARGB32() >>> 24) & 0xFFFFFFFF;
    expect(await markOf('2'), rgba(GamePalette.staff));
    expect(await markOf('3'), rgba(GamePalette.alarm));
  });

  testWidgets('somebody who is lost track of leaves a mark that fades', (
    tester,
  ) async {
    final world = GameWorld(
      levelOf(['#' * 14, '#P......3....#', '#' * 14]),
    )..player.angle = 0;
    final minimap = MinimapRenderer();
    await view(tester, minimap, world: world);
    world.hunters.single.position = Vector2(30.5, 1.5);
    final remembered = await view(tester, minimap, world: world);
    world.elapsed += 7;
    final forgotten = await view(tester, minimap, world: world);
    expect(remembered.bytes, isNot(forgotten.bytes));
  });

  group('with Moose behind a wall three cells off', () {
    const extent = 112;
    const cell = extent / 16;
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
