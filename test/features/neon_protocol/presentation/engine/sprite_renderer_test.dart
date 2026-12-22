import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/enemy_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/enemy.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_world.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/game_art.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/camera_view.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/sprite_renderer.dart';
import 'package:vector_math/vector_math.dart';

import '../../helpers/rendered_pixels.dart';
import '../../helpers/test_levels.dart';

const _size = Size(120, 80);
const _columns = 60;

double _noWalls(int column) => double.infinity;

void main() {
  group('visibleRuns', () {
    test('a sprite is cut where a wall is nearer', () {
      final depth = Float32List.fromList([5, 5, 2, 2, 5]);
      expect(
        visibleRuns(depth: depth, first: 0, last: 5, spriteDepth: 3),
        [(start: 0, end: 2), (start: 4, end: 5)],
      );
    });

    test('a sprite wholly behind a wall has no runs', () {
      final depth = Float32List.fromList([2, 2, 2]);
      expect(
        visibleRuns(depth: depth, first: 0, last: 3, spriteDepth: 3),
        isEmpty,
      );
    });

    test('only the columns the sprite covers count', () {
      final depth = Float32List.fromList([9, 9, 9, 9]);
      expect(
        visibleRuns(depth: depth, first: 1, last: 3, spriteDepth: 3),
        [(start: 1, end: 3)],
      );
    });
  });

  group('SpriteRenderer', () {
    /// [walls] is the distance to the wall in each column.
    Future<RenderedPixels> drawWorld(
      WidgetTester tester,
      GameArt art,
      GameWorld world, {
      double Function(int column) walls = _noWalls,
    }) {
      final camera = CameraView()
        ..update(size: _size, fovDegrees: 70, player: world.player);
      return drawn(
        tester,
        _size,
        (canvas) => SpriteRenderer(art).render(
          canvas,
          _size,
          world,
          camera,
          Float32List.fromList(List.generate(_columns, walls)),
          _columns,
          0,
        ),
      );
    }

    /// Draws a guardian [ahead] of the player.
    Future<RenderedPixels> drawGuardian(
      WidgetTester tester, {
      required double ahead,
      required double Function(int column) walls,
    }) async {
      final art = (await tester.runAsync(GameArt.paint))!;
      addTearDown(art.dispose);
      final world = GameWorld(levelOf(openField));
      world.player.angle = 0;
      world.enemies.add(
        Enemy(
          type: EnemyType.guardian,
          position: world.player.position + Vector2(ahead, 0),
        ),
      );
      return drawWorld(tester, art, world, walls: walls);
    }

    bool isPainted(RenderedPixels pixels, int x) =>
        pixels.alphaAt(x, _size.height ~/ 2) > 200;

    testWidgets('a robot in the open is drawn whole', (tester) async {
      final pixels = await drawGuardian(tester, ahead: 2, walls: (_) => 9);
      expect(isPainted(pixels, 50), isTrue);
      expect(isPainted(pixels, 70), isTrue);
    });

    testWidgets('a corner hides the part of a robot behind it', (
      tester,
    ) async {
      final pixels = await drawGuardian(
        tester,
        ahead: 2,
        walls: (column) => column < _columns / 2 ? 1 : 9,
      );
      expect(isPainted(pixels, 50), isFalse);
      expect(isPainted(pixels, 70), isTrue);
    });

    testWidgets('robots behind the player or past the fog are skipped', (
      tester,
    ) async {
      for (final ahead in [-2.0, 25.0]) {
        final pixels = await drawGuardian(
          tester,
          ahead: ahead,
          walls: _noWalls,
        );
        expect(pixels.bytes, everyElement(0));
      }
    });

    testWidgets('a robot destroyed at close range does not whiten the view', (
      tester,
    ) async {
      final art = (await tester.runAsync(GameArt.paint))!;
      addTearDown(art.dispose);
      for (final type in EnemyType.values) {
        final world = GameWorld(levelOf(openField));
        world.player.angle = 0;
        world.enemies.add(
          Enemy(type: type, position: world.player.position + Vector2(1, 0))
            ..enter(EnemyState.destroyed),
        );
        final pixels = await drawWorld(tester, art, world);
        final whitePixels = [
          for (var y = 0; y < _size.height; y++)
            for (var x = 0; x < _size.width; x++)
              if (pixels.redAt(x, y) > 210 &&
                  pixels.greenAt(x, y) > 210 &&
                  pixels.blueAt(x, y) > 210)
                (x, y),
        ];
        expect(
          whitePixels.length / (_size.width * _size.height),
          lessThan(0.03),
          reason: type.name,
        );
      }
    });
  });
}
