import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/hunter_profile.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/pickup_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/tile_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/flow_field.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_world.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/hunter.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/level_grid.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/pickup.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player_intent.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/ray_caster.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/thrown_ball.dart';
import 'package:vector_math/vector_math.dart';

import '../helpers/test_levels.dart';

const double _step = 1 / 60;

const _classroom = [
  '#########',
  '#P..t...#',
  '#...t...#',
  '#...t...#',
  '#########',
];

const _hatched = ['#########', '#P..h...#', '#########'];

GameWorld _worldOf(List<String> rows) =>
    GameWorld(levelOf(rows), random: math.Random(7));

void _run(GameWorld world, PlayerIntent intent, double seconds) {
  for (var i = 0; i < seconds / _step; i++) {
    world.step(_step, intent);
  }
}

PlayerIntent _crawling() => PlayerIntent()
  ..crawl = true
  ..forward = 1;

void main() {
  test('furniture stops the feet but not the eye', () {
    final grid = LevelGrid.parse(_classroom);
    expect(grid.blocks(4, 2), isTrue);
    expect(
      hasLineOfSight(grid, Vector2(1.5, 2.5), Vector2(7.5, 2.5)),
      isTrue,
    );
  });

  test('a ray tells of each piece it passes over, nearest first', () {
    final grid = LevelGrid.parse(const [
      '#########',
      '#P.t..mm#',
      '#########',
    ]);
    List<(int, double, double)> passed({
      bool withStart = false,
      double x = 1.5,
    }) {
      final found = <(int, double, double)>[];
      eachLowTileOn(
        grid,
        x,
        1.5,
        1,
        0,
        (cellX, _, entry, exit, {required crossedVertical}) =>
            found.add((cellX, entry, exit)),
        maxDistance: 6,
        withStart: withStart,
      );
      return found;
    }

    expect(passed(), [(3, 1.5, 2.5), (6, 4.5, 5.5), (7, 5.5, 6)]);
    expect(passed(x: 3.5).first.$1, 6);
    expect(passed(x: 3.5, withStart: true).first, (3, 0, 0.5));
  });

  for (final (what, rows) in [('a desk', _classroom), ('a hatch', _hatched)]) {
    group('under $what', () {
      test('only somebody who crawls gets through', () {
        final walking = _worldOf(rows)..hunters.clear();
        _run(walking, PlayerIntent()..forward = 1, 5);
        expect(walking.player.position.x, lessThan(4));
        expect(walking.player.isTuckedUnder, isFalse);

        final crawling = _worldOf(rows)..hunters.clear();
        _run(crawling, _crawling(), 3.8);
        expect(crawling.player.isTuckedUnder, isTrue);
        _run(crawling, _crawling(), 2.5);
        expect(crawling.player.position.x, greaterThan(5));
      });

      test('there is no room to stand up', () {
        final world = _worldOf(rows)..hunters.clear();
        _run(world, _crawling(), 3.8);
        _run(world, PlayerIntent()..run = true, 0.5);
        expect(world.player.isCrawling, isTrue);
      });

      test('no hunter finds a way', () {
        final grid = LevelGrid.parse(rows);
        final way = FlowField(grid)..rebuild(1, 1);
        expect(way.distanceAt(4, 1), isNegative);
      });
    });
  }

  group('somebody under a desk', () {
    GameWorld lyingBefore({required HunterState state, required double at}) {
      final world = _worldOf(const [
        '##########',
        '#P..t...4#',
        '##########',
      ]);
      world.player.position = Vector2(4.5, 1.5);
      world.step(_step, PlayerIntent()..crawl = true);
      world.hunters.single
        ..position.setValues(at, 1.5)
        ..facing = math.pi
        ..enter(state);
      return world;
    }

    test('is not seen by one who is only passing', () {
      final world = lyingBefore(state: HunterState.waiting, at: 6)
        ..step(_step, PlayerIntent());
      expect(world.hunters.single.seesPlayer, isFalse);
    });

    test('is seen by one who bends down to look for him, from close by', () {
      final near = lyingBefore(state: HunterState.lookingAround, at: 6)
        ..step(_step, PlayerIntent());
      expect(near.hunters.single.seesPlayer, isTrue);
      final far = lyingBefore(state: HunterState.lookingAround, at: 8)
        ..step(_step, PlayerIntent());
      expect(far.hunters.single.seesPlayer, isFalse);
    });

    test('is pulled out by one who is not yet right beside it', () {
      final world = lyingBefore(state: HunterState.chasing, at: 5.7)
        ..step(_step, PlayerIntent());
      expect(world.player.health, lessThan(Player.fullHealth));
    });
  });

  group('the far corner is no safe spot from', () {
    const roomWithADesk = [
      '#########',
      '#P......#',
      '#...t...#',
      '#.......#',
      '#########',
    ];
    const roomsWithAHatch = [
      '#########',
      '#P..#...#',
      '#...h...#',
      '#...#...#',
      '#########',
    ];
    for (final (what, rows, corner) in [
      ('under a desk', roomWithADesk, Vector2(4.95, 2.9)),
      ('in a hatch', roomsWithAHatch, Vector2(4.95, 2.75)),
    ]) {
      for (final profile in HunterProfile.values.where((who) => who.stoops)) {
        test('${profile.fullName}, $what', () {
          final world = _worldOf(rows);
          world.player.position = corner;
          world.step(_step, PlayerIntent()..crawl = true);
          expect(world.player.isTuckedUnder, isTrue);
          world.hunters.add(
            Hunter(
                profile: profile,
                position: Vector2(2.5, 2.5),
                grid: world.grid,
              )
              ..suspicion = 1
              ..route.rebuild(4, 2)
              ..enter(HunterState.chasing),
          );
          _run(world, PlayerIntent(), 5);
          final isPulledOut = world.player.health < Player.fullHealth;
          expect(isPulledOut || world.status == WorldStatus.caught, isTrue);
        });
      }
    }
  });

  test('a ball that is thrown over a desk clears it', () {
    final grid = LevelGrid.parse(_classroom);
    final ball = ThrownBall(
      from: Vector2(1.5, 2.5),
      target: Vector2(7, 2.5),
      targetHeight: 0.5,
      facing: 0,
    );
    while (ball.position.x < 6 && !ball.isAtRest) {
      ball.update(_step, grid);
    }
    expect(ball.position.x, greaterThanOrEqualTo(6));
  });

  test('a ball that drops onto a desk stays on it, and is taken off it', () {
    final world = _worldOf(_classroom)..hunters.clear();
    final ball = ThrownBall(
      from: Vector2(4.2, 1.5),
      target: Vector2(4.7, 2.5),
      targetHeight: 0.8,
      facing: 0,
    )..height = 0.8;
    for (var i = 0; i < 600 && !ball.isAtRest; i++) {
      ball.update(_step, world.grid);
      ball.position.setValues(4.5, 2.5);
    }
    expect(ball.height, TileType.lowHeight);

    world.pickups.add(
      Pickup(type: PickupType.ball, position: ball.position.clone()),
    );
    world.player.position = Vector2(3.79, 2.5);
    world.step(_step, PlayerIntent());
    expect(world.player.balls, 1);
  });
}
