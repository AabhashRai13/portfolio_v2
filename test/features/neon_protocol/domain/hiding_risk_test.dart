import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_event.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_world.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/hunter.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player_intent.dart';
import 'package:vector_math/vector_math.dart';

import '../helpers/test_levels.dart';

const double _step = 1 / 60;

void main() {
  /// In the locker at (3, 0), with a hunter who has given up on finding him.
  GameWorld hidden({required bool hasMadeOutPlayer}) {
    final world = GameWorld(
      levelOf(const ['###L#######', '#P......2.#', '###########']),
      random: math.Random(7),
    );
    world.player
      ..position = Vector2(3.5, 1.5)
      ..hideIn(3, 0, outwards: Vector2(0, 1));
    world.hunters.single
      ..position.setValues(6.5, 1.5)
      ..hasMadeOutPlayer = hasMadeOutPlayer
      ..enter(HunterState.lookingAround);
    return world;
  }

  Set<GameEventType> runUntil(
    GameWorld world,
    bool Function() until,
    PlayerIntent intent,
  ) {
    final events = <GameEventType>{};
    while (!until()) {
      if (world.elapsed > 30) fail('It never happened');
      world.step(_step, intent);
      events.addAll(world.takeEvents().map((event) => event.type));
    }
    return events;
  }

  bool isListening(GameWorld world) =>
      world.hunters.single.state == HunterState.listening;

  test('one who never made the player out leaves the lockers alone', () {
    final world = hidden(hasMadeOutPlayer: false);
    final events = <GameEventType>{};
    while (world.elapsed < 12) {
      world.step(_step, PlayerIntent());
      events.addAll(world.takeEvents().map((event) => event.type));
    }
    expect(events, isNot(contains(GameEventType.checksHidingPlace)));
    expect(world.status, WorldStatus.running);
  });

  test('one who did says so, comes over and listens at the door', () {
    final world = hidden(hasMadeOutPlayer: true);
    final events = runUntil(world, () => isListening(world), PlayerIntent());
    expect(events, contains(GameEventType.checksHidingPlace));
    expect(world.isListenedFor, isTrue);
    expect(
      world.hunters.single.position.distanceTo(Vector2(3.5, 1.5)),
      lessThan(1),
    );
  });

  test('he hears a player who breathes', () {
    final world = hidden(hasMadeOutPlayer: true);
    runUntil(world, () => isListening(world), PlayerIntent());
    final before = world.elapsed;
    runUntil(
      world,
      () => !world.player.isHiding || world.status != WorldStatus.running,
      PlayerIntent(),
    );
    expect(
      world.elapsed - before,
      lessThan(world.hunters.single.profile.listenSeconds),
    );
  });

  test('he goes away from one who holds his breath in time', () {
    final world = hidden(hasMadeOutPlayer: true);
    runUntil(world, () => isListening(world), PlayerIntent());
    runUntil(
      world,
      () => !isListening(world),
      PlayerIntent()..holdBreath = true,
    );
    expect(world.player.isHiding, isTrue);
    expect(world.status, WorldStatus.running);
    expect(world.hunters.single.state, HunterState.patrolling);
  });

  group('a close shave', () {
    /// In the locker at (7, 0) with the Head beside it, who looks into two.
    GameWorld hiddenFromTheHead() {
      final world = GameWorld(
        levelOf(const ['###L###L###', '#P......1.#', '###########']),
        random: math.Random(7),
      );
      world.player
        ..position = Vector2(7.5, 1.5)
        ..hideIn(7, 0, outwards: Vector2(0, 1));
      world.hunters.single
        ..position.setValues(6.5, 1.5)
        ..enter(HunterState.lookingAround);
      return world;
    }

    test('is counted for one who listened at his door, though he went on to '
        'another before he gave up', () {
      final world = hiddenFromTheHead();
      final head = world.hunters.single;
      runUntil(world, () => isListening(world), PlayerIntent());
      expect(world.isListenedFor, isTrue);
      runUntil(
        world,
        () => !isListening(world),
        PlayerIntent()..holdBreath = true,
      );
      expect(head.state, HunterState.checking);
      expect(world.closeShaves, 0);
      final events = runUntil(world, () => !head.isAlert, PlayerIntent());
      expect(world.closeShaves, 1);
      expect(events, contains(GameEventType.closeShave));
    });

    test('is not counted for a miss that a detention came after', () {
      final world = GameWorld(
        levelOf(
          const ['##########', '#P...2.#3#', '##########'],
          detention: (x: 6, y: 1),
        ),
      );
      final [teacher, rival] = world.hunters;
      rival.hasJustMissedHim = true;
      teacher.enter(HunterState.searching);
      world.step(_step, PlayerIntent());
      expect(world.closeShaves, 0);
      world.player.position = teacher.position + Vector2(-0.3, 0);
      runUntil(world, () => world.detentions > 0, PlayerIntent());
      world.step(_step, PlayerIntent());
      expect(world.closeShaves, 0);
    });
  });

  test('breath held from the start runs out before he has gone', () {
    final world = hidden(hasMadeOutPlayer: true);
    runUntil(
      world,
      () => !world.player.isHiding || world.status != WorldStatus.running,
      PlayerIntent()..holdBreath = true,
    );
    expect(world.elapsed, greaterThan(Player.secondsOfBreath));
  });

  test('breath comes back, but not at once', () {
    final player = hidden(hasMadeOutPlayer: false).player;
    final grid = hidden(hasMadeOutPlayer: false).grid;
    final holding = PlayerIntent()..holdBreath = true;
    player.move(holding, grid, Player.secondsOfBreath + 0.1);
    expect(player.breath, 0);
    player.move(holding, grid, _step);
    expect(player.isHoldingBreath, isFalse);
    player
      ..move(PlayerIntent(), grid, 3)
      ..move(holding, grid, _step);
    expect(player.isHoldingBreath, isTrue);
  });
}
