import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/hunter_profile.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/level_area.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/level_definition.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/level_dressing.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/message.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/pickup_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/report_card.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/tile_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/weapon.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/attacks.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/checkpoint.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_event.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_world.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/haze.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/hunter.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/hunter_brain.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/pickup.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player_intent.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/rice_remarks.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/thrown_ball.dart';
import 'package:vector_math/vector_math.dart';

import '../helpers/test_levels.dart';

const double _step = 1 / 60;

List<GameEvent> eventsOf(
  GameWorld world, {
  double seconds = _step,
  PlayerIntent? intent,
}) {
  final held = intent ?? PlayerIntent();
  final events = <GameEvent>[];
  for (var i = 0; i < (seconds / _step).round(); i++) {
    world.step(_step, held);
    events.addAll(world.takeEvents());
  }
  return events;
}

List<GameEventType> run(
  GameWorld world, {
  double seconds = _step,
  PlayerIntent? intent,
}) => eventsOf(
  world,
  seconds: seconds,
  intent: intent,
).map((event) => event.type).toList();

List<HunterProfile?> tellersOf(
  GameEventType type,
  List<GameEvent> events,
) => [
  for (final event in events)
    if (event.type == type) event.hunter,
];

/// Has everybody after the player already, so that nobody is startled to walk
/// into him, and plays a step.
List<GameEventType> seize(GameWorld world) {
  for (final hunter in world.hunters) {
    hunter.enter(HunterState.chasing);
  }
  return run(world);
}

PlayerIntent interacting() => PlayerIntent()..interact = true;

