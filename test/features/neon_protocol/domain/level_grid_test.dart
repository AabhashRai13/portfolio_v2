import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/tile_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/level_grid.dart';
import 'package:vector_math/vector_math.dart';

const room = ['#####', '#P..#', '#...#', '#..cN', '#####'];

void main() {
  test('parses tiles and spawns', () {
    final grid = LevelGrid.parse(room);
    expect(grid.tileAt(4, 3), TileType.neonWall);
    expect(grid.tileAt(3, 3), TileType.floor);
    expect(grid.tileAt(-1, 9), TileType.steelWall);
    expect(
      grid.spawns.map((s) => s.type),
      [SpawnType.player, SpawnType.energyCell],
    );
    expect(grid.spawns.first.centre, Vector2(1.5, 1.5));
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

  test('walls, chargers and closed doors block movement', () {
    final grid = LevelGrid.parse(['#NRTSXPD.']);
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
