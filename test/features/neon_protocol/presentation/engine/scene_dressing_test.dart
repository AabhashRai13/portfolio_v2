import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/level_area.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/level_definition.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/level_dressing.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/tile_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/level_grid.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/wall_textures.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/scene_dressing.dart';

import '../../helpers/test_levels.dart';

const _rows = ['#WWW#', '#P,,#', '#,,,#', '#####'];

const LevelDefinition _dressed = LevelDefinition(
  name: 'Dressed',
  briefing: '',
  debriefing: '',
  exit: 'door',
  errands: [findKeys],
  theme: LevelTheme.frontYard,
  rows: _rows,
  areas: [
    LevelArea(
      'Corridor',
      AreaKind.hallway,
      left: 0,
      top: 0,
      right: 4,
      bottom: 3,
    ),
  ],
  dressing: LevelDressing(
    rows: ['.c...', '..B..', '.....', '.....'],
  ),
);

void main() {
  final grid = LevelGrid.parse(_rows);

  test(
    'a letter on a wall decorates it and one on the floor stands a prop',
    () {
      final dressing = SceneDressing.of(_dressed, grid);
      expect(dressing.decorAt(1, 0), WallDecor.clock);
      expect(dressing.decorAt(2, 0), isNull);
      expect(dressing.props.single.kind, PropKind.bench);
    },
  );

  test('a prop stands against the wall beside its cell', () {
    final bench = SceneDressing.of(_dressed, grid).props.single;
    expect(bench.x, 2.5);
    expect(bench.y, closeTo(1.2, 1e-9));
  });

  test('a level without dressing has none to show', () {
    final dressing = SceneDressing.of(levelOf(_rows), grid);
    expect(dressing.props, isEmpty);
    expect(dressing.lamps, isEmpty);
    expect(dressing.areaAt(1, 1), isNull);
    expect(dressing.decorAt(1, 0), isNull);
  });

  group('a wall', () {
    WallTexture textureOf(
      TileType wall, {
      AreaKind? facing,
      WallDecor? decor,
    }) => WallTexture.at(
      wall,
      LevelTheme.frontYard,
      1,
      1,
      underRoof: true,
      facing: facing,
      decor: decor,
    );

    test('that looks onto a corridor is painted as corridors are', () {
      expect(
        textureOf(TileType.paintedWall, facing: AreaKind.hallway),
        WallTexture.hallWall,
      );
      expect(
        textureOf(
          TileType.paintedWall,
          facing: AreaKind.hallway,
          decor: WallDecor.portrait,
        ),
        WallTexture.hallPortrait,
      );
      expect(
        textureOf(TileType.windowWall, facing: AreaKind.hallway),
        WallTexture.hallWindow,
      );
    });

    test('elsewhere keeps its own look, whatever hangs in the corridor', () {
      expect(
        textureOf(
          TileType.paintedWall,
          facing: AreaKind.classroom,
          decor: WallDecor.portrait,
        ),
        WallTexture.paint,
      );
      expect(textureOf(TileType.paintedWall), WallTexture.paint);
    });

    test('a door carries the plate that names its room', () {
      expect(
        textureOf(TileType.door, decor: WallDecor.libraryDoor),
        WallTexture.libraryDoor,
      );
      expect(textureOf(TileType.door), WallTexture.door);
    });
  });
}
