import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/hunter_profile.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/level_definition.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_event.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_world.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/hunter.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player_intent.dart';
import 'package:vector_math/vector_math.dart';

import '../helpers/test_levels.dart';

const double _step = 1 / 60;

GameWorld worldOf(List<String> rows) =>
    GameWorld(levelOf(rows), random: math.Random(7));

/// Runs until [until] holds and returns the seconds that took.
double secondsUntil(
  GameWorld world,
  bool Function() until, {
  PlayerIntent? intent,
  double limit = 30,
}) {
  final start = world.elapsed;
  while (!until()) {
    if (world.elapsed - start > limit) fail('It never happened');
    world.step(_step, intent ?? PlayerIntent());
  }
  return world.elapsed - start;
}

void main() {
  const hall = [
    '##############',
    '#4..........P#',
    '##############',
  ];

  test('a hunter in front of the player soon makes them out and runs', () {
    final world = worldOf(hall);
    final seconds = secondsUntil(world, () => world.hunters.single.isChasing);
    expect(seconds, inInclusiveRange(1, 4));
    expect(world.status, WorldStatus.running);
    expect(world.awareness, Awareness.chased);
  });

  group('a chase', () {
    test('begins with a shout and ends where he gets hold of the player', () {
      final world = worldOf(
        hall.map((row) => row.replaceAll('4', '5')).toList(),
      );
      final events = <GameEventType>[];
      while (world.status == WorldStatus.running) {
        world.step(_step, PlayerIntent());
        events.addAll(world.takeEvents().map((event) => event.type));
      }
      final hunter = world.hunters.single;
      expect(
        events.where((event) => event == GameEventType.chaseBegan),
        hasLength(1),
      );
      expect(hunter.position.distanceTo(world.player.position), lessThan(1));
    });

    test('is lost by a player who runs', () {
      final world = worldOf([
        '#' * 40,
        '#4${'.' * 9}P${'.' * 27}#',
        '#' * 40,
      ]);
      final hunter = world.hunters.single;
      secondsUntil(world, () => hunter.isChasing);
      double gap() => hunter.position.distanceTo(world.player.position);
      final atFirst = gap();
      world.player.angle = 0;
      final running = PlayerIntent()
        ..forward = 1
        ..run = true;
      for (var i = 0; i < 4 * 60; i++) {
        world.step(_step, running);
      }
      expect(world.status, WorldStatus.running);
      expect(gap(), greaterThan(atFirst));
    });

    test('nobody runs as fast as the player does', () {
      for (final hunter in HunterProfile.values) {
        expect(
          hunter.chaseSpeed,
          inExclusiveRange(hunter.searchSpeed, Pace.run.speed),
          reason: hunter.fullName,
        );
      }
    });

    test('is given up where he last knew the player to be', () {
      final world = worldOf(['######', '#1#.P#', '#.#..#', '######']);
      final hunter = world.hunters.single
        ..suspicion = 1
        ..enter(HunterState.chasing)
        ..route.rebuild(1, 2);
      secondsUntil(world, () => hunter.state == HunterState.lookingAround);
      expect(hunter.position.y, greaterThan(2));
      secondsUntil(world, () => !hunter.isAlert);
    });
  });

  test('creeping buys time and running costs it', () {
    double secondsAt(void Function(PlayerIntent intent) choosePace) {
      final world = worldOf(hall);
      final intent = PlayerIntent()..forward = 0.001;
      choosePace(intent);
      return secondsUntil(
        world,
        () => world.hunters.single.suspicion >= 0.4,
        intent: intent,
      );
    }

    final walking = secondsAt((_) {});
    expect(secondsAt((intent) => intent.creep = true), greaterThan(walking));
    expect(secondsAt((intent) => intent.run = true), lessThan(walking));
  });

  test('nobody sees behind himself or through a wall', () {
    final behind = worldOf(hall);
    behind.hunters.single.facing = math.pi;
    behind.step(_step, PlayerIntent());
    expect(behind.hunters.single.seesPlayer, isFalse);

    final beyondWall = worldOf(['######', '#1#.P#', '#.#..#', '######'])
      ..step(_step, PlayerIntent());
    expect(beyondWall.hunters.single.seesPlayer, isFalse);
  });

  test('suspicion fades once the player is out of sight', () {
    final world = worldOf(['######', '#1#.P#', '#.#..#', '######']);
    world.hunters.single.suspicion = 0.3;
    secondsUntil(world, () => world.hunters.single.suspicion == 0, limit: 3);
  });

  group('each hunter looks in his own way:', () {
    bool seesAcrossTheHall(String hunter) {
      final world = worldOf([
        '##############',
        '#$hunter..........P#',
        '##############',
      ])..step(_step, PlayerIntent());
      return world.hunters.single.seesPlayer;
    }

    test('Slink makes the player out from far further off than Moose', () {
      expect(seesAcrossTheHall('4'), isTrue);
      expect(seesAcrossTheHall('3'), isFalse);
    });

    test('Dr Grimsby notices more to his side than Mr Stroud', () {
      bool seesToTheSide(String hunter) {
        final world = worldOf([
          '#######',
          '#$hunter....#',
          '#.....#',
          '#.....#',
          '#.....#',
          '#..P..#',
          '#######',
        ])..step(_step, PlayerIntent());
        return world.hunters.single.seesPlayer;
      }

      expect(seesToTheSide('1'), isTrue);
      expect(seesToTheSide('2'), isFalse);
    });

    /// The first hunter faces the player. The second stands round a corner.
    ({List<GameEventType> events, Hunter other}) afterBeingSeenBy(
      String first, {
      required String withAroundTheCorner,
    }) {
      final world = worldOf([
        '##############',
        '#$first....P..#...#',
        '#........#...#',
        '#........#$withAroundTheCorner..#',
        '#............#',
        '##############',
      ]);
      final events = <GameEventType>[];
      for (var i = 0; i < 90; i++) {
        world.step(_step, PlayerIntent());
        events.addAll(world.takeEvents().map((event) => event.type));
      }
      return (events: events, other: world.hunters.last);
    }

    test('Stub shouts for the others as he comes over to look', () {
      final (:events, :other) = afterBeingSeenBy('5', withAroundTheCorner: '3');
      expect(
        events.where((type) => type == GameEventType.shouted),
        hasLength(1),
      );
      expect(other.isAlert, isTrue);
    });

    test('Mr Stroud blows his whistle', () {
      final (:events, :other) = afterBeingSeenBy('2', withAroundTheCorner: '1');
      expect(events, contains(GameEventType.whistleBlown));
      expect(other.isAlert, isTrue);
    });

    test('Mr Stroud blows it too when he heard the player first', () {
      final world = worldOf(
        hall.map((row) => row.replaceAll('4', '2')).toList(),
      );
      world.hunters.single.facing = math.pi;
      world.player.angle = math.pi;
      final running = PlayerIntent()
        ..forward = 1
        ..run = true;
      final events = <GameEventType>[];
      var heardFirst = false;
      while (world.status == WorldStatus.running) {
        world.step(_step, running);
        events.addAll(world.takeEvents().map((event) => event.type));
        final hunter = world.hunters.single;
        heardFirst |= hunter.isAlert && !hunter.seesPlayer;
      }
      expect(heardFirst, isTrue);
      expect(
        events.where((type) => type == GameEventType.whistleBlown),
        hasLength(1),
      );
    });

    test('Mr Stroud also whistles when a noise had him searching already', () {
      final world = worldOf(['##########', '#2......P#', '##########']);
      final stroud = world.hunters.single
        ..facing = math.pi
        ..route.rebuild(8, 1)
        ..enter(HunterState.searching);
      final events = <GameEventType>[];
      secondsUntil(world, () {
        events.addAll(world.takeEvents().map((event) => event.type));
        return world.status == WorldStatus.caught;
      });
      expect(stroud.isAlert, isTrue);
      expect(
        events.where((type) => type == GameEventType.whistleBlown),
        hasLength(1),
      );
    });

    test('Mr Stroud whistles once a hunt, and again on the next', () {
      final world = worldOf(['##########', '#2......P#', '##########']);
      final stroud = world.hunters.single;
      int whistlesUntil(bool Function() until) {
        var whistles = 0;
        secondsUntil(world, () {
          whistles += world
              .takeEvents()
              .where((event) => event.type == GameEventType.whistleBlown)
              .length;
          return until();
        });
        return whistles;
      }

      bool isSpotted() => world.awareness == Awareness.spotted;

      expect(whistlesUntil(isSpotted), 1);
      stroud.facing = math.pi;
      expect(whistlesUntil(() => !isSpotted()), 0);
      expect(whistlesUntil(isSpotted), 0);

      stroud
        ..suspicion = 0
        ..enter(HunterState.waiting);
      expect(whistlesUntil(isSpotted), 1);
    });

    test('Moose keeps it to himself', () {
      final (:events, :other) = afterBeingSeenBy('3', withAroundTheCorner: '5');
      expect(events, isNot(contains(GameEventType.shouted)));
      expect(events, isNot(contains(GameEventType.whistleBlown)));
      expect(other.isAlert, isFalse);
    });
  });

  test('hunters are heard walking only within earshot', () {
    final world = worldOf([
      '##############',
      '#2...........#',
      '############.#',
      '#P#..........#',
      '#.#.########.#',
      '#.#..........#',
      '#.############',
      '#2...........#',
      '##############',
    ]);
    double distanceTo(Vector2 position) =>
        position.distanceTo(world.player.position);
    var footsteps = 0;
    for (var i = 0; i < 60 * 40; i++) {
      world.step(_step, PlayerIntent());
      for (final event in world.takeEvents()) {
        if (event.type != GameEventType.footstep) continue;
        footsteps++;
        expect(distanceTo(event.position), lessThan(7.1));
      }
    }
    final strides = world.hunters
        .map((hunter) => hunter.walked ~/ Hunter.stride)
        .toList();
    expect(strides, everyElement(greaterThan(3)));
    expect(footsteps, inExclusiveRange(0, strides.reduce((a, b) => a + b)));
  });

  group('hearing', () {
    const besideWall = [
      '##########',
      '#P.......#',
      '########.#',
      '#1.......#',
      '##########',
    ];

    test('running draws him over, and creeping does not', () {
      for (final (isRunning, isHeard) in [(true, true), (false, false)]) {
        final world = worldOf(besideWall);
        final intent = PlayerIntent()
          ..forward = 1
          ..run = isRunning
          ..creep = !isRunning;
        for (var i = 0; i < 20; i++) {
          world.step(_step, intent);
        }
        expect(world.hunters.single.isAlert, isHeard);
      }
    });

    test('he looks around where he heard it, then goes back', () {
      final world = worldOf(besideWall);
      world.player.balls = 1;
      world.step(_step, PlayerIntent()..throwBall = true);
      final hunter = world.hunters.single;
      bool isOver() => world.status != WorldStatus.running;
      secondsUntil(
        world,
        () => isOver() || hunter.state == HunterState.lookingAround,
      );
      final ball = world.pickups.single;
      expect(hunter.position.distanceTo(ball.position), lessThan(1));
      secondsUntil(
        world,
        () => isOver() || hunter.state == HunterState.patrolling,
      );
      expect(world.status, WorldStatus.running);
    });
  });

  group('patrols', () {
    test('go through shut doors, which are heard to open', () {
      final world = worldOf([
        '###########',
        '#1..D.....#',
        '#####.#####',
        '#P#########'.replaceRange(4, 5, '#'),
        '###########',
      ]);
      final opened = <GameEventType>[];
      for (var i = 0; i < 60 * 60 && opened.isEmpty; i++) {
        world.step(_step, PlayerIntent());
        opened.addAll(
          world
              .takeEvents()
              .map((event) => event.type)
              .where((type) => type == GameEventType.doorOpened),
        );
      }
      expect(opened, isNotEmpty);
    });

    test('never walk into walls, with footsteps to be heard', () {
      final world = worldOf([
        '############',
        '#1..H......#',
        '#.H.H.HHH..#',
        '#.H...H.H..#',
        '#...H......#',
        '########.###',
        '#P##########',
        '############',
      ]);
      final hunter = world.hunters.single;
      var footsteps = 0;
      for (var i = 0; i < 60 * 80; i++) {
        world.step(_step, PlayerIntent());
        footsteps += world
            .takeEvents()
            .where((event) => event.type == GameEventType.footstep)
            .length;
        expect(
          world.grid.blocks(
            hunter.position.x.floor(),
            hunter.position.y.floor(),
          ),
          isFalse,
        );
      }
      expect(footsteps, greaterThan(10));
    });
  });

  group('a hunter with a round', () {
    const round = [(x: 9, y: 3), (x: 3, y: 9), (x: 9, y: 9)];

    /// The open field, with the player shut away in the corner of it.
    final field = [
      openField.first,
      '#P#........#',
      '##.........#',
      '#........2.#',
      ...openField.skip(4),
    ];

    GameWorld worldWithRound() => GameWorld(
      levelOf(
        field,
        rounds: const {
          HunterProfile.stroud: [round],
        },
        detention: (x: 1, y: 1),
      ),
      random: math.Random(7),
    );

    Cell cellOf(Hunter hunter) =>
        (x: hunter.position.x.floor(), y: hunter.position.y.floor());

    Cell nextRestOf(GameWorld world) {
      final hunter = world.hunters.single;
      secondsUntil(world, () => hunter.state == HunterState.patrolling);
      secondsUntil(world, () => hunter.state == HunterState.waiting);
      return cellOf(hunter);
    }

    test('visits its stops in order, for ever', () {
      final world = worldWithRound();
      expect(
        [for (var rest = 0; rest < 7; rest++) nextRestOf(world)],
        [...round, ...round, round.first],
      );
    });

    test('rests at each stop', () {
      final world = worldWithRound();
      final hunter = world.hunters.single;
      for (final stop in round) {
        expect(nextRestOf(world), stop);
        final walked = hunter.walked;
        final seconds = secondsUntil(
          world,
          () => hunter.state == HunterState.patrolling,
        );
        expect(
          seconds,
          inInclusiveRange(
            hunter.profile.shortestRest - 0.1,
            hunter.profile.longestRest + 0.1,
          ),
        );
        expect(hunter.walked, walked);
      }
    });

    test('goes round without a change of mind', () {
      final world = worldWithRound();
      for (var rest = 0; rest < 4; rest++) {
        nextRestOf(world);
      }
      expect(
        world.takeEvents().map((event) => event.type).toSet(),
        everyElement(
          isIn([GameEventType.footstep, GameEventType.muttered]),
        ),
      );
    });

    group('rejoins at the nearest stop', () {
      /// He is due at the second stop, but ends up close to the third.
      GameWorld worldWithHunterNearTheLastStop() {
        final world = worldWithRound();
        expect(nextRestOf(world), round.first);
        world.hunters.single.position = Vector2(8.5, 8.5);
        return world;
      }

      void expectToRejoin(GameWorld world) {
        expect(nextRestOf(world), round.last);
        expect(nextRestOf(world), round.first);
      }

      for (final state in [HunterState.chasing, HunterState.searching]) {
        test('after ${state.name}', () {
          final world = worldWithHunterNearTheLastStop();
          world.hunters.single
            ..route.rebuild(8, 8)
            ..enter(state);
          expectToRejoin(world);
        });
      }

      test('after a stun', () {
        final world = worldWithHunterNearTheLastStop();
        world.hunters.single.enter(HunterState.stunned);
        expectToRejoin(world);
      });

      test('after being sent back', () {
        final world = worldWithHunterNearTheLastStop();
        world.hunters.single.facing = math.pi;
        world.player.position = Vector2(6.5, 8.5);
        secondsUntil(world, () => world.detentions == 1);
        expect(cellOf(world.hunters.single), round.first);
        expect(nextRestOf(world), round.first);
        expect(nextRestOf(world), round[1]);
      });
    });
  });
}
