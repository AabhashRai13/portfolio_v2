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

  testWidgets('it is 140 px wide, or 100 px on a narrow screen', (
    tester,
  ) async {
    for (final (width, extent) in [(800, 140), (599, 100)]) {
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
}
