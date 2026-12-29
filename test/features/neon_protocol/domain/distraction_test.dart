import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/hunter_profile.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_event.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_world.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/hunter.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player_intent.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/rice_remarks.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/thrown_ball.dart';
import 'package:vector_math/vector_math.dart';

import '../helpers/test_levels.dart';

const double _step = 1 / 60;

/// The player waits in a side room off a hall that Stub has to himself, with
/// the keys at the far end of it.
const _hall = [
  '##############',
  '#............#',
  '#....5.......#',
  '#............#',
  '###.##########',
  '#P..........k#',
  '##############',
];

void main() {
  late GameWorld world;
  late Hunter hunter;

  GameWorld worldWith(HunterProfile profile) {
    final letter = switch (profile) {
      HunterProfile.grimsby => '1',
      HunterProfile.stroud => '2',
      HunterProfile.moose => '3',
      HunterProfile.slink => '4',
      HunterProfile.stub => '5',
    };
    return GameWorld(
      levelOf([for (final row in _hall) row.replaceAll('5', letter)]),
      random: math.Random(3),
    );
  }

  setUp(() {
    world = worldWith(HunterProfile.stub);
    hunter = world.hunters.single;
  });

  List<GameEvent> run(double seconds, {bool Function()? until}) {
    final events = <GameEvent>[];
    final end = world.elapsed + seconds;
    while (world.elapsed < end && !(until?.call() ?? false)) {
      world.step(_step, PlayerIntent());
      events.addAll(world.takeEvents());
    }
    return events;
  }

  void throwTo(Vector2 place, {Vector2? from}) => world.balls.add(
    ThrownBall(
      from: from ?? place,
      target: place,
      targetHeight: 0,
      facing: 0,
    ),
  );

  bool hasArrived() => hunter.state == HunterState.lookingAround;

  group('one who hears a ball', () {
    test('goes to it, and is not on to the player', () {
      throwTo(Vector2(10.5, 2.5));
      run(6, until: hasArrived);
      expect(hunter.isDistracted, isTrue);
      expect(hunter.position.distanceTo(Vector2(10.5, 2.5)), lessThan(3));
      expect(world.awareness, Awareness.unnoticed);
    });

    test('keeps his eyes on it and does not look back over his shoulder', () {
      throwTo(Vector2(10.5, 2.5));
      run(6, until: hasArrived);
      final towardsIt = hunter.facing;
      while (hunter.state == HunterState.lookingAround) {
        expect((hunter.facing - towardsIt).abs(), lessThan(0.6));
        run(_step);
      }
    });

    test('misses footsteps that he would have heard, but not a run', () {
      final quiet = worldWith(HunterProfile.stub);
      world = quiet;
      hunter = quiet.hunters.single;
      throwTo(Vector2(10.5, 2.5));
      run(6, until: hasArrived);
      quiet.player.position = hunter.position + Vector2(-2.4, 0);
      hunter.facing = 0;
      final walking = PlayerIntent()..strafe = 0.1;
      quiet.step(_step, walking);
      expect(hunter.isDistracted, isTrue);

      quiet.player.angle = math.pi;
      quiet.step(
        _step,
        PlayerIntent()
          ..forward = 1
          ..run = true,
      );
      expect(hunter.isDistracted, isFalse);
    });
  });

  group('one who has followed enough of them', () {
    Set<HunterProfile> thoseWhoSeeThrough({required int balls}) => {
      for (final profile in HunterProfile.values)
        if (_seesThrough(profile, balls: balls, worldWith: worldWith)) profile,
    };

    test('goes to see who throws them, the Head first and Moose never', () {
      expect(thoseWhoSeeThrough(balls: 1), isEmpty);
      expect(thoseWhoSeeThrough(balls: 2), {HunterProfile.grimsby});
      expect(
        thoseWhoSeeThrough(balls: 3),
        containsAll([
          HunterProfile.grimsby,
          HunterProfile.stroud,
          HunterProfile.stub,
        ]),
      );
      expect(
        thoseWhoSeeThrough(balls: 6),
        isNot(contains(HunterProfile.moose)),
      );
    });

    test('counts each ball, though all come from one place', () {
      const same = (x: 1.5, y: 1.5);
      for (final landing in [Vector2(10.5, 2.5), Vector2(9.5, 1.5)]) {
        throwTo(landing, from: Vector2(same.x, same.y));
        run(1.5);
      }
      expect(hunter.ballsFollowed, 2);
    });

    test('counts one ball once, whatever he hears between its bounces', () {
      var bounces = 0;
      throwTo(Vector2(10.5, 2.5));
      for (var i = 0; i < 2 / _step; i++) {
        final isBetweenBounces = bounces == 1 && i.isEven;
        world.player.position = isBetweenBounces
            ? hunter.position + Vector2(-1.5, 0)
            : Vector2(1.5, 5.5);
        hunter.facing = 0;
        world.step(
          _step,
          PlayerIntent()
            ..forward = isBetweenBounces ? 1 : 0
            ..run = isBetweenBounces,
        );
        bounces += world
            .takeEvents()
            .where((event) => event.type == GameEventType.ballBounced)
            .length;
      }
      expect(bounces, greaterThan(1));
      expect(hunter.ballsFollowed, 1);
    });

    test('heads for where the last was thrown from', () {
      hunter.ballsFollowed = hunter.profile.ballsBelieved;
      throwTo(Vector2(10.5, 2.5), from: Vector2(1.5, 1.5));
      final events = run(
        8,
        until: () => hunter.route.leadsTo(1, 1),
      );
      expect(hunter.route.leadsTo(1, 1), isTrue);
      expect(
        [for (final event in events) event.type],
        contains(GameEventType.sawThroughIt),
      );
      expect(world.said, contains(Aside.sawThroughIt));
    });
  });

  group('Rice', () {
    test('says to go once whoever it is has his back turned', () {
      throwTo(Vector2(11.5, 1.5));
      run(8, until: () => world.said.isNotEmpty);
      expect(world.said, {Aside.decoy});
      expect(world.distraction?.opening, Opening.clear);
      expect(
        (hunter.position - world.player.position).length,
        greaterThan(3),
      );
    });

    test('says to wait while whoever it is comes past him', () {
      world.player.position = Vector2(8.5, 1.5);
      hunter.facing = math.pi;
      throwTo(Vector2(11.5, 2.5));
      run(1, until: () => world.said.isNotEmpty);
      expect(world.said, {Aside.decoyComesPast});
    });

    test('owns up to a throw that has blocked his own way', () {
      throwTo(Vector2(6.5, 5.5));
      run(8, until: () => world.said.isNotEmpty);
      expect(world.distraction?.opening, Opening.inTheWay);
      expect(world.said, {Aside.decoyInTheWay});
    });
  });

  group('taking aim', () {
    PlayerIntent aiming() => PlayerIntent()..aim = true;

    test('shows where the ball will come down, and it does', () {
      world.player
        ..balls = 1
        ..angle = 0;
      world.eye.settle(world.player, world.grid);
      world.step(_step, aiming());
      final landing = world.aimedThrow!.landing;
      world
        ..takeEvents()
        ..step(_step, PlayerIntent()..throwBall = true);
      final events = run(2);
      final bounce = events.firstWhere(
        (event) => event.type == GameEventType.ballBounced,
      );
      expect(bounce.position.distanceTo(landing), lessThan(0.3));
    });

    test('names whoever would hear it', () {
      world.player.balls = 1;
      world.step(_step, aiming());
      expect(world.aimedThrow!.heardBy, [hunter]);
      hunter.position = Vector2(12.5, 1.5);
      world.player.pitch = -0.6;
      world.step(_step, aiming());
      expect(world.aimedThrow!.heardBy, isEmpty);
    });

    test('warns of whoever would come past him to get to it', () {
      final world = GameWorld(
        levelOf(['############', '#5....P....#', '############']),
        random: math.Random(3),
      );
      world.player
        ..balls = 1
        ..angle = 0;
      world.step(_step, aiming());
      expect(world.aimedThrow!.bringsPast, world.hunters.single);
      world.hunters.single.position = Vector2(10.5, 1.5);
      world.player.position = Vector2(1.5, 1.5);
      world.step(_step, aiming());
      expect(world.aimedThrow!.bringsPast, isNull);
    });

    test('takes a ball, and a free hand', () {
      world.step(_step, aiming());
      expect(world.aimedThrow, isNull);
      world.player.balls = 1;
      world.step(_step, aiming());
      expect(world.aimedThrow, isNotNull);
      expect(world.player.balls, 1);
      world.step(_step, PlayerIntent());
      expect(world.aimedThrow, isNull);
    });
  });
}

bool _seesThrough(
  HunterProfile profile, {
  required int balls,
  required GameWorld Function(HunterProfile) worldWith,
}) {
  final world = worldWith(profile);
  final hunter = world.hunters.single;
  var hasSeenThroughIt = false;
  for (var ball = 0; ball < balls; ball++) {
    final isNearTheLeft = ball.isEven;
    world.balls.add(
      ThrownBall(
        from: Vector2(isNearTheLeft ? 4.5 : 8.5, 1.5),
        target: Vector2(isNearTheLeft ? 3.5 : 9.5, 2.5),
        targetHeight: 0,
        facing: 0,
      ),
    );
    for (var i = 0; i < 20 / _step; i++) {
      world.step(_step, PlayerIntent());
      hasSeenThroughIt |= world.takeEvents().any(
        (event) => event.type == GameEventType.sawThroughIt,
      );
      if (i > 60 && !hunter.isAlert) break;
    }
  }
  return hasSeenThroughIt;
}
