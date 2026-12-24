import 'dart:collection';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:my_portfolio/features/neon_protocol/domain/entities/level_definition.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/tile_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/level_grid.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/distance_fog.dart';

/// How bright each place is: even in the open, and fading away from the
/// windows and the open air under a roof, where the lamps are off.
class Daylight {
  Daylight.of(LevelGrid grid, LevelTheme theme)
    : _width = grid.width,
      _height = grid.height,
      _tint = _tintOf(theme),
      _brightness = _spreadUnderRoofs(grid);

  static const double _dimmest = 0.54;
  static const double _lostPerCell = 0.27;

  final int _width;
  final int _height;
  final Float32List _brightness;
  final ({double red, double green, double blue}) _tint;

  static ({double red, double green, double blue}) _tintOf(LevelTheme theme) =>
      switch (theme) {
        LevelTheme.playground => (red: 1, green: 1, blue: 1),
        LevelTheme.corridors => (red: 0.93, green: 0.98, blue: 1),
        LevelTheme.frontYard => (red: 1, green: 0.94, blue: 0.84),
      };

  /// Walls catch the light but do not pass it on.
  static Float32List _spreadUnderRoofs(LevelGrid grid) {
    bool isOpenAir(int x, int y) =>
        !grid.isRoofed(x, y) && !grid.tileAt(x, y).isWall;

    final light = Float32List(grid.width * grid.height);
    final spreading = Queue<(int, int)>();
    void reach(int x, int y, double strength) {
      if (x < 0 || y < 0 || x >= grid.width || y >= grid.height) return;
      final cell = y * grid.width + x;
      if (strength <= light[cell]) return;
      light[cell] = strength;
      final tile = grid.tileAt(x, y);
      if (!tile.isWall || tile == TileType.windowWall) spreading.add((x, y));
    }

    for (var y = 0; y < grid.height; y++) {
      for (var x = 0; x < grid.width; x++) {
        final isLit = grid.tileAt(x, y) == TileType.windowWall;
        if (isLit || isOpenAir(x, y)) reach(x, y, 1);
      }
    }
    while (spreading.isNotEmpty) {
      final (x, y) = spreading.removeFirst();
      final lost = isOpenAir(x, y) ? 0 : _lostPerCell;
      final strength = light[y * grid.width + x] - lost;
      for (final (dx, dy) in const [(1, 0), (-1, 0), (0, 1), (0, -1)]) {
        reach(x + dx, y + dy, strength);
      }
    }
    for (var cell = 0; cell < light.length; cell++) {
      light[cell] = _dimmest + (1 - _dimmest) * light[cell];
    }
    return light;
  }

  int colorAt(
    double x,
    double y, {
    required double alpha,
    double brightness = 1,
  }) {
    final light = brightness * brightnessAt(x, y);
    return packColor(
      alpha,
      light * _tint.red,
      light * _tint.green,
      light * _tint.blue,
    );
  }

  /// From 0 to 1, blended between cell centres so that no cell edges show.
  double brightnessAt(double x, double y) {
    final column = (x - 0.5).clamp(0.0, _width - 1.001);
    final row = (y - 0.5).clamp(0.0, _height - 1.001);
    final cell = row.floor() * _width + column.floor();
    final towardsRight = column - column.floor();
    final towardsBottom = row - row.floor();
    final top = _mix(_brightness[cell], _brightness[cell + 1], towardsRight);
    final bottom = _mix(
      _brightness[cell + _width],
      _brightness[cell + _width + 1],
      towardsRight,
    );
    return math.min(1, _mix(top, bottom, towardsBottom));
  }

  static double _mix(double from, double to, double share) =>
      from + (to - from) * share;
}