void main() {
  group('what the player is told', () {
    const rows = ['#######', '#P.k.1#', '#######'];

    test('the objective has a short form where the level gives one', () {
      const phone = Errand(
        item: PickupType.keys,
        objective: 'Take your keys back from the staff room',
        title: 'Get your keys',
        reply: Message('Rice', 'Got them.'),
      );
      final world = GameWorld(levelOf(rows, errands: [phone]));
      expect(world.objectiveTitle, 'Get your keys');
      expect(GameWorld(levelOf(rows)).objectiveTitle, 'Find the keys');
    });

    test('the place is the area that the player stands in', () {
      final world = GameWorld(
        const LevelDefinition(
          name: 'Two halves',
          briefing: '',
          debriefing: '',
          exit: 'door',
          errands: [findKeys],
          theme: LevelTheme.playground,
          rows: rows,
          areas: [
            LevelArea(
              'West end',
              AreaKind.hallway,
              left: 0,
              top: 0,
              right: 2,
              bottom: 2,
            ),
          ],
        ),
      );
      expect(world.location, 'West end');
      world.player.position = Vector2(4.5, 1.5);
      expect(world.location, isNull);
    });

    test('nobody has noticed until somebody grows suspicious', () {
      final world = GameWorld(levelOf(rows));
      final hunter = world.hunters.single;
      expect(world.awareness, Awareness.unnoticed);
      hunter.suspicion = 0.1;
      expect(world.awareness, Awareness.suspicious);
      hunter
        ..suspicion = 0
        ..enter(HunterState.searching);
      expect(world.awareness, Awareness.suspicious);
    });

    test('the player is spotted once a hunter who sees them comes over', () {
      final world = GameWorld(levelOf(rows));
      world.hunters.single
        ..seesPlayer = true
        ..suspicion = HunterBrain.curiosity;
      expect(world.awareness, Awareness.spotted);
    });
  });

  group('errands', () {
    test('open the way out once they are all done', () {
      final world = GameWorld(levelOf(['########', '#P..k.X#', '########']));
      expect(world.objective, 'Find the keys');
      expect(world.isExitOpen, isFalse);
      walkTo(world, x: 4.5);
      expect(
        world.takeEvents().map((event) => event.type),
        containsAllInOrder([
          GameEventType.itemTaken,
          GameEventType.exitOpened,
        ]),
      );
      expect(world.objective, 'Get to the back door');
      walkTo(world, x: 6.5);
      expect(world.status, WorldStatus.escaped);
    });

    test('keep the way out shut until then', () {
      final world = GameWorld(levelOf(['########', '#kPX...#', '########']));
      walkTo(world, x: 3.5);
      run(world);
      expect(world.status, WorldStatus.running);
    });

    test('may be done in any order, each with its own reply', () {
      const call = Errand(
        item: PickupType.phone,
        objective: 'Take a phone',
        reply: Message('Mrs Kaur', 'Not in there.'),
      );
      final world = GameWorld(
        levelOf(['######', '#P.p.#', '######'], errands: [findKeys, call]),
      );
      walkTo(world, x: 3.5);
      expect(world.message, call.reply);
      expect(world.objective, findKeys.objective);
      run(world, seconds: 9);
      expect(world.message, isNull);
    });
  });

  group('a player on the open gate', () {
    GameWorld heldOnTheGateBy(List<HunterProfile> holders) {
      final world = GameWorld(levelOf(['#####', '#PkX#', '#####']))
        ..remainingErrands.clear()
        ..player.position = Vector2(3.5, 1.5);
      for (final holder in holders) {
        world.hunters.add(
          Hunter(
            profile: holder,
            position: Vector2(3.1, 1.5),
            grid: world.grid,
          ),
        );
      }
      return world;
    }

    test('gets out though a rival is touching him', () {
      final world = heldOnTheGateBy([HunterProfile.moose]);
      run(world);
      expect(world.status, WorldStatus.escaped);
    });

    test('does not get past a teacher, whoever else has hold of him', () {
      final world = heldOnTheGateBy([
        HunterProfile.moose,
        HunterProfile.grimsby,
      ]);
      seize(world);
      expect(world.status, WorldStatus.caught);
      expect(world.caughtBy, HunterProfile.grimsby);
    });

    test('is in detention, not out, when a teacher gives him one', () {
      final world =
          GameWorld(
              levelOf(
                ['#######', '#PkX#.#', '#######'],
                detention: (x: 5, y: 1),
              ),
            )
            ..remainingErrands.clear()
            ..player.position = Vector2(3.5, 1.5);
      world.hunters.add(
        Hunter(
          profile: HunterProfile.stroud,
          position: Vector2(3.1, 1.5),
          grid: world.grid,
        ),
      );
      seize(world);
      expect((world.status, world.detentions), (WorldStatus.running, 1));
      expect(world.player.position, Vector2(5.5, 1.5));
    });

    test('is caught, not out, when a blow finishes him', () {
      final world = heldOnTheGateBy([HunterProfile.moose]);
      world.player.health = 1;
      world.hunters.single
        ..enter(HunterState.chasing)
        ..windUp = _step / 2;
      run(world);
      expect(world.status, WorldStatus.caught);
      expect(world.caughtBy, HunterProfile.moose);
    });
  });

  group('hiding', () {
    const beside = ['#####', '#P.L#', '#####'];

    test('keeps the name of the place that he got in from', () {
      final world = GameWorld(
        levelOf(
          beside,
          areas: const [
            LevelArea(
              'Hall',
              AreaKind.hall,
              left: 0,
              top: 0,
              right: 2,
              bottom: 2,
            ),
            LevelArea(
              'Corridor',
              AreaKind.hallway,
              left: 3,
              top: 0,
              right: 4,
              bottom: 2,
            ),
          ],
        ),
      );
      walkTo(world, x: 2.5);
      world.player.angle = 0;
      run(world, intent: interacting());
      expect(world.player.isHiding, isTrue);
      expect(world.location, 'Hall');
    });

    GameWorld hidden() {
      final world = GameWorld(levelOf(beside));
      walkTo(world, x: 2.5);
      world.player.angle = 0;
      expect(world.availableInteraction, Interaction.hide);
      expect(run(world, intent: interacting()), contains(GameEventType.hidden));
      return world;
    }

    test('looks out of the locker, and coming out goes back', () {
      final world = hidden();
      expect(world.player.isHiding, isTrue);
      expect(math.cos(world.player.angle), closeTo(-1, 1e-6));
      expect(world.availableInteraction, Interaction.leaveHiding);

      run(world, seconds: 1, intent: PlayerIntent()..forward = 1);
      expect(world.player.position.x, greaterThan(3));

      run(world, intent: interacting());
      expect(world.player.isHiding, isFalse);
      expect(world.player.position.x, closeTo(2.5, 0.1));
    });

    test('looks out of the face he went in by, not into the next locker', () {
      final world = GameWorld(
        levelOf(['######', '##LL##', '#P...#', '######']),
      );
      world.player
        ..position = Vector2(2.3, 2.3)
        ..angle = math.atan2(-0.3, 1);
      run(world, intent: interacting());
      expect(world.player.isHiding, isTrue);
      expect(world.player.position.x.floor(), 3);
      expect(math.sin(world.player.angle), closeTo(1, 1e-6));
    });

    test('looks out of the side that the player got in by', () {
      final world = GameWorld(
        levelOf(['######', '#P...#', '#.LL.#', '#....#', '######']),
      );
      world.player
        ..position = Vector2(2.3, 1.75)
        ..angle = math.atan2(0.25, 0.8);
      run(world, intent: interacting());
      expect(world.player.position.x, closeTo(3.5, 1e-3));
      expect(world.player.position.y, closeTo(2.1, 1e-3));
      expect(world.player.angle, closeTo(-math.pi / 2, 1e-6));
    });

    test('nobody sees a hidden player', () {
      final world = GameWorld(levelOf(['########', '#1....PL', '########']))
        ..hunters.single.facing = math.pi
        ..player.angle = 0;
      run(world, intent: interacting());
      world.hunters.single.facing = 0;
      run(world, seconds: 20);
      expect(world.player.isHiding, isTrue);
      expect(world.status, WorldStatus.running);
    });

    test('is no use in front of a hunter who is already suspicious', () {
      final world = GameWorld(levelOf(['########', '#1....PL', '########']))
        ..player.angle = 0;
      while (world.hunters.single.suspicion < 0.5) {
        run(world);
      }
      run(world, intent: interacting());
      expect(world.player.isHiding, isTrue);
      run(world, seconds: 10);
      expect(world.status, WorldStatus.caught);
    });

    test('works on a hunter whom a noise draws away from it', () {
      final world = GameWorld(
        levelOf([
          '##########',
          '#........#',
          '#........#',
          '#........#',
          '#........#',
          '#........#',
          '#........#',
          '#4......PL',
          '##########',
        ]),
      );
      final hunter = world.hunters.single;
      while (hunter.suspicion < 0.5) {
        run(world);
      }
      world.player
        ..balls = 1
        ..angle = -math.pi / 2;
      run(world, intent: PlayerIntent()..throwBall = true);
      world.player.angle = 0;
      run(world, intent: interacting());
      expect(hunter.sawPlayerHide, isTrue);
      while (hunter.state != HunterState.lookingAround &&
          world.status == WorldStatus.running) {
        run(world);
      }
      expect(hunter.position.distanceTo(world.player.position), greaterThan(3));
      expect(world.status, WorldStatus.running);
    });

    test('is no use when stepping up to it in plain sight', () {
      final world = GameWorld(
        levelOf(['###########', '#1.......P#', '#########L#', '###########']),
      );
      while (world.hunters.single.suspicion < 0.5) {
        run(world);
      }
      world.player
        ..position = Vector2(8.99, 1.6)
        ..angle = 0.9;
      final steppingUp = interacting()
        ..forward = 1
        ..creep = true;
      run(world, intent: steppingUp);
      expect(world.player.isHiding, isTrue);
      run(world, seconds: 12);
      expect(world.status, WorldStatus.caught);
    });
  });

  group('a door', () {
    const rows = [
      '#########',
      '#4..D...#',
      '#####P###',
      '#########',
    ];

    test('that a hunter opens is not blamed on a player close by', () {
      final world = GameWorld(levelOf(rows));
      final hunter = world.hunters.single
        ..route.rebuild(6, 1)
        ..enter(HunterState.patrolling);
      while (!run(world).contains(GameEventType.doorOpened)) {}
      run(world);
      expect(hunter.seesPlayer, isFalse);
      expect(hunter.isAlert, isFalse);
    });

    test('that the player opens is heard, unless they creep', () {
      for (final creeps in [false, true]) {
        final world = GameWorld(levelOf(rows))
          ..player.position = Vector2(5.5, 1.5)
          ..player.angle = math.pi;
        final opening = interacting()..creep = creeps;
        expect(run(world, intent: opening), contains(GameEventType.doorOpened));
        expect(world.hunters.single.isAlert, !creeps);
      }
    });
  });

  group('a hunter who watched the player hide', () {
    const lockerInTheHall = [
      '##########L###',
      '#4........P..#',
      '##############',
    ];

    GameWorld hiddenAfterThrowingABall() {
      final world = GameWorld(levelOf(lockerInTheHall));
      world.player.balls = 1;
      while (world.hunters.single.suspicion < 0.45) {
        run(world);
      }
      world.player
        ..angle = math.pi
        ..pitch = -0.3;
      run(world, intent: PlayerIntent()..throwBall = true);
      world.player.angle = -math.pi / 2;
      run(world, intent: interacting());
      expect(world.player.isHiding, isTrue);
      return world;
    }

    test('does not catch him where a ball lands instead', () {
      final world = hiddenAfterThrowingABall();
      final events = run(world, seconds: 10);
      expect(events, contains(GameEventType.ballBounced));
      expect(world.status, WorldStatus.running);
    });

    test('forgets it once the player has come out', () {
      final world = hiddenAfterThrowingABall();
      run(world, intent: interacting());
      expect(world.hunters.single.sawPlayerHide, isFalse);
    });
  });

  group('a door', () {
    const sealedOff = [
      '###########',
      '#1..D.....#',
      '###########',
      '####P######',
      '###########',
    ];

    test('that a hunter opens is not taken for the player', () {
      final world = GameWorld(levelOf(sealedOff), random: math.Random(7));
      world.player.position = Vector2(4.5, 3.3);
      final events = <GameEventType>[];
      for (var second = 0; second < 60; second++) {
        events.addAll(run(world, seconds: 1));
        expect(world.hunters.single.isAlert, isFalse);
      }
      expect(events, contains(GameEventType.doorOpened));
    });

    const outOfSight = [
      '########',
      '#.PD...#',
      '######.#',
      '######2#',
      '########',
    ];

    bool isHeardOpeningTheDoor(PlayerIntent intent) {
      final world = GameWorld(levelOf(outOfSight));
      world.hunters.single.facing = math.pi / 2;
      world.player.angle = 0;
      final events = run(world, intent: intent..interact = true);
      expect(events, contains(GameEventType.doorOpened));
      return world.hunters.single.isAlert;
    }

    test('that the player opens is heard, unless he keeps low', () {
      expect(isHeardOpeningTheDoor(PlayerIntent()), isTrue);
      expect(isHeardOpeningTheDoor(PlayerIntent()..creep = true), isFalse);
      expect(isHeardOpeningTheDoor(PlayerIntent()..crawl = true), isFalse);
    });
  });

  group('the ball', () {
    test('is picked up, thrown, heard and left to pick up again', () {
      final world = GameWorld(
        levelOf(['###########', '#Pb.......#', '###########']),
      );
      walkTo(world, x: 2.5);
      expect(world.player.balls, 1);
      world
        ..takeEvents()
        ..player.angle = 0;
      final events = run(world, intent: PlayerIntent()..throwBall = true);
      expect(events, contains(GameEventType.ballThrown));
      expect(world.player.balls, 0);
      expect(run(world, seconds: 6), contains(GameEventType.ballBounced));
      expect(world.balls, isEmpty);
      final ball = world.pickups.last;
      expect(ball.type, PickupType.ball);
      expect(ball.position.x, greaterThan(4));
    });

    test('bounces off walls and never leaves the level', () {
      for (var degrees = 0; degrees < 360; degrees += 15) {
        final world = GameWorld(levelOf(room))
          ..player.balls = 1
          ..player.angle = degrees * math.pi / 180;
        run(world, intent: PlayerIntent()..throwBall = true);
        for (var i = 0; i < 300 && world.balls.isNotEmpty; i++) {
          final at = world.balls.single.position;
          expect(world.grid.blocks(at.x.floor(), at.y.floor()), isFalse);
          run(world);
        }
        expect(world.balls, isEmpty);
      }
    });

    test('cannot be thrown without one or while hiding', () {
      final world = GameWorld(levelOf(room));
      final throwing = PlayerIntent()..throwBall = true;
      expect(run(world, intent: throwing), isEmpty);
      world.player
        ..balls = 1
        ..hideIn(0, 1, outwards: Vector2(1, 0));
      run(world, intent: PlayerIntent()..throwBall = true);
      expect(world.player.balls, 1);
    });

    test('no more than three fit in the arms', () {
      final world = GameWorld(levelOf(['#######', '#Pb...#', '#######']))
        ..player.balls = Player.mostBalls;
      walkTo(world, x: 2.5);
      expect(world.player.balls, Player.mostBalls);
      expect(world.pickups.single.collected, isFalse);
    });
  });

  group('a ball that hits a hunter', () {
    const corridor = ['############', '#P........1#', '############'];

    /// Dr Grimsby has his back to the player, who throws at him.
    ({GameWorld world, List<GameEventType> events}) afterAThrow({
      double pitch = 0,
    }) {
      final world = GameWorld(levelOf(corridor));
      world.player
        ..balls = 1
        ..angle = 0
        ..pitch = pitch;
      final events = run(world, intent: PlayerIntent()..throwBall = true)
        ..addAll(run(world, seconds: 1.5));
      return (world: world, events: events);
    }

    test('flies to whoever the player faces and knocks him silly', () {
      final (:world, :events) = afterAThrow();
      expect(events, contains(GameEventType.ballHit));
      expect(world.hunters.single.isStunned, isTrue);
      expect(world.message?.words, 'Sorry, sir!');
    });

    test('goes to the floor instead when the player looks down at it', () {
      final (:world, :events) = afterAThrow(pitch: -0.4);
      expect(events, isNot(contains(GameEventType.ballHit)));
      expect(events, contains(GameEventType.ballBounced));
      expect(world.hunters.single.isStunned, isFalse);
    });

    test('leaves him unable to notice or catch anyone for a while', () {
      final world = afterAThrow().world;
      final hunter = world.hunters.single;
      world.player.position = hunter.position + Vector2(-0.3, 0);
      run(world, seconds: 1);
      expect(world.status, WorldStatus.running);
      expect(hunter.suspicion, 0);
      expect(world.awareness, Awareness.unnoticed);
    });

    test('wears off, and then he looks around', () {
      final world = afterAThrow().world;
      final hunter = world.hunters.single;
      run(world, seconds: HunterBrain.stunSeconds);
      expect(hunter.state, HunterState.lookingAround);
    });

    test('stops a hunter who was running after the player', () {
      final world = GameWorld(levelOf(corridor));
      final hunter = world.hunters.single..facing = math.pi;
      while (!hunter.isChasing) {
        run(world);
      }
      world.player
        ..balls = 1
        ..angle = 0;
      final events = run(world, intent: PlayerIntent()..throwBall = true)
        ..addAll(run(world, seconds: 1));
      expect(events, contains(GameEventType.ballHit));
      expect(hunter.isChasing, isFalse);
      expect(world.status, WorldStatus.running);
    });

    test('is heard by the others', () {
      final world = GameWorld(
        levelOf([
          '############',
          '#P........1#',
          '#####.######',
          '#####2######',
          '############',
        ]),
      );
      final other = world.hunters.last..facing = 0;
      world.player
        ..balls = 1
        ..angle = 0;
      run(world, intent: PlayerIntent()..throwBall = true);
      run(world, seconds: 1.5);
      expect(world.hunters.first.isStunned, isTrue);
      expect(other.isAlert, isTrue);
    });
  });

  group('what the hunters let on', () {
    const besideASealedRoom = [
      '##############',
      '#.......4#P..#',
      '##############',
    ];
    final inTheHall = Vector2(4.5, 1.5);

    List<GameEvent> eventsUntil(GameEventType type, GameWorld world) {
      final events = <GameEvent>[];
      for (var i = 0; i < 30 / _step; i++) {
        events.addAll(eventsOf(world));
        if (events.any((event) => event.type == type)) return events;
      }
      fail('Nobody told of ${type.name}');
    }

    void bounceABall(GameWorld world, {required Vector2 from}) =>
        world.balls.add(
          ThrownBall(
            from: from,
            target: from - Vector2(2, 0),
            targetHeight: 0,
            facing: math.pi,
          ),
        );

    GameWorld withTheHunterFacingAway() =>
        GameWorld(levelOf(besideASealedRoom))..hunters.single.facing = 0;

    GameWorld chasedInTheHall() {
      final world = GameWorld(levelOf(besideASealedRoom))
        ..hunters.single.facing = math.pi
        ..player.position = inTheHall.clone();
      while (!world.hunters.single.isChasing) {
        run(world);
      }
      return world;
    }

    test('a hunter who hears a ball bounce says so once', () {
      final world = withTheHunterFacingAway();
      bounceABall(world, from: inTheHall);
      final events = eventsOf(world, seconds: 3);
      expect(tellersOf(GameEventType.heardSomething, events), [
        HunterProfile.slink,
      ]);
      expect(tellersOf(GameEventType.noticed, events), [null]);
      expect(tellersOf(GameEventType.sawSomething, events), isEmpty);
    });

    test('a hunter who hears it at his own feet says so too', () {
      final world = withTheHunterFacingAway();
      final atHisFeet = Vector2(8.1, 1.05);
      world.balls.add(
        ThrownBall(
          from: atHisFeet,
          target: atHisFeet,
          targetHeight: 0,
          facing: -math.pi / 2,
        ),
      );
      final events = eventsOf(world);
      expect(world.hunters.single.state, HunterState.lookingAround);
      expect(tellersOf(GameEventType.heardSomething, events), [
        HunterProfile.slink,
      ]);
    });

    test('a hunter who makes the player out says so', () {
      final world = GameWorld(levelOf(besideASealedRoom))
        ..hunters.single.facing = math.pi
        ..player.position = inTheHall.clone();
      final events = eventsUntil(GameEventType.chaseBegan, world);
      expect(tellersOf(GameEventType.sawSomething, events), [
        HunterProfile.slink,
      ]);
      expect(tellersOf(GameEventType.heardSomething, events), isEmpty);
      expect(tellersOf(GameEventType.chaseBegan, events), [
        HunterProfile.slink,
      ]);
    });

    test('a chase is announced once however many join it', () {
      final world = GameWorld(
        levelOf(['##########', '#3..P...4#', '##########']),
      );
      for (final hunter in world.hunters) {
        final toPlayer = world.player.position - hunter.position;
        hunter
          ..facing = math.atan2(toPlayer.y, toPlayer.x)
          ..suspicion = 0.999;
      }
      final events = eventsOf(world);
      expect(
        tellersOf(GameEventType.chaseBegan, events),
        unorderedEquals([HunterProfile.moose, HunterProfile.slink]),
      );
      expect(tellersOf(GameEventType.chased, events), [null]);
      expect(tellersOf(GameEventType.noticed, events), isEmpty);
    });

    test('a hunter bumped into gives chase without noticing first', () {
      final world = withTheHunterFacingAway();
      world.player.position = world.hunters.single.position + Vector2(-0.3, 0);
      final events = eventsOf(world);
      expect(tellersOf(GameEventType.chaseBegan, events), [
        HunterProfile.slink,
      ]);
      expect(tellersOf(GameEventType.chased, events), [null]);
      expect(tellersOf(GameEventType.noticed, events), isEmpty);
    });

    /// The player gets into a locker while Moose, who sees him do it, is in
    /// the given state.
    ({GameWorld world, Hunter rival, List<GameEvent> events}) hiddenFromMoose({
      required HunterState whoIs,
    }) {
      final world = GameWorld(
        levelOf(['##########L####', '#3........P#..#', '###############']),
      );
      final rival = world.hunters.single
        ..position = Vector2(6.5, 1.5)
        ..facing = 0;
      final events = <GameEvent>[];
      while (rival.state != whoIs) {
        events.addAll(eventsOf(world));
      }
      world.player.angle = -math.pi / 2;
      events.addAll(eventsOf(world, intent: interacting()));
      expect(world.player.isHiding, isTrue);
      expect(rival.state, whoIs);
      return (world: world, rival: rival, events: events);
    }

    test('a rival who drags the player out of a locker begins a chase', () {
      final (:world, rival: _, :events) = hiddenFromMoose(
        whoIs: HunterState.searching,
      );
      events.addAll(eventsUntil(GameEventType.leftHiding, world));
      expect(tellersOf(GameEventType.chaseBegan, events), [
        HunterProfile.moose,
      ]);
      expect(tellersOf(GameEventType.chased, events), [null]);
      expect(tellersOf(GameEventType.lostSight, events), isEmpty);

      world.player.position = Vector2(12.5, 1.5);
      final later = eventsUntil(GameEventType.gaveUp, world)
        ..addAll(eventsOf(world, seconds: 1));
      expect(tellersOf(GameEventType.allClear, later), [null]);
    });

    test('a rival who was chasing already only goes on with it', () {
      final (:world, :rival, :events) = hiddenFromMoose(
        whoIs: HunterState.chasing,
      );
      events.addAll(eventsUntil(GameEventType.leftHiding, world));
      expect(rival.isChasing, isTrue);
      expect(tellersOf(GameEventType.chaseBegan, events), [
        HunterProfile.moose,
      ]);
      expect(tellersOf(GameEventType.chased, events), [null]);
      expect(tellersOf(GameEventType.lostSight, events), isEmpty);
    });

    test('losing the player and giving up are each told', () {
      final world = chasedInTheHall();
      world.player.position = Vector2(11.5, 1.5);
      final events = eventsUntil(GameEventType.gaveUp, world)
        ..addAll(eventsOf(world, seconds: 1));
      expect(
        events.map((event) => event.type),
        containsAllInOrder([
          GameEventType.lostSight,
          GameEventType.gaveUp,
          GameEventType.allClear,
        ]),
      );
      expect(tellersOf(GameEventType.lostSight, events), [HunterProfile.slink]);
      expect(tellersOf(GameEventType.gaveUp, events), [HunterProfile.slink]);
      expect(tellersOf(GameEventType.allClear, events), [null]);
    });

    test('a hunter who only made him out says that he has lost him', () {
      final world = GameWorld(levelOf(besideASealedRoom))
        ..hunters.single.facing = math.pi
        ..player.position = inTheHall.clone();
      final events = eventsUntil(GameEventType.sawSomething, world);
      world.player.position = Vector2(11.5, 1.5);
      events.addAll(eventsUntil(GameEventType.gaveUp, world));
      expect(tellersOf(GameEventType.chaseBegan, events), isEmpty);
      expect(tellersOf(GameEventType.lostSight, events), [HunterProfile.slink]);
      expect(tellersOf(GameEventType.foundNothing, events), isEmpty);
    });

    void expectNothingFoundIn(List<GameEvent> events) {
      expect(tellersOf(GameEventType.foundNothing, events), [
        HunterProfile.slink,
      ]);
      expect(tellersOf(GameEventType.lostSight, events), isEmpty);
      expect(tellersOf(GameEventType.gaveUp, events), isEmpty);
    }

    test('a hunter who only heard something finds nothing', () {
      final world = withTheHunterFacingAway();
      bounceABall(world, from: inTheHall);
      expectNothingFoundIn(eventsUntil(GameEventType.foundNothing, world));
    });

    test('a hunter drawn by a noise who then sees him says that he has lost '
        'him', () {
      final world = withTheHunterFacingAway();
      final hunter = world.hunters.single;
      bounceABall(world, from: inTheHall);
      final events = eventsUntil(GameEventType.heardSomething, world);
      world.player.position = inTheHall.clone();
      while (!HunterBrain.hasSpottedPlayer(hunter)) {
        events.addAll(eventsOf(world));
      }
      expect(hunter.isChasing, isFalse);
      world.player.position = Vector2(11.5, 1.5);
      events.addAll(eventsUntil(GameEventType.gaveUp, world));
      expect(tellersOf(GameEventType.sawSomething, events), isEmpty);
      expect(tellersOf(GameEventType.chaseBegan, events), isEmpty);
      expect(tellersOf(GameEventType.lostSight, events), [HunterProfile.slink]);
      expect(tellersOf(GameEventType.foundNothing, events), isEmpty);
    });

    test('having made him out counts for one search only', () {
      final world = chasedInTheHall();
      world.player.position = Vector2(11.5, 1.5);
      eventsUntil(GameEventType.gaveUp, world);
      bounceABall(world, from: inTheHall);
      expectNothingFoundIn(eventsUntil(GameEventType.foundNothing, world));
    });

    test('a hunter knocked silly in a chase finds nothing after it', () {
      final world = chasedInTheHall();
      world.player
        ..balls = 1
        ..angle = 0;
      eventsOf(world, intent: PlayerIntent()..throwBall = true);
      while (!world.hunters.single.isStunned) {
        eventsOf(world);
      }
      world.player.position = Vector2(11.5, 1.5);
      expectNothingFoundIn(eventsUntil(GameEventType.foundNothing, world));
    });

    test('a hunter coming round says only that', () {
      final world = chasedInTheHall();
      world.player
        ..balls = 1
        ..angle = 0;
      var events = eventsOf(world, intent: PlayerIntent()..throwBall = true);
      while (!world.hunters.single.isStunned) {
        events = eventsOf(world);
      }
      expect(tellersOf(GameEventType.ballHit, events), hasLength(1));
      events.addAll(eventsUntil(GameEventType.cameRound, world));
      expect(tellersOf(GameEventType.cameRound, events), [HunterProfile.slink]);
      expect(
        events.map((event) => event.type).toSet().intersection({
          GameEventType.heardSomething,
          GameEventType.sawSomething,
          GameEventType.noticed,
          GameEventType.allClear,
        }),
        isEmpty,
      );
    });

    test('giving up without a chase is not an all clear', () {
      final world = withTheHunterFacingAway();
      bounceABall(world, from: inTheHall);
      final events = eventsUntil(GameEventType.foundNothing, world)
        ..addAll(eventsOf(world, seconds: 1));
      expect(tellersOf(GameEventType.allClear, events), isEmpty);
    });

    test('a detention ends a chase without an all clear, then or later', () {
      final world = GameWorld(
        const LevelDefinition(
          name: 'Two rooms',
          briefing: '',
          debriefing: '',
          exit: 'door',
          errands: [findKeys],
          theme: LevelTheme.playground,
          rows: ['##########', '#P...2.#.#', '##########'],
          detention: (x: 8, y: 1),
        ),
      );
      final teacher = world.hunters.single..facing = math.pi;
      final chase = eventsUntil(GameEventType.chaseBegan, world);
      expect(tellersOf(GameEventType.chased, chase), [null]);

      world.player.position = teacher.position + Vector2(-0.3, 0);
      final caught = eventsOf(
        world,
        seconds: 0.5,
      ).map((event) => event.type);
      expect(caught, contains(GameEventType.detentionGiven));
      expect(caught, isNot(contains(GameEventType.gaveUp)));
      expect(caught, isNot(contains(GameEventType.foundNothing)));
      expect(caught, isNot(contains(GameEventType.allClear)));

      bounceABall(world, from: Vector2(3.5, 1.5));
      final later = eventsUntil(GameEventType.foundNothing, world);
      expect(tellersOf(GameEventType.gaveUp, later), isEmpty);
      expect(tellersOf(GameEventType.allClear, later), isEmpty);
    });

    test('a footstep tells whose it is', () {
      final world = withTheHunterFacingAway();
      final events = eventsUntil(GameEventType.footstep, world);
      expect(tellersOf(GameEventType.footstep, events), [HunterProfile.slink]);
    });
  });

  group('what Rice says', () {
    const corridor = ['############', '#P.k.....3.#', '############'];
    const onMoose = Message(
      'Rice',
      'Moose. Quick over ten yards, and blind as a bat.',
    );

    void keepStill(Hunter hunter) => hunter
      ..facing = 0
      ..restSeconds = 60;

    /// Moose stands with his back to the player, who looks his way.
    GameWorld inSightOfMoose([List<String> rows = corridor]) {
      final world = GameWorld(levelOf(rows))..player.angle = 0;
      world.hunters.forEach(keepStill);
      return world;
    }

    test('he has a remark for each of the five', () {
      expect(
        {
          for (final hunter in HunterProfile.values)
            hunter: remarkOnSeeing(hunter),
        },
        const {
          HunterProfile.grimsby: Message(
            'Rice',
            'The Head. Slow, but he hears a pin drop.',
          ),
          HunterProfile.stroud: Message(
            'Rice',
            'Stroud. One blast on that whistle and they all come.',
          ),
          HunterProfile.moose: onMoose,
          HunterProfile.slink: Message(
            'Rice',
            'Slink. Keep a wall between us.',
          ),
          HunterProfile.stub: Message(
            'Rice',
            'Stub. Small, loud, and never alone for long.',
          ),
        },
      );
    });

    test('he remarks on a hunter the first time he sees him', () {
      final world = inSightOfMoose();
      run(world);
      expect(world.message, onMoose);
      expect(world.met, {HunterProfile.moose});
      run(world, seconds: 2.8);
      expect(world.message, onMoose);
      run(world, seconds: 0.4);
      expect(world.message, isNull);
    });

    test('he says it once', () {
      final world = inSightOfMoose();
      run(world, seconds: 4);
      expect(world.message, isNull);
      world.player.angle = math.pi;
      run(world);
      world.player.angle = 0;
      run(world);
      expect(world.message, isNull);
    });

    test('he does not talk over a message that is showing', () {
      final world = GameWorld(
        levelOf(['############', '#P.k.......#', '############']),
      );
      walkTo(world, x: 3.5);
      final moose = Hunter(
        profile: HunterProfile.moose,
        position: Vector2(9.5, 1.5),
        grid: world.grid,
      );
      keepStill(moose);
      world.hunters.add(moose);
      world.player.angle = 0;
      run(world, seconds: 7);
      expect(world.message, findKeys.reply);
      expect(world.met, isEmpty);
      run(world, seconds: 1.5);
      expect(world.message, onMoose);
    });

    test('he takes two hunters one after the other', () {
      final world = inSightOfMoose(
        ['############', '#P....3..4.#', '############'],
      );
      run(world);
      expect(world.message, onMoose);
      run(world, seconds: 3.1);
      expect(world.message, remarkOnSeeing(HunterProfile.slink));
    });

    test('he says nothing about a hunter behind him or behind a wall', () {
      final behindHim = inSightOfMoose()..player.angle = math.pi;
      run(behindHim, seconds: 1);
      expect(behindHim.message, isNull);

      final behindAWall = inSightOfMoose(
        ['############', '#P...#...3.#', '############'],
      );
      run(behindAWall, seconds: 1);
      expect(behindAWall.message, isNull);
      expect(behindAWall.met, isEmpty);
    });

    test('he says nothing about a hunter who is off the screen', () {
      final world = inSightOfMoose()..player.angle = 0.6;
      run(world);
      expect(world.isAwareOf(world.hunters.single), isTrue);
      expect(world.message, isNull);
      expect(world.met, isEmpty);
      world.player.angle = 0.45;
      run(world);
      expect(world.message, onMoose);
    });

    test('he waits for a calm moment to remark on a hunter', () {
      for (final state in HunterState.values.where((it) => it.isEngaged)) {
        final world = inSightOfMoose();
        final moose = world.hunters.single
          ..placeToCheck = (x: 1, y: 0)
          ..enter(state);
        run(world);
        expect(world.message, isNull, reason: state.name);
        expect(world.met, isEmpty, reason: state.name);
        moose.enter(HunterState.waiting);
        run(world);
        expect(world.message, onMoose, reason: state.name);
      }
    });

    test('he says nothing about a hunter more than ten cells away', () {
      final world = inSightOfMoose(
        ['###############', '#P..........3.#', '###############'],
      );
      run(world);
      expect(world.message, isNull);
      world.player.position = Vector2(2.6, 1.5);
      run(world);
      expect(world.message, onMoose);
    });

    test('he says nothing while he hides', () {
      final world = inSightOfMoose([
        '############',
        'LP.k.....3.#',
        '############',
      ])..player.hideIn(0, 1, outwards: Vector2(1, 0));
      run(world, seconds: 1);
      expect(world.message, isNull);
      world.player.leaveHiding();
      run(world);
      expect(world.message, onMoose);
    });

    test('he is not still talking when he is caught at first sight', () {
      final world = GameWorld(levelOf(['#####', '#P1.#', '#####']))
        ..player.angle = 0
        ..player.position = Vector2(2.2, 1.5);
      seize(world);
      expect(world.status, WorldStatus.caught);
      expect(world.message, isNull);
      expect(world.met, isEmpty);
    });

    test('a retry does not have him say it again', () {
      void expectSilence(GameWorld again) {
        again.hunters.forEach(keepStill);
        again.player.angle = 0;
        run(again, seconds: 1);
        expect(again.message, isNull);
        expect(again.met, {HunterProfile.moose});
      }

      final world = inSightOfMoose();
      run(world);
      expect(world.checkpoint, isNull);
      expectSilence(GameWorld.retrying(world));
      walkTo(world, x: 3.5);
      expect(world.checkpoint, isNotNull);
      expectSilence(GameWorld.retrying(world));
    });

    group('of the duty rota', () {
      const hall = ['#W####', '#P.k.#', '#....#', '#....#', '######'];
      const rotaOnTheWall = LevelDressing(
        rows: ['.U....', '......', '......', '......', '......'],
      );

      GameWorld facingTheRota() => GameWorld(
        levelOf(hall, dressing: rotaOnTheWall),
      )..player.angle = -math.pi / 2;

      void giveRound(GameWorld world, HunterProfile teacher, int? index) =>
          world.hunters.add(
            Hunter(
              profile: teacher,
              position: Vector2(4.5, 3.5),
              grid: world.grid,
              roundIndex: index,
            )..facing = math.pi / 2,
          );

      String? wordsRead({int? byStroud, int? byGrimsby}) {
        final world = facingTheRota();
        giveRound(world, HunterProfile.stroud, byStroud);
        giveRound(world, HunterProfile.grimsby, byGrimsby);
        run(world, intent: interacting());
        return world.message?.words;
      }

      test('the rota is offered to a player who faces it, as often as he '
          'likes', () {
        final world = facingTheRota()..player.position = Vector2(1.5, 3.5);
        expect(world.availableInteraction, isNull);
        world.player.position = Vector2(1.5, 1.5);
        for (var reading = 1; reading <= 2; reading++) {
          expect(world.availableInteraction, Interaction.readRota);
          run(world, intent: interacting());
          expect(world.message, rotaRemark());
          run(world, seconds: 4.8);
          expect(world.message, rotaRemark());
          run(world, seconds: 0.4);
          expect(world.message, isNull);
        }
        world.player.angle = math.pi / 2;
        expect(world.availableInteraction, isNull);
      });

      test('it is not offered until a message that is showing ends', () {
        final world = facingTheRota();
        run(world, intent: interacting());
        expect(world.message, rotaRemark());
        expect(world.availableInteraction, isNull);
        run(world, seconds: 5.1);
        expect(world.message, isNull);
        expect(world.availableInteraction, Interaction.readRota);
      });

      test('passing it reads nothing', () {
        final world = facingTheRota();
        run(world, seconds: 1);
        expect(world.message, isNull);
      });

      test('it tells where each teacher is today', () {
        const stroudAt = ['the staff room', 'the corridor and the library'];
        const grimsbyAt = [
          'the west corridors',
          'the east corridor and Room 2',
        ];
        for (final (stroud, stroudsPlace) in stroudAt.indexed) {
          for (final (grimsby, grimsbysPlace) in grimsbyAt.indexed) {
            expect(
              wordsRead(byStroud: stroud, byGrimsby: grimsby),
              'Duty rota. Stroud: $stroudsPlace. Grimsby: $grimsbysPlace.',
            );
          }
        }
      });

      test('it leaves out a teacher who has no round', () {
        expect(
          wordsRead(byStroud: 1),
          'Duty rota. Stroud: the corridor and the library.',
        );
        expect(
          wordsRead(byGrimsby: 0),
          'Duty rota. Grimsby: the west corridors.',
        );
      });

      test('it does not talk over a message that is showing', () {
        final world = facingTheRota();
        world.player.position = Vector2(3.5, 1.5);
        run(world);
        expect(world.message, findKeys.reply);
        world.player.position = Vector2(1.5, 1.5);
        run(world, intent: interacting());
        expect(world.message, findKeys.reply);
        run(world, seconds: 8.1);
        run(world, intent: interacting());
        expect(world.message, rotaRemark());
      });
    });
  });

  group('footsteps', () {
    /// Moose has a lane to walk down, all of it in earshot of the player,
    /// who is shut in beside it.
    const lane = [
      '#####',
      '#3###',
      '#.###',
      '#.###',
      '#.###',
      '#.#P#',
      '#.###',
      '#.###',
      '#.###',
      '#.###',
      '#####',
    ];

    final walking = PlayerIntent()..forward = 1;
    final running = PlayerIntent()
      ..forward = 1
      ..run = true;
    final creeping = PlayerIntent()
      ..forward = 1
      ..creep = true;

    Iterable<GameEvent> stepsIn(
      Iterable<GameEvent> events, {
      GameEventType of = GameEventType.footstep,
    }) => events.where((event) => event.type == of);

    List<double> weightsOf(Iterable<GameEvent> steps) => [
      for (final step in steps) step.weight,
    ];

    List<GameEvent> ownStepsOver(PlayerIntent intent, {required double cells}) {
      final world = GameWorld(levelOf(openField));
      final start = world.player.position.x;
      final steps = <GameEvent>[];
      while (world.player.position.x - start < cells) {
        steps.addAll(
          stepsIn(
            eventsOf(world, intent: intent),
            of: GameEventType.ownFootstep,
          ),
        );
      }
      return steps;
    }

    List<GameEvent> stepsOfMooseOnPatrolOver({required double cells}) {
      final world = GameWorld(levelOf(lane));
      final moose = world.hunters.single
        ..route.rebuild(1, 9)
        ..enter(HunterState.patrolling);
      final steps = <GameEvent>[];
      while (moose.walked < cells) {
        steps.addAll(stepsIn(eventsOf(world)));
      }
      return steps;
    }

    List<GameEvent> stepsOfMooseInAChase() {
      final world = GameWorld(levelOf(['########', '#P....3#', '########']));
      final moose = world.hunters.single..facing = math.pi;
      while (!moose.isChasing) {
        run(world);
      }
      return stepsIn(eventsOf(world, seconds: 1)).toList();
    }

    test('the player’s own are heard walking and running, never creeping', () {
      expect(
        ownStepsOver(walking, cells: 4),
        hasLength(inInclusiveRange(2, 4)),
      );
      expect(
        ownStepsOver(running, cells: 4),
        hasLength(inInclusiveRange(2, 4)),
      );
      expect(ownStepsOver(creeping, cells: 4), isEmpty);
    });

    test('the player’s own weigh less at a walk than at a run', () {
      final atAWalk = weightsOf(ownStepsOver(walking, cells: 4));
      final atARun = weightsOf(ownStepsOver(running, cells: 4));
      expect(atAWalk, isNotEmpty);
      expect(atAWalk, everyElement(lessThan(1)));
      expect(atARun, isNotEmpty);
      expect(atARun, everyElement(1));
    });

    test('a hunter’s weigh less on patrol than in a chase', () {
      final onPatrol = weightsOf(stepsOfMooseOnPatrolOver(cells: 4));
      final inAChase = weightsOf(stepsOfMooseInAChase());
      expect(onPatrol, isNotEmpty);
      expect(onPatrol, everyElement(lessThan(1)));
      expect(inAChase, isNotEmpty);
      expect(inAChase, everyElement(1));
    });

    test('a hunter’s are heard at every other footfall, 1.2 cells apart', () {
      expect(stepsOfMooseOnPatrolOver(cells: 6.5), hasLength(5));
    });

    /// Everybody but [still] walks down a lane of his own. From the nearest
    /// they are Moose, Stub, Dr Grimsby and Slink, with Mr Stroud out of
    /// earshot.
    Set<HunterProfile?> heardInTheLanes({HunterProfile? still}) {
      final world = GameWorld(
        levelOf([
          '##################',
          '###1#3####5#4###2#',
          '###.#.####.#.###.#',
          '###.#.#P##.#.###.#',
          '###.#.####.#.###.#',
          '###.#.####.#.###.#',
          '##################',
        ]),
      );
      for (final hunter in world.hunters) {
        if (hunter.profile == still) {
          hunter.restSeconds = 60;
        } else {
          hunter
            ..route.rebuild(hunter.position.x.floor(), 5)
            ..enter(HunterState.patrolling);
        }
      }
      final events = eventsOf(world, seconds: 1.5);
      for (final hunter in world.hunters) {
        expect(
          hunter.walked,
          hunter.profile == still ? 0 : greaterThan(Hunter.stride),
        );
      }
      return tellersOf(GameEventType.footstep, events).toSet();
    }

    test('the three nearest walking in earshot are heard, and no others', () {
      expect(heardInTheLanes(), {
        HunterProfile.moose,
        HunterProfile.stub,
        HunterProfile.grimsby,
      });
    });

    test('one who stands still does not silence one who walks', () {
      expect(heardInTheLanes(still: HunterProfile.moose), {
        HunterProfile.stub,
        HunterProfile.grimsby,
        HunterProfile.slink,
      });
    });
  });

  group('the fire alarm', () {
    const corridor = [
      '#A############',
      '#P,,,,,,,,,,3#',
      '##############',
    ];

    GameWorld facingTheAlarm() => GameWorld(levelOf(corridor))
      ..player.angle = -math.pi / 2
      ..hunters.single.facing = 0;

    test('is offered to a player who faces it, once', () {
      final world = facingTheAlarm();
      expect(world.availableInteraction, Interaction.soundAlarm);
      run(world, intent: interacting());
      expect(world.availableInteraction, isNull);
      expect(world.grid.tileAt(1, 0), TileType.soundedFireAlarm);
    });

    test('rings, turns the sprinklers on and brings everybody over', () {
      final world = facingTheAlarm();
      final hunter = world.hunters.single;
      expect(world.haze.sprinklersAreOn, isFalse);
      final events = run(world, intent: interacting());
      expect(events, contains(GameEventType.alarmRang));
      expect(world.haze.sprinklersAreOn, isTrue);
      expect(hunter.isAlert, isTrue);
      expect(hunter.route.leadsTo(1, 1), isTrue);
      expect(world.message?.words, contains('Fire drill'));
    });

    test('goes on ringing until the water stops', () {
      final world = facingTheAlarm()..hunters.clear();
      final rings = run(world, intent: interacting())
        ..addAll(run(world, seconds: Haze.sprinklerSeconds + 3));
      expect(world.haze.sprinklersAreOn, isFalse);
      expect(
        rings.where((event) => event == GameEventType.alarmRang).length,
        inInclusiveRange(6, 8),
      );
    });

    test('has the water in the eyes of whoever is indoors', () {
      bool seesAcrossTheCorridor({required bool inTheWet}) {
        final world = GameWorld(levelOf(corridor))
          ..hunters.single.facing = math.pi;
        if (inTheWet) world.haze.startSprinklers();
        run(world);
        return world.hunters.single.seesPlayer;
      }

      expect(seesAcrossTheCorridor(inTheWet: false), isFalse);
      final near = GameWorld(levelOf(corridor))
        ..hunters.single.facing = math.pi
        ..player.position = Vector2(7.5, 1.5);
      run(near);
      expect(near.hunters.single.seesPlayer, isTrue);
      near.haze.startSprinklers();
      run(near);
      expect(near.hunters.single.seesPlayer, isFalse);
      expect(seesAcrossTheCorridor(inTheWet: true), isFalse);
    });

    test('drowns half the noise of running under it', () {
      bool isHeardRunning({required bool inTheWet}) {
        final world = GameWorld(levelOf(corridor))..player.angle = 0;
        world.hunters.single
          ..position = Vector2(6, 1.5)
          ..facing = 0;
        if (inTheWet) world.haze.startSprinklers();
        run(
          world,
          intent: PlayerIntent()
            ..forward = 1
            ..run = true,
        );
        return world.hunters.single.isAlert;
      }

      expect(isHeardRunning(inTheWet: false), isTrue);
      expect(isHeardRunning(inTheWet: true), isFalse);
    });
  });

  group('a fire extinguisher', () {
    const corridor = [
      '#E############',
      '#P,,,,,,,,,,4#',
      '##############',
    ];

    GameWorld afterLettingItOff() {
      final world = GameWorld(levelOf(corridor))..player.angle = -math.pi / 2;
      expect(world.availableInteraction, Interaction.useExtinguisher);
      final events = run(world, intent: interacting());
      expect(events, contains(GameEventType.extinguisherBurst));
      return world;
    }

    test('is let off once, and leaves its bracket', () {
      final world = afterLettingItOff();
      expect(world.availableInteraction, isNull);
      expect(world.grid.tileAt(1, 0), TileType.emptyBracket);
    });

    test('hides the player in a cloud until the powder settles', () {
      final world = afterLettingItOff();
      final hunter = world.hunters.single;
      expect(world.haze.clouds, hasLength(1));
      run(world, seconds: 2);
      expect(hunter.seesPlayer, isFalse);
      hunter
        ..enter(HunterState.waiting)
        ..facing = math.pi
        ..restSeconds = 60;
      run(world, seconds: PowderCloud.seconds);
      expect(world.haze.clouds, isEmpty);
      expect(hunter.seesPlayer, isTrue);
    });

    test('blinds a hunter who is right upon the player', () {
      final world = GameWorld(levelOf(corridor))..player.angle = -math.pi / 2;
      final hunter = world.hunters.single
        ..position = Vector2(2.4, 1.5)
        ..facing = 0;
      run(world, intent: interacting());
      expect(hunter.isStunned, isTrue);
      expect(world.status, WorldStatus.running);
    });
  });

  group('a checkpoint', () {
    const rows = ['###########', '#P.k..p..X#', '###########'];
    const call = Errand(
      item: PickupType.phone,
      objective: 'Take a phone',
      reply: Message('Rice', 'Got it.'),
    );

    GameWorld caughtAfterTheKeys() {
      final world = GameWorld(levelOf(rows, errands: [findKeys, call]));
      expect(world.checkpoint, isNull);
      world.player.balls = 2;
      walkTo(world, x: 4.5);
      world.hunters.add(
        Hunter(
          profile: HunterProfile.grimsby,
          position: world.player.position.clone(),
          grid: world.grid,
        ),
      );
      seize(world);
      expect(world.status, WorldStatus.caught);
      return world;
    }

    test('is where an errand was done, with what the player had', () {
      final caught = caughtAfterTheKeys();
      final again = GameWorld.retrying(caught);
      expect(again.status, WorldStatus.running);
      expect(again.player.position, caught.checkpoint!.position);
      expect(again.player.position.x, inInclusiveRange(2.8, 3.6));
      expect(again.player.balls, 2);
      expect(again.objective, call.objective);
      expect(again.hunters, isEmpty);
      expect(
        again.pickups.singleWhere((item) => item.type == PickupType.keys),
        isA<Pickup>().having((item) => item.collected, 'collected', isTrue),
      );
    });

    test('keeps the clock running and counts the catch', () {
      final caught = caughtAfterTheKeys();
      final again = GameWorld.retrying(caught);
      expect(again.elapsed, caught.elapsed);
      expect(again.timesCaught, 1);
      expect(again.report.timesCaught, 1);
      walkTo(again, x: 6.5);
      walkTo(again, x: 9.5);
      expect(again.status, WorldStatus.escaped);
    });

    test('the counts carry over a retry', () {
      final caught = caughtAfterTheKeys()
        ..blowsTaken = 2
        ..chases = 3
        ..teachersHit = 2
        ..alarmsSounded = 1;
      final again = GameWorld.retrying(caught);
      expect((again.blowsTaken, again.chases), (2, 3));
      expect((again.teachersHit, again.alarmsSounded), (2, 1));

      caught.checkpoint = null;
      final afresh = GameWorld.retrying(caught);
      expect((afresh.blowsTaken, afresh.chases), (0, 0));
      expect((afresh.teachersHit, afresh.alarmsSounded), (0, 0));
    });

    test('leaves every hunter on the round that he had', () {
      const crossroads = [
        '##########',
        '#P.k..1..#',
        '#..2..3..#',
        '##########',
      ];
      const rounds = [
        [(x: 1, y: 1), (x: 8, y: 1)],
        [(x: 1, y: 2), (x: 8, y: 2)],
        [(x: 4, y: 1), (x: 4, y: 2)],
      ];
      final level = levelOf(
        crossroads,
        rounds: const {
          HunterProfile.grimsby: rounds,
          HunterProfile.stroud: rounds,
          HunterProfile.moose: rounds,
        },
      );
      Map<HunterProfile, Round> roundsIn(GameWorld world) => {
        for (final hunter in world.hunters) hunter.profile: hunter.round,
      };
      Map<HunterProfile, Round> roundsByIndexIn(GameWorld world) => {
        for (final hunter in world.hunters)
          hunter.profile: rounds[hunter.roundIndex!],
      };
      for (var seed = 0; seed < 8; seed++) {
        final world = GameWorld(level, random: math.Random(seed));
        GameWorld again() =>
            GameWorld.retrying(world, random: math.Random(seed + 100));
        expect(roundsIn(again()), roundsIn(world), reason: 'seed $seed');
        expect(roundsByIndexIn(world), roundsIn(world), reason: 'seed $seed');
        expect(roundsByIndexIn(again()), roundsIn(world), reason: 'seed $seed');

        world.checkpoint = Checkpoint(
          position: world.player.position.clone(),
          angle: 0,
          itemsHeld: const {PickupType.keys},
          balls: 0,
          marbles: 0,
          dusters: 0,
        );
        expect(roundsIn(again()), roundsIn(world), reason: 'seed $seed');
      }
    });

    test('is the start of the level until an errand is done', () {
      final world = GameWorld(levelOf(rows));
      world.hunters.add(
        Hunter(
          profile: HunterProfile.grimsby,
          position: world.player.position.clone(),
          grid: world.grid,
        ),
      );
      run(world, seconds: 1);
      final again = GameWorld.retrying(world);
      expect(again.elapsed, 0);
      expect(again.timesCaught, 0);
      expect(again.player.position, GameWorld(levelOf(rows)).player.position);
    });
  });

  group('for the report card, the world', () {
    void runUntil(String awaited, GameWorld world, bool Function() isSo) {
      for (var i = 0; i < 30 / _step; i++) {
        if (isSo()) return;
        run(world);
      }
      fail('It never came to this: $awaited');
    }

    void makeCertain(GameWorld world) {
      for (final hunter in world.hunters) {
        final toPlayer = world.player.position - hunter.position;
        hunter
          ..facing = math.atan2(toPlayer.y, toPlayer.x)
          ..suspicion = 0.999;
      }
    }

    GameWorld afterHitting(HunterProfile profile) {
      final world = GameWorld(
        levelOf(['###########', '#P........#', '#' * 11]),
      );
      world.hunters.add(
        Hunter(profile: profile, position: Vector2(8.5, 1.5), grid: world.grid)
          ..facing = 0,
      );
      world.player
        ..balls = 1
        ..angle = 0;
      run(world, intent: PlayerIntent()..throwBall = true);
      run(world, seconds: 1.5);
      expect(world.hunters.single.isStunned, isTrue);
      return world;
    }

    test('counts a blow, a chase, a teacher hit and the alarm', () {
      final chased = GameWorld(
        levelOf(['##########', '#3..P...3#', '##########']),
      );
      makeCertain(chased);
      expect((chased.chases, chased.blowsTaken), (0, 0));
      run(chased);
      expect(chased.hunters.where((hunter) => hunter.isChasing), hasLength(2));
      expect((chased.chases, chased.blowsTaken), (1, 0));
      runUntil(
        'a blow lands',
        chased,
        () => chased.player.health < Player.fullHealth,
      );
      expect((chased.chases, chased.blowsTaken), (1, 1));

      expect(afterHitting(HunterProfile.stroud).teachersHit, 1);
      expect(afterHitting(HunterProfile.moose).teachersHit, 0);

      final drilled = GameWorld(levelOf(['#A###', '#P,,#', '#####']))
        ..player.angle = -math.pi / 2;
      expect(drilled.alarmsSounded, 0);
      run(drilled, intent: interacting());
      expect(drilled.alarmsSounded, 1);
    });

    test('counts every teacher hit and every alarm, also over a retry', () {
      final world = GameWorld(
        levelOf(['#A##########', '#Pk........#', '############']),
      );
      void hit(HunterProfile teacher) {
        world.hunters
          ..clear()
          ..add(
            Hunter(
              profile: teacher,
              position: Vector2(8.5, 1.5),
              grid: world.grid,
            ),
          );
        world.player
          ..balls = 1
          ..angle = 0;
        run(world, intent: PlayerIntent()..throwBall = true);
        run(world, seconds: 1.5);
      }

      world.player.angle = -math.pi / 2;
      run(world, intent: interacting());
      hit(HunterProfile.stroud);
      hit(HunterProfile.grimsby);
      expect((world.teachersHit, world.alarmsSounded), (2, 1));

      world.hunters.clear();
      walkTo(world, x: 2.5);
      expect(world.checkpoint, isNotNull);
      final again = GameWorld.retrying(world);
      expect((again.teachersHit, again.alarmsSounded), (2, 1));
      expect(again.report.conduct, Grade.c);
    });

    group('counts a pursuit', () {
      late GameWorld world;
      late Vector2 outOfReach;
      final inTheHall = Vector2(4.5, 1.5);

      setUp(() {
        world = GameWorld(
          levelOf(['##############', '#.......4#P..#', '##############']),
        );
        outOfReach = world.player.position.clone();
      });

      List<GameEvent> eventsUntil(String awaited, bool Function() isSo) {
        final events = <GameEvent>[];
        for (var i = 0; i < 30 / _step; i++) {
          if (isSo()) return events;
          events.addAll(eventsOf(world));
        }
        fail('It never came to this: $awaited');
      }

      List<GameEvent> beChased() {
        world.player.position = inTheHall.clone();
        makeCertain(world);
        return eventsUntil(
          'he gives chase',
          () => world.hunters.single.isChasing,
        );
      }

      List<GameEvent> getOutOfSightUntil(HunterState state) {
        world.player.position = outOfReach.clone();
        return eventsUntil(
          'he is ${state.name}',
          () => world.hunters.single.state == state,
        );
      }

      test('once, however often its hunter loses the player', () {
        final events = [
          ...beChased(),
          ...getOutOfSightUntil(HunterState.lookingAround),
          ...beChased(),
        ];
        expect(tellersOf(GameEventType.chased, events), [null, null]);
        expect(tellersOf(GameEventType.allClear, events), isEmpty);
        expect(world.chases, 1);
      });

      test('and another after the all clear', () {
        beChased();
        final events = getOutOfSightUntil(HunterState.patrolling);
        expect(tellersOf(GameEventType.allClear, events), [null]);
        expect(world.chases, 1);
        beChased();
        expect(world.chases, 2);
      });

      test('and another after a detention has ended the first', () {
        world = GameWorld(
          levelOf(
            ['##########', '#P...2.#.#', '##########'],
            detention: (x: 8, y: 1),
          ),
        );
        beChased();
        expect(world.chases, 1);
        world.player.position =
            world.hunters.single.position + Vector2(-0.3, 0);
        run(world, seconds: 0.5);
        expect(world.detentions, 1);
        beChased();
        expect(world.chases, 2);
      });
    });

    test('a glimpse is not a chase', () {
      final world = GameWorld(
        levelOf(['##############', '#.......4#P..#', '##############']),
      );
      final hunter = world.hunters.single..facing = math.pi;
      final sealedOff = world.player.position.clone();
      world.player.position = Vector2(4.5, 1.5);
      runUntil('he makes the player out', world, () => hunter.isAlert);
      world.player.position = sealedOff;
      final events = run(world, seconds: 20);
      expect(events, contains(GameEventType.gaveUp));
      expect(world.chases, 0);
    });

    /// The keys are taken, so that there is a checkpoint to go on from.
    GameWorld withTheKeys() {
      final world = GameWorld(
        levelOf(
          ['##########', '#P.k...#.#', '##########'],
          detention: (x: 8, y: 1),
        ),
      );
      walkTo(world, x: 3.5);
      expect(world.checkpoint, isNotNull);
      return world;
    }

    void setOn(GameWorld world, HunterProfile profile, {double apart = 0}) {
      world.hunters
        ..clear()
        ..add(
          Hunter(
            profile: profile,
            position: world.player.position + Vector2(apart, 0),
            grid: world.grid,
          ),
        );
      makeCertain(world);
      seize(world);
    }

    void beat(GameWorld world) {
      setOn(world, HunterProfile.moose, apart: 0.8);
      runUntil(
        'he is beaten',
        world,
        () => world.status == WorldStatus.caught,
      );
      expect(world.caughtBy, HunterProfile.moose);
    }

    test('a beating costs what any catch costs', () {
      final world = withTheKeys();
      beat(world);
      expect((world.timesCaught, world.blowsTaken), (1, 0));
      expect(
        (world.report.conduct, world.report.grade),
        (Grade.aPlus, Grade.a),
      );
    });

    test('blows he walked away from still count after a later beating', () {
      final world = withTheKeys();
      setOn(world, HunterProfile.moose, apart: 0.8);
      runUntil('a blow lands', world, () => world.blowsTaken == 1);
      setOn(world, HunterProfile.grimsby);
      expect(world.status, WorldStatus.caught);
      expect((world.timesCaught, world.blowsTaken), (1, 1));

      final again = GameWorld.retrying(world);
      beat(again);
      expect((again.timesCaught, again.blowsTaken), (2, 1));
    });

    test('a blow that he drank off before a beating still counts', () {
      final world = GameWorld(
        levelOf(['#N########', '#P.......#', '##########']),
      );
      setOn(world, HunterProfile.moose, apart: 0.8);
      runUntil('a blow lands', world, () => world.blowsTaken == 1);
      world.hunters.clear();
      world.player
        ..position = Vector2(1.5, 1.5)
        ..angle = -math.pi / 2;
      run(world, intent: interacting());
      expect(world.player.health, Player.fullHealth);

      beat(world);
      expect((world.timesCaught, world.blowsTaken), (1, 1));
    });

    test('two detentions are two, whatever attempts they were given in', () {
      final world = withTheKeys();
      setOn(world, HunterProfile.stroud);
      expect((world.detentions, world.detentionsInAll), (1, 1));
      setOn(world, HunterProfile.grimsby);
      expect(world.status, WorldStatus.caught);

      final again = GameWorld.retrying(world);
      expect(again.report.comment, isNot(contains('Two detentions')));
      setOn(again, HunterProfile.stroud);
      expect((again.detentions, again.detentionsInAll), (1, 2));
      expect(again.report.comment, contains('Two detentions'));

      world.checkpoint = null;
      expect(GameWorld.retrying(world).detentionsInAll, 0);
    });

    test('hands on all that it has counted', () {
      GameWorld blameless() => GameWorld(levelOf(room));
      expect(blameless().report.conduct, Grade.aPlus);
      expect((blameless()..blowsTaken = 1).report.conduct, Grade.a);
      expect((blameless()..chases = 1).report.stealth, Grade.a);
      for (final (world, comment) in [
        (blameless()..teachersHit = 1, 'throwing arm'),
        (blameless()..alarmsSounded = 1, 'fire drill'),
        (blameless()..detentionsInAll = 2, 'Two detentions'),
      ]) {
        expect(world.report.comment, contains(comment));
      }
    });
  });

  test('a thrown ball comes down off a ceiling and flies free in the open', () {
    double highestFlight(String floor) {
      final world = GameWorld(
        levelOf(['#######', '#P${floor * 4}#', '#######']),
      );
      world.player
        ..balls = 1
        ..angle = 0
        ..pitch = Player.maxPitch;
      world.step(_step, PlayerIntent()..throwBall = true);
      var highest = 0.0;
      for (var i = 0; i < 30; i++) {
        world.step(_step, PlayerIntent());
        highest = world.balls.fold(
          highest,
          (top, ball) => math.max(top, ball.height),
        );
      }
      return highest;
    }

    expect(highestFlight(','), lessThan(1));
    expect(highestFlight('.'), greaterThan(1));
  });

  test('whoever catches the player is remembered', () {
    final world = GameWorld(levelOf(['#####', '#P1.#', '#####']));
    expect(world.caughtBy, isNull);
    world.player.position = Vector2(2.2, 1.5);
    seize(world);
    expect(world.status, WorldStatus.caught);
    expect(world.caughtBy, HunterProfile.grimsby);
  });

  group('a rival', () {
    const yard = ['#########', '#P......#', '#.......#', '#########'];

    /// The rival stands a step east of the player, has seen him and is over
    /// the start that it gave him.
    ({GameWorld world, Hunter rival}) setUpon(
      HunterProfile profile, {
      double apart = 0.8,
    }) {
      final world = GameWorld(levelOf(yard));
      final rival = Hunter(
        profile: profile,
        position: world.player.position + Vector2(apart, 0),
        grid: world.grid,
      )..facing = math.pi;
      world.hunters.add(rival);
      while (!rival.isChasing || rival.isStartled) {
        run(world);
      }
      return (world: world, rival: rival);
    }

    test('who gets hold of the player hits him instead of ending it', () {
      final (:world, :rival) = setUpon(HunterProfile.moose);
      final events = run(world, seconds: 1);
      expect(world.status, WorldStatus.running);
      expect(
        events,
        containsAllInOrder([
          GameEventType.weaponSwung,
          GameEventType.playerHurt,
        ]),
      );
      expect(world.player.health, Player.fullHealth - Weapon.cricketBat.damage);
      expect(rival.restLeft, greaterThan(0));
    });

    test('ends it once the player has no health left, and is remembered', () {
      final world = setUpon(HunterProfile.moose).world;
      run(world, seconds: 8);
      expect(world.status, WorldStatus.caught);
      expect(world.caughtBy, HunterProfile.moose);
      expect(world.player.health, 0);
    });

    test('misses a player who is out of reach by the time the blow falls', () {
      final (:world, :rival) = setUpon(HunterProfile.moose);
      while (rival.windUp == null) {
        run(world);
      }
      world.player.position = Vector2(6.5, 2.5);
      final events = run(world, seconds: 0.7);
      expect(events, contains(GameEventType.weaponSwung));
      expect(events, isNot(contains(GameEventType.playerHurt)));
      expect(world.player.health, Player.fullHealth);
    });

    test('with a belt hits sooner and lighter than one with a bat', () {
      expect(Weapon.belt.windUp, lessThan(Weapon.cricketBat.windUp));
      expect(Weapon.belt.rest, lessThan(Weapon.cricketBat.rest));
      expect(Weapon.belt.damage, lessThan(Weapon.cricketBat.damage));
      final world = setUpon(HunterProfile.stub, apart: 0.7).world;
      run(world, seconds: 0.5);
      expect(world.player.health, Player.fullHealth - Weapon.belt.damage);
    });

    test('with a slingshot stands off and shoots', () {
      final (:world, :rival) = setUpon(HunterProfile.slink, apart: 5);
      final from = rival.position.clone();
      final events = <GameEventType>[];
      while (!events.contains(GameEventType.stoneShot)) {
        events.addAll(run(world));
      }
      expect(rival.position.distanceTo(from), lessThan(3));
      expect(world.stones, hasLength(1));
      events.addAll(run(world, seconds: 0.6));
      expect(events, contains(GameEventType.playerHurt));
      expect(world.player.health, Player.fullHealth - Weapon.slingshot.damage);
      expect(world.stones, isEmpty);
    });

    test('whose stone meets a wall first hurts nobody', () {
      final world = GameWorld(
        levelOf(['#########', '#P..#...#', '#.......#', '#########']),
      );
      world.stones.add(
        Stone(
          position: Vector2(7.5, 1.5),
          towards: world.player.position,
          by: HunterProfile.slink,
          damage: 15,
        ),
      );
      run(world, seconds: 1);
      expect(world.stones, isEmpty);
      expect(world.player.health, Player.fullHealth);
    });

    test('who is hit by a ball breaks off his blow', () {
      final (:world, :rival) = setUpon(HunterProfile.moose);
      while (rival.windUp == null) {
        run(world);
      }
      world.player
        ..balls = 1
        ..angle = 0;
      run(world, intent: PlayerIntent()..throwBall = true);
      run(world, seconds: 1);
      expect(rival.isStunned, isTrue);
      expect(world.player.health, Player.fullHealth);
    });

    test('drags a player out of the locker that he saw him get into', () {
      final world = GameWorld(
        levelOf(['##########L###', '#3........P..#', '##############']),
      );
      final rival = world.hunters.single
        ..position = Vector2(6.5, 1.5)
        ..facing = 0;
      while (!rival.isChasing) {
        run(world);
      }
      world.player.angle = -math.pi / 2;
      run(world, intent: interacting());
      expect(world.player.isHiding, isTrue);
      run(world, seconds: 2);
      expect(world.player.isHiding, isFalse);
      expect(world.status, WorldStatus.running);
      expect(world.player.health, lessThan(Player.fullHealth));
    });

    test('drags him out once if he got into it from under a desk', () {
      final world = GameWorld(
        levelOf(['####L######', '#P..t..3..#', '#.........#', '###########']),
      );
      world.player
        ..position = Vector2(4.5, 1.5)
        ..angle = -math.pi / 2;
      run(world, intent: PlayerIntent()..crawl = true);
      world.hunters.single
        ..position = Vector2(6.1, 1.5)
        ..facing = math.pi
        ..suspicion = 1
        ..enter(HunterState.chasing);
      run(world);
      expect(world.hunters.single.seesPlayer, isTrue);
      run(world, intent: interacting());
      expect(world.player.isHiding, isTrue);
      final events = run(world, seconds: 0.5);
      expect(world.player.isHiding, isFalse);
      expect(world.player.isTuckedUnder, isFalse);
      expect(
        events.where((event) => event == GameEventType.playerHurt),
        hasLength(1),
      );
    });

    test('with a slingshot beats a player who stands still in a corner', () {
      final world = GameWorld(
        levelOf([
          '########',
          '#P.....#',
          for (var row = 0; row < 5; row++) '#......#',
          '########',
        ]),
      );
      world.player.position = Vector2(6.8, 6.8);
      world.hunters.add(
        Hunter(
            profile: HunterProfile.slink,
            position: Vector2(3.5, 3.5),
            grid: world.grid,
          )
          ..facing = math.pi / 4
          ..suspicion = 1
          ..enter(HunterState.chasing),
      );
      run(world, seconds: 30);
      expect(world.status, WorldStatus.caught);
    });
  });

  group('a teacher', () {
    const school = LevelDefinition(
      name: 'Two rooms',
      briefing: '',
      debriefing: '',
      exit: 'door',
      errands: [findKeys],
      theme: LevelTheme.playground,
      rows: ['#########', '#P..2.#.#', '#########'],
      detention: (x: 7, y: 1),
    );

    GameWorld caughtByTheTeacher([LevelDefinition? level]) {
      final world = GameWorld(level ?? school);
      final teacher = world.hunters.first..facing = 0;
      world.player.position = teacher.position + Vector2(-0.3, 0);
      return world;
    }

    test('gives detention: half a minute in the room kept for it', () {
      final world = caughtByTheTeacher();
      final teacher = world.hunters.single..suspicion = 0.8;
      final home = teacher.home.clone();
      teacher.position = Vector2(3.5, 1.5);
      world.player.position = Vector2(3.2, 1.5);
      final events = seize(world);
      expect(events, contains(GameEventType.detentionGiven));
      expect(world.status, WorldStatus.running);
      expect(world.player.position, Vector2(7.5, 1.5));
      expect(world.detentions, 1);
      expect(world.timesCaught, 1);
      expect(world.elapsed, greaterThan(30));
      expect(world.secondsSinceDetention, lessThan(0.1));
      expect(teacher.position, home);
      expect(teacher.suspicion, 0);
      expect(world.message?.speaker, 'Mr Stroud');
    });

    test('has nobody come running for a whistle blown as he did it', () {
      final world = caughtByTheTeacher(
        levelOf(
          [
            '#########',
            '#P..2.#.#',
            '#######.#',
            '#3....#.#',
            '#########',
          ],
          detention: (x: 7, y: 1),
        ),
      );
      const step = 1 / 60;
      final events = [
        for (var i = 0; i < 90 && world.detentions == 0; i++) ...run(world),
      ];
      expect(
        events,
        containsAll([GameEventType.whistleBlown, GameEventType.detentionGiven]),
      );
      world.step(step, PlayerIntent());
      expect(world.hunters, hasLength(2));
      expect(world.hunters.where((hunter) => hunter.isAlert), isEmpty);
    });

    test('has had enough the third time', () {
      final world = caughtByTheTeacher();
      for (var given = 1; given <= GameWorld.detentionsAllowed; given++) {
        seize(world);
        expect(world.detentions, given);
        world.player.position =
            world.hunters.single.position + Vector2(-0.3, 0);
      }
      seize(world);
      expect(world.status, WorldStatus.caught);
      expect(world.caughtBy, HunterProfile.stroud);
    });

    test('ends a level that has no room to keep the player in', () {
      final world = caughtByTheTeacher(levelOf(school.rows));
      seize(world);
      expect(world.status, WorldStatus.caught);
    });

    test('gives a player who tries again a clean sheet', () {
      final world = caughtByTheTeacher();
      for (var given = 0; given <= GameWorld.detentionsAllowed; given++) {
        seize(world);
        world.player.position =
            world.hunters.single.position + Vector2(-0.3, 0);
      }
      final again = GameWorld.retrying(world);
      expect(again.detentions, 0);
      expect(again.player.health, Player.fullHealth);
    });
  });

  test('the Head expels on the spot, whatever room there is', () {
    final world = GameWorld(
      const LevelDefinition(
        name: 'Office',
        briefing: '',
        debriefing: '',
        exit: 'door',
        errands: [findKeys],
        theme: LevelTheme.playground,
        rows: ['#########', '#P..1.#.#', '#########'],
        detention: (x: 7, y: 1),
      ),
    );
    world.player.position = Vector2(4.2, 1.5);
    seize(world);
    expect(world.status, WorldStatus.caught);
    expect(world.caughtBy, HunterProfile.grimsby);
    expect(world.detentions, 0);
  });

  group('the water fountain', () {
    GameWorld facingIt() =>
        GameWorld(levelOf(['#N###', '#P..#', '#####']))
          ..player.angle = -math.pi / 2;

    test('is no use to a player who is not hurt', () {
      expect(facingIt().availableInteraction, isNull);
    });

    test('sets a hurt player right', () {
      final world = facingIt()..player.hurt(60);
      expect(world.availableInteraction, Interaction.drink);
      run(world, intent: interacting());
      expect(world.player.health, Player.fullHealth);
      expect(world.availableInteraction, isNull);
    });
  });

  group('walking into a hunter', () {
    GameWorld bumpedInto() {
      final world = GameWorld(levelOf(['########', '#P.1...#', '########']))
        ..hunters.single.facing = 0;
      world.player.position = Vector2(3, 1.5);
      return world;
    }

    test('startles him, and then he has the player', () {
      final world = bumpedInto();
      expect(run(world), contains(GameEventType.chaseBegan));
      expect(world.status, WorldStatus.running);
      expect(run(world, seconds: 1.2), contains(GameEventType.caught));
    });

    test('leaves the player a moment to run for it', () {
      final world = bumpedInto()
        ..player.position = Vector2(4, 1.5)
        ..player.angle = 0;
      final running = PlayerIntent()
        ..forward = 1
        ..run = true;
      run(world, seconds: 0.6, intent: running);
      expect(world.status, WorldStatus.running);
      final gap = world.player.position.distanceTo(
        world.hunters.single.position,
      );
      expect(gap, greaterThan(1.5));
    });
  });

  test('danger is how sure the most suspicious hunter is', () {
    final world = GameWorld(levelOf(openField));
    expect(world.danger, 0);
  });

  test('the player knows of hunters in view or within earshot', () {
    final world = GameWorld(
      levelOf(['##############', '#1..........P#', '##############']),
    )..player.angle = math.pi;
    final hunter = world.hunters.single;
    expect(world.isAwareOf(hunter), isTrue);
    world.player.angle = 0;
    expect(world.isAwareOf(hunter), isFalse);
    hunter.position = Vector2(8.5, 1.5);
    expect(world.isAwareOf(hunter), isTrue);
  });
}
