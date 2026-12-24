import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/data/levels/campaign.dart';
import 'package:my_portfolio/features/neon_protocol/data/levels/school.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/hunter_profile.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/level_area.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/level_definition.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/pickup_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/tile_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/flow_field.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_world.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/level_grid.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player_intent.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/ray_caster.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/distance_fog.dart';

void main() {
  test('the whole school is one level', () {
    expect(campaign, [school]);
  });

  test('all five hunters are in the school', () {
    expect(
      GameWorld(school).hunters.map((hunter) => hunter.profile),
      unorderedEquals(HunterProfile.values),
    );
  });

  test('the building has a roof and the grounds do not', () {
    final grid = GameWorld(school).grid;
    final roofed = _cellsOf(
      grid,
    ).where((cell) => grid.isRoofed(cell.$1, cell.$2));
    expect(roofed, isNotEmpty);
    expect(roofed.length, lessThan(grid.width * grid.height));
    final start = grid.spawns.whereType<PlayerSpawn>().single;
    expect(grid.isRoofed(start.x, start.y), isTrue);
  });

  group('a walk through the school', () {
    const step = 1 / 60;

    /// Follows the shortest way to a cell, opening the doors on it.
    void walkTo(GameWorld world, (int, int) cell) {
      final way = FlowField(world.grid, passesDoors: true)
        ..rebuild(cell.$1, cell.$2);
      final intent = PlayerIntent()..forward = 1;
      for (var i = 0; i < 60 * 120; i++) {
        final player = world.player;
        final isThere =
            (player.position.x.floor(), player.position.y.floor()) == cell;
        if (isThere || world.status != WorldStatus.running) return;
        final direction = way.directionFrom(player.position)!;
        player.angle = math.atan2(direction.y, direction.x);
        intent.interact = world.availableInteraction == Interaction.openDoor;
        world.step(step, intent);
      }
      fail('The player never reached $cell');
    }

    (int, int) cellOf(GameWorld world, PickupType type) {
      final position = world.pickups
          .singleWhere((pickup) => pickup.type == type)
          .position;
      return (position.x.floor(), position.y.floor());
    }

    test('with nobody about, both errands lead out of the gate', () {
      final world = GameWorld(school)..hunters.clear();
      final gate = _cellsOf(world.grid).singleWhere(
        (cell) => world.grid.tileAt(cell.$1, cell.$2) == TileType.exit,
      );
      walkTo(world, cellOf(world, PickupType.phone));
      expect(world.objective, contains('gate key'));
      walkTo(world, cellOf(world, PickupType.keys));
      expect(world.isExitOpen, isTrue);
      walkTo(world, gate);
      expect(world.status, WorldStatus.escaped);
    });

    test('walking straight out past everyone gets the player caught', () {
      final world = GameWorld(school, random: math.Random(1));
      walkTo(world, cellOf(world, PickupType.phone));
      walkTo(world, cellOf(world, PickupType.keys));
      expect(world.status, WorldStatus.caught);
    });

    test('nobody finds a player who waits where the day starts', () {
      final world = GameWorld(school, random: math.Random(1));
      for (var i = 0; i < 60 * 90; i++) {
        world.step(step, PlayerIntent());
      }
      expect(world.status, WorldStatus.running);
      expect(world.danger, 0);
    });

    test('every hunter keeps moving about his part of the school', () {
      final world = GameWorld(school, random: math.Random(1));
      final homes = [
        for (final hunter in world.hunters) hunter.position.clone(),
      ];
      final furthest = List<double>.filled(world.hunters.length, 0);
      for (var i = 0; i < 60 * 90; i++) {
        world.step(step, PlayerIntent());
        for (final (index, hunter) in world.hunters.indexed) {
          furthest[index] = math.max(
            furthest[index],
            hunter.position.distanceTo(homes[index]),
          );
        }
      }
      for (final (index, hunter) in world.hunters.indexed) {
        expect(
          furthest[index],
          inInclusiveRange(2, 14),
          reason: hunter.profile.fullName,
        );
      }
    });
  });

  group('the main corridor', () {
    final grid = GameWorld(school).grid;
    final corridor = school.areas.singleWhere(
      (area) => area.name == 'Main corridor',
    );

    Iterable<TileType> standingInIt() sync* {
      for (var y = corridor.top + 1; y < corridor.bottom; y++) {
        for (var x = corridor.left + 1; x < corridor.right; x++) {
          if (grid.tileAt(x, y).isWall) yield grid.tileAt(x, y);
        }
      }
    }

    test('is four cells wide, with things in it to wait behind', () {
      expect(corridor.bottom - corridor.top - 1, 4);
      expect(
        standingInIt(),
        containsAll([
          TileType.vendingMachine,
          TileType.waterFountain,
          TileType.plinth,
          TileType.brickWall,
        ]),
      );
    });

    test('leaves a way past everything that stands in it', () {
      for (var y = corridor.top + 1; y < corridor.bottom; y++) {
        for (var x = corridor.left + 1; x < corridor.right; x++) {
          if (!grid.tileAt(x, y).isWall) continue;
          expect(grid.blocks(x, corridor.top + 1), isFalse, reason: '$x, $y');
          expect(grid.blocks(x, corridor.bottom - 1), isFalse);
        }
      }
    });

    test('has alarms and extinguishers that only the corridor sees', () {
      final firePoints = _cellsOf(grid).where(
        (cell) =>
            grid.tileAt(cell.$1, cell.$2) == TileType.fireAlarm ||
            grid.tileAt(cell.$1, cell.$2) == TileType.fireExtinguisher,
      );
      expect(firePoints, hasLength(4));
      for (final (x, y) in firePoints) {
        for (final (dx, dy) in const [(1, 0), (-1, 0), (0, 1), (0, -1)]) {
          final (besideX, besideY) = (x + dx, y + dy);
          final isInside = besideX >= 0 && besideY >= 0;
          if (!isInside || grid.blocks(besideX, besideY)) continue;
          expect(
            school.areaAt(besideX, besideY)?.kind,
            AreaKind.hallway,
            reason: 'beside $x, $y',
          );
        }
      }
    });
  });

  for (final level in campaign) {
    group(level.name, () {
      test('tells its part of the story', () {
        expect(level.briefing, isNotEmpty);
        expect(level.debriefing, isNotEmpty);
        expect(level.exit, isNotEmpty);
      });

      test('has every errand on the map and one way out', () {
        final world = GameWorld(level);
        for (final errand in level.errands) {
          expect(
            world.pickups.where((pickup) => pickup.type == errand.item),
            hasLength(1),
          );
        }
        final exits = _cellsOf(
          world.grid,
        ).where((cell) => world.grid.tileAt(cell.$1, cell.$2) == TileType.exit);
        expect(exits, isNotEmpty);
      });

      test('has something to hide in and something to throw', () {
        final world = GameWorld(level);
        final hidingPlaces = _cellsOf(world.grid).where(
          (cell) => world.grid.tileAt(cell.$1, cell.$2).isHidingPlace,
        );
        expect(hidingPlaces.length, greaterThanOrEqualTo(3));
        expect(
          world.pickups.where((pickup) => pickup.type == PickupType.ball),
          isNotEmpty,
        );
      });

      test('is closed by walls and the way out', () {
        final grid = LevelGrid.parse(level.rows);
        for (final (x, y) in _cellsOf(grid)) {
          final isEdge =
              x == 0 || y == 0 || x == grid.width - 1 || y == grid.height - 1;
          final tile = grid.tileAt(x, y);
          if (isEdge) expect(tile.isWall || tile == TileType.exit, isTrue);
        }
      });

      test('everything is reachable from the start', () {
        final grid = _withOpenDoors(level);
        final start = grid.spawns.whereType<PlayerSpawn>().single;
        final field = FlowField(grid)..rebuild(start.x, start.y);
        for (final (x, y) in _cellsOf(grid)) {
          if (grid.tileAt(x, y).isWall) continue;
          expect(field.distanceAt(x, y), isNonNegative, reason: 'cell $x, $y');
        }
      });

      test('every hiding place can be reached from the floor', () {
        final grid = LevelGrid.parse(level.rows);
        for (final (x, y) in _cellsOf(grid)) {
          if (!grid.tileAt(x, y).isHidingPlace) continue;
          final sides = [(x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)];
          expect(
            sides.any(
              (side) => grid.tileAt(side.$1, side.$2) == TileType.floor,
            ),
            isTrue,
            reason: 'hiding place $x, $y',
          );
        }
      });

      test('every door sits between two opposite walls', () {
        final grid = LevelGrid.parse(level.rows);
        for (final door in grid.doors) {
          bool isWall(int dx, int dy) =>
              grid.tileAt(door.x + dx, door.y + dy).isWall;
          final sides = [isWall(-1, 0), isWall(1, 0)];
          final ends = [isWall(0, -1), isWall(0, 1)];
          expect(
            [sides, ends],
            unorderedEquals([
              [true, true],
              [false, false],
            ]),
            reason: 'door ${door.x}, ${door.y}',
          );
        }
      });

      test('nobody sees the player at the start', () {
        final world = GameWorld(level);
        for (final hunter in world.hunters) {
          expect(
            hasLineOfSight(world.grid, hunter.position, world.player.position),
            isFalse,
            reason: '${hunter.profile.fullName} at ${hunter.position}',
          );
        }
      });

      test('no view is longer than the renderer draws', () {
        final grid = _withOpenDoors(level);
        expect(
          _longestStraightRun(grid),
          lessThanOrEqualTo(DistanceFog.of(level.theme).viewDistance),
        );
      });
    });
  }
}

LevelGrid _withOpenDoors(LevelDefinition level) {
  final grid = LevelGrid.parse(level.rows);
  for (final door in grid.doors) {
    door
      ..open()
      ..update(1, occupied: false);
  }
  return grid;
}

Iterable<(int, int)> _cellsOf(LevelGrid grid) sync* {
  for (var y = 0; y < grid.height; y++) {
    for (var x = 0; x < grid.width; x++) {
      yield (x, y);
    }
  }
}

int _longestStraightRun(LevelGrid grid) {
  final runs = <(int, int), (int, int)>{};
  var longest = 0;
  for (final (x, y) in _cellsOf(grid)) {
    if (grid.blocks(x, y)) continue;
    final across = (runs[(x - 1, y)]?.$1 ?? 0) + 1;
    final down = (runs[(x, y - 1)]?.$2 ?? 0) + 1;
    runs[(x, y)] = (across, down);
    longest = [longest, across, down].reduce((a, b) => a > b ? a : b);
  }
  return longest;
}
