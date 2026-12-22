import 'dart:math' as math;
import 'dart:typed_data';

import 'package:my_portfolio/features/neon_protocol/domain/entities/tile_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/level_grid.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/distance_fog.dart';

/// How much cyan and red light reaches each cell from the walls around it.
class NeonLight {
  NeonLight.of(LevelGrid grid)
    : _width = grid.width,
      _height = grid.height,
      _cyan = _strengths(grid, TileType.neonWall),
      _red = _strengths(grid, TileType.hazardWall);

  static const int _reach = 3;
  static const double _ambient = 0.66;
  static const double _cyanDimsRed = 0.3;
  static const double _redDimsGreen = 0.4;
  static const double _redDimsBlue = 0.35;

  final int _width;
  final int _height;
  final Float32List _cyan;
  final Float32List _red;

  static Float32List _strengths(LevelGrid grid, TileType source) {
    final strengths = Float32List(grid.width * grid.height);
    for (var y = 0; y < grid.height; y++) {
      for (var x = 0; x < grid.width; x++) {
        strengths[y * grid.width + x] = _strengthAt(grid, x, y, source);
      }
    }
    return strengths;
  }

  static double _strengthAt(LevelGrid grid, int x, int y, TileType source) {
    var strongest = 0.0;
    for (var dy = -_reach; dy <= _reach; dy++) {
      for (var dx = -_reach; dx <= _reach; dx++) {
        if (grid.tileAt(x + dx, y + dy) != source) continue;
        final distance = math.sqrt(dx * dx + dy * dy);
        strongest = math.max(strongest, 1 - distance / _reach);
      }
    }
    return strongest;
  }

  /// Blends between cell centres so that light has no visible cell edges.
  int colorAt(
    double x,
    double y, {
    required double alpha,
    double brightness = 1,
  }) {
    final column = (x - 0.5).clamp(0.0, _width - 1.001);
    final row = (y - 0.5).clamp(0.0, _height - 1.001);
    final cell = row.floor() * _width + column.floor();
    final towardsRight = column - column.floor();
    final towardsBottom = row - row.floor();
    final cyan = _blend(_cyan, cell, towardsRight, towardsBottom);
    final red = _blend(_red, cell, towardsRight, towardsBottom);
    return packColor(
      alpha,
      brightness * (_ambient + (1 - _ambient) * red - _cyanDimsRed * cyan),
      brightness * (_ambient + (1 - _ambient) * cyan - _redDimsGreen * red),
      brightness * (_ambient + (1 - _ambient) * cyan - _redDimsBlue * red),
    );
  }

  double _blend(
    Float32List strengths,
    int cell,
    double towardsRight,
    double towardsBottom,
  ) {
    final top =
        strengths[cell] * (1 - towardsRight) +
        strengths[cell + 1] * towardsRight;
    final bottom =
        strengths[cell + _width] * (1 - towardsRight) +
        strengths[cell + _width + 1] * towardsRight;
    return top * (1 - towardsBottom) + bottom * towardsBottom;
  }
}
