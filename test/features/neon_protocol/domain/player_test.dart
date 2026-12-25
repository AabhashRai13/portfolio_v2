import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/level_grid.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player_intent.dart';
import 'package:vector_math/vector_math.dart';

import '../helpers/test_levels.dart';

void main() {
  final field = LevelGrid.parse(openField);

  Player playerAt(double x, double y, {double angle = 0}) =>
      Player(position: Vector2(x, y), angle: angle);

  double distanceIn(PlayerIntent intent) {
    final player = playerAt(5.5, 5.5)..move(intent, field, 0.1);
    return player.position.distanceTo(Vector2(5.5, 5.5));
  }

  test('diagonal movement is no faster than straight', () {
    final straight = distanceIn(PlayerIntent()..forward = 1);
    final diagonal = distanceIn(
      PlayerIntent()
        ..forward = 1
        ..strafe = 1,
    );
    expect(diagonal, closeTo(straight, 1e-3));
  });

  test('a half pushed stick walks at half speed', () {
    final full = distanceIn(PlayerIntent()..forward = 1);
    final half = distanceIn(PlayerIntent()..forward = 0.5);
    expect(half, closeTo(full / 2, 1e-3));
  });

  test('turning applies before walking, and strafe goes screen right', () {
    final ahead = playerAt(5.5, 5.5)
      ..move(
        PlayerIntent()
          ..turn = math.pi / 2
          ..forward = 1,
        field,
        0.1,
      );
    expect(ahead.position.x, closeTo(5.5, 1e-3));
    expect(ahead.position.y, greaterThan(5.6));
    final aside = playerAt(5.5, 5.5)
      ..move(PlayerIntent()..strafe = 1, field, 0.1);
    expect(aside.position.x, closeTo(5.5, 1e-3));
    expect(aside.position.y, greaterThan(5.6));
  });

  test('looking up and down stops short of straight up or down', () {
    final player = playerAt(5.5, 5.5)
      ..move(PlayerIntent()..lift = 9, field, 0.1);
    expect(player.pitch, Player.maxPitch);
    player.move(PlayerIntent()..lift = -9, field, 0.1);
    expect(player.pitch, -Player.maxPitch);
  });

  test('faster is louder, and standing still is silent', () {
    double loudnessOf(PlayerIntent intent) =>
        (playerAt(5.5, 5.5)..move(intent, field, 0.1)).loudness;

    final creeping = loudnessOf(
      PlayerIntent()
        ..forward = 1
        ..creep = true,
    );
    final walking = loudnessOf(PlayerIntent()..forward = 1);
    final running = loudnessOf(
      PlayerIntent()
        ..forward = 1
        ..run = true,
    );
    expect(creeping, 0);
    expect(walking, greaterThan(0));
    expect(running, greaterThan(walking));
    expect(loudnessOf(PlayerIntent()..run = true), 0);
  });

  test('only runs forwards, and creeping wins over running', () {
    Pace paceOf(PlayerIntent intent) =>
        (playerAt(5.5, 5.5)..move(intent, field, 0.1)).pace;

    expect(
      paceOf(
        PlayerIntent()
          ..forward = -1
          ..run = true,
      ),
      Pace.walk,
    );
    expect(
      paceOf(
        PlayerIntent()
          ..forward = 1
          ..run = true
          ..creep = true,
      ),
      Pace.creep,
    );
  });

  test('bearings run clockwise from the view', () {
    final player = playerAt(5.5, 5.5);
    expect(player.bearingOf(Vector2(1, 0)), closeTo(0, 1e-6));
    expect(player.bearingOf(Vector2(0, 1)), closeTo(math.pi / 2, 1e-6));
    expect(player.bearingOf(Vector2(0, -1)), closeTo(-math.pi / 2, 1e-6));
  });

  group('his body', () {
    test('is turned the way he looks when he comes in', () {
      expect(playerAt(5.5, 5.5, angle: 1.2).heading, 1.2);
    });

    test('turns the way he walks, not the way he looks', () {
      final player = playerAt(5.5, 5.5);
      for (var frame = 0; frame < 30; frame++) {
        player.move(PlayerIntent()..strafe = 1, field, 1 / 60);
      }
      expect(player.angle, 0);
      expect(player.heading, closeTo(math.pi / 2, 1e-6));
    });

    test('takes a moment to turn round', () {
      final player = playerAt(5.5, 5.5)
        ..move(PlayerIntent()..forward = -1, field, 1 / 60);
      expect(player.heading.abs(), inExclusiveRange(0, math.pi / 2));
    });

    test('stays as it is while he only looks round', () {
      final player = playerAt(5.5, 5.5)
        ..move(PlayerIntent()..turn = 1, field, 1 / 60);
      expect(player.heading, 0);
    });

    test('is bent double for as long as he creeps, moving or not', () {
      final player = playerAt(5.5, 5.5);
      expect(player.isCrouching, isFalse);
      player.move(PlayerIntent()..creep = true, field, 1 / 60);
      expect(player.isCrouching, isTrue);
      player.move(PlayerIntent(), field, 1 / 60);
      expect(player.isCrouching, isFalse);
    });

    test('gets down by way of a crouch, and up again the same way', () {
      final player = playerAt(5.5, 5.5);
      double lownessAfter(PlayerIntent intent, {int frames = 1}) {
        for (var frame = 0; frame < frames; frame++) {
          player.move(intent, field, 1 / 60);
        }
        return player.lowness;
      }

      final creep = PlayerIntent()..creep = true;
      final crawl = PlayerIntent()..crawl = true;
      expect(lownessAfter(crawl), inExclusiveRange(0, 1));
      expect(lownessAfter(crawl, frames: 14), inExclusiveRange(1, 2));
      expect(lownessAfter(crawl, frames: 30), 2);
      expect(lownessAfter(creep), inExclusiveRange(1, 2));
      expect(lownessAfter(creep, frames: 30), 1);
      expect(lownessAfter(PlayerIntent()), inExclusiveRange(0, 1));
      expect(lownessAfter(PlayerIntent(), frames: 30), 0);
    });

    test('turns the way he looks for a throw, which costs him a ball', () {
      final player = playerAt(5.5, 5.5)
        ..balls = 2
        ..angle = 2
        ..throwBall();
      expect(player.heading, 2);
      expect(player.balls, 1);
      expect(player.secondsSinceThrow, 0);
    });
  });
}
