import 'package:my_portfolio/features/neon_protocol/domain/entities/level_area.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/level_definition.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/level_dressing.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/level_grid.dart';

typedef PlacedProp = ({PropKind kind, double x, double y});

/// A level's dressing, read once and looked up by cell.
class SceneDressing {
  SceneDressing.of(LevelDefinition level, LevelGrid grid)
    : lamps = level.dressing.lamps,
      props = [],
      _decor = {},
      _width = grid.width,
      _areas = [
        for (var y = 0; y < grid.height; y++)
          for (var x = 0; x < grid.width; x++) level.areaAt(x, y),
      ] {
    final rows = level.dressing.rows;
    for (var y = 0; y < rows.length; y++) {
      for (var x = 0; x < rows[y].length; x++) {
        _place(rows[y][x], x, y, grid);
      }
    }
  }

  const SceneDressing.none()
    : lamps = const [],
      props = const [],
      _width = 0,
      _areas = const [],
      _decor = const {};

  /// How far a prop's middle stands from the wall behind it.
  static const double _offWall = 0.2;

  static final Map<String, WallDecor> _decorLetters = {
    for (final decor in WallDecor.values) decor.letter: decor,
  };
  static final Map<String, PropKind> _propLetters = {
    for (final prop in PropKind.values) prop.letter: prop,
  };

  final List<CeilingLamp> lamps;
  final List<PlacedProp> props;
  final int _width;
  final List<LevelArea?> _areas;
  final Map<int, WallDecor> _decor;

  WallDecor? decorAt(int x, int y) => _decor[y * _width + x];

  AreaKind? areaAt(int x, int y) => areaOf(x, y)?.kind;

  LevelArea? areaOf(int x, int y) {
    if (_width == 0 || x < 0 || x >= _width || y < 0) return null;
    final cell = y * _width + x;
    return cell < _areas.length ? _areas[cell] : null;
  }

  void _place(String letter, int x, int y, LevelGrid grid) {
    if (_decorLetters[letter] case final decor?) {
      _decor[y * _width + x] = decor;
    } else if (_propLetters[letter] case final kind?) {
      final (towardsWallX, towardsWallY) = kind.growsFromWall
          ? (0, 0)
          : _wallBeside(x, y, grid);
      props.add((
        kind: kind,
        x: x + 0.5 + towardsWallX * (0.5 - _offWall),
        y: y + 0.5 + towardsWallY * (0.5 - _offWall),
      ));
    }
  }

  static (int, int) _wallBeside(int x, int y, LevelGrid grid) {
    for (final (dx, dy) in const [(0, -1), (0, 1), (-1, 0), (1, 0)]) {
      if (grid.tileAt(x + dx, y + dy).isWall) return (dx, dy);
    }
    return (0, 0);
  }
}
