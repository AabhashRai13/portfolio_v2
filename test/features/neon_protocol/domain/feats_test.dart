import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/hunter_profile.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/report_card.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/feats.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_event.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_world.dart';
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

  test('getting well away while somebody looks at a ball fools him', () {
    world.balls.add(
      ThrownBall(
        from: Vector2(9.5, 1.5),
        target: Vector2(11.5, 1.5),
        targetHeight: 0,
        facing: 0,
      ),
    );
    final intent = PlayerIntent()
      ..forward = 1
      ..creep = true;
    world.player.angle = 0;
    for (var i = 0; i < 240; i++) {
      world.step(_step, intent);
    }
    expect(world.feats.latest?.feat, Feat.fooled);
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
    }) => ReportCard.of(
      seconds: 100,
      parSeconds: 100,
      timesCaught: caught,
      chases: chases,
      feats: feats,
      mostFeatsInARow: row,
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
  });
}
      bool hasFoughtBack = false,
      hasFoughtBack: hasFoughtBack,

    test('calls nobody a ghost who was caught or hit somebody', () {
      expect(card(caught: 1).nickname, 'the Chancer');
      expect(card(caught: 1, feats: 7).nickname, 'the Chancer');
      expect(card(hasFoughtBack: true).nickname, 'the Scrapper');
      expect(card(hasFoughtBack: true, feats: 7).nickname, 'the Scrapper');
    });
