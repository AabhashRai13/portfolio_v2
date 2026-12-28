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
import 'package:my_portfolio/features/neon_protocol/domain/simulation/giveaway.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/hunter.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/level_grid.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player_intent.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/ray_caster.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/rice_remarks.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/distance_fog.dart';
import 'package:vector_math/vector_math.dart';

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

    test('with nobody about, the bolt cutters and the side gate do instead '
        'of the gate key', () {
      final world = GameWorld(school)..hunters.clear();
      final sideGate = _cellsOf(world.grid).singleWhere(
        (cell) => world.grid.tileAt(cell.$1, cell.$2) == TileType.sideGate,
      );
      walkTo(world, cellOf(world, PickupType.phone));
      walkTo(world, cellOf(world, PickupType.boltCutters));
      expect(world.isExitOpen, isFalse);
      expect(world.objectiveTitle, contains('side gate'));
      walkTo(world, sideGate);
      expect(world.status, WorldStatus.escaped);
      expect(world.hasLeftByTheBackWay, isTrue);
    });

    test('walking straight out past everyone gets the player caught', () {
      final world = GameWorld(school, random: math.Random(1));
      walkTo(world, cellOf(world, PickupType.phone));
      walkTo(world, cellOf(world, PickupType.keys));
      expect(world.status, WorldStatus.caught);
    });

    test('nobody notices a player who takes his first few seconds to look '
        'about him', () {
      for (var seed = 1; seed <= 8; seed++) {
        final world = GameWorld(school, random: math.Random(seed));
        while (world.elapsed < 8) {
          world.step(step, PlayerIntent());
        }
        expect(world.danger, 0, reason: 'with seed $seed');
        expect(world.awareness, Awareness.unnoticed, reason: 'with seed $seed');
      }
    });

    test('Stub finds a player who only stands where the day starts', () {
      for (var seed = 1; seed <= 8; seed++) {
        final world = GameWorld(school, random: math.Random(seed));
        while (world.undoing == null && world.elapsed < 60) {
          world.step(step, PlayerIntent());
        }
        expect(world.undoing?.by, HunterProfile.stub, reason: 'seed $seed');
        expect(world.undoing?.sureBy, Giveaway.sawHimInTheOpen);
      }
    });

    test('Stub goes over the whole hall and then leaves it for his round', () {
      final world = GameWorld(school, random: math.Random(1));
      final stub = world.hunters.singleWhere(
        (hunter) => hunter.profile == HunterProfile.stub,
      );
      world.player.hideIn(0, 4, outwards: Vector2(1, 0));
      final visited = <String?>{};
      while (world.elapsed < 120) {
        world.step(step, PlayerIntent()..holdBreath = world.isListenedFor);
        final (x, y) = (stub.position.x.floor(), stub.position.y.floor());
        if (stub.firstStops.isEmpty) visited.add(school.areaAt(x, y)?.name);
      }
      expect(stub.firstStops, isEmpty);
      expect(visited, contains('Front yard'));
    });

    void sendStroudOn(GameWorld world, Round round) {
      final index = world.hunters.indexWhere(
        (hunter) => hunter.profile == HunterProfile.stroud,
      );
      world.hunters[index] = Hunter(
        profile: HunterProfile.stroud,
        position: world.hunters[index].home.clone(),
        grid: world.grid,
        round: round,
      );
    }

    test('neither teacher comes into the hall in the first minute, whichever '
        'round Mr Stroud is on', () {
      for (final round in school.rounds[HunterProfile.stroud]!) {
        for (var seed = 1; seed <= 4; seed++) {
          final world = GameWorld(school, random: math.Random(seed));
          sendStroudOn(world, round);
          world.player.hideIn(0, 4, outwards: Vector2(1, 0));
          while (world.elapsed < 60) {
            world.step(step, PlayerIntent());
            for (final teacher in world.hunters) {
              if (!teacher.profile.isStaff) continue;
              final (x, y) = (
                teacher.position.x.floor(),
                teacher.position.y.floor(),
              );
              expect(
                school.areaAt(x, y)?.name,
                isNot('Assembly hall'),
                reason: '${teacher.profile.fullName} on $round, seed $seed',
              );
            }
          }
        }
      }
    });

    test('what the rota says of each round is true of it', () {
      String? areaOf(Cell stop) => school.areaAt(stop.x, stop.y)?.name;

      for (final (index, round)
          in school.rounds[HunterProfile.stroud]!.indexed) {
        final words = rotaRemark(stroudsRound: index).words;
        final visitsStaffRoom = round.any(
          (stop) => areaOf(stop) == 'Staff room',
        );
        final visitsLibrary = round.any((stop) => areaOf(stop) == 'Library');
        expect(visitsLibrary, !visitsStaffRoom);
        expect(
          words,
          contains(
            visitsStaffRoom ? 'the staff room' : 'the corridor and the library',
          ),
        );
      }
      for (final (index, round)
          in school.rounds[HunterProfile.grimsby]!.indexed) {
        final words = rotaRemark(grimsbysRound: index).words;
        final outOfHisOffice = round.where(
          (stop) => areaOf(stop) != 'Head’s office',
        );
        final staysWest = outOfHisOffice.every((stop) => stop.x < 12);
        final goesEast = outOfHisOffice.any(
          (stop) => areaOf(stop) == 'Room 2',
        );
        expect(goesEast, !staysWest);
        expect(
          words,
          contains(
            staysWest ? 'the west corridors' : 'the east corridor and Room 2',
          ),
        );
      }
    });

    test('every hunter keeps going round his part of the school', () {
      const hall = (x: 0, y: 4);
      for (var seed = 1; seed <= 8; seed++) {
        final world = GameWorld(school, random: math.Random(seed));
        world.player.hideIn(hall.x, hall.y, outwards: Vector2(1, 0));
        final stopsLeft = {
          for (final hunter in world.hunters) hunter: hunter.round.toSet(),
        };
        for (var i = 0; i < 60 * 300; i++) {
          world.step(step, PlayerIntent()..holdBreath = world.isListenedFor);
          for (final MapEntry(key: hunter, value: stops) in stopsLeft.entries) {
            if (hunter.state != HunterState.waiting) continue;
            stops.remove((
              x: hunter.position.x.floor(),
              y: hunter.position.y.floor(),
            ));
          }
        }
        for (final MapEntry(key: hunter, value: stops) in stopsLeft.entries) {
          expect(
            stops,
            isEmpty,
            reason: '${hunter.profile.fullName} with seed $seed',
          );
        }
      }
    });
  });

  group('the rounds', () {
    final grid = LevelGrid.parse(school.rows);

    test('every hunter in the school has two rounds', () {
      expect(school.rounds.keys, unorderedEquals(HunterProfile.values));
      expect(school.rounds.values, everyElement(hasLength(2)));
    });

    test('each round has three to five stops', () {
      for (final round in school.rounds.values.expand((rounds) => rounds)) {
        expect(round.length, inInclusiveRange(3, 5));
      }
    });

    test('every stop is open floor that its hunter can walk to', () {
      for (final spawn in grid.spawns.whereType<HunterSpawn>()) {
        final way = FlowField(grid, passesDoors: true)
          ..rebuild(spawn.x, spawn.y);
        for (final (:x, :y) in school.rounds[spawn.profile]!.expand(
          (round) => round,
        )) {
          final reason = '${spawn.profile.fullName} at $x, $y';
          expect(grid.blocks(x, y), isFalse, reason: reason);
          expect(grid.doorAt(x, y), isNull, reason: reason);
          expect(way.distanceAt(x, y), isNonNegative, reason: reason);
        }
      }
    });

    test('a world picks one of the rounds', () {
      final picked = <Round>{};
      for (var seed = 0; seed < 20; seed++) {
        for (final hunter in GameWorld(
          school,
          random: math.Random(seed),
        ).hunters) {
          expect(school.rounds[hunter.profile], contains(hunter.round));
          picked.add(hunter.round);
        }
      }
      expect(picked, hasLength(10));
    });
  });

  group('places to hide', () {
    final grid = LevelGrid.parse(school.rows);

    test('every room and both grounds have something to get down behind', () {
      final covered = {
        for (final (x, y) in _cellsOf(grid))
          if (grid.tileAt(x, y).isLow) school.areaAt(x, y)?.name,
      };
      expect(
        covered,
        containsAll([
          'Main corridor',
          'Assembly hall',
          'Library',
          'Staff room',
          'Room 1',
          'Head’s office',
          'Room 2',
          'Playground',
          'Front yard',
        ]),
      );
    });

    test('every hatch joins two places that no hunter walks between', () {
      final hatches = _cellsOf(
        grid,
      ).where((cell) => grid.tileAt(cell.$1, cell.$2) == TileType.hatch);
      expect(hatches, hasLength(5));
      for (final (x, y) in hatches) {
        final across = [(x - 1, y), (x + 1, y)];
        final down = [(x, y - 1), (x, y + 1)];
        bool isOpen((int, int) cell) => !grid.blocks(cell.$1, cell.$2);
        final ends = across.every(isOpen) ? across : down;
        expect(ends.every(isOpen), isTrue, reason: 'hatch $x, $y');
        final [from, to] = [
          for (final (x, y) in ends) school.areaAt(x, y)?.name,
        ];
        expect(from, isNot(to), reason: 'hatch $x, $y');
        expect(grid.blocks(x, y), isTrue);
        expect(grid.blocks(x, y, isCrawling: true), isFalse);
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

      test('has marbles and dusters lying about for a chase', () {
        final world = GameWorld(level);
        for (final type in [PickupType.marbles, PickupType.duster]) {
          expect(
            world.pickups.where((pickup) => pickup.type == type),
            hasLength(greaterThanOrEqualTo(3)),
            reason: type.name,
          );
        }
      });

      test('is closed by walls and the way out', () {
        final grid = LevelGrid.parse(level.rows);
        for (final (x, y) in _cellsOf(grid)) {
          final isEdge =
              x == 0 || y == 0 || x == grid.width - 1 || y == grid.height - 1;
          final tile = grid.tileAt(x, y);
          if (isEdge) expect(tile.isWall || tile.isWayOut, isTrue);
        }
      });

      test('everything is reachable from the start', () {
        final grid = _withOpenDoors(level);
        final start = grid.spawns.whereType<PlayerSpawn>().single;
        final field = FlowField(grid)..rebuild(start.x, start.y);
        for (final (x, y) in _cellsOf(grid)) {
          if (grid.blocks(x, y)) continue;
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

      test('nobody sees the player at the start, but for whoever the level '
          'sets on him, who is too far off to make him out', () {
        final world = GameWorld(level);
        for (final hunter in world.hunters) {
          if (level.firstStops.containsKey(hunter.profile)) {
            expect(
              hunter.position.distanceTo(world.player.position),
              greaterThan(hunter.profile.sightRange),
            );
            continue;
          }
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
