import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/data/levels/school.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/hunter_profile.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_event.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_world.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/hunter.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player_intent.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/rice_remarks.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/controllers/hud_state.dart';
import 'package:vector_math/vector_math.dart';

import '../helpers/test_levels.dart';
import '../playtest/sneak.dart';

const double _step = 1 / 60;

/// The keys are in the corner behind the player, so that nothing he throws
/// ahead of him lands on his way.
const _field = [
  '####################',
  '#k.................#',
  '#..................#',
  '#..................#',
  '#..................#',
  '#..................#',
  '#P.................#',
  '#..................#',
  '####################',
];

void main() {
  late GameWorld world;

  /// The player looks along his row at whoever is put in the field.
  void meet(Map<HunterProfile, Vector2> places) {
    world = GameWorld(levelOf(_field), random: math.Random(3));
    world.player
      ..position = Vector2(3.5, 6.5)
      ..angle = 0
      ..balls = 1;
    world.hunters.addAll([
      for (final MapEntry(key: profile, value: place) in places.entries)
        Hunter(profile: profile, position: place, grid: world.grid)
          ..restSeconds = 1000,
    ]);
    world.eye.settle(world.player, world.grid);
  }

  /// The second step knows what the hunters saw in the first.
  Forecast forecast() {
    for (var step = 0; step < 2; step++) {
      world.step(_step, PlayerIntent()..aim = true);
    }
    return HudState.of(world).aim!;
  }

  group('one who hears it', () {
    test('goes to look', () {
      meet({HunterProfile.stub: Vector2(14.5, 2.5)});
      expect(forecast(), (words: 'Stub will go and look', isWarning: false));
    });

    test('comes for the player once he no longer believes in balls', () {
      meet({HunterProfile.stub: Vector2(14.5, 2.5)});
      world.hunters.single.ballsFollowed = HunterProfile.stub.ballsBelieved;
      expect(
        forecast(),
        (words: 'No good: Stub would come for you', isWarning: true),
      );
      world.step(_step, PlayerIntent()..throwBall = true);
      final events = <GameEvent>[];
      for (var i = 0; i < 8 / _step; i++) {
        world.step(_step, PlayerIntent());
        events.addAll(world.takeEvents());
      }
      expect(
        events.map((event) => event.type),
        contains(GameEventType.sawThroughIt),
      );
    });

    test('only turns to it when he is Slink and far off', () {
      meet({HunterProfile.slink: Vector2(14.5, 2.5)});
      expect(
        forecast(),
        (words: 'Slink will only turn to look', isWarning: false),
      );
    });

    test('is not drawn while he has the player in his sight', () {
      meet({HunterProfile.moose: Vector2(8.5, 5.5)});
      world.hunters.single.facing = math.pi;
      expect(
        forecast(),
        (words: 'Moose is looking at you', isWarning: true),
      );
    });
  });

  test('one who is running off hears nothing', () {
    meet({HunterProfile.stub: Vector2(14.5, 2.5)});
    world.hunters.single
      ..route.rebuild(17, 1)
      ..enter(HunterState.fleeing);
    expect(forecast(), (words: 'Nobody will hear it there', isWarning: true));
  });

  test('whoever goes is named before whoever only looks', () {
    meet({
      HunterProfile.slink: Vector2(14.5, 1.5),
      HunterProfile.stub: Vector2(14.5, 3.5),
      HunterProfile.grimsby: Vector2(12.5, 3.5),
    });
    expect(
      forecast().words,
      'Stub and Dr Grimsby will go and look',
    );
  });

  test('a ball that would leave him in the way is a bad one', () {
    meet({HunterProfile.stub: Vector2(3.5, 7.5)});
    world.player
      ..position = Vector2(11.5, 1.5)
      ..angle = math.pi;
    world.eye.settle(world.player, world.grid);
    expect(
      forecast(),
      (words: 'Bad spot: Stub would block your way', isWarning: true),
    );
  });

  group('a direct hit', () {
    test('on a rival is no warning, whoever else is near', () {
      meet({HunterProfile.stub: Vector2(9.5, 6.5)});
      expect(forecast(), (words: 'Right at Stub', isWarning: false));
      meet({
        HunterProfile.stub: Vector2(9.5, 6.5),
        HunterProfile.moose: Vector2(11.5, 3.5),
      });
      expect(forecast(), (words: 'Right at Stub', isWarning: false));
    });

    test('on a teacher warns of what it costs, whoever else is near', () {
      meet({HunterProfile.stroud: Vector2(9.5, 6.5)});
      const onHisReport = (
        words: 'Right at Mr Stroud: bad conduct',
        isWarning: true,
      );
      expect(forecast(), onHisReport);
      meet({
        HunterProfile.stroud: Vector2(9.5, 6.5),
        HunterProfile.moose: Vector2(11.5, 3.5),
      });
      expect(forecast(), onHisReport);
    });
  });

  test('Rice never calls a throw bad that was not warned about', () {
    var good = 0;
    var warned = 0;
    for (var seed = 0; seed < 8; seed++) {
      for (var turn = 0; turn < 8; turn++) {
        final player = Sneak(GameWorld(school, random: math.Random(seed)))
          ..standFor(seconds: 1 + seed % 5)
          ..goTo((x: 4, y: 5), seconds: 10);
        final world = player.world;
        if (world.player.balls == 0) continue;
        world.player.angle = turn * math.pi / 4;
        player
          ..standFor(seconds: 0.5)
          ..intent.aim = true
          ..step();
        final isWarned = HudState.of(world).aim!.isWarning;
        player.intent
          ..aim = false
          ..throwBall = true;
        player
          ..step()
          ..standFor(seconds: 6);
        isWarned ? warned++ : good++;
        if (isWarned) continue;
        expect(
          world.said,
          isNot(contains(Aside.decoyInTheWay)),
          reason: 'attempt $seed, turned $turn eighths',
        );
      }
    }
    expect(good, greaterThan(10));
    expect(warned, greaterThan(10));
  });
}
