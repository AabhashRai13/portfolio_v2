import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/collision.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/level_grid.dart';
import 'package:vector_math/vector_math.dart';

import '../helpers/test_levels.dart';

void main() {
  test('slides along a wall instead of sticking', () {
    final grid = LevelGrid.parse(room);
    final end = moveCircle(
      grid,
      Vector2(1.3, 1.5),
      Vector2(-0.5, 0.4),
      radius: 0.25,
    );
    expect(end.x, closeTo(1.25, 1e-3));
    expect(end.y, closeTo(1.9, 1e-3));
  });

  test('a huge step cannot pass through a wall', () {
    final grid = LevelGrid.parse(room);
    final end = moveCircle(
      grid,
      Vector2(1.5, 1.5),
      Vector2(40, 0),
      radius: 0.25,
    );
    expect(end.x, lessThan(4));
  });

  test('leaves the starting position untouched', () {
    final start = Vector2(1.5, 1.5);
    moveCircle(LevelGrid.parse(room), start, Vector2(1, 1), radius: 0.25);
    expect(start, Vector2(1.5, 1.5));
  });

  test('a body resting on a wall slides along it past every cell', () {
    final grid = LevelGrid.parse(openField);
    for (final radius in [0.25, 0.3, 0.35, 0.4]) {
      for (final direction in [
        Vector2(1, 0),
        Vector2(-1, 0),
        Vector2(0, 1),
        Vector2(0, -1),
      ]) {
        final along = Vector2(direction.y.abs(), direction.x.abs());
        final start = Vector2(6, 6);
        final resting = moveCircle(
          grid,
          start,
          direction * 20,
          radius: radius,
        );
        for (final way in [along, -along]) {
          final end = moveCircle(grid, resting, way * 3, radius: radius);
          expect(end.distanceTo(resting), closeTo(3, 1e-3));
        }
      }
    }
  });

  test('a corner is met by the circle, which slides round it', () {
    final grid = LevelGrid.parse(['#####', '#P..#', '#.#.#', '#...#', '#####']);
    Vector2 walkEast({required double from, required double cells}) =>
        moveCircle(
          grid,
          Vector2(1.5, from),
          Vector2(cells, 0),
          radius: 0.25,
        );
    expect(walkEast(from: 1.8, cells: 0.3).x, closeTo(1.8, 1e-3));

    final passed = walkEast(from: 1.8, cells: 1.5);
    expect(passed.x, greaterThan(2.8));
    expect(passed.y, closeTo(1.75, 1e-3));

    final stopped = walkEast(from: 2.5, cells: 1.5);
    expect(stopped.x, closeTo(1.75, 1e-3));
  });

  test('a closed door blocks until it opens', () {
    final grid = LevelGrid.parse(['#####', '#PD.#', '#####']);
    final start = Vector2(1.5, 1.5);
    expect(
      moveCircle(grid, start, Vector2(2, 0), radius: 0.25).x,
      closeTo(1.75, 1e-3),
    );
    grid.doorAt(2, 1)!
      ..open()
      ..update(1, occupied: false);
    expect(
      moveCircle(grid, start, Vector2(2, 0), radius: 0.25).x,
      closeTo(3.5, 1e-3),
    );
  });

  test('a body overlaps a cell by its edge, not by touching it', () {
    bool overlaps(double x, double y) =>
        overlapsCell(Vector2(x, y), 0.25, 2, 1);
    expect(overlaps(2.5, 1.5), isTrue);
    expect(overlaps(1.8, 1.5), isTrue);
    expect(overlaps(1.75, 1.5), isFalse);
    expect(overlaps(3.2, 1.5), isTrue);
    expect(overlaps(3.3, 1.5), isFalse);
    expect(overlaps(1.85, 0.85), isTrue);
    expect(overlaps(1.8, 0.8), isFalse);
  });
}
