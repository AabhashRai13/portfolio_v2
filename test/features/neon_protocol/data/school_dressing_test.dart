import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/data/levels/school.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/level_dressing.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/tile_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/level_grid.dart';

void main() {
  final grid = LevelGrid.parse(school.rows);
  final dressing = school.dressing;
  final onWalls = {
    for (final decor in WallDecor.values) decor.letter,
    for (final prop in PropKind.values)
      if (prop.growsFromWall) prop.letter,
  };
  final onFloors = {
    for (final prop in PropKind.values)
      if (!prop.growsFromWall) prop.letter,
  };

  Iterable<(int, int, String)> dressed() sync* {
    for (final (y, row) in dressing.rows.indexed) {
      for (var x = 0; x < row.length; x++) {
        if (row[x] != '.') yield (x, y, row[x]);
      }
    }
  }

  test('the dressing is as large as the map', () {
    expect(dressing.rows, hasLength(school.rows.length));
    for (final row in dressing.rows) {
      expect(row, hasLength(school.rows.first.length));
    }
  });

  test('every letter suits what it is marked on, a wall or the floor', () {
    for (final (x, y, letter) in dressed()) {
      final tile = grid.tileAt(x, y);
      final isOnFloor = tile == TileType.floor;
      expect(
        isOnFloor ? onFloors : onWalls,
        contains(letter),
        reason: '"$letter" at $x, $y on $tile',
      );
    }
  });

  test('a tree grows only from a hedge or a fence', () {
    for (final (x, y, letter) in dressed()) {
      if (letter != PropKind.tree.letter) continue;
      expect(
        grid.tileAt(x, y),
        anyOf(TileType.hedge, TileType.fence),
        reason: 'the tree at $x, $y',
      );
    }
  });

  test('a door is named only by a door plate', () {
    const plates = {
      WallDecor.hallDoor,
      WallDecor.libraryDoor,
      WallDecor.staffDoor,
      WallDecor.roomOneDoor,
      WallDecor.roomTwoDoor,
      WallDecor.headDoor,
    };
    final plateLetters = {for (final plate in plates) plate.letter};
    for (final (x, y, letter) in dressed()) {
      final isDoor = grid.tileAt(x, y) == TileType.door;
      expect(plateLetters.contains(letter), isDoor, reason: 'at $x, $y');
    }
  });

  test('a rota hangs beside the staff room door, and another beside the '
      'hall door where the day starts', () {
    final rotas = dressing.cellsWith(WallDecor.rota);
    expect(rotas, {(x: 22, y: 12), (x: 6, y: 12)});
    for (final (:x, :y) in rotas) {
      expect(grid.tileAt(x - 1, y), TileType.door);
      expect(school.areaAt(x, y + 1)?.name, 'Main corridor');
    }
    expect(dressing.rows[12][21], WallDecor.staffDoor.letter);
    expect(dressing.rows[12][5], WallDecor.hallDoor.letter);
  });

  test('the signs in the corridor face whoever comes out of the hall or '
      'the library', () {
    expect(dressing.cellsWith(WallDecor.wayToStaffRoom), {(x: 5, y: 17)});
    expect(dressing.cellsWith(WallDecor.wayOut), {(x: 12, y: 17)});
  });

  test('every lamp hangs over open floor under a roof', () {
    for (final lamp in dressing.lamps) {
      final alongX = lamp.runsNorth ? 0.0 : CeilingLamp.length / 2;
      final alongY = lamp.runsNorth ? CeilingLamp.length / 2 : 0.0;
      for (final end in [-1, 1]) {
        final x = (lamp.x + end * alongX).floor();
        final y = (lamp.y + end * alongY).floor();
        final at = 'the lamp at ${lamp.x}, ${lamp.y}';
        expect(grid.tileAt(x, y).isWall, isFalse, reason: at);
        expect(grid.isRoofed(x, y), isTrue, reason: at);
      }
    }
  });

  test('every area lies on the map and every room has a name', () {
    for (final area in school.areas) {
      expect(area.left, inInclusiveRange(0, area.right), reason: area.name);
      expect(area.top, inInclusiveRange(0, area.bottom), reason: area.name);
      expect(area.right, lessThan(grid.width), reason: area.name);
      expect(area.bottom, lessThan(grid.height), reason: area.name);
    }
    for (var y = 0; y < grid.height; y++) {
      for (var x = 0; x < grid.width; x++) {
        if (grid.tileAt(x, y).isWall) continue;
        expect(school.areaAt(x, y), isNotNull, reason: 'the floor at $x, $y');
      }
    }
  });
}
