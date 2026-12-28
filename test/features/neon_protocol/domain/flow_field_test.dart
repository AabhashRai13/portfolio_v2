import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/flow_field.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/level_grid.dart';
import 'package:vector_math/vector_math.dart';

void main() {
  test('leads around a wall, never through it', () {
    final grid = LevelGrid.parse(['#####', '#P#.#', '#.#.#', '#...#', '#####']);
    final field = FlowField(grid)..rebuild(1, 1);
    expect(field.distanceAt(3, 1), 6);
    expect(field.directionFrom(Vector2(3.5, 1.5))!.y, greaterThan(0.9));
  });

  test('aims at the centre of the next cell', () {
    final grid = LevelGrid.parse(['#####', '#P..#', '#####']);
    final field = FlowField(grid)..rebuild(1, 1);
    final direction = field.directionFrom(Vector2(3.5, 1.8))!;
    final toCentre = Vector2(-1, -0.3).normalized();
    expect(direction.distanceTo(toCentre), lessThan(1e-3));
  });

  test('a closed door is not a path', () {
    final grid = LevelGrid.parse(['#####', '#PD.#', '#####']);
    final field = FlowField(grid)..rebuild(1, 1);
    expect(field.directionFrom(Vector2(3.5, 1.5)), isNull);
    expect(field.distanceAt(3, 1), -1);

    grid.doorAt(2, 1)!
      ..open()
      ..update(1, occupied: false);
    field.rebuild(1, 1);
    expect(field.distanceAt(3, 1), 2);
    expect(field.directionFrom(Vector2(3.5, 1.5))!.x, closeTo(-1, 1e-3));
  });

  test('a rebuild forgets the previous target', () {
    final grid = LevelGrid.parse(['######', '#P..D#', '######']);
    final field = FlowField(grid)
      ..rebuild(1, 1)
      ..rebuild(3, 1);
    expect(
      [for (var x = 0; x < 6; x++) field.distanceAt(x, 1)],
      [-1, 2, 1, 0, -1, -1],
    );
    expect(field.directionFrom(Vector2(1.5, 1.5))!.x, closeTo(1, 1e-3));
    expect(field.leadsTo(3, 1), isTrue);
    expect(field.leadsTo(1, 1), isFalse);
  });

  test('nothing is reachable outside the map or before the first build', () {
    final field = FlowField(LevelGrid.parse(['###', '#P#', '###']));
    expect(field.distanceAt(1, 1), -1);
    field.rebuild(1, 1);
    expect(field.distanceAt(1, 1), 0);
    expect(field.distanceAt(-1, 1), -1);
    expect(field.distanceAt(1, 3), -1);
  });
}
