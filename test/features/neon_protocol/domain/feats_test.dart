import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/hunter_profile.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/report_card.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/feats.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_event.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_world.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/giveaway.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/hunter.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player_intent.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/thrown_ball.dart';
import 'package:vector_math/vector_math.dart';

import '../helpers/test_levels.dart';

const double _step = 1 / 60;

/// Moose stands in the middle and looks at the wall above him.
const _yard = [
  '################',
  '#......3.......#',
  '#..............#',
  '#..............#',
  '#P.............#',
  '################',
];

void main() {
  late GameWorld world;
  late Hunter moose;

  void face(double angle) => moose
    ..facing = angle
    ..enter(HunterState.waiting)
    ..restSeconds = 1000;

  setUp(() {
    world = GameWorld(levelOf(_yard), random: math.Random(1));
    moose = world.hunters.single;
  });

  /// Creeps along to [x] while Moose keeps looking the way he does.
  void creepTo(double x) {
    final intent = PlayerIntent()
      ..forward = 1
      ..creep = true;
    world.player.angle = x > world.player.position.x ? 0 : math.pi;
    for (var i = 0; i < 1200; i++) {
      if ((world.player.position.x - x).abs() < 0.1) return;
      face(-math.pi / 2);
      world.step(_step, intent);
    }
    fail('He never got to $x');
  }

  group('slipping past somebody', () {
    test('counts once the player is well away', () {
      creepTo(8);
      expect(world.feats.inAll, 0);
      creepTo(13);
      expect(world.feats.latest?.feat, Feat.slippedPast);
      expect(world.feats.latest?.over, HunterProfile.moose);
      expect(world.freshTriumph, isNotNull);
      expect(
        world.takeEvents().map((event) => event.type),
        contains(GameEventType.outsmarted),
      );
    });

    test('does not count again straight away', () {
      creepTo(13);
      creepTo(2);
      expect(world.feats.inAll, 1);
    });

    test('is nothing to a player who only stood there', () {
      world.player.position = Vector2(7.5, 4.5);
      for (var i = 0; i < 180; i++) {
        face(-math.pi / 2);
        world.step(_step, PlayerIntent());
      }
      moose.position = Vector2(14.5, 1.5);
      world
        ..player.position = Vector2(2.5, 4.5)
        ..step(_step, PlayerIntent());
      expect(world.feats.inAll, 0);
    });
  });

  group('while somebody looks at a ball', () {
    void bounceABall({required double x}) => world.balls.add(
      ThrownBall(
        from: Vector2(x, 1.5),
        target: Vector2(x, 1.5),
        targetHeight: 0,
        facing: 0,
      ),
    );

    void creep(double seconds, {required double Function() towards}) {
      final intent = PlayerIntent()
        ..forward = 1
        ..creep = true;
      for (var i = 0; i < seconds / _step; i++) {
        world.player.angle = towards();
        world.step(_step, intent);
      }
    }

    test('getting well away from him fools him, once', () {
      world.player.position = Vector2(7.5, 4.5);
      bounceABall(x: 10.5);
      creep(4, towards: () => math.pi);
      expect(world.feats.latest?.feat, Feat.fooled);
      bounceABall(x: 10.5);
      creep(4, towards: () => math.pi);
      expect(world.feats.inAll, 1);
    });

    test('pacing up and down fools nobody', () {
      bounceABall(x: 11.5);
      var ahead = 0.0;
      creep(
        5,
        towards: () {
          if (world.player.position.x > 3.5) ahead = math.pi;
          if (world.player.position.x < 2) ahead = 0;
          return ahead;
        },
      );
      expect(world.feats.inAll, 0);
    });

    test('walking up to him is no feat yet', () {
      bounceABall(x: 12.5);
      creep(4, towards: () => 0);
      expect(world.player.position.x, greaterThan(5.5));
      expect(world.feats.inAll, 0);
    });
  });

  group('a row unseen', () {
    test('ends when somebody makes him out who was about already', () {
      world.feats
        ..add(Feat.lifted)
        ..add(Feat.lifted);
      moose
        ..position = Vector2(8.5, 4.5)
        ..facing = math.pi
        ..drawnBy = Giveaway.heardABall
        ..enter(HunterState.lookingAround);
      world.player.position = Vector2(5.5, 4.5);
      while (world.awareness != Awareness.spotted) {
        moose.facing = math.pi;
        world.step(_step, PlayerIntent());
      }
      expect(world.feats.inARow, 0);
      expect(world.feats.mostInARow, 2);
    });

    test('ends with a detention that no chase led to', () {
      final world =
          GameWorld(
              levelOf(
                const ['####L#######', '#P.....2.#.#', '############'],
                detention: (x: 10, y: 1),
              ),
              random: math.Random(1),
            )
            ..feats.add(Feat.lifted)
            ..feats.add(Feat.lifted);
      world.player
        ..position = Vector2(4.5, 1.5)
        ..hideIn(4, 0, outwards: Vector2(0, 1));
      world.hunters.single
        ..position = Vector2(4.5, 1.5)
        ..drawnBy = Giveaway.missedSomething
        ..enter(HunterState.lookingAround);
      for (var i = 0; i < 20 / _step && world.detentions == 0; i++) {
        world.step(_step, PlayerIntent());
      }
      expect((world.detentions, world.chases), (1, 0));
      expect(world.feats.inARow, 0);
    });
  });

  group('no feat is made of', () {
    test('slipping past one while another gives chase', () {
      final stub = Hunter(
        profile: HunterProfile.stub,
        position: Vector2(1.5, 1.5),
        grid: world.grid,
      );
      world.hunters.add(stub);
      final intent = PlayerIntent()..forward = 1;
      world.player.angle = 0;
      for (var i = 0; i < 1200 && world.player.position.x < 14; i++) {
        face(-math.pi / 2);
        stub
          ..position = Vector2(1.5, 1.5)
          ..enter(HunterState.chasing);
        world.step(_step, intent);
      }
      expect(world.feats.inAll, 0);
    });

    test('being marched off from beside somebody', () {
      final world = GameWorld(
        levelOf(
          const ['##############', '#P...2...3.#.#', '##############'],
          detention: (x: 12, y: 1),
        ),
        random: math.Random(1),
      );
      final [teacher, moose] = world.hunters;
      teacher.secondsSinceScolded = 0;
      moose.secondsSinceScolded = 0;
      world.player
        ..position = Vector2(7, 1.5)
        ..angle = 0;
      final pacing = PlayerIntent()..creep = true;
      for (var i = 0; i < 4 / _step && world.detentions == 0; i++) {
        moose
          ..facing = 0
          ..enter(HunterState.waiting);
        teacher
          ..facing = math.pi
          ..enter(HunterState.waiting);
        if (i == 150) {
          teacher
            ..position = world.player.position.clone()
            ..enter(HunterState.chasing);
        }
        pacing.forward = (i ~/ 30).isEven ? 1 : -1;
        world.step(_step, pacing);
      }
      expect(world.detentions, 1);
      expect(
        world.takeEvents().map((event) => event.type),
        isNot(contains(GameEventType.outsmarted)),
      );
    });
  });

  test('getting the better of somebody sounds the all clear only while '
      'nobody is about to come', () {
    Iterable<GameEventType> soundedFor(HunterState another) {
      final world = GameWorld(levelOf(_yard), random: math.Random(1));
      final moose = world.hunters.single
        ..enter(HunterState.searching)
        ..remember();
      final stub = Hunter(
        profile: HunterProfile.stub,
        position: Vector2(14.5, 4.5),
        grid: world.grid,
      )..enter(another);
      final teacher = Hunter(
        profile: HunterProfile.stroud,
        position: Vector2(4.5, 1.5),
        grid: world.grid,
      );
      world.hunters.addAll([stub, teacher]);
      world.step(_step, PlayerIntent());
      expect(moose.isFleeing, isTrue);
      expect(world.feats.latest?.feat, Feat.toldOn);
      return world.takeEvents().map((event) => event.type);
    }

    expect(
      soundedFor(HunterState.waiting),
      contains(GameEventType.allClear),
    );
    expect(
      soundedFor(HunterState.chasing),
      isNot(contains(GameEventType.allClear)),
    );
  });

  group('taking what he came for', () {
    GameWorld besideTheKeys(List<String> rows) =>
        GameWorld(levelOf(rows), random: math.Random(1));

    test('with nobody about goes unseen', () {
      final world = besideTheKeys(['######', '#Pk.X#', '######']);
      walkTo(world, x: 2.2);
      expect(world.feats.latest?.feat, Feat.lifted);
    });

    test('with somebody right there is done under his nose', () {
      final world = besideTheKeys(['#########', '#Pk..3..#', '#########']);
      world.hunters.single
        ..facing = 0
        ..restSeconds = 1000;
      walkTo(world, x: 2.2);
      expect(world.feats.latest?.feat, Feat.underHisNose);
      expect(world.feats.latest?.over, HunterProfile.moose);
    });
  });

  test('a row ends when he is seen, and the longest is kept', () {
    final feats = Feats()
      ..add(Feat.lifted)
      ..add(Feat.fooled, over: HunterProfile.stub);
    expect(feats.latest?.inARow, 2);
    feats
      ..endTheRow()
      ..add(Feat.closeShave, over: HunterProfile.stub);
    expect((feats.inAll, feats.inARow, feats.mostInARow), (3, 1, 2));
  });

  group('the report', () {
    ReportCard card({
      int chases = 0,
      int caught = 0,
      int feats = 0,
      int row = 0,
      bool hasFoughtBack = false,
    }) => ReportCard.of(
      seconds: 100,
      parSeconds: 100,
      timesCaught: caught,
      chases: chases,
      feats: feats,
      mostFeatsInARow: row,
      hasFoughtBack: hasFoughtBack,
    );

    test('gives credit for five running', () {
      expect(card(row: 4).extraCredit, isNot(contains(ExtraCredit.onARoll)));
      expect(card(row: 5).extraCredit, contains(ExtraCredit.onARoll));
    });

    test('has a name for each way of going about it', () {
      expect(card().nickname, 'the Ghost');
      expect(card(feats: 7).nickname, 'the Fox');
      expect(card(chases: 4).nickname, 'the Eel');
      expect(card(chases: 1).nickname, 'the Chancer');
      expect(card(chases: 2, caught: 2).nickname, 'the Regular');
    });

    test('calls nobody a ghost who was caught or hit somebody', () {
      expect(card(caught: 1).nickname, 'the Chancer');
      expect(card(caught: 1, feats: 7).nickname, 'the Chancer');
      expect(card(hasFoughtBack: true).nickname, 'the Scrapper');
      expect(card(hasFoughtBack: true, feats: 7).nickname, 'the Scrapper');
    });
  });
}
