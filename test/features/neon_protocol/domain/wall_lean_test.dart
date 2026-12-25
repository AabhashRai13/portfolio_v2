import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_world.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player_intent.dart';
import 'package:vector_math/vector_math.dart';

import '../helpers/test_levels.dart';

const double _step = 1 / 60;

/// The wall under him ends after x = 5, where a passage leads down.
const _corner = [
  '##########',
  '#........#',
  '#P.......#',
  '######...#',
  '######...#',
  '######.4.#',
  '##########',
];

void main() {
  GameWorld worldOf(List<String> rows) =>
      GameWorld(levelOf(rows), random: math.Random(7));

  void run(GameWorld world, PlayerIntent intent, double seconds) {
    for (var i = 0; i < seconds / _step; i++) {
      world.step(_step, intent);
    }
  }

  /// Backed against the wall under him, looking along it.
  GameWorld leaning({double x = 3.5}) {
    final world = worldOf(_corner)..hunters.clear();
    world.player.position = Vector2(x, 2.7);
    world.step(_step, PlayerIntent()..lean = true);
    return world;
  }

  test('puts his back flat to the wall he stands beside', () {
    final world = leaning();
    run(world, PlayerIntent(), 0.5);
    final player = world.player;
    expect(player.isLeaning, isTrue);
    expect(player.position.y, closeTo(2.8, 0.01));
    expect(player.heading, closeTo(-math.pi / 2, 0.01));
  });

  test('needs a wall within reach', () {
    final world = worldOf(_corner)..hunters.clear();
    world.player.position = Vector2(7.5, 2.5);
    world.step(_step, PlayerIntent()..lean = true);
    expect(world.player.isLeaning, isFalse);
  });

  test('slides along the wall in silence', () {
    final world = leaning(x: 2);
    run(world, PlayerIntent()..forward = 1, 1);
    expect(world.player.position.x, greaterThan(3));
    expect(world.player.position.y, closeTo(2.8, 0.01));
    expect(world.player.isLeaning, isTrue);
    expect(world.player.loudness, 0);
  });

  group('at the end of the wall', () {
    test('he stays behind it and puts his head out', () {
      final world = leaning(x: 5);
      final onwards = PlayerIntent()..forward = 1;
      run(world, onwards, 2);
      final player = world.player;
      expect(player.isLeaning, isTrue);
      expect(player.position.x, lessThan(6));
      expect(player.headRoundCorner!.x, greaterThan(6));
      expect(math.sin(player.angle), greaterThan(0.5));
    });

    test('he draws it back in when he stops', () {
      final world = leaning(x: 5);
      run(world, PlayerIntent()..forward = 1, 2);
      run(world, PlayerIntent(), 0.5);
      expect(world.player.headRoundCorner, isNull);
      expect(world.player.isLeaning, isTrue);
    });

    test('a hunter round the corner sees only the head', () {
      final world = worldOf(_corner);
      final hunter = world.hunters.single
        ..position.setValues(6.5, 5.5)
        ..facing = -math.pi / 2;
      world.player.position = Vector2(5, 2.7);
      world.step(_step, PlayerIntent()..lean = true);
      expect(hunter.seesPlayer, isFalse);
      while (world.player.headRoundCorner == null) {
        expect(hunter.seesPlayer, isFalse);
        world.step(_step, PlayerIntent()..forward = 1);
        if (world.elapsed > 5) fail('He never put his head out');
        hunter
          ..position.setValues(6.5, 5.5)
          ..facing = -math.pi / 2;
      }
      world.step(_step, PlayerIntent()..forward = 1);
      expect(hunter.seesPlayer, isTrue);
      expect(hunter.isChasing, isFalse);
    });
  });

  test('walking off, running or leaning again lets go', () {
    final away = leaning();
    away.player.angle = -math.pi / 2;
    run(away, PlayerIntent()..forward = 1, 0.3);
    expect(away.player.isLeaning, isFalse);

    final running = leaning()
      ..step(
        _step,
        PlayerIntent()
          ..forward = 1
          ..run = true,
      );
    expect(running.player.isLeaning, isFalse);

    final again = leaning()..step(_step, PlayerIntent()..lean = true);
    expect(again.player.isLeaning, isFalse);
  });

  test('behind a desk he keeps down', () {
    final world = worldOf(const [
      '######',
      '#P...#',
      '#.tt.#',
      '#....#',
      '######',
    ])..hunters.clear();
    world.player.position = Vector2(2.6, 1.7);
    run(world, PlayerIntent()..lean = true, _step);
    run(world, PlayerIntent(), 0.2);
    expect(world.player.isLeaning, isTrue);
    expect(world.player.isCrouching, isTrue);
  });
}
