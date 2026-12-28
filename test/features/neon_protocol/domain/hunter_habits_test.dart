import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/hunter_profile.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/level_definition.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/report_card.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_event.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_world.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/hunter.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/hunter_brain.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player_intent.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/rice_remarks.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/thrown_ball.dart';
import 'package:vector_math/vector_math.dart';

import '../helpers/test_levels.dart';

const double _step = 1 / 60;

GameWorld _worldOf(List<String> rows) =>
    GameWorld(levelOf(rows), random: math.Random(7));

Hunter _the(HunterProfile profile, GameWorld world) =>
    world.hunters.singleWhere((hunter) => hunter.profile == profile);

/// What happened in the [seconds], or until [until] held.
List<GameEvent> _run(
  GameWorld world, {
  double seconds = _step,
  PlayerIntent? intent,
  bool Function()? until,
}) {
  final events = <GameEvent>[];
  final end = world.elapsed + seconds;
  while (world.elapsed < end - _step / 2 && !(until?.call() ?? false)) {
    if (world.status != WorldStatus.running) break;
    world.step(_step, intent ?? PlayerIntent());
    events.addAll(world.takeEvents());
  }
  return events;
}

List<HunterProfile?> _tellersOf(GameEventType type, List<GameEvent> events) => [
  for (final event in events)
    if (event.type == type) event.hunter,
];

void _bounceABall(GameWorld world, {required Vector2 at}) => world.balls.add(
  ThrownBall(from: at, target: at, targetHeight: 0, facing: 0),
);

