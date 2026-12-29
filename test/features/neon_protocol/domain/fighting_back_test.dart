import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/hunter_profile.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/level_definition.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/message.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/pickup_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_event.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_world.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/haze.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/hunter.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/hunter_brain.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player_intent.dart';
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

PlayerIntent spilling() => PlayerIntent()..spillMarbles = true;

PlayerIntent throwingADuster() => PlayerIntent()..throwDuster = true;

PlayerIntent shoving() => PlayerIntent()..shove = true;

void main() {
  group('marbles', () {
    const corridor = ['##########', '#P......2#', '##########'];

    /// Mr Stroud at the far end, with a bag spilt half-way between them.
    GameWorld withMarblesInHisWay() {
      final world = GameWorld(levelOf(corridor));
      world.player
        ..marbles = 1
        ..position = Vector2(5.5, 1.5);
      run(world, intent: spilling());
      world.player.position = Vector2(1.5, 1.5);
      world.hunters.single.facing = math.pi;
      return world;
    }

    test('come by the bag, and no more than two fit in the pockets', () {
      final world = GameWorld(levelOf(['########', '#Po.o.o#', '########']));
      walkTo(world, x: 6.5);
      expect(world.player.marbles, Player.mostMarbles);
      expect(world.pickups.where((bag) => !bag.collected), hasLength(1));
    });

    test('are spilt where he stands, and that is heard', () {
      final world = GameWorld(levelOf(room))..player.marbles = 2;
      final events = run(world, intent: spilling());
      expect(events, contains(GameEventType.marblesSpilt));
      expect(world.player.marbles, 1);
      expect(world.marbles.single.position, world.player.position);
    });

    test('stay in the bag of a player who has none or is hiding', () {
      final world = GameWorld(levelOf(room));
      expect(run(world, intent: spilling()), isEmpty);
      world.player
        ..marbles = 1
        ..hideIn(0, 1, outwards: Vector2(1, 0));
      run(world, intent: spilling());
      expect(world.player.marbles, 1);
      expect(world.marbles, isEmpty);
    });

    test('bring down whoever walks onto them', () {
      final world = withMarblesInHisWay();
      final events = eventsOf(world, seconds: 3);
      final falls = events.where(
        (event) => event.type == GameEventType.fellOver,
      );
      expect(falls.single.hunter, HunterProfile.stroud);
      expect(world.hunters.single.isStunned, isTrue);
      expect(world.hunters.single.position.x, greaterThan(5));
      expect(world.message?.words, 'Mind the marbles, sir.');
    });

    test('are heard to bring him down', () {
      final world = GameWorld(
        levelOf([
          '##########',
          '#P......1#',
          '#####.####',
          '#####.####',
          '#####.####',
          '#####3####',
          '##########',
        ]),
      );
      world.player
        ..marbles = 1
        ..position = Vector2(5.5, 1.5);
      run(world, intent: spilling());
      world.player.position = Vector2(1.5, 1.5);
      world.hunters.first.facing = math.pi;
      final moose = world.hunters.last..facing = 0;
      while (!world.hunters.first.isStunned) {
        run(world);
        expect(moose.isAlert, isFalse);
      }
      run(world, seconds: 0.1);
      expect(moose.isAlert, isTrue);
    });

    test('bring nobody down twice', () {
      final world = withMarblesInHisWay();
      final events = run(world, seconds: 12);
      expect(
        events.where((type) => type == GameEventType.fellOver),
        hasLength(1),
      );
      expect(world.status, WorldStatus.caught);
    });

    test('leave alone somebody who stands still on them', () {
      final world = withMarblesInHisWay();
      final teacher = world.hunters.single
        ..position = Vector2(5.5, 1.5)
        ..facing = 0
        ..restSeconds = 60
        ..enter(HunterState.waiting);
      run(world, seconds: 1);
      expect(teacher.isStunned, isFalse);
    });

    test('wear off like a ball does', () {
      final world = withMarblesInHisWay();
      final teacher = world.hunters.single;
      while (!teacher.isStunned) {
        run(world);
      }
      teacher.facing = 0;
      run(world, seconds: HunterBrain.stunSeconds + 0.1);
      expect(teacher.state, HunterState.lookingAround);
    });
  });

  group('a chalk duster', () {
    const corridor = ['##############', '#P..........1#', '##############'];

    test('is come by, and no more than two fit in the pockets', () {
      final world = GameWorld(levelOf(['########', '#Pe.e.e#', '########']));
      walkTo(world, x: 6.5);
      expect(world.player.dusters, Player.mostDusters);
      expect(world.pickups.where((duster) => !duster.collected), hasLength(1));
    });

    test('is thrown the way he looks, and bursts where it comes down', () {
      final world = GameWorld(levelOf(openField));
      world.player
        ..dusters = 2
        ..angle = 0;
      final thrown = run(world, intent: throwingADuster());
      expect(thrown, contains(GameEventType.dusterThrown));
      expect(world.player.dusters, 1);
      expect(world.dusters, hasLength(1));
      expect(run(world, seconds: 3), contains(GameEventType.dusterBurst));
      expect(world.dusters, isEmpty);
      expect(world.haze.clouds.single.centre.x, greaterThan(4));
      expect(
        world.pickups.where((left) => left.type == PickupType.duster),
        isEmpty,
      );
    });

    test('bursts on the first wall that it meets', () {
      final world = GameWorld(levelOf(room));
      world.player
        ..dusters = 1
        ..angle = 0;
      run(world, intent: throwingADuster());
      final events = run(world, seconds: 0.5);
      expect(events, contains(GameEventType.dusterBurst));
      expect(world.haze.clouds.single.centre.x, inInclusiveRange(3, 4));
    });

    test('stays in the pocket of a player who has none or is hiding', () {
      final world = GameWorld(levelOf(room));
      expect(run(world, intent: throwingADuster()), isEmpty);
      world.player
        ..dusters = 1
        ..hideIn(0, 1, outwards: Vector2(1, 0));
      run(world, intent: throwingADuster());
      expect(world.player.dusters, 1);
      expect(world.dusters, isEmpty);
    });

    test('blinds whoever it bursts on', () {
      final world = GameWorld(levelOf(corridor));
      world.player
        ..dusters = 1
        ..angle = 0;
      run(world, intent: throwingADuster());
      final events = run(world, seconds: 1.5);
      final headmaster = world.hunters.single;
      expect(events, contains(GameEventType.dusterBurst));
      expect(headmaster.isStunned, isTrue);
      expect(
        world.haze.clouds.single.centre.distanceTo(headmaster.position),
        lessThan(PowderCloud.radius),
      );
      expect(world.teachersHit, 0);
    });

    test('hides him from somebody the far side of its cloud', () {
      final world = GameWorld(levelOf(corridor));
      final headmaster = world.hunters.single
        ..position = Vector2(9.5, 1.5)
        ..facing = math.pi;
      run(world);
      expect(headmaster.seesPlayer, isTrue);
      world.player
        ..dusters = 1
        ..angle = 0
        ..pitch = -0.4;
      run(world, intent: throwingADuster());
      run(world, seconds: 1);
      expect(world.haze.clouds, hasLength(1));
      expect(headmaster.isStunned, isFalse);
      expect(headmaster.seesPlayer, isFalse);
    });
  });

  group('a shove', () {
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

    double apart(GameWorld world, Hunter hunter) =>
        hunter.position.distanceTo(world.player.position);

    test('sends whoever is upon him staggering back', () {
      final (:world, :rival) = setUpon(HunterProfile.moose);
      expect(world.isWorthShoving, isTrue);
      final events = eventsOf(world, intent: shoving());
      final shoves = events.where(
        (event) => event.type == GameEventType.shoved,
      );
      expect(shoves.single.hunter, HunterProfile.moose);
      expect(rival.isReeling, isTrue);
      expect(apart(world, rival), greaterThan(1.5));
      expect(world.isWorthShoving, isFalse);
    });

    test('breaks off the blow that he had begun', () {
      final (:world, :rival) = setUpon(HunterProfile.moose);
      while (rival.windUp == null) {
        run(world);
      }
      run(world, intent: shoving());
      expect(rival.windUp, isNull);
      run(world, seconds: 0.7);
      expect(world.player.health, Player.fullHealth);
    });

    test('wears off, and he comes on again knowing who it was', () {
      final (:world, :rival) = setUpon(HunterProfile.moose);
      run(world, intent: shoving());
      final thrownBackTo = rival.position.clone();
      run(world, seconds: rival.profile.reelSeconds - 0.1);
      expect(rival.position, thrownBackTo);
      expect(rival.isChasing, isTrue);
      run(world, seconds: 2);
      expect(rival.isReeling, isFalse);
      expect(world.player.health, lessThan(Player.fullHealth));
    });

    test('has to be got over before the next one', () {
      final (:world, :rival) = setUpon(HunterProfile.stub);
      run(world, intent: shoving());
      rival
        ..reelingLeft = 0
        ..position = world.player.position + Vector2(0.8, 0);
      expect(
        run(world, intent: shoving()),
        isNot(contains(GameEventType.shoved)),
      );
      run(world, seconds: Player.secondsBetweenShoves);
      rival.position = world.player.position + Vector2(0.8, 0);
      expect(run(world, intent: shoving()), contains(GameEventType.shoved));
    });

    test('at nobody has to be got over all the same', () {
      final (:world, :rival) = setUpon(HunterProfile.stub, apart: 4);
      expect(world.isWorthShoving, isFalse);
      expect(
        run(world, intent: shoving()),
        isNot(contains(GameEventType.shoved)),
      );
      expect(rival.isReeling, isFalse);
      rival.position = world.player.position + Vector2(0.8, 0);
      expect(
        run(world, intent: shoving()),
        isNot(contains(GameEventType.shoved)),
      );
    });

    test('does not go through a wall', () {
      final world = GameWorld(levelOf(['#####', '#P#3#', '#####']));
      final rival = world.hunters.single
        ..position = world.player.position + Vector2(1.1, 0);
      run(world, intent: shoving());
      expect(rival.isReeling, isFalse);
    });

    test('cannot be given from a locker or from flat on the floor', () {
      final (:world, :rival) = setUpon(HunterProfile.moose);
      run(world, intent: shoving()..crawl = true);
      expect(rival.isReeling, isFalse);
      world.player.hideIn(0, 1, outwards: Vector2(1, 0));
      run(world, intent: shoving());
      expect(rival.isReeling, isFalse);
    });

    test('keeps a teacher’s hands off him, and goes on his report', () {
      final world = GameWorld(
        levelOf(
          ['#########', '#P..2.#.#', '#########'],
          detention: (x: 7, y: 1),
        ),
      );
      final teacher = world.hunters.single..facing = 0;
      world.player.position = teacher.position + Vector2(-1, 0);
      run(world, intent: shoving());
      expect(teacher.isReeling, isTrue);
      expect(teacher.isChasing, isTrue);
      expect(world.teachersShoved, 1);
      expect(world.teachersHit, 0);
      expect(world.report.comment, contains('not to be pushed over'));
      world.player.position = teacher.position + Vector2(-0.3, 0);
      run(world, seconds: 0.5);
      expect(world.detentions, 0);
      expect(world.status, WorldStatus.running);
    });

    test('is over for somebody whom a ball then knocks silly', () {
      final (:world, :rival) = setUpon(HunterProfile.moose);
      run(world, intent: shoving());
      world.player
        ..balls = 1
        ..angle = 0;
      run(world, intent: PlayerIntent()..throwBall = true);
      run(world, seconds: 0.5);
      expect(rival.isStunned, isTrue);
      expect(rival.isReeling, isFalse);
    });
  });

  group('a rival whom the player bumps into', () {
    for (final (profile, letter) in [
      (HunterProfile.stub, '5'),
      (HunterProfile.moose, '3'),
    ]) {
      test('gives him time to back off, as ${profile.fullName}', () {
        final world = GameWorld(
          levelOf(['##########', '#P..$letter....#', '##########']),
          random: math.Random(2),
        );
        final rival = world.hunters.single
          ..facing = 0
          ..restSeconds = 1000;
        world.player.position = rival.position + Vector2(-0.5, 0);
        run(world);
        expect(rival.isStartled, isTrue);
        while (rival.isStartled) {
          expect(rival.windUp, isNull);
          run(world);
        }
        expect(world.blowsTaken, 0);
        run(world, seconds: 1);
        expect(world.blowsTaken, greaterThan(0));
      });
    }
  });

  test('a checkpoint keeps what he had in his pockets', () {
    const call = Errand(
      item: PickupType.phone,
      objective: 'Take a phone',
      reply: Message('Rice', 'Got it.'),
    );
    final world = GameWorld(
      levelOf(
        ['###########', '#P.k..p..X#', '###########'],
        errands: [findKeys, call],
      ),
    );
    world.player
      ..marbles = 2
      ..dusters = 1;
    walkTo(world, x: 3.5);
    world.player
      ..marbles = 0
      ..dusters = 0;
    world.hunters.add(
      Hunter(
        profile: HunterProfile.grimsby,
        position: world.player.position.clone(),
        grid: world.grid,
      )..enter(HunterState.chasing),
    );
    run(world);
    expect(world.status, WorldStatus.caught);
    final again = GameWorld.retrying(world);
    expect(again.player.marbles, 2);
    expect(again.player.dusters, 1);
  });

  test('a teacher shoved before a catch is still on the report after it', () {
    final world = GameWorld(levelOf(['#######', '#P.k.2#', '#######']));
    final teacher = world.hunters.single;
    walkTo(world, x: 3.5);
    world.player.position = teacher.position + Vector2(-1, 0);
    run(world, intent: shoving());
    teacher.reelingLeft = 0;
    world.player.position = teacher.position + Vector2(-0.3, 0);
    run(world);
    expect(world.status, WorldStatus.caught);
    expect(GameWorld.retrying(world).teachersShoved, 1);
  });
}
