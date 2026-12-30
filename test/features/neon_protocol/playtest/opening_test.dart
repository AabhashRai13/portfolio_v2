import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/data/levels/school.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/hunter_profile.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/level_definition.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_world.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/way_on.dart';

import 'sneak.dart';

const Cell _theBall = (x: 4, y: 5);
const Cell _theCorridor = (x: 5, y: 14);

/// The hall is where a new player makes up his mind about the game, so it is
/// played here as he might play it.
void main() {
  Sneak sneakIn(int seed) =>
      Sneak(GameWorld(school, random: math.Random(seed)));

  test('a careful player gets out of the hall without a chase', () {
    for (var seed = 0; seed < 20; seed++) {
      final player = sneakIn(seed)..standFor(seconds: 2 + seed % 6);
      final world = player.world;
      final isOut = player.goTo(
        _theCorridor,
        seconds: 60,
        until: () => world.chases > 0,
      );
      expect(isOut, isTrue, reason: 'attempt $seed');
    }
  });

  test('one who only stands and reads is left alone for half a minute', () {
    for (var seed = 0; seed < 10; seed++) {
      final player = sneakIn(seed)..standFor(seconds: 30);
      expect(player.world.danger, lessThan(0.4), reason: 'attempt $seed');
      expect(player.world.chases, 0, reason: 'attempt $seed');
    }
  });

  test('when Rice says to go, whoever walks straight out is not caught', () {
    var toldToGo = 0;
    var gotOut = 0;
    for (var direction = 0; direction < 8; direction++) {
      for (var seed = 0; seed < 6; seed++) {
        final player = sneakIn(seed)..standFor(seconds: 2.0 + seed);
        final world = player.world;
        player
          ..goTo(_theBall, seconds: 15)
          ..throwTowards(direction * math.pi / 4)
          ..standFor(
            seconds: 8,
            until: () => world.distraction?.opening == Opening.clear,
          );
        if (world.distraction?.opening != Opening.clear) continue;
        toldToGo++;
        if (_walksStraightOut(player)) gotOut++;
      }
    }
    expect(toldToGo, greaterThan(10));
    expect(gotOut / toldToGo, greaterThan(0.9));
  });

  test('Stub is the one to get past', () {
    final hunters = sneakIn(1).world.hunters;
    final here = school.areaAt(_theBall.x, _theBall.y);
    expect(
      [
        for (final hunter in hunters)
          if (school.areaAt(
                hunter.position.x.floor(),
                hunter.position.y.floor(),
              ) ==
              here)
            hunter.profile,
      ],
      [HunterProfile.stub],
    );
  });
}

bool _walksStraightOut(Sneak player) {
  final world = player.world;
  final way = WayOn(world.grid)..leadTo(_theCorridor);
  for (var i = 0; i < 15 / Sneak.frame; i++) {
    if (world.chases > 0) return false;
    if (world.player.position.y > 13 + Player.radius) return true;
    final next = way.from(world.player.position, cells: 1).firstOrNull;
    if (next == null) return true;
    player.walkTowards(next);
  }
  return false;
}
