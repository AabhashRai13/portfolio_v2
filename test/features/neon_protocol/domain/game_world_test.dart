import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/enemy_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/weapon_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/enemy.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/energy_bolt.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_event.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_world.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player_intent.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/weapon_inventory.dart';
import 'package:vector_math/vector_math.dart';

import '../helpers/test_levels.dart';

const double _step = 1 / 60;

class _FixedRandom implements math.Random {
  _FixedRandom(this.value);

  final double value;

  @override
  bool nextBool() => false;

  @override
  double nextDouble() => value;

  @override
  int nextInt(int max) => 0;
}

List<GameEvent> run(
  GameWorld world, {
  double seconds = _step,
  PlayerIntent? intent,
  bool Function()? until,
}) {
  final held = intent ?? PlayerIntent();
  final events = <GameEvent>[];
  for (var i = 0; i < (seconds / _step).round(); i++) {
    world.step(_step, held);
    events.addAll(world.takeEvents());
    if (until?.call() ?? false) break;
  }
  return events;
}

Iterable<GameEventType> typesOf(List<GameEvent> events) =>
    events.map((event) => event.type);

int countOf(GameEventType type, List<GameEvent> events) =>
    typesOf(events).where((other) => other == type).length;

PlayerIntent firing() => PlayerIntent()..fire = true;

WeaponInventory armedWith(WeaponType type) => WeaponInventory()
  ..collect(type)
  ..select(type);

void emptyClip(WeaponInventory weapons) {
  while (weapons.tryFire() != FireOutcome.empty) {
    weapons.update(1);
  }
}

void spendEverything(WeaponInventory weapons) {
  emptyClip(weapons);
  while (weapons.startReload()) {
    weapons.update(weapons.current.reloadSeconds);
    emptyClip(weapons);
  }
}

