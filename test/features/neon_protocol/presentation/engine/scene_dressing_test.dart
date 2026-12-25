import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/level_area.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/level_definition.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/level_dressing.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/tile_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/level_grid.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/tiny_font.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/wall_textures.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/scene_dressing.dart';

import '../../helpers/rendered_pixels.dart';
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

  test('a tree stands in the middle of the wall that it grows from', () {
    const fenced = LevelDefinition(
      name: 'Fenced',
      briefing: '',
      debriefing: '',
      exit: 'gate',
      errands: [findKeys],
      theme: LevelTheme.frontYard,
      rows: ['FFF', 'FPF', 'FFF'],
      dressing: LevelDressing(rows: ['.T.', '...', '...']),
    );
    final tree = SceneDressing.of(
      fenced,
      LevelGrid.parse(fenced.rows),
    ).props.single;
    expect(tree.kind, PropKind.tree);
    expect((tree.x, tree.y), (1.5, 0.5));
  });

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

    test('with a fire point shows whether it has been used', () {
      expect(
        {
          for (final tile in const [
            TileType.fireAlarm,
            TileType.soundedFireAlarm,
            TileType.fireExtinguisher,
            TileType.emptyBracket,
          ])
            textureOf(tile, facing: AreaKind.hallway),
        },
        {
          WallTexture.fireAlarm,
          WallTexture.soundedFireAlarm,
          WallTexture.fireExtinguisher,
          WallTexture.emptyBracket,
        },
      );
    });

    test('that stands in a corridor to be waited behind has its own look', () {
      expect(
        textureOf(TileType.vendingMachine, facing: AreaKind.hallway),
        WallTexture.vendingMachine,
      );
      expect(
        textureOf(TileType.waterFountain, facing: AreaKind.hallway),
        WallTexture.waterFountain,
      );
    });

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

    test('shows a decoration only in a room where such a thing hangs', () {
      expect(
        textureOf(
          TileType.paintedWall,
          facing: AreaKind.classroom,
          decor: WallDecor.portrait,
        ),
        WallTexture.classWall,
      );
      expect(
        textureOf(
          TileType.paintedWall,
          facing: AreaKind.office,
          decor: WallDecor.portrait,
        ),
        WallTexture.officePortrait,
      );
    });

    test('with the rota shows it on both of its sides', () {
      expect(
        textureOf(
          TileType.paintedWall,
          facing: AreaKind.hallway,
          decor: WallDecor.rota,
        ),
        WallTexture.hallRota,
      );
      expect(
        textureOf(
          TileType.paintedWall,
          facing: AreaKind.staffRoom,
          decor: WallDecor.rota,
        ),
        WallTexture.staffRota,
      );
    });

    testWidgets('the rota names two teachers, each with a place beside him', (
      tester,
    ) async {
      final atlas = await pixelsOf(tester, paintWallAtlas(), wallAtlasSize);
      int colorAt(WallTexture texture, int x, int y) => atlas.at(
        texture.atlasU(0).floor() + x,
        texture.atlasTop.toInt() + y,
      );
      for (final face in [WallTexture.hallRota, WallTexture.staffRota]) {
        for (final (teacher, row) in const [('STROUD', 12), ('GRIMSBY', 22)]) {
          final paper = colorAt(face, 9, row);
          bool isInked(int x, int y) => colorAt(face, x, y) != paper;
          for (final (index, letter) in teacher.split('').indexed) {
            final left = 10 + index * TinyFont.advance;
            expect(
              {
                for (var y = 0; y < TinyFont.glyphHeight; y++)
                  for (var x = 0; x < TinyFont.glyphWidth; x++)
                    if (isInked(left + x, row + y)) (x, y),
              },
              TinyFont.pixelsOf(letter).toSet(),
              reason: '$letter of $teacher on $face',
            );
          }
          expect(
            [for (var x = 41; x < 55; x++) isInked(x, row + 2)],
            contains(isTrue),
            reason: 'the place of $teacher on $face',
          );
        }
      }
    });

    test('outside every area keeps the plain look', () {
      expect(textureOf(TileType.paintedWall), WallTexture.paint);
      expect(
        textureOf(TileType.bookcase, facing: AreaKind.playground),
        WallTexture.bookcase,
      );
    });

    test('of shelves holds what its room keeps on them', () {
      expect(
        textureOf(TileType.bookcase, facing: AreaKind.library),
        isIn([
          WallTexture.fictionShelves,
          WallTexture.historyShelves,
          WallTexture.scienceShelves,
        ]),
      );
      expect(
        textureOf(TileType.bookcase, facing: AreaKind.office),
        WallTexture.officeBookcase,
      );
      expect(
        textureOf(
          TileType.shed,
          facing: AreaKind.shed,
          decor: WallDecor.shedKeys,
        ),
        WallTexture.shedKeys,
      );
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
