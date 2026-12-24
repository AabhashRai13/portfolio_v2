import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/hunter_profile.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/level_area.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/level_definition.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/message.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/pickup_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/tile_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/weapon.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/attacks.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_event.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_world.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/haze.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/hunter.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/hunter_brain.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/pickup.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player_intent.dart';
import 'package:vector_math/vector_math.dart';

import '../helpers/test_levels.dart';

const double _step = 1 / 60;

List<GameEventType> run(
  GameWorld world, {
  double seconds = _step,
  PlayerIntent? intent,
}) {
  final held = intent ?? PlayerIntent();
  final events = <GameEventType>[];
  for (var i = 0; i < (seconds / _step).round(); i++) {
    world.step(_step, held);
    events.addAll(world.takeEvents().map((event) => event.type));
  }
  return events;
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

  group('hiding', () {
    const beside = ['#####', '#P.L#', '#####'];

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

    bool isHeardOpeningTheDoor({required bool creeping}) {
      final world = GameWorld(levelOf(outOfSight));
      world.hunters.single.facing = math.pi / 2;
      world.player.angle = 0;
      final events = run(world, intent: interacting()..creep = creeping);
      expect(events, contains(GameEventType.doorOpened));
      return world.hunters.single.isAlert;
    }

    test('that the player opens is heard, unless he creeps', () {
      expect(isHeardOpeningTheDoor(creeping: false), isTrue);
      expect(isHeardOpeningTheDoor(creeping: true), isFalse);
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
        inInclusiveRange(10, 14),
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
      run(world);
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
    run(world);
    expect(world.status, WorldStatus.caught);
    expect(world.caughtBy, HunterProfile.grimsby);
  });

  group('a rival', () {
    const yard = ['#########', '#P......#', '#.......#', '#########'];

    /// The rival stands a step east of the player and has seen him.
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
      while (!rival.isChasing) {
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
      final world = GameWorld(level ?? school)..hunters.single.facing = 0;
      world.player.position = world.hunters.single.position + Vector2(-0.3, 0);
      return world;
    }

    test('gives detention: half a minute in the room kept for it', () {
      final world = caughtByTheTeacher();
      final teacher = world.hunters.single..suspicion = 0.8;
      final home = teacher.home.clone();
      teacher.position = Vector2(3.5, 1.5);
      world.player.position = Vector2(3.2, 1.5);
      final events = run(world);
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

    test('has had enough the third time', () {
      final world = caughtByTheTeacher();
      for (var given = 1; given <= GameWorld.detentionsAllowed; given++) {
        run(world);
        expect(world.detentions, given);
        world.player.position =
            world.hunters.single.position + Vector2(-0.3, 0);
      }
      run(world);
      expect(world.status, WorldStatus.caught);
      expect(world.caughtBy, HunterProfile.stroud);
    });

    test('ends a level that has no room to keep the player in', () {
      final world = caughtByTheTeacher(levelOf(school.rows));
      run(world);
      expect(world.status, WorldStatus.caught);
    });

    test('gives a player who tries again a clean sheet', () {
      final world = caughtByTheTeacher();
      for (var given = 0; given <= GameWorld.detentionsAllowed; given++) {
        run(world);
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
    run(world);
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

  test('walking into a hunter is being caught', () {
    final world = GameWorld(levelOf(['######', '#P.1.#', '######']))
      ..hunters.single.facing = 0;
    world.player.position = Vector2(3, 1.5);
    expect(run(world), contains(GameEventType.caught));
    expect(world.status, WorldStatus.caught);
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
