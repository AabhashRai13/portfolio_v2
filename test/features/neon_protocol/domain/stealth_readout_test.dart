import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/hunter_profile.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/message.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_event.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_world.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/giveaway.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/hunter.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player_intent.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/rice_remarks.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/thrown_ball.dart';
import 'package:vector_math/vector_math.dart';

import '../helpers/test_levels.dart';

const double _step = 1 / 60;

GameWorld _worldOf(List<String> rows) =>
    GameWorld(levelOf(rows), random: math.Random(7));

List<GameEvent> _run(
  GameWorld world, {
  double seconds = _step,
  PlayerIntent? intent,
  bool Function()? until,
}) {
  final events = <GameEvent>[];
  final end = world.elapsed + seconds;
  while (world.elapsed < end - _step / 2 && !(until?.call() ?? false)) {
    if (world.status != WorldStatus.running) break;
    world.step(_step, intent ?? PlayerIntent());
    events.addAll(world.takeEvents());
  }
  return events;
}

void main() {
  group('how well the player is kept from sight', () {
    /// Moose stands with his back to the player, [cells] along from him.
    GameWorld withMoose({required int cells}) {
      final world = _worldOf([
        '#' * (cells + 4),
        '#P${'.' * (cells - 1)}3.#',
        '#' * (cells + 4),
      ]);
      world.hunters.single.facing = 0;
      return world;
    }

    test('is nobody’s business while nobody is about', () {
      final world = _worldOf(const ['####', '#P.#', '####']);
      expect(world.concealment, isNull);
    });

    test('is out in the open, on his feet where somebody near would see him '
        'if he turned', () {
      expect(withMoose(cells: 4).concealment, Concealment.exposed);
    });

    test('is low, once he gets down in the same place', () {
      final world = withMoose(cells: 4);
      _run(world, seconds: 0.5, intent: PlayerIntent()..creep = true);
      expect(world.concealment, Concealment.keepingLow);
    });

    test('is out of sight of one who is too far off to make him out', () {
      final world = withMoose(cells: 7);
      expect(world.isAwareOf(world.hunters.single), isTrue);
      expect(world.concealment, Concealment.outOfSight);
    });

    test('is out of sight behind a wall, of one whom he only hears', () {
      final world = _worldOf(const ['#######', '#P.#3.#', '#######']);
      expect(world.concealment, Concealment.outOfSight);
    });

    test('is hidden in a hiding place', () {
      final world = withMoose(cells: 4);
      world.player.hideIn(1, 0, outwards: Vector2(0, 1));
      expect(world.concealment, Concealment.hidden);
    });
  });

  group('the coast', () {
    GameWorld hiddenWithMoose({required int cells}) {
      final world = _worldOf([
        '###L${'#' * cells}##',
        '#P..${'.' * cells}3#',
        '####${'#' * cells}##',
      ]);
      world.player
        ..position = Vector2(3.5, 1.5)
        ..hideIn(3, 0, outwards: Vector2(0, 1));
      world.hunters.single.facing = 0;
      return world;
    }

    test('is clear for a hidden player with nobody in earshot or in view of '
        'his door', () {
      expect(hiddenWithMoose(cells: 10).isCoastClear, isTrue);
    });

    test('is not clear with somebody near enough to hear', () {
      expect(hiddenWithMoose(cells: 4).isCoastClear, isFalse);
    });

    test('is not clear while anybody far off is still looking for him', () {
      final world = hiddenWithMoose(cells: 10);
      world.hunters.single.enter(HunterState.lookingAround);
      expect(world.isCoastClear, isFalse);
    });

    test('is nothing to a player who is not hiding', () {
      expect(_worldOf(const ['####', '#P.#', '####']).isCoastClear, isFalse);
    });
  });

  group('what began a chase', () {
    test('is what he saw, for one who only saw the player', () {
      final world = _worldOf(const [
        '##############',
        '#4..........P#',
        '##############',
      ]);
      _run(world, seconds: 10, until: () => world.undoing != null);
      expect(world.undoing, (
        by: HunterProfile.slink,
        drawnBy: Giveaway.sawHimInTheOpen,
        sureBy: Giveaway.sawHimInTheOpen,
      ));
      expect(tellOf(world.undoing!), 'Slink saw you out in the open.');
      expect(world.freshUndoing, world.undoing);
      _run(world, seconds: 6);
      expect(world.freshUndoing, isNull);
    });

    test('is the noise that brought him and then what he saw', () {
      final world = _worldOf(const [
        '############',
        '#P........3#',
        '############',
      ]);
      world.hunters.single.facing = 0;
      final at = Vector2(4.5, 1.5);
      world.balls.add(
        ThrownBall(from: at, target: at, targetHeight: 0, facing: math.pi),
      );
      _run(world, seconds: 15, until: () => world.undoing != null);
      expect(world.undoing?.drawnBy, Giveaway.heardABall);
      expect(world.undoing?.sureBy, Giveaway.sawHimInTheOpen);
      expect(
        tellOf(world.undoing!),
        'Moose came to see about the ball, and then saw you out in the open.',
      );
    });

    test('is walking into him, for one who never saw the player coming', () {
      final world = _worldOf(const ['#######', '#P...3#', '#######']);
      final moose = world.hunters.single..facing = 0;
      world.player.position = moose.position + Vector2(-0.3, 0);
      _run(world);
      expect(world.undoing?.sureBy, Giveaway.metHim);
      expect(tellOf(world.undoing!), 'Moose walked right into you.');
    });

    test('is forgotten once the chase is over', () {
      final world = _worldOf(const [
        '##############',
        '#4..........P#',
        '##############',
      ]);
      final slink = world.hunters.single;
      _run(world, seconds: 10, until: () => slink.isChasing);
      expect(world.undoing, isNotNull);
      world.player.hideIn(12, 0, outwards: Vector2(0, 1));
      _run(world, seconds: 30, until: () => !slink.isAlert);
      expect(world.undoing, isNull);
    });

    test('is the catcher’s own business, for one who found him in a hiding '
        'place long after somebody else’s chase', () {
      final world =
          _worldOf(const [
              '###L#######',
              '#P......2.#',
              '###########',
            ])
            ..undoing = (
              by: HunterProfile.stub,
              drawnBy: null,
              sureBy: Giveaway.sawHimRunning,
            );
      world.player
        ..position = Vector2(3.5, 1.5)
        ..hideIn(3, 0, outwards: Vector2(0, 1));
      world.hunters.single
        ..position.setValues(6.5, 1.5)
        ..hasMadeOutPlayer = true
        ..enter(HunterState.lookingAround);
      _run(world, seconds: 30);
      expect(world.caughtBy, HunterProfile.stroud);
      expect(tellOf(world.undoing!), 'Mr Stroud heard you breathing.');
    });

    test('names running, keeping low and a head round a corner apart', () {
      expect(
        {
          Giveaway.sawHimRunning,
          Giveaway.sawHimKeepingLow,
          Giveaway.sawHisHead,
          Giveaway.sawHimUnderADesk,
          Giveaway.sawHimHide,
          Giveaway.heardHimBreathe,
        }.map((giveaway) => giveaway.words).toSet(),
        hasLength(6),
      );
    });

    test('every noise is put down to something', () {
      expect(
        NoiseKind.values.map(Giveaway.heard).toSet(),
        hasLength(NoiseKind.values.length),
      );
    });
  });

  group('a close shave', () {
    /// Slink has begun to make the player out along the hall.
    GameWorld glimpsed() {
      final world = _worldOf(const [
        '##############',
        '#4..........P#',
        '##############',
      ]);
      _run(
        world,
        seconds: 5,
        until: () => world.hunters.single.suspicion >= 0.3,
      );
      return world;
    }

    test('is counted, heard and remarked on when somebody who was close to '
        'making him out thinks no more of it', () {
      final world = glimpsed();
      world.player.hideIn(12, 0, outwards: Vector2(0, 1));
      final events = _run(
        world,
        seconds: 10,
        until: () => world.closeShaves > 0,
      );
      expect(world.closeShaves, 1);
      expect(
        events.map((event) => event.type),
        contains(GameEventType.closeShave),
      );
      expect(sighsOfRelief, contains(world.message?.words));
      expect(world.report.closeShaves, 1);
    });

    test('is not one that ends in a chase', () {
      final world = glimpsed();
      _run(world, seconds: 10, until: () => world.hunters.single.isChasing);
      world.player.hideIn(12, 0, outwards: Vector2(0, 1));
      _run(world, seconds: 30, until: () => !world.hunters.single.isAlert);
      expect(world.closeShaves, 0);
    });

    test('is not somebody who only went to look at a ball', () {
      final world = _worldOf(const [
        '##############',
        '#P#...3......#',
        '##############',
      ]);
      final at = Vector2(8.5, 1.5);
      world.balls.add(
        ThrownBall(from: at, target: at, targetHeight: 0, facing: 0),
      );
      _run(world, seconds: 20);
      expect(world.decoys, greaterThan(0));
      expect(world.said, contains(Aside.decoy));
      expect(world.closeShaves, 0);
    });
  });

  test('marbles spilt at his own feet draw nobody off', () {
    final world = _worldOf(const ['########', '#P.3...#', '########']);
    world.player.marbles = 1;
    world.hunters.single.facing = 0;
    final events = _run(
      world,
      seconds: 0.2,
      intent: PlayerIntent()..spillMarbles = true,
    );
    final heard = events.singleWhere(
      (event) => event.type == GameEventType.heardSomething,
    );
    expect(heard.cause, Giveaway.heardMarbles);
    expect(heard.isADecoyTaken, isFalse);
    expect(world.decoys, 0);
    expect(world.said, isNot(contains(Aside.decoy)));
  });

  group('his feet', () {
    /// Moose is behind a wall, three cells off.
    GameWorld besideMoose() => _worldOf(const [
      '########',
      '#...P#3#',
      '########',
    ])..player.angle = math.pi;

    test('are not overheard at a walk by one who is hard of hearing', () {
      final world = besideMoose();
      _run(world, seconds: 0.2, intent: PlayerIntent()..forward = 1);
      expect(world.footstepReach, greaterThan(0));
      expect(world.isOverheard, isFalse);
    });

    test('are overheard at a run', () {
      final world = besideMoose();
      final running = PlayerIntent()
        ..forward = 1
        ..run = true;
      _run(world, seconds: 0.2, intent: running);
      expect(world.isOverheard, isTrue);
    });

    test('reach nobody while he stands still', () {
      final world = besideMoose();
      _run(world);
      expect(world.footstepReach, 0);
      expect(world.isOverheard, isFalse);
    });
  });

  test('a noise that is not feet is told with how far it carries', () {
    final world = _worldOf(const ['#######', '#P....#', '#######']);
    final at = Vector2(4.5, 1.5);
    world.balls.add(
      ThrownBall(from: at, target: at, targetHeight: 0, facing: 0),
    );
    final noises = _run(
      world,
      seconds: 2,
    ).where((event) => event.type == GameEventType.noiseMade);
    expect(noises, isNotEmpty);
    expect(noises.first.weight, greaterThan(1));
  });

  test('the nearer somebody is who has not found him, the closer it is', () {
    double closenessAt(int cells) => _worldOf([
      '#' * (cells + 4),
      '#P${'.' * (cells - 1)}3.#',
      '#' * (cells + 4),
    ]).closeness;

    expect(closenessAt(6), 0);
    expect(closenessAt(3), greaterThan(0));
    expect(closenessAt(1), greaterThan(closenessAt(3)));
  });

  group('what Rice says as the level starts', () {
    const hello = 'The phone is along the corridor.';

    test('waits until he has looked about him, and is said once', () {
      final world = GameWorld(
        levelOf(
          const ['####', '#P.#', '####'],
          opening: const Message('Rice', hello),
        ),
      );
      _run(world, seconds: 2);
      expect(world.message, isNull);
      _run(world, seconds: 2);
      expect(world.message?.words, hello);
      _run(world, seconds: 20);
      expect(world.message, isNull);
    });
  });
}
