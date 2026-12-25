import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/tile_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/level_grid.dart';
import 'package:vector_math/vector_math.dart';

import '../helpers/test_levels.dart';

void main() {
  test('parses tiles and spawns', () {
    final grid = LevelGrid.parse(room);
    expect(grid.tileAt(4, 3), TileType.windowWall);
    expect(grid.tileAt(3, 3), TileType.floor);
    expect(grid.tileAt(-1, 9), TileType.brickWall);
    expect(grid.spawns, [isA<PlayerSpawn>(), isA<PickupSpawn>()]);
    expect(grid.spawns.first.centre, Vector2(1.5, 1.5));
  });

  test('a wall that is used up becomes another kind of wall', () {
    final grid = LevelGrid.parse(['#AEVN#', '#P...#', '######']);
    expect(
      [for (var x = 1; x < 5; x++) grid.tileAt(x, 0)],
      [
        TileType.fireAlarm,
        TileType.fireExtinguisher,
        TileType.vendingMachine,
        TileType.waterFountain,
      ],
    );
    grid.replace(2, 0, TileType.emptyBracket);
    expect(grid.tileAt(2, 0), TileType.emptyBracket);
    expect(grid.blocks(2, 0), isTrue);
  });

  group('roofs', () {
    const porch = ['#######', '#P.D,,#', '#..#,2#', '#######'];

    test('cover the floor drawn as roofed and what stands beside it', () {
      final grid = LevelGrid.parse(porch);
      final roofed = {
        'floor': (4, 1),
        'door': (3, 1),
        'hunter': (5, 2),
        'wall': (6, 1),
      };
      for (final MapEntry(key: what, value: (x, y)) in roofed.entries) {
        expect(grid.isRoofed(x, y), isTrue, reason: what);
      }
      for (final (x, y) in [(1, 1), (2, 1), (0, 0), (-1, 1)]) {
        expect(grid.isRoofed(x, y), isFalse, reason: 'cell $x, $y');
      }
    });

    test('cover all of a level that is indoors', () {
      final grid = LevelGrid.parse(porch, isIndoors: true);
      expect(grid.isRoofed(1, 1), isTrue);
      expect(grid.isRoofed(0, 0), isTrue);
    });
  });

  test('rejects a map without exactly one player', () {
    expect(
      () => LevelGrid.parse(['###', '#.#', '###']),
      throwsFormatException,
    );
    expect(() => LevelGrid.parse(['####', '#PP#']), throwsFormatException);
  });

  test('rejects unknown letters and uneven rows', () {
    expect(() => LevelGrid.parse(['#P?#']), throwsFormatException);
    expect(() => LevelGrid.parse(['#P##', '##']), throwsFormatException);
    expect(() => LevelGrid.parse([]), throwsFormatException);
  });

  test('walls, hiding places and closed doors block movement', () {
    final grid = LevelGrid.parse(['#WGLTXPD.']);
    expect(
      [for (var x = 0; x < grid.width; x++) grid.blocks(x, 0)],
      [true, true, true, true, true, false, false, true, false],
    );
    grid.doors.single
      ..open()
      ..update(0.4, occupied: false);
    expect(grid.blocks(7, 0), isFalse);
  });

  test('an open door closes after 4 s, but never on someone', () {
    final door = LevelGrid.parse(['#####', '#PD.#', '#####']).doorAt(2, 1)!
      ..open()
      ..update(1, occupied: false)
      ..update(4, occupied: true);
    expect(door.isPassable, isTrue);
    door
      ..update(4, occupied: false)
      ..update(1, occupied: false);
    expect(door.openness, 0);
  });

  test('a door reopens when someone steps in as it closes', () {
    final door = LevelGrid.parse(['#####', '#PD.#', '#####']).doorAt(2, 1)!
      ..open()
      ..update(1, occupied: false)
      ..update(4, occupied: false)
      ..update(0.05, occupied: false)
      ..update(0.5, occupied: true);
    expect(door.openness, 1);
  });
}
