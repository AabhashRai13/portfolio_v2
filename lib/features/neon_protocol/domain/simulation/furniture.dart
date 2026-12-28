import 'package:my_portfolio/features/neon_protocol/domain/entities/level_definition.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/level_dressing.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/level_grid.dart';

typedef PlacedProp = ({PropKind kind, double x, double y});

/// How far a prop's middle stands from the wall behind it.
const double _offWall = 0.2;

final Map<String, PropKind> _propLetters = {
  for (final prop in PropKind.values) prop.letter: prop,
};

/// Where the props of a level stand: against the wall beside their cell, or
/// in the middle of it where there is none.
List<PlacedProp> propsOf(LevelDefinition level, LevelGrid grid) {
  final rows = level.dressing.rows;
  return [
    for (var y = 0; y < rows.length; y++)
      for (var x = 0; x < rows[y].length; x++)
        if (_propLetters[rows[y][x]] case final kind?)
          _placed(kind, x, y, grid),
  ];
}

PlacedProp _placed(PropKind kind, int x, int y, LevelGrid grid) {
  final (towardsWallX, towardsWallY) = kind.growsFromWall
      ? (0, 0)
      : _wallBeside(x, y, grid);
  return (
    kind: kind,
    x: x + 0.5 + towardsWallX * (0.5 - _offWall),
    y: y + 0.5 + towardsWallY * (0.5 - _offWall),
  );
}

(int, int) _wallBeside(int x, int y, LevelGrid grid) {
  for (final (dx, dy) in const [(0, -1), (0, 1), (-1, 0), (1, 0)]) {
    if (grid.tileAt(x + dx, y + dy).isWall) return (dx, dy);
  }
  return (0, 0);
}
