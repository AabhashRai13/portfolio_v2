import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/data/levels/campaign.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/level_definition.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/tile_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/flow_field.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_world.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/level_grid.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/ray_caster.dart';

void main() {
  test('names and order', () {
    expect(campaign.map((level) => level.name), [
      'Research Facility',
      'Reactor Chamber',
      'Cybernetic Command Centre',
    ]);
  });

  group('matches the level table', () {
    void expectLevel(
      LevelDefinition level, {
      required LevelTheme theme,
      required double difficulty,
      required int parSeconds,
      required int size,
      required int fewestDoors,
      required String contents,
    }) {
      final map = level.rows.join();
      String count(String letter) => '$letter${letter.allMatches(map).length}';
      expect(level.theme, theme);
      expect(level.difficulty, difficulty);
      expect(level.parSeconds, parSeconds);
      expect(level.rows.map((row) => row.length), List.filled(size, size));
      expect('D'.allMatches(map).length, greaterThanOrEqualTo(fewestDoors));
      expect('csgthaSrlX'.split('').map(count).join(' '), contents);
    }

    test('Research Facility', () {
      expectLevel(
        campaign[0],
        theme: LevelTheme.facility,
        difficulty: 1,
        parSeconds: 150,
        size: 24,
        fewestDoors: 4,
        contents: 'c3 s5 g1 t0 h3 a3 S1 r1 l0 X1',
      );
    });

    test('Reactor Chamber', () {
      expectLevel(
        campaign[1],
        theme: LevelTheme.reactor,
        difficulty: 1.25,
        parSeconds: 210,
        size: 28,
        fewestDoors: 6,
        contents: 'c4 s6 g2 t3 h4 a5 S2 r0 l1 X1',
      );
    });

    test('Cybernetic Command Centre', () {
      expectLevel(
        campaign[2],
        theme: LevelTheme.command,
        difficulty: 1.5,
        parSeconds: 270,
        size: 32,
        fewestDoors: 8,
        contents: 'c5 s8 g4 t6 h5 a7 S2 r0 l0 X1',
      );
    });
  });

  for (final level in campaign) {
    group(level.name, () {
      test('is closed by walls', () {
        final grid = LevelGrid.parse(level.rows);
        for (final (x, y) in _cellsOf(grid)) {
          final isEdge =
              x == 0 || y == 0 || x == grid.width - 1 || y == grid.height - 1;
          if (isEdge) expect(grid.tileAt(x, y).isWall, isTrue);
        }
      });

      test('everything is reachable from the start', () {
        final grid = _withOpenDoors(level);
        final start = grid.spawns.firstWhere(
          (spawn) => spawn.type == SpawnType.player,
        );
        final field = FlowField(grid)..rebuild(start.x, start.y);
        for (final (x, y) in _cellsOf(grid)) {
          if (grid.tileAt(x, y).isWall) continue;
          expect(field.distanceAt(x, y), isNonNegative, reason: 'cell $x, $y');
        }
      });

      test('every charger can be faced from the floor', () {
        final grid = LevelGrid.parse(level.rows);
        for (final (x, y) in _cellsOf(grid)) {
          if (grid.tileAt(x, y) != TileType.shieldCharger) continue;
          final sides = [(x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)];
          expect(
            sides.any(
              (side) => grid.tileAt(side.$1, side.$2) == TileType.floor,
            ),
            isTrue,
            reason: 'charger $x, $y',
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

      test('no robot sees the player at the start', () {
        final world = GameWorld(level);
        for (final enemy in world.enemies) {
          expect(
            hasLineOfSight(world.grid, enemy.position, world.player.position),
            isFalse,
            reason: '${enemy.type.name} at ${enemy.position}',
          );
        }
      });

      test('robots have at least two loops to flank through', () {
        expect(_loopsOf(LevelGrid.parse(level.rows)), greaterThanOrEqualTo(2));
      });

      test('no view is longer than the renderer draws', () {
        final grid = _withOpenDoors(level);
        expect(_longestStraightRun(grid), lessThanOrEqualTo(24));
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

/// Each wall group beyond the outer one is a loop to walk. Pillars are too
/// small to flank around, and robots cannot open doors, so those stay shut.
int _loopsOf(LevelGrid grid) {
  final unvisited = _cellsOf(
    grid,
  ).where((cell) => grid.blocks(cell.$1, cell.$2)).toSet();
  const fewestWalls = 6;
  var islands = 0;
  while (unvisited.isNotEmpty) {
    final walls = <(int, int)>{};
    final pending = [unvisited.first];
    while (pending.isNotEmpty) {
      final cell = pending.removeLast();
      if (!unvisited.remove(cell)) continue;
      walls.add(cell);
      for (var dy = -1; dy <= 1; dy++) {
        for (var dx = -1; dx <= 1; dx++) {
          pending.add((cell.$1 + dx, cell.$2 + dy));
        }
      }
    }
    if (walls.length >= fewestWalls) islands++;
  }
  return islands - 1;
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
