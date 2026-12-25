import 'package:my_portfolio/features/neon_protocol/domain/entities/level_area.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/level_definition.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/level_dressing.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/furniture.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/level_grid.dart';

export 'package:my_portfolio/features/neon_protocol/domain/simulation/furniture.dart'
    show PlacedProp;

/// A level's dressing, read once and looked up by cell.
class SceneDressing {
  SceneDressing.of(LevelDefinition level, LevelGrid grid)
    : lamps = level.dressing.lamps,
      props = propsOf(level, grid),
      _decor = {},
      _width = grid.width,
      _areas = [
        for (var y = 0; y < grid.height; y++)
          for (var x = 0; x < grid.width; x++) level.areaAt(x, y),
      ] {
    final rows = level.dressing.rows;
    for (var y = 0; y < rows.length; y++) {
      for (var x = 0; x < rows[y].length; x++) {
        _place(rows[y][x], x, y);
      }
    }
  }

  const SceneDressing.none()
    : lamps = const [],
      props = const [],
      _width = 0,
      _areas = const [],
      _decor = const {};

  static final Map<String, WallDecor> _decorLetters = {
    for (final decor in WallDecor.values) decor.letter: decor,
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

  void _place(String letter, int x, int y) {
    if (_decorLetters[letter] case final decor?) {
      _decor[y * _width + x] = decor;
    }
  }
}
