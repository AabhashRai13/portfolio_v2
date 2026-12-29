import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/tile_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/level_grid.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/ray_caster.dart';
import 'package:vector_math/vector_math.dart';

import '../helpers/test_levels.dart';

void main() {
  test('a ray reports distance, wall and texture position', () {
    final hit = RayHit();
    expect(castRay(LevelGrid.parse(room), 1.5, 3.25, 1, 0, hit), isTrue);
    expect(hit.distance, closeTo(2.5, 1e-6));
    expect(hit.tile, TileType.windowWall);
    expect(hit.textureU, closeTo(0.25, 1e-6));
    expect((hit.cellX, hit.cellY), (4, 3));
    expect(hit.crossedVertical, isTrue);
  });

  test('distance is perpendicular, so a flat wall has no fish-eye', () {
    final hit = RayHit();
    final grid = LevelGrid.parse(room);
    for (final k in [-0.3, 0.0, 0.3]) {
      castRay(grid, 1.5, 2.5, 1, k, hit);
      expect(hit.distance, closeTo(2.5, 1e-6));
    }
  });

  test('a ray gives up beyond the maximum distance', () {
    final grid = LevelGrid.parse(room);
    expect(
      castRay(grid, 1.5, 2.5, 1, 0, RayHit(), maxDistance: 2),
      isFalse,
    );
    expect(castRay(grid, 1.5, 2.5, 0, 0, RayHit()), isFalse);
  });

  test('a door blocks when closed and lets rays through when open', () {
    final grid = LevelGrid.parse(['#####', '#PD.#', '#####']);
    final hit = RayHit();
    castRay(grid, 1.5, 1.5, 1, 0, hit);
    expect(hit.tile, TileType.door);
    expect(hit.distance, closeTo(1.0, 1e-6)); // the panel sits mid-cell
    expect(hasLineOfSight(grid, Vector2(1.5, 1.5), Vector2(3.5, 1.5)), isFalse);
    grid.doorAt(2, 1)!
      ..open()
      ..update(1, occupied: false);
    castRay(grid, 1.5, 1.5, 1, 0, hit);
    expect(hit.tile, TileType.brickWall);
    expect(hasLineOfSight(grid, Vector2(1.5, 1.5), Vector2(3.5, 1.5)), isTrue);
  });

  test('a half open door slides its texture along with the panel', () {
    final grid = LevelGrid.parse(['#####', '#PD.#', '#####']);
    grid.doorAt(2, 1)!
      ..open()
      ..update(0.25, occupied: false);
    final hit = RayHit();
    castRay(grid, 1.5, 1.75, 1, 0, hit);
    expect(hit.tile, TileType.door);
    expect(hit.textureU, closeTo(0.25, 1e-6));
    castRay(grid, 1.5, 1.25, 1, 0, hit);
    expect(hit.tile, TileType.brickWall);
  });

  test('a ray cast towards -x, +y or -y reports the wall it meets', () {
    final grid = LevelGrid.parse(room);
    final casts = [
      (from: (3.5, 2.25), dir: (-1, 0), cell: (0, 2), vertical: true, u: 0.25),
      (from: (1.25, 1.5), dir: (0, 1), cell: (1, 4), vertical: false, u: 0.25),
      (from: (2.75, 3.5), dir: (0, -1), cell: (2, 0), vertical: false, u: 0.75),
    ];
    for (final cast in casts) {
      final hit = RayHit();
      final (x, y) = cast.from;
      final (dirX, dirY) = cast.dir;
      expect(
        castRay(grid, x, y, dirX.toDouble(), dirY.toDouble(), hit),
        isTrue,
      );
      expect(hit.distance, closeTo(2.5, 1e-6));
      expect((hit.cellX, hit.cellY), cast.cell);
      expect(hit.crossedVertical, cast.vertical);
      expect(hit.textureU, closeTo(cast.u, 1e-6));
    }
  });

  test('a door across a vertical corridor blocks and slides open', () {
    final grid = LevelGrid.parse(['###', '#P#', '#D#', '#.#', '###']);
    final hit = RayHit();
    castRay(grid, 1.25, 1.5, 0, 1, hit);
    expect(hit.tile, TileType.door);
    expect(hit.distance, closeTo(1.0, 1e-6));
    expect((hit.cellX, hit.cellY), (1, 2));
    expect(hit.crossedVertical, isFalse);
    expect(hit.textureU, closeTo(0.25, 1e-6));
    grid.doorAt(1, 2)!
      ..open()
      ..update(0.25, occupied: false);
    castRay(grid, 1.75, 1.5, 0, 1, hit);
    expect(hit.tile, TileType.door);
    expect(hit.textureU, closeTo(0.25, 1e-6));
    castRay(grid, 1.25, 1.5, 0, 1, hit);
    expect(hit.tile, TileType.brickWall);
    expect((hit.cellX, hit.cellY), (1, 4));
  });

  group('past a cut', () {
    // A room of two cells, a wall one cell thick and another room.
    final rooms = LevelGrid.parse(['########', '#P.#...#', '########']);
    final hit = RayHit();

    bool cast({required double cut, required bool isSeenBeyond}) =>
        castRayPastCut(
          rooms,
          2.5,
          1.5,
          1,
          0,
          hit,
          cut: cut,
          isOnThisSide: (_, _) => isSeenBeyond,
        );

    test('a wall nearer than it is not there', () {
      expect(cast(cut: 1.6, isSeenBeyond: true), isTrue);
      expect(hit.distance, closeTo(4.5, 1e-6));
    });

    test('a ray that comes out of the wall into the room goes on', () {
      expect(cast(cut: 1, isSeenBeyond: true), isTrue);
      expect(hit.distance, closeTo(4.5, 1e-6));
    });

    test('one that comes out anywhere else meets the wall at the cut', () {
      expect(cast(cut: 1, isSeenBeyond: false), isTrue);
      expect(hit.distance, 1);
      expect((hit.cellX, hit.cellY), (3, 1));
    });
  });
}