void main() {
  group('a teacher who sees one of the rivals', () {
    /// The player is shut away, and Mr Stroud looks along at Moose.
    const corridor = [
      '############',
      '#2.......3.#',
      '############',
      '#P##########',
      '############',
    ];

    test('gives him a piece of his mind, and the rival runs for it', () {
      final world = _worldOf(corridor);
      final events = _run(world);
      expect(_the(HunterProfile.stroud, world).state, HunterState.scolding);
      expect(_the(HunterProfile.moose, world).isFleeing, isTrue);
      expect(_tellersOf(GameEventType.toldOff, events), [HunterProfile.stroud]);
      expect(_tellersOf(GameEventType.sentPacking, events), [
        HunterProfile.moose,
      ]);
    });

    test('goes back to his day after a moment, and leaves that rival be for '
        'a while', () {
      final world = _worldOf(corridor);
      final events = _run(world, seconds: HunterBrain.scoldSeconds + 6);
      final teacher = _the(HunterProfile.stroud, world);
      expect(teacher.state, isNot(HunterState.scolding));
      expect(teacher.isAlert, isFalse);
      expect(_tellersOf(GameEventType.toldOff, events), hasLength(1));
    });

    test('never sets about another teacher', () {
      final world = _worldOf(
        corridor.map((row) => row.replaceAll('3', '1')).toList(),
      );
      final events = _run(world, seconds: 2);
      expect(_tellersOf(GameEventType.toldOff, events), isEmpty);
    });

    test('takes him off a player whom he was chasing, which earns the '
        'player credit', () {
      final world = _worldOf(const [
        '############',
        '#2.....3.P.#',
        '############',
      ]);
      _the(HunterProfile.moose, world)
        ..suspicion = 1
        ..seesPlayer = true
        ..enter(HunterState.chasing);
      for (final hunter in world.hunters) {
        hunter.remember();
      }
      _run(world, seconds: 2 * _step);
      expect(_the(HunterProfile.moose, world).isFleeing, isTrue);
      expect(world.rivalsSentPacking, 1);
      expect(world.said, contains(Aside.scolding));
      expect(world.report.extraCredit, contains(ExtraCredit.tellTale));
    });

    group('with the player in a locker on his round', () {
      /// Mr Stroud's round takes him past the locker that the player is in.
      GameWorld withThePlayerHidden() {
        final world = GameWorld(
          levelOf(
            const ['###L########', '#2.P.....3.#', '############'],
            rounds: const {
              HunterProfile.stroud: [
                [(x: 1, y: 1), (x: 3, y: 1)],
              ],
            },
          ),
          random: math.Random(7),
        );
        world.player.hideIn(3, 0, outwards: Vector2(0, 1));
        return world;
      }

      test('has forgotten that he watched him get in by the time he walks '
          'past it', () {
        final world = withThePlayerHidden();
        final teacher = _the(HunterProfile.stroud, world)
          ..sawPlayerHide = true
          ..hasMadeOutPlayer = true
          ..enter(HunterState.searching);
        _run(world);
        expect(teacher.state, HunterState.scolding);
        _run(world, seconds: HunterBrain.scoldSeconds + 10);
        expect(teacher.sawPlayerHide, isFalse);
        expect(teacher.hasMadeOutPlayer, isFalse);
        expect(world.status, WorldStatus.running);
      });

      test('has not made out a player whom he glimpsed as he turned to the '
          'rival', () {
        final world = withThePlayerHidden();
        final teacher = _the(HunterProfile.stroud, world)..suspicion = 0.5;
        world.player.leaveHiding();
        _run(world);
        expect(teacher.state, HunterState.scolding);
        world.player.hideIn(3, 0, outwards: Vector2(0, 1));
        _run(world, seconds: HunterBrain.scoldSeconds + 1);
        expect(teacher.hasMadeOutPlayer, isFalse);
      });
    });

    test('has less notice to spare for the player while he is at it', () {
      double suspicionAfterAMoment({required bool withARival}) {
        final world = _worldOf([
          '############',
          '#2....${withARival ? '3' : '.'}..P.#',
          '############',
        ]);
        _run(world, seconds: 0.5);
        return _the(HunterProfile.stroud, world).suspicion;
      }

      expect(
        suspicionAfterAMoment(withARival: true),
        lessThan(suspicionAfterAMoment(withARival: false) / 2),
      );
    });
  });

  group('Stub, shoved off', () {
    PlayerIntent shoving() => PlayerIntent()..shove = true;

    test('with none of his own near, runs for the nearest of them and '
        'brings him back', () {
      final world = _worldOf(const [
        '#############################',
        '#P5.........................#',
        '#######.#####################',
        '#...........................#',
        '#.........................3.#',
        '#############################',
      ]);
      final stub = _the(HunterProfile.stub, world);
      final moose = _the(HunterProfile.moose, world);
      final events = _run(world, intent: shoving())
        ..addAll(_run(world, seconds: 5, until: () => stub.isFleeing))
        ..addAll(_run(world, seconds: 25, until: () => !stub.isFleeing));
      expect(_tellersOf(GameEventType.wentForHelp, events), [
        HunterProfile.stub,
      ]);
      expect(world.said, contains(Aside.help));
      expect(stub.isAlert, isTrue);
      expect(moose.isAlert, isTrue);
    });

    test('with another of them close by, comes on again by himself', () {
      final world = _worldOf(const [
        '##############',
        '#P5..........#',
        '#.############',
        '#.3..........#',
        '##############',
      ]);
      final stub = _the(HunterProfile.stub, world);
      final events = _run(world, intent: shoving())
        ..addAll(_run(world, seconds: stub.profile.reelSeconds + 0.5));
      expect(_tellersOf(GameEventType.wentForHelp, events), isEmpty);
      expect(stub.isFleeing, isFalse);
    });

    test('staggers for longer than Moose does', () {
      expect(
        HunterProfile.stub.reelSeconds,
        greaterThan(HunterProfile.moose.reelSeconds * 2),
      );
    });
  });

  group('Slink', () {
    /// The player is shut away at the far left.
    const yard = ['##############', '#P#...4......#', '##############'];

    test('turns to a noise far off, and stays where he is', () {
      final world = _worldOf(yard);
      final slink = world.hunters.single..facing = math.pi;
      _bounceABall(world, at: Vector2(12.5, 1.5));
      final events = _run(
        world,
        seconds: 5,
        until: () => slink.state == HunterState.lookingAround,
      );
      final from = slink.position.clone();
      events.addAll(_run(world, seconds: 1.5));
      expect(_tellersOf(GameEventType.heardSomething, events), [
        HunterProfile.slink,
      ]);
      expect(slink.position, from);
      expect(math.cos(slink.facing), greaterThan(0.5));
    });

    test('walks over to one that is near', () {
      final world = _worldOf(yard);
      final slink = world.hunters.single;
      final from = slink.position.clone();
      _bounceABall(world, at: Vector2(9.5, 1.5));
      _run(world, seconds: 1);
      expect(slink.position.x, greaterThan(from.x + 0.5));
    });

    test('keeps his distance from a player whom he is shooting at', () {
      final world = _worldOf(const [
        '##############',
        '#4..........P#',
        '##############',
      ]);
      final slink = world.hunters.single;
      _run(world, seconds: 30, until: () => world.player.health < 100);
      _run(world, seconds: 2);
      expect(
        slink.position.distanceTo(world.player.position),
        greaterThan(slink.profile.keepsBack - 0.3),
      );
    });

    test('stands in front of a locker that he saw the player get into, and '
        'goes away in the end', () {
      final world = _worldOf(const [
        '##########L####',
        '#4........P#..#',
        '###############',
      ]);
      final slink = world.hunters.single
        ..position = Vector2(6.5, 1.5)
        ..facing = 0;
      _run(world, seconds: 5, until: () => HunterBrain.hasSpottedPlayer(slink));
      world.player.angle = -math.pi / 2;
      _run(world, intent: PlayerIntent()..interact = true);
      expect(world.player.isHiding, isTrue);
      expect(slink.sawPlayerHide, isTrue);
      _run(world, seconds: 40, until: () => !slink.isAlert);
      expect(world.status, WorldStatus.running);
      expect(world.player.isHiding, isTrue);
      expect(world.player.health, Player.fullHealth);
    });
  });

  group('how thoroughly a hunter looks', () {
    /// In the locker at (3, 0), with a hunter who has lost the scent beside
    /// two lockers.
    GameWorld hiddenFrom(String hunter, {required bool hasMadeOutPlayer}) {
      final world = _worldOf([
        '###L#L#####',
        '#P......$hunter.#',
        '###########',
      ]);
      world.player
        ..position = Vector2(3.5, 1.5)
        ..hideIn(3, 0, outwards: Vector2(0, 1));
      world.hunters.single
        ..position.setValues(6.5, 1.5)
        ..hasMadeOutPlayer = hasMadeOutPlayer
        ..enter(HunterState.lookingAround);
      return world;
    }

    int placesCheckedBy(String hunter, {required bool hasMadeOutPlayer}) {
      final world = hiddenFrom(hunter, hasMadeOutPlayer: hasMadeOutPlayer);
      final events = <GameEvent>[];
      while (world.elapsed < 45 && world.status == WorldStatus.running) {
        events.addAll(
          _run(world, intent: PlayerIntent()..holdBreath = world.isListenedFor),
        );
      }
      expect(world.status, WorldStatus.running);
      return _tellersOf(GameEventType.checksHidingPlace, events).length;
    }

    test('Moose looks into no hiding place, though he knows the player is '
        'about', () {
      expect(placesCheckedBy('3', hasMadeOutPlayer: true), 0);
    });

    test('Mr Stroud looks into one, if he has made the player out', () {
      expect(placesCheckedBy('2', hasMadeOutPlayer: true), 1);
      expect(placesCheckedBy('2', hasMadeOutPlayer: false), 0);
    });

    test('Dr Grimsby looks into two, on no more than a hunch', () {
      expect(placesCheckedBy('1', hasMadeOutPlayer: false), 2);
    });

    test('a player who breathes with an ear at his door is found by that', () {
      final world = hiddenFrom('1', hasMadeOutPlayer: false);
      _run(world, seconds: 45);
      expect(world.status, WorldStatus.caught);
    });

    test('the Head listens for longer than Stub dares to', () {
      expect(
        HunterProfile.grimsby.listenSeconds,
        greaterThan(HunterProfile.stub.listenSeconds * 2),
      );
    });
  });

  test('the Head does not bend down to a player under a desk, even in a '
      'chase, and Rice says so once', () {
    final world = _worldOf(const [
      '#########',
      '#P......#',
      '#...t...#',
      '#.......#',
      '#########',
    ]);
    world.player.position = Vector2(4.95, 2.9);
    world.step(_step, PlayerIntent()..crawl = true);
    expect(world.player.isTuckedUnder, isTrue);
    world.hunters.add(
      Hunter(
          profile: HunterProfile.grimsby,
          position: Vector2(2.5, 2.5),
          grid: world.grid,
        )
        ..suspicion = 1
        ..route.rebuild(4, 2)
        ..enter(HunterState.chasing),
    );
    _run(world, seconds: 8, intent: PlayerIntent()..crawl = true);
    expect(world.status, WorldStatus.running);
    expect(world.said, contains(Aside.underADesk));
  });

  group('a hunter with somewhere to be first', () {
    final level = levelOf(
      const [
        '############',
        '#2.........#',
        '#..........#',
        '############',
        '#P##########',
        '############',
      ],
      rounds: const {
        HunterProfile.stroud: [
          [(x: 1, y: 1), (x: 1, y: 2)],
        ],
      },
      firstStops: const {
        HunterProfile.stroud: [(x: 9, y: 1), (x: 9, y: 2)],
      },
    );

    Cell cellOf(Hunter hunter) =>
        (x: hunter.position.x.floor(), y: hunter.position.y.floor());

    test('goes there once, and then takes up his round', () {
      final world = GameWorld(level, random: math.Random(7));
      final hunter = world.hunters.single;
      final rests = <Cell>[];
      while (rests.length < 4 && world.elapsed < 60) {
        _run(
          world,
          seconds: 30,
          until: () => hunter.state != HunterState.waiting,
        );
        _run(
          world,
          seconds: 30,
          until: () => hunter.state == HunterState.waiting,
        );
        rests.add(cellOf(hunter));
      }
      expect(rests.take(2), level.firstStops[HunterProfile.stroud]);
      expect(
        level.rounds[HunterProfile.stroud]!.single,
        containsAll(rests.skip(2)),
      );
      expect(hunter.firstStops, isEmpty);
    });
  });

  test('each of the five stands and looks about him in his own way', () {
    final rests = {
      for (final hunter in HunterProfile.values)
        (hunter.shortestRest, hunter.longestRest, hunter.scanArc),
    };
    expect(rests, hasLength(HunterProfile.values.length));
    for (final hunter in HunterProfile.values) {
      expect(hunter.longestRest, greaterThan(hunter.shortestRest));
    }
  });
}
