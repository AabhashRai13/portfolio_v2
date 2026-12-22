import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/enemy_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/enemy.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/enemy_brain.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/energy_bolt.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/flow_field.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/level_grid.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player.dart';
import 'package:vector_math/vector_math.dart';

import '../helpers/test_levels.dart';

const double _step = 1 / 60;

class Arena {
  Arena(List<String> rows, {required this.enemies, Vector2? playerAt})
    : grid = LevelGrid.parse(rows) {
    player = Player(position: playerAt ?? grid.spawns.first.centre);
  }

  final LevelGrid grid;
  final List<Enemy> enemies;
  late final Player player;
  late final FlowField _field = FlowField(grid);
  final EnemyBrain _brain = EnemyBrain(math.Random(7));
  final List<EnemyState> statesVisited = [];
  final List<EnemyAction> actions = [];
  final List<double> actionTimes = [];
  double elapsed = 0;

  void run(
    double seconds, {
    bool heardShot = false,
    bool Function()? until,
    void Function()? afterEachStep,
  }) {
    for (var i = 0; i < (seconds / _step).round(); i++) {
      if (until?.call() ?? false) return;
      elapsed += _step;
      _field.rebuild(player.position.x.floor(), player.position.y.floor());
      for (final enemy in enemies) {
        _think(enemy, heardShot: heardShot);
      }
      afterEachStep?.call();
    }
  }

  void _think(Enemy enemy, {required bool heardShot}) {
    final action = _brain.update(
      enemy,
      grid: grid,
      player: player,
      field: _field,
      others: enemies,
      heardShot: heardShot,
      dt: _step,
    );
    if (statesVisited.lastOrNull != enemy.state) statesVisited.add(enemy.state);
    if (action == null) return;
    actions.add(action);
    actionTimes.add(elapsed);
  }
}

Enemy robot(
  EnemyType type,
  double x,
  double y, {
  double facing = math.pi,
  EnemyState state = EnemyState.idle,
}) => Enemy(type: type, position: Vector2(x, y))
  ..facing = facing
  ..state = state;

const _corridor = ['############', '#P.........#', '############'];
const _divided = ['#######', '#P.#..#', '#######'];