void main() {
  group('extraction', () {
    test('needs every cell', () {
      final world = GameWorld(levelOf(['######', '#PXc.#', '######']));
      expect(world.objective, 'Collect energy cells: 0 / 1');
      walkTo(world, x: 2.5);
      expect(world.status, WorldStatus.running);
      walkTo(world, x: 3.5);
      expect(
        typesOf(world.takeEvents()),
        containsAllInOrder([
          GameEventType.cellCollected,
          GameEventType.extractionUnlocked,
        ]),
      );
      expect(world.objective, 'Reach the extraction point');
      walkTo(world, x: 2.5);
      expect(world.status, WorldStatus.extracted);
    });

    test('scores the cells, a bonus and the seconds under par', () {
      final world = GameWorld(
        levelOf(['######', '#PcX.#', '######'], parSeconds: 100),
      );
      walkTo(world, x: 4.5);
      expect(world.score, 150 + (500 + 5 * (100 - world.elapsed)).round());
    });

    test('gives no time bonus, and no penalty, past par', () {
      final world = GameWorld(
        levelOf(['######', '#PcX.#', '######'], parSeconds: 0),
      );
      walkTo(world, x: 4.5);
      expect(world.score, 150 + 500);
    });

    test('nothing changes once the level has ended', () {
      final world = GameWorld(levelOf(['######', '#PcX.#', '######']));
      walkTo(world, x: 4.5);
      world.takeEvents();
      final intent = firing()..reload = true;
      final (score, elapsed) = (world.score, world.elapsed);
      final position = world.player.position.clone();
      expect(run(world, seconds: 1, intent: intent..forward = 1), isEmpty);
      expect((world.score, world.elapsed), (score, elapsed));
      expect(world.player.position, position);
      expect(intent.reload, isTrue);
    });
  });

  group('step', () {
    test('counts at most 0.05 s for a long frame', () {
      final world = GameWorld(levelOf(room))..step(3, PlayerIntent());
      expect(world.elapsed, 0.05);
    });

    test('clears the one-shots and keeps what is held', () {
      final intent = firing()
        ..reload = true
        ..turn = 0.1
        ..interact = true
        ..weaponSlot = 1;
      GameWorld(levelOf(room)).step(_step, intent);
      expect(
        (intent.reload, intent.turn, intent.interact, intent.weaponSlot),
        (false, 0, false, null),
      );
      expect(intent.fire, isTrue);
    });

    test('events are handed over once', () {
      final world = GameWorld(levelOf(room))..step(_step, firing());
      expect(world.takeEvents(), isNotEmpty);
      expect(world.takeEvents(), isEmpty);
    });

    test('a quiet step allocates no list of events', () {
      final world = GameWorld(levelOf(room))..step(_step, PlayerIntent());
      expect(world.takeEvents(), same(world.takeEvents()));
    });
  });

  group('the start', () {
    test('faces the most open direction', () {
      final down = GameWorld(
        levelOf(['####', '#P.#', '#.##', '#.##', '####']),
      );
      expect(down.player.angle, closeTo(math.pi / 2, 1e-9));
      final left = GameWorld(levelOf(['######', '#...P#', '######']));
      expect(left.player.angle, closeTo(math.pi, 1e-9));
    });

    test('weapons and score carry into the next level', () {
      final weapons = armedWith(WeaponType.arcRepeater)..tryFire();
      final world = GameWorld(levelOf(room), weapons: weapons, score: 300);
      expect(world.score, 300);
      expect(world.player.weapons.current, WeaponType.arcRepeater);
      expect(world.player.weapons.clip, 39);
    });

    test('playing leaves the carried weapons as they were', () {
      final weapons = armedWith(WeaponType.arcRepeater);
      run(
        GameWorld(levelOf(room), weapons: weapons),
        seconds: 1,
        intent: firing(),
      );
      expect(weapons.clip, 40);
    });

    test('difficulty toughens the robots', () {
      final world = GameWorld(
        levelOf(['#####', '#P#g#', '#####'], difficulty: 1.5),
      );
      expect(world.enemies.single.health, 240);
      expect(world.enemies.single.damage, 33);
    });
  });

  group('doors', () {
    const corridor = ['#######', '#PD...#', '#######'];

    test('interact opens the door ahead', () {
      final world = GameWorld(levelOf(corridor));
      expect(world.availableInteraction, Interaction.door);
      final events = run(world, intent: PlayerIntent()..interact = true);
      expect(typesOf(events), [GameEventType.doorOpened]);
      expect(events.single.position, Vector2(2.5, 1.5));
      expect(world.availableInteraction, isNull);
      expect(
        run(world, intent: PlayerIntent()..interact = true),
        isEmpty,
      );
      walkTo(world, x: 4.5);
    });

    test('can be reopened at any point while closing', () {
      final world = GameWorld(levelOf(corridor));
      final door = world.grid.doors.single..open();
      run(world, seconds: 6, until: () => door.openness == 1);
      expect(world.availableInteraction, isNull);
      run(world, seconds: 6, until: () => door.openness < 1);
      while (door.openness > 0) {
        expect(
          world.availableInteraction,
          Interaction.door,
          reason: 'openness ${door.openness}',
        );
        run(world);
      }

      door.open();
      run(world, seconds: 6, until: () => door.openness == 1);
      run(world, seconds: 6, until: () => door.openness < 0.9);
      final events = run(world, intent: PlayerIntent()..interact = true);
      expect(typesOf(events), [GameEventType.doorOpened]);
      run(world, seconds: 0.5);
      expect(door.openness, 1);
    });

    test('leave a charger beyond them in reach once fully open', () {
      final world = GameWorld(levelOf(['#####', '#PDS#', '#####']));
      world.player
        ..position = Vector2(1.7, 1.5)
        ..takeDamage(30);
      world.grid.doors.single
        ..open()
        ..update(1, occupied: false);
      expect(world.availableInteraction, Interaction.charger);
    });

    test('are out of reach beyond 1.4 cells or behind the player', () {
      final world = GameWorld(levelOf(['#######', '#P.D..#', '#######']));
      expect(world.availableInteraction, isNull);
      walkTo(world, x: 2.2);
      expect(world.availableInteraction, Interaction.door);
      world.player.angle = math.pi;
      expect(world.availableInteraction, isNull);
    });

    test('stay open while a body only partly overlaps the doorway', () {
      final world = GameWorld(levelOf(corridor));
      run(world, intent: PlayerIntent()..interact = true);
      run(world, seconds: 1);
      world.player.position = Vector2(3.2, 1.5);
      run(world, seconds: 10);
      expect(world.grid.doors.single.openness, 1);
      world.player.position = Vector2(3.3, 1.5);
      run(world, seconds: 5);
      expect(world.grid.doors.single.openness, 0);
    });

    test('are held by the edge of a living robot, not by its wreck', () {
      final world = GameWorld(levelOf(['#########', '#P#.D..g#', '#########']));
      final door = world.grid.doors.single;
      final guardian = world.enemies.single;
      void parkEdgeInDoorway() => guardian.position = Vector2(3.7, 1.5);

      door.open();
      run(
        world,
        seconds: 8,
        until: () {
          parkEdgeInDoorway();
          return false;
        },
      );
      expect(door.openness, 1);
      guardian.takeDamage(1000);
      run(world, seconds: 5);
      expect(door.openness, 0);
    });

    test('let robots through once opened', () {
      final world = GameWorld(levelOf(['########', '#P.D..s#', '########']));
      final scout = world.enemies.single..enter(EnemyState.chase);
      run(world, seconds: 3);
      expect(scout.position.x, greaterThan(4));
      world.grid.doors.single.open();
      scout.enter(EnemyState.chase);
      run(world, seconds: 3);
      expect(scout.position.x, lessThan(3.5));
    });
  });

  group('the way to the player', () {
    const aroundTheCorner = ['########', '#P.D...#', '######.#', '######s#'];

    late GameWorld world;
    late Enemy scout;

    setUp(() {
      world = GameWorld(levelOf([...aroundTheCorner, '########']));
      scout = world.enemies.single..enter(EnemyState.chase);
    });

    test('is found again when a door opens', () {
      run(world, seconds: 0.5);
      expect(scout.position, Vector2(6.5, 3.5));
      world.grid.doors.single.open();
      run(world, seconds: 1);
      expect(scout.position.y, lessThan(3.4));
    });

    test('is otherwise only found again when the player changes cell', () {
      final doorOpenedUnseen = world.grid.doors.single
        ..open()
        ..update(1, occupied: false);
      expect(doorOpenedUnseen.isPassable, isTrue);
      world.player.position = Vector2(1.7, 1.5);
      run(world, seconds: 0.5);
      expect(scout.position, Vector2(6.5, 3.5));

      world.player.position = Vector2(2.5, 1.5);
      run(world, seconds: 0.5);
      expect(scout.position.y, lessThan(3.4));
    });
  });

  group('chargers', () {
    test('refill the shield once', () {
      final world = GameWorld(levelOf(['#####', '#..PS', '#####']))
        ..player.angle = 0
        ..player.takeDamage(30);
      expect(world.availableInteraction, Interaction.charger);
      final events = run(world, intent: PlayerIntent()..interact = true);
      expect(typesOf(events), [GameEventType.chargerUsed]);
      expect(world.player.shield, Player.maxShield);

      world.player.takeDamage(30);
      expect(world.availableInteraction, isNull);
      expect(run(world, intent: PlayerIntent()..interact = true), isEmpty);
      expect(world.player.shield, 20);
    });

    test('are known to be spent only after use', () {
      final world = GameWorld(levelOf(['#####', 'S..PS', '#####']))
        ..player.angle = 0
        ..player.takeDamage(30);
      expect(world.isChargerSpent(4, 1), isFalse);
      run(world, intent: PlayerIntent()..interact = true);
      expect(world.isChargerSpent(4, 1), isTrue);
      expect(world.isChargerSpent(0, 1), isFalse);
    });

    test('are left alone while the shield is full', () {
      final world = GameWorld(levelOf(['#####', '#..PS', '#####']))
        ..player.angle = 0;
      expect(world.availableInteraction, isNull);
      expect(run(world, intent: PlayerIntent()..interact = true), isEmpty);
      world.player.takeDamage(10);
      expect(world.availableInteraction, Interaction.charger);
    });
  });

  group('firing', () {
    test('destroying a scout scores 100', () {
      final world = GameWorld(
        levelOf(['##########', '#P......s#', '##########']),
        random: math.Random(3),
      );
      final events = run(
        world,
        seconds: 5,
        intent: firing(),
        until: () => world.score > 0,
      );
      expect(
        typesOf(events),
        containsAllInOrder([
          GameEventType.shotFired,
          GameEventType.enemyHit,
          GameEventType.enemyDestroyed,
        ]),
      );
      expect(world.score, 100);
      expect(world.enemies.single.state, EnemyState.destroyed);
    });

    test('marks where a shot meets the wall', () {
      final world = GameWorld(levelOf(['######', '#P...#', '######']));
      final events = run(world, intent: firing());
      expect(typesOf(events), [GameEventType.shotFired, GameEventType.wallHit]);
      expect(events.first.weapon, WeaponType.pulseBlaster);
      expect(events.last.position.x, closeTo(5, 1e-3));
    });

    test('a shot that runs out of range hits nothing', () {
      final world = GameWorld(
        levelOf(['#' * 23, '#P${'.' * 20}#', '#' * 23]),
        weapons: armedWith(WeaponType.arcRepeater),
        random: _FixedRandom(0.5),
      );
      expect(typesOf(run(world, intent: firing())), [GameEventType.shotFired]);
    });

    test('strays by up to the spread of the weapon, either way', () {
      double missAt(double random) {
        final world = GameWorld(
          levelOf(openField),
          weapons: armedWith(WeaponType.arcRepeater),
          random: _FixedRandom(random),
        );
        world.player
          ..position = Vector2(1.5, 6)
          ..angle = 0;
        final hit = run(world, intent: firing()).last;
        expect(hit.type, GameEventType.wallHit);
        return hit.position.y - 6;
      }

      final widest = 9.5 * math.tan(WeaponType.arcRepeater.spread);
      expect(missAt(0), closeTo(-widest, 1e-3));
      expect(missAt(0.5), closeTo(0, 1e-3));
      expect(missAt(1), closeTo(widest, 1e-3));
    });

    test('an empty clip clicks once and reloads', () {
      final weapons = WeaponInventory();
      emptyClip(weapons);
      final world = GameWorld(levelOf(room), weapons: weapons);
      final events = run(world, seconds: 1, intent: firing());
      expect(typesOf(events), [
        GameEventType.emptyClip,
        GameEventType.reloadStarted,
      ]);
      expect(
        typesOf(run(world, seconds: 0.2, intent: firing())),
        contains(GameEventType.shotFired),
      );
    });

    test('with nothing left it clicks once per pull of the trigger', () {
      final weapons = armedWith(WeaponType.railLance);
      spendEverything(weapons);
      final world = GameWorld(levelOf(room), weapons: weapons);
      expect(typesOf(run(world, seconds: 2, intent: firing())), [
        GameEventType.emptyClip,
      ]);
      run(world);
      expect(typesOf(run(world, intent: firing())), [GameEventType.emptyClip]);
    });

    test('a switch to another empty weapon clicks and reloads that one', () {
      final weapons = WeaponInventory();
      emptyClip(weapons);
      weapons
        ..collect(WeaponType.arcRepeater)
        ..select(WeaponType.arcRepeater);
      emptyClip(weapons);
      final world = GameWorld(levelOf(room), weapons: weapons);
      run(world, seconds: 0.5, intent: firing());
      expect(world.player.weapons.isReloading, isTrue);

      final events = run(
        world,
        seconds: 1.5,
        intent: firing()..weaponSlot = 1,
      );
      expect(
        events.take(3).map((event) => (event.type, event.weapon)),
        [
          (GameEventType.emptyClip, WeaponType.pulseBlaster),
          (GameEventType.reloadStarted, WeaponType.pulseBlaster),
          (GameEventType.shotFired, WeaponType.pulseBlaster),
        ],
      );
    });

    test('ammo found while the trigger is held is loaded', () {
      final weapons = armedWith(WeaponType.railLance);
      spendEverything(weapons);
      final world = GameWorld(
        levelOf(['#####', '#Pa.#', '#####']),
        weapons: weapons,
      );
      final events = run(world, seconds: 4, intent: firing()..forward = 1);
      expect(typesOf(events).take(4), [
        GameEventType.emptyClip,
        GameEventType.pickupCollected,
        GameEventType.reloadStarted,
        GameEventType.shotFired,
      ]);
    });

    test('reloads on request, unless the clip is full', () {
      final world = GameWorld(levelOf(room));
      expect(run(world, intent: PlayerIntent()..reload = true), isEmpty);
      run(world, intent: firing());
      final events = run(world, intent: PlayerIntent()..reload = true);
      expect(typesOf(events), [GameEventType.reloadStarted]);
      expect(world.player.weapons.isReloading, isTrue);
    });

    test('slots 1 to 3 pick an owned weapon', () {
      final world = GameWorld(
        levelOf(room),
        weapons: armedWith(WeaponType.arcRepeater),
      );
      WeaponType afterSlot(int slot) {
        run(world, intent: PlayerIntent()..weaponSlot = slot);
        return world.player.weapons.current;
      }

      expect(afterSlot(1), WeaponType.pulseBlaster);
      expect(afterSlot(2), WeaponType.arcRepeater);
      expect(afterSlot(3), WeaponType.arcRepeater);
      expect(afterSlot(0), WeaponType.arcRepeater);
      expect(afterSlot(4), WeaponType.arcRepeater);
    });
  });

  group('robots', () {
    const behindWall = ['########', '#P#...g#', '########'];

    test('hear a shot in the step it is fired, and no later', () {
      final world = GameWorld(levelOf(behindWall));
      final guardian = world.enemies.single;
      final events = run(world, intent: firing());
      expect(countOf(GameEventType.enemyAlerted, events), 1);
      expect(guardian.state, EnemyState.detect);

      guardian.enter(EnemyState.idle);
      final later = run(world, seconds: 0.2, intent: firing());
      expect(later, isEmpty);
      expect(guardian.state, EnemyState.idle);
    });

    test('announce being alerted by a light hit', () {
      final world = GameWorld(
        levelOf(['#' * 16, '#P${'.' * 12}g#', '#' * 16]),
      );
      final events = run(world, intent: firing());
      expect(typesOf(events), [
        GameEventType.shotFired,
        GameEventType.enemyAlerted,
        GameEventType.enemyHit,
      ]);
    });

    test('a strike hurts, and its bearing points at the attacker', () {
      double bearingWhenFacing(double angle) {
        final world = GameWorld(levelOf(['#####', '#Pg.#', '#####']));
        world.player.angle = angle;
        world.enemies.single
          ..enter(EnemyState.attack)
          ..facing = math.pi;
        final events = run(
          world,
          seconds: 2,
          until: () => world.player.shield < Player.maxShield,
        );
        expect(world.player.shield, Player.maxShield - 22);
        return events
            .singleWhere((event) => event.type == GameEventType.playerHurt)
            .bearing;
      }

      expect(bearingWhenFacing(0), closeTo(0, 1e-3));
      expect(bearingWhenFacing(-math.pi / 2), closeTo(math.pi / 2, 1e-3));
      expect(bearingWhenFacing(math.pi / 2), closeTo(-math.pi / 2, 1e-3));
      expect(bearingWhenFacing(9 * math.pi).abs(), closeTo(math.pi, 1e-3));
    });

    test('a sentinel fires bolts that hurt the player', () {
      final world = GameWorld(levelOf(['########', '#P....t#', '########']));
      world.enemies.single.enter(EnemyState.attack);
      final events = run(
        world,
        seconds: 3,
        until: () => world.player.shield < Player.maxShield,
      );
      expect(
        typesOf(events),
        containsAllInOrder([
          GameEventType.boltFired,
          GameEventType.playerHurt,
        ]),
      );
      expect(world.player.shield, Player.maxShield - EnemyType.sentinel.damage);
      expect(world.bolts, isEmpty);
    });

    test('a bolt points back along its path, not at its sentinel', () {
      final world = GameWorld(levelOf(openField));
      world.player
        ..position = Vector2(6, 6)
        ..angle = 0;
      world.bolts.add(
        EnergyBolt.aimed(from: Vector2(6, 2), at: Vector2(6, 6), damage: 12),
      );
      final hurt = run(world, seconds: 1).single;
      expect(hurt.type, GameEventType.playerHurt);
      expect(hurt.bearing, closeTo(-math.pi / 2, 1e-3));
    });

    test('a bolt that misses is gone at the wall', () {
      final world = GameWorld(levelOf(openField));
      world.bolts.add(
        EnergyBolt.aimed(from: Vector2(3, 6), at: Vector2(9, 6), damage: 12),
      );
      expect(run(world, seconds: 3), isEmpty);
      expect(world.bolts, isEmpty);
      expect(world.player.shield, Player.maxShield);
    });

    test('destroying the player ends the level', () {
      final world = GameWorld(levelOf(['#####', '#Pgh#', '#####']));
      world.player.takeDamage(140);
      world.enemies.single.enter(EnemyState.attack);
      run(world, seconds: 2);
      expect(world.status, WorldStatus.playerDestroyed);
      expect(world.player.health, 0);
    });

    test('only the first of two killing strikes in a step hurts', () {
      final world = GameWorld(levelOf(['#####', '#gPg#', '#####']));
      world.player.takeDamage(149);
      for (final guardian in world.enemies) {
        guardian.enter(EnemyState.attack);
      }
      final events = run(world, seconds: 2);
      expect(world.status, WorldStatus.playerDestroyed);
      expect(countOf(GameEventType.playerHurt, events), 1);
    });

    test('only the first of two killing bolts in a step hurts', () {
      final world = GameWorld(levelOf(openField));
      final player = world.player
        ..position = Vector2(6, 6)
        ..takeDamage(149);
      for (final start in [Vector2(4, 6), Vector2(8, 6)]) {
        world.bolts.add(
          EnergyBolt.aimed(from: start, at: player.position, damage: 12),
        );
      }
      final events = run(world, seconds: 1);
      expect(world.status, WorldStatus.playerDestroyed);
      expect(countOf(GameEventType.playerHurt, events), 1);
    });
  });

  group('pickups', () {
    test('a health pack waits until it is needed', () {
      final world = GameWorld(levelOf(['#####', '#Ph.#', '#####']));
      walkTo(world, x: 2.5);
      expect(world.takeEvents(), isEmpty);
      expect(world.pickups.single.collected, isFalse);
      world.player.takeDamage(Player.maxShield + 40);
      expect(typesOf(run(world)), [GameEventType.pickupCollected]);
      expect(world.pickups.single.collected, isTrue);
      expect(world.player.health, 85);
    });

    test('a weapon says which one it is', () {
      final world = GameWorld(levelOf(['######', '#Prl.#', '######']));
      walkTo(world, x: 4.5);
      final events = world.takeEvents();
      expect(
        events.map((event) => (event.type, event.weapon)),
        [
          (GameEventType.weaponCollected, WeaponType.arcRepeater),
          (GameEventType.weaponCollected, WeaponType.railLance),
        ],
      );
      expect(world.player.weapons.owns(WeaponType.railLance), isTrue);
    });

    test('a new weapon is taken in hand', () {
      final world = GameWorld(levelOf(['#####', '#Pr.#', '#####']));
      walkTo(world, x: 2.5);
      expect(world.player.weapons.current, WeaponType.arcRepeater);
    });

    test('a weapon already owned only adds ammo', () {
      final weapons = WeaponInventory()..collect(WeaponType.arcRepeater);
      final world = GameWorld(
        levelOf(['#####', '#Pr.#', '#####']),
        weapons: weapons,
      );
      walkTo(world, x: 2.5);
      expect(world.pickups.single.collected, isTrue);
      expect(world.player.weapons.current, WeaponType.pulseBlaster);
      world.player.weapons.select(WeaponType.arcRepeater);
      expect(world.player.weapons.reserve, 160);
    });
  });
}
