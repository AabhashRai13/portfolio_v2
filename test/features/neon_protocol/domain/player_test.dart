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

  test('diagonal movement is no faster than straight', () {
    final player = playerAt(1.5, 1.5);
    final intent = PlayerIntent()
      ..forward = 1
      ..strafe = 1;
    player.move(intent, field, 0.1);
    expect(
      player.position.distanceTo(Vector2(1.5, 1.5)),
      closeTo(0.3, 1e-3),
    );
  });

  test('a half pushed stick walks at half speed', () {
    final player = playerAt(5.5, 5.5)
      ..move(PlayerIntent()..forward = 0.5, field, 0.1);
    expect(player.position.x, closeTo(5.65, 1e-3));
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
    expect(ahead.angle, closeTo(math.pi / 2, 1e-6));
    expect(ahead.position.x, closeTo(5.5, 1e-3));
    expect(ahead.position.y, closeTo(5.8, 1e-3));

    final aside = playerAt(5.5, 5.5)
      ..move(PlayerIntent()..strafe = 1, field, 0.1);
    expect(aside.position.x, closeTo(5.5, 1e-3));
    expect(aside.position.y, closeTo(5.8, 1e-3));
  });

  test('sprint applies only when moving forward', () {
    final back = playerAt(5.5, 5.5)
      ..move(
        PlayerIntent()
          ..forward = -1
          ..sprint = true,
        field,
        0.1,
      );
    expect(back.position.x, closeTo(5.2, 1e-3));

    final ahead = playerAt(5.5, 5.5)
      ..move(
        PlayerIntent()
          ..forward = 1
          ..sprint = true,
        field,
        0.1,
      );
    expect(ahead.position.x, closeTo(5.98, 1e-3));
    expect(ahead.speed, closeTo(Player.sprintSpeed, 1e-3));
  });

  test('speed and bob follow the ground actually covered', () {
    final player = playerAt(5.5, 5.5)
      ..move(PlayerIntent()..forward = 1, field, 0.1);
    expect(player.speed, closeTo(Player.walkSpeed, 1e-3));
    expect(player.bobPhase, closeTo(0.3, 1e-3));

    player
      ..position = Vector2(10.75, 5.5)
      ..move(PlayerIntent()..forward = 1, field, 0.1);
    expect(player.speed, 0);
    expect(player.bobPhase, closeTo(0.3, 1e-3));
  });

  test('a long frame hitch does not carry the player through a wall', () {
    final player = playerAt(1.5, 1.5)
      ..move(PlayerIntent()..forward = 1, LevelGrid.parse(room), 30);
    expect(player.position.x, closeTo(3.75, 1e-3));
  });

  test('clearing one-shots keeps held input, clearing drops everything', () {
    final intent = PlayerIntent()
      ..forward = 1
      ..strafe = -1
      ..turn = 0.2
      ..sprint = true
      ..fire = true
      ..reload = true
      ..interact = true
      ..weaponSlot = 2
      ..clearOneShots();
    expect(
      (intent.turn, intent.reload, intent.interact, intent.weaponSlot),
      (0, false, false, null),
    );
    expect(
      (intent.forward, intent.strafe, intent.sprint, intent.fire),
      (1, -1, true, true),
    );
    intent.clear();
    expect(
      (intent.forward, intent.strafe, intent.sprint, intent.fire),
      (0, 0, false, false),
    );
  });
}
