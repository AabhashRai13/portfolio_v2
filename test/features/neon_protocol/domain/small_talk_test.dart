import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/hunter_profile.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/level_definition.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/pickup_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/feats.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_event.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_world.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/hunter.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/hunter_brain.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player_intent.dart';
import 'package:vector_math/vector_math.dart';

import '../helpers/test_levels.dart';

const double _step = 1 / 60;

/// The player is shut away from a room with two people in it.
List<String> _roomWith(String one, String other) => [
  '#########',
  '#.......#',
  '#..$one$other...#',
  '#.......#',
  '#########',
  '#P#######',
  '#########',
];

GameWorld _worldOf(List<String> rows) =>
    GameWorld(levelOf(rows), random: math.Random(5));

Hunter _the(HunterProfile profile, GameWorld world) =>
    world.hunters.singleWhere((hunter) => hunter.profile == profile);

List<GameEvent> _run(GameWorld world, double seconds) {
  final events = <GameEvent>[];
  for (var i = 0; i < seconds / _step; i++) {
    world.step(_step, PlayerIntent());
    events.addAll(world.takeEvents());
  }
  return events;
}

Iterable<GameEventType> _typesOf(List<GameEvent> events) =>
    events.map((event) => event.type);

void main() {
  group('two of a kind who meet', () {
    test('stop, face each other and pass the time of day', () {
      final world = _worldOf(_roomWith('3', '5'));
      final events = _run(world, 3);
      final (moose, stub) = (
        _the(HunterProfile.moose, world),
        _the(HunterProfile.stub, world),
      );
      expect(moose.state, HunterState.chatting);
      expect(stub.state, HunterState.chatting);
      expect(
        _typesOf(events),
        containsAllInOrder([GameEventType.chatted, GameEventType.answered]),
      );
      final towardsStub = stub.position - moose.position;
      final ahead = Vector2(math.cos(moose.facing), math.sin(moose.facing));
      expect(ahead.dot(towardsStub.normalized()), greaterThan(0.9));
    });

    test('go back to their day, and do not start again at once', () {
      final world = _worldOf(_roomWith('3', '5'));
      _run(world, HunterBrain.chatSeconds + 1);
      expect(
        world.hunters.map((hunter) => hunter.state),
        isNot(contains(HunterState.chatting)),
      );
      expect(_typesOf(_run(world, 15)), isNot(contains(GameEventType.chatted)));
    });

    test('drop it when somebody runs in on them', () {
      final world = _worldOf(_roomWith('3', '5'));
      _run(world, 1);
      world.player
        ..position = Vector2(1.5, 1.5)
        ..angle = 0;
      final running = PlayerIntent()
        ..forward = 1
        ..run = true;
      for (var i = 0; i < 1 / _step; i++) {
        world.step(_step, running);
      }
      expect(
        world.hunters.map((hunter) => hunter.state),
        isNot(contains(HunterState.chatting)),
      );
    });
  });

  test('a teacher and a rival have nothing to say to each other', () {
    final world = _worldOf(_roomWith('2', '3'));
    expect(_typesOf(_run(world, 3)), isNot(contains(GameEventType.chatted)));
  });

  test('one who has just lost the player sends the other after him', () {
    final world = _worldOf(_roomWith('3', '5'));
    final stub = _the(HunterProfile.stub, world)
      ..secondsSinceLost = 5
      ..lastSawPlayerAt = Vector2(7.5, 3.5);
    final events = _run(world, _step);
    expect(_typesOf(events), contains(GameEventType.passedTheWord));
    final moose = _the(HunterProfile.moose, world);
    expect(moose.state, HunterState.searching);
    expect(moose.route.leadsTo(7, 3), isTrue);
    expect(stub.state, isNot(HunterState.chatting));
  });

  group('somebody whose thing has been taken', () {
    GameWorld withAKeeper() => GameWorld(
      const LevelDefinition(
        name: 'Office',
        briefing: '',
        debriefing: '',
        exit: 'door',
        errands: [findKeys],
        theme: LevelTheme.playground,
        rows: ['############', '#Pk......2.#', '############'],
        keepers: {PickupType.keys: HunterProfile.stroud},
        rounds: {
          HunterProfile.stroud: [
            [(x: 9, y: 1), (x: 3, y: 1)],
          ],
        },
      ),
      random: math.Random(2),
    );

    test('misses it when he comes by, and is wary from then on', () {
      final world = withAKeeper();
      final stroud = world.hunters.single..facing = 0;
      walkTo(world, x: 2.2);
      world
        ..takeEvents()
        ..player.hideIn(1, 0, outwards: Vector2(0, 1));
      expect(stroud.isWary, isFalse);
      expect(
        _typesOf(_run(world, 12)),
        contains(GameEventType.missedSomething),
      );
      expect(stroud.isWary, isTrue);
    });

    test('sees nothing of it behind his back, nor in the moment that it '
        'goes', () {
      final world = withAKeeper();
      final stroud = world.hunters.single
        ..position = Vector2(4.5, 1.5)
        ..restSeconds = 1000;
      void keepFacing(double angle, {required double seconds}) {
        for (var i = 0; i < seconds / _step; i++) {
          stroud
            ..facing = angle
            ..enter(HunterState.waiting);
          world.step(_step, PlayerIntent());
        }
      }

      stroud.facing = 0;
      walkTo(world, x: 2.2);
      expect(world.freshTriumph?.feat, Feat.underHisNose);
      world.player.hideIn(1, 0, outwards: Vector2(0, 1));
      keepFacing(math.pi, seconds: 1);
      expect(stroud.isWary, isFalse);
      keepFacing(0, seconds: 8);
      expect(stroud.isWary, isFalse);
      keepFacing(math.pi, seconds: 0.1);
      expect(stroud.isWary, isTrue);
    });

    test('is quicker to notice the player from then on', () {
      double suspicionOf({required bool isWary}) {
        final world = withAKeeper();
        final stroud = world.hunters.single
          ..isWary = isWary
          ..facing = math.pi
          ..restSeconds = 1000;
        for (var i = 0; i < 30; i++) {
          stroud.facing = math.pi;
          world.step(_step, PlayerIntent());
        }
        return stroud.suspicion;
      }

      expect(
        suspicionOf(isWary: true),
        greaterThan(suspicionOf(isWary: false) * 1.1),
      );
    });
  });

  test('somebody who takes a rest may mutter, but not each time', () {
    final world = _worldOf(_roomWith('5', '.'));
    final events = _run(world, 120);
    final muttered = _typesOf(
      events,
    ).where((type) => type == GameEventType.muttered).length;
    expect(muttered, inInclusiveRange(1, 8));
  });
}
