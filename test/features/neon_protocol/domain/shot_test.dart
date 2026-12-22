import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/level_grid.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/shot.dart';
import 'package:vector_math/vector_math.dart';

import '../helpers/test_levels.dart';

class FakeTarget implements ShotTarget {
  FakeTarget(this.position, {this.canBeHit = true});

  @override
  final Vector2 position;

  @override
  final double radius = 0.3;

  @override
  final bool canBeHit;
}

void main() {
  final field = LevelGrid.parse(openField);

  ShotResult shoot(
    List<ShotTarget> targets, {
    LevelGrid? grid,
    double angle = 0,
    double range = 24,
  }) => resolveShot(
    grid: grid ?? field,
    origin: Vector2(1.5, 1.5),
    angle: angle,
    range: range,
    targets: targets,
  );

  test('a wall stops a shot before the robot behind it', () {
    final result = shoot(
      [FakeTarget(Vector2(4.5, 1.5))],
      grid: LevelGrid.parse(['######', '#P#.s#', '######']),
    );
    expect(result.target, isNull);
    expect(result.distance, closeTo(0.5, 1e-3));
  });

  test('the nearest robot in line is hit', () {
    final near = FakeTarget(Vector2(3.5, 1.5));
    final far = FakeTarget(Vector2(5.5, 1.5));
    final result = shoot([far, near]);
    expect(result.target, near);
    expect(result.distance, closeTo(1.7, 1e-3));
    expect(result.point.x, closeTo(3.2, 1e-3));
    expect(result.point.y, closeTo(1.5, 1e-3));
  });

  test('a robot off the line or behind the shooter is missed', () {
    final result = shoot(
      [FakeTarget(Vector2(4.5, 1.9)), FakeTarget(Vector2(0.5, 1.5))],
    );
    expect(result.target, isNull);
    expect(result.distance, closeTo(9.5, 1e-3));
  });

  test('a robot the shooter stands inside is hit at once', () {
    for (final x in [1.4, 1.5, 1.7]) {
      final robot = FakeTarget(Vector2(x, 1.5));
      final result = shoot([FakeTarget(Vector2(4.5, 1.5)), robot]);
      expect(result.target, robot);
      expect(result.distance, 0);
      expect(result.point, Vector2(1.5, 1.5));
    }
  });

  test('a shot passes through what cannot be hit', () {
    final wreck = FakeTarget(Vector2(3.5, 1.5), canBeHit: false);
    final robot = FakeTarget(Vector2(5.5, 1.5));
    expect(shoot([wreck, robot]).target, robot);
  });

  test('a shot that meets nothing ends at its range', () {
    final result = shoot(
      [FakeTarget(Vector2(6.5, 1.5))],
      angle: math.pi / 2,
      range: 3,
    );
    expect(result.target, isNull);
    expect(result.distance, 3);
    expect(result.point.x, closeTo(1.5, 1e-3));
    expect(result.point.y, closeTo(4.5, 1e-3));
  });
}