void main() {
  group('Enemy', () {
    test('damage staggers, and zero health destroys', () {
      final scout = Enemy(type: EnemyType.scout, position: Vector2(2.5, 1.5))
        ..takeDamage(10);
      expect(scout.state, EnemyState.hurt);
      scout.takeDamage(30);
      expect(
        (scout.state, scout.canBeHit),
        (EnemyState.destroyed, false),
      );
    });

    test('a wreck takes no more damage', () {
      final scout = robot(EnemyType.scout, 2.5, 1.5)
        ..takeDamage(90)
        ..takeDamage(10);
      expect((scout.state, scout.health), (EnemyState.destroyed, 0));
    });

    test('only a heavy hit staggers a guardian', () {
      final guardian = robot(EnemyType.guardian, 2.5, 1.5)..takeDamage(39);
      expect(guardian.state, isNot(EnemyState.hurt));
      guardian.takeDamage(40);
      expect(guardian.state, EnemyState.hurt);
    });

    test('difficulty scales health', () {
      expect(
        Enemy(
          type: EnemyType.guardian,
          position: Vector2.zero(),
          difficulty: 1.5,
        ).health,
        240,
      );
    });
  });

  group('noticing the player', () {
    test('sees, detects, chases, then attacks', () {
      final arena = Arena(
        _corridor,
        enemies: [robot(EnemyType.scout, 5.5, 1.5)],
      )..run(3);
      expect(
        arena.statesVisited,
        containsAllInOrder([
          EnemyState.detect,
          EnemyState.chase,
          EnemyState.attack,
        ]),
      );
    });

    test('detects for 0.35 s before the chase', () {
      final scout = robot(EnemyType.scout, 5.5, 1.5);
      final arena = Arena(_corridor, enemies: [scout])
        ..run(1, until: () => scout.state == EnemyState.chase);
      expect(arena.elapsed, closeTo(0.35, 0.04));
      expect(scout.position.x, 5.5);
    });

    test('sees nothing behind its back or beyond 10 cells', () {
      final longCorridor = ['#' * 15, '#P${'.' * 12}#', '#' * 15];
      for (final scout in [
        robot(EnemyType.scout, 5.5, 1.5, facing: 0),
        robot(EnemyType.scout, 12.5, 1.5),
      ]) {
        final arena = Arena(longCorridor, enemies: [scout])..run(0.5);
        expect(arena.statesVisited, [EnemyState.idle]);
      }
    });

    test('hears a shot within 8 cells, even through a wall', () {
      final near = robot(EnemyType.scout, 4.5, 1.5, facing: 0);
      Arena(_divided, enemies: [near]).run(_step, heardShot: true);
      expect(near.state, EnemyState.detect);

      final far = robot(EnemyType.scout, 10.5, 1.5, facing: 0);
      Arena(_corridor, enemies: [far]).run(_step, heardShot: true);
      expect(far.state, EnemyState.idle);
    });
  });

  group('patrol', () {
    test('rests 1 to 3 s, walks within 4 cells, then rests again', () {
      final scout = robot(EnemyType.scout, 7.5, 3.5);
      final arena = Arena(
        [
          '#############',
          '#P#.........#',
          '###.........#',
          '#...........#',
          '#...........#',
          '#...........#',
          '#############',
        ],
        enemies: [scout],
      )..run(4, until: () => scout.state == EnemyState.patrol);
      expect(arena.elapsed, inInclusiveRange(1, 3 + _step));

      final start = scout.position;
      arena.run(5, until: () => scout.state != EnemyState.patrol);
      expect(scout.state, EnemyState.idle);
      expect(scout.position.distanceTo(start), inInclusiveRange(0.9, 4));
    });

    test('never picks a doorway to rest in', () {
      final arena = Arena(
        ['######', '#D.D.#', '######', '#...P#', '######'],
        enemies: [robot(EnemyType.scout, 2.5, 1.5)],
      );
      for (final door in arena.grid.doors) {
        door
          ..open()
          ..update(1, occupied: false);
      }
      final goals = <Vector2>{};
      arena.run(
        60,
        afterEachStep: () => goals.addAll([?arena.enemies.single.patrolGoal]),
      );
      expect(goals, contains(Vector2(4.5, 1.5)));
      expect(goals, isNot(contains(Vector2(1.5, 1.5))));
      expect(goals, isNot(contains(Vector2(3.5, 1.5))));
    });

    test('a robot with nowhere to go keeps resting', () {
      final scout = robot(EnemyType.scout, 3.5, 1.5);
      Arena(['#####', '#P#.#', '#####'], enemies: [scout]).run(10);
      expect(scout.position, Vector2(3.5, 1.5));
    });

    test('a chase without sight for 5 s falls back to patrol', () {
      final scout = robot(
        EnemyType.scout,
        4.5,
        1.5,
        state: EnemyState.chase,
      );
      final arena = Arena(_divided, enemies: [scout])
        ..run(6, until: () => scout.state != EnemyState.chase);
      expect(scout.state, EnemyState.patrol);
      expect(arena.elapsed, closeTo(5, 0.05));
    });
  });

  group('chase', () {
    const winding = [
      '#########',
      '#P#...#.#',
      '#.#.#.#.#',
      '#...#...#',
      '#########',
    ];

    for (final type in EnemyType.values) {
      test('a ${type.name} rounds every corner without wedging', () {
        for (final offset in [
          Vector2.zero(),
          Vector2(0.1, 0.1),
          Vector2(-0.1, -0.1),
        ]) {
          final enemy = robot(
            type,
            7.5 + offset.x,
            1.5 + offset.y,
            state: EnemyState.chase,
          );
          final arena = Arena(winding, enemies: [enemy]);
          arena.run(
            20,
            until: () => arena.actions.isNotEmpty,
            afterEachStep: () => enemy.secondsWithoutSight = 0,
          );
          expect(arena.actions, isNotEmpty, reason: '$type from $offset');
        }
      });
    }

    test('a guardian that sees past a corner still walks around it', () {
      final guardian = robot(
        EnemyType.guardian,
        1.5,
        1.9,
        state: EnemyState.chase,
      );
      final arena = Arena(
        ['########', '#......#', '#..#.P.#', '#......#', '########'],
        enemies: [guardian],
        playerAt: Vector2(5.5, 1.9),
      )..run(5, until: () => guardian.state == EnemyState.attack);
      expect(guardian.state, EnemyState.attack);
      expect(arena.elapsed, lessThan(4));
    });

    test('waits behind a closed door and comes through an open one', () {
      final scout = robot(
        EnemyType.scout,
        5.5,
        1.5,
        state: EnemyState.chase,
      );
      final arena = Arena(['#######', '#P.D..#', '#######'], enemies: [scout])
        ..run(2);
      expect(scout.position.x, 5.5);
      expect(arena.grid.doorAt(3, 1)!.openness, 0);

      arena.grid.doorAt(3, 1)!
        ..open()
        ..update(1, occupied: false);
      arena.run(3);
      expect(arena.actions, isNotEmpty);
    });

    test('stops closing in once inside its range', () {
      final scout = robot(EnemyType.scout, 4.5, 1.5, state: EnemyState.chase);
      Arena(_corridor, enemies: [scout]).run(4);
      expect(scout.position.x - 1.5, inInclusiveRange(1, 1.1));
    });
  });

  group('attack', () {
    test('strikes after a 0.3 s wind-up, then once per interval', () {
      final scout = robot(EnemyType.scout, 2.4, 1.5, state: EnemyState.chase);
      final arena = Arena(_corridor, enemies: [scout])..run(2.1);
      expect(arena.actionTimes, hasLength(3));
      expect(arena.actionTimes[0], closeTo(0.3, 0.04));
      expect(arena.actionTimes[1], closeTo(1.1, 0.06));
      expect(arena.actionTimes[2], closeTo(1.9, 0.08));
    });

    test('leaving and re-entering range does not hurry the next strike', () {
      final scout = robot(EnemyType.scout, 2.4, 1.5, state: EnemyState.chase);
      final arena = Arena(_corridor, enemies: [scout]);
      arena
        ..run(1, until: () => arena.actions.isNotEmpty)
        ..player.position = Vector2(1.25, 1.5)
        ..run(0.6);
      expect(arena.statesVisited.last, EnemyState.attack);
      expect(arena.actions, hasLength(1));
    });

    test('difficulty scales the strike', () {
      final guardian = Enemy(
        type: EnemyType.guardian,
        position: Vector2(2.6, 1.5),
        difficulty: 1.5,
      )..state = EnemyState.attack;
      final arena = Arena(_corridor, enemies: [guardian])..run(0.5);
      expect((arena.actions.single as MeleeStrike).damage, 33);
    });

    test('never attacks through a wall', () {
      final arena = Arena(
        _divided,
        enemies: [robot(EnemyType.sentinel, 4.5, 1.5)],
      )..run(10, heardShot: true);
      expect(arena.statesVisited, contains(EnemyState.chase));
      expect(arena.actions, isEmpty);
    });

    test('losing sight during the wind-up cancels the strike', () {
      final sentinel = robot(
        EnemyType.sentinel,
        6.5,
        1.5,
        state: EnemyState.attack,
      );
      final arena =
          Arena(
              ['#########', '#P......#', '#.#####.#', '#.......#', '#########'],
              enemies: [sentinel],
            )
            ..run(0.2)
            ..player.position = Vector2(1.5, 3.5)
            ..run(0.2);
      expect(sentinel.state, EnemyState.chase);
      expect(arena.actions, isEmpty);
    });

    test('a sentinel fires a bolt that flies at the player', () {
      final sentinel = robot(EnemyType.sentinel, 7.5, 1.5);
      final arena = Arena(_corridor, enemies: [sentinel])..run(2.5);
      final bolt = (arena.actions.first as FireBolt).bolt;
      expect(bolt.velocity.x, closeTo(-EnergyBolt.speed, 1e-3));
      expect(bolt.damage, 12);
    });

    test('a sentinel backs away when closer than 4 cells', () {
      final sentinel = robot(
        EnemyType.sentinel,
        3.5,
        1.5,
        state: EnemyState.attack,
      );
      Arena(_corridor, enemies: [sentinel]).run(3);
      expect(sentinel.position.x - 1.5, closeTo(4, 0.05));
      expect(math.cos(sentinel.facing), closeTo(-1, 1e-3));
    });
  });

  group('damage', () {
    test('a hurt robot staggers for 0.18 s, then chases', () {
      final scout = robot(EnemyType.scout, 7.5, 1.5, facing: 0)..takeDamage(5);
      final arena = Arena(_corridor, enemies: [scout])
        ..run(1, until: () => scout.state != EnemyState.hurt);
      expect(scout.state, EnemyState.chase);
      expect(arena.elapsed, closeTo(0.18, 0.02));
    });

    test('a light hit from afar alerts a resting or patrolling guardian', () {
      for (final state in [EnemyState.idle, EnemyState.patrol]) {
        final guardian = robot(
          EnemyType.guardian,
          13.5,
          1.5,
          facing: 0,
          state: state,
        )..takeDamage(20);
        final arena = Arena(
          ['################', '#P....#........#', '################'],
          enemies: [guardian],
        )..run(0.5);
        expect(arena.statesVisited, [EnemyState.detect, EnemyState.chase]);
        expect(math.cos(guardian.facing), closeTo(-1, 1e-3));
      }
    });

    test('a light hit leaves a guardian in the middle of a chase', () {
      final guardian = robot(
        EnemyType.guardian,
        8.5,
        1.5,
        state: EnemyState.chase,
      )..takeDamage(20);
      expect(guardian.state, EnemyState.chase);
    });

    test('a hit during the wind-up cancels that strike', () {
      for (final type in EnemyType.values) {
        final enemy = robot(type, 2.5, 1.5, state: EnemyState.attack);
        final arena = Arena(_corridor, enemies: [enemy])..run(0.2);
        enemy.takeDamage(5);
        arena.run(0.25);
        expect(arena.actions, isEmpty, reason: type.name);
        arena.run(2);
        expect(arena.actions, isNotEmpty, reason: type.name);
      }
    });

    test('steady light hits do not keep a guardian from striking', () {
      final guardian = robot(
        EnemyType.guardian,
        2.5,
        1.5,
        state: EnemyState.attack,
      );
      final arena = Arena(_corridor, enemies: [guardian]);
      for (var i = 0; i < 10; i++) {
        arena.run(0.2);
        guardian.takeDamage(1);
      }
      expect(arena.actions, hasLength(1));
    });

    test('a wreck neither moves, strikes nor blocks', () {
      final wreck = robot(EnemyType.scout, 3.5, 1.5)..takeDamage(40);
      final scout = robot(EnemyType.scout, 5.5, 1.5);
      final arena = Arena(_corridor, enemies: [wreck, scout])..run(4);
      expect(wreck.position, Vector2(3.5, 1.5));
      expect(wreck.state, EnemyState.destroyed);
      expect(scout.position.x, lessThan(3));
      expect(arena.actions, isNotEmpty);
    });
  });

  group('keeping apart', () {
    test('robots standing on one another separate', () {
      final enemies = [
        for (final type in EnemyType.values) robot(type, 8.5, 8.5, facing: 0),
      ];
      Arena(openField, enemies: enemies).run(0.5);
      for (final a in enemies) {
        for (final b in enemies.where((b) => b != a)) {
          expect(
            a.position.distanceTo(b.position),
            greaterThan(a.radius + b.radius - 0.02),
          );
        }
      }
    });

    test('a pack still lands strikes and stays out of the player', () {
      final enemies = [
        for (var i = 0; i < 6; i++) robot(EnemyType.scout, 7.5, 2.5 + i),
      ];
      final arena = Arena(
        openField,
        enemies: enemies,
        playerAt: Vector2(4.5, 5.5),
      );
      arena.run(
        6,
        heardShot: true,
        afterEachStep: () {
          for (final enemy in enemies) {
            expect(
              enemy.position.distanceTo(arena.player.position),
              greaterThan(enemy.radius + Player.radius - 1e-3),
            );
          }
        },
      );
      expect(arena.actions.length, greaterThan(12));
    });

    test('a player walking into a robot pushes it back', () {
      final guardian = robot(
        EnemyType.guardian,
        2.6,
        1.5,
        state: EnemyState.attack,
      );
      Arena(_corridor, enemies: [guardian])
        ..player.position = Vector2(2.4, 1.5)
        ..run(_step);
      expect(guardian.position.x, closeTo(3.05, 1e-3));
    });
  });

  group('EnergyBolt', () {
    EnergyBolt boltTowards(Vector2 target) =>
        EnergyBolt.aimed(from: Vector2(1.5, 1.5), at: target, damage: 12);

    test('flies at 7 cells per second', () {
      final bolt = boltTowards(Vector2(5.5, 1.5))
        ..update(0.5, LevelGrid.parse(_corridor));
      expect(bolt.position.x, closeTo(5, 1e-3));
      expect(bolt.spent, isFalse);
    });

    test('is spent at the face of a wall, however long the step', () {
      final bolt = boltTowards(Vector2(5.5, 1.5))
        ..update(2, LevelGrid.parse(_divided));
      expect(bolt.spent, isTrue);
      expect(bolt.position.x, closeTo(3, 1e-3));
      bolt.update(1, LevelGrid.parse(_divided));
      expect(bolt.position.x, closeTo(3, 1e-3));
    });

    test('stops at a wall when a step ends exactly on its face', () {
      final grid = LevelGrid.parse([
        '#########################',
        '#P.......#..............#',
        '#########################',
      ]);
      final bolt = EnergyBolt.aimed(
        from: Vector2(5.5, 1.5),
        at: Vector2(12.5, 1.5),
        damage: 12,
      );
      for (var i = 0; i < 300; i++) {
        bolt.update(0.02, grid);
      }
      expect(bolt.spent, isTrue);
      expect(bolt.position.x, closeTo(9, 1e-3));
    });

    test('stops in a closed doorway, wherever its steps end', () {
      final grid = LevelGrid.parse(['########', '#P..D..#', '########']);
      for (final dt in [0.01, 0.02, 0.035, 0.05]) {
        final bolt = boltTowards(Vector2(6.5, 1.5));
        for (var i = 0; i < 100; i++) {
          bolt.update(dt, grid);
        }
        expect(bolt.position.x, inInclusiveRange(4, 4.51), reason: 'dt $dt');
      }
    });
  });
}
