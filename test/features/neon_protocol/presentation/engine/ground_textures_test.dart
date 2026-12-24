import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/level_area.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/level_definition.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/ground_textures.dart';

void main() {
  test('each room has its own floor, and the rest have lino', () {
    GroundKind floorOf(AreaKind? area) =>
        GroundKind.of(LevelTheme.frontYard, area, isRoofed: true);
    expect(floorOf(AreaKind.library), GroundKind.libraryCarpet);
    expect(floorOf(AreaKind.staffRoom), GroundKind.staffCarpet);
    expect(floorOf(AreaKind.office), GroundKind.officeCarpet);
    expect(floorOf(AreaKind.hall), GroundKind.parquet);
    expect(floorOf(AreaKind.hallway), GroundKind.lino);
    expect(floorOf(null), GroundKind.lino);
  });

  test('in the open an area decides, and the theme where there is none', () {
    GroundKind groundOf(LevelTheme theme, AreaKind? area) =>
        GroundKind.of(theme, area, isRoofed: false);
    expect(
      groundOf(LevelTheme.frontYard, AreaKind.playground),
      GroundKind.tarmac,
    );
    expect(groundOf(LevelTheme.frontYard, AreaKind.lawn), GroundKind.grass);
    expect(groundOf(LevelTheme.frontYard, AreaKind.shed), GroundKind.earth);
    expect(groundOf(LevelTheme.frontYard, AreaKind.yard), GroundKind.paving);
    expect(groundOf(LevelTheme.frontYard, null), GroundKind.paving);
    expect(groundOf(LevelTheme.playground, null), GroundKind.tarmac);
  });
}
