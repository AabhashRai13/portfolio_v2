import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/tile_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/level_grid.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/ray_caster.dart';
import 'package:vector_math/vector_math.dart';

const room = ['#####', '#P..#', '#...#', '#..cN', '#####'];

void main() {
  test('a ray reports distance, wall and texture position', () {
    final hit = RayHit();
    expect(castRay(LevelGrid.parse(room), 1.5, 3.25, 1, 0, hit), isTrue);
    expect(hit.distance, closeTo(2.5, 1e-6));
    expect(hit.tile, TileType.neonWall);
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
    expect(hit.tile, TileType.steelWall);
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
    expect(hit.tile, TileType.steelWall);
  });
}
