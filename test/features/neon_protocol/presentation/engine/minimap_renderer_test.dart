import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_world.dart';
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
}
