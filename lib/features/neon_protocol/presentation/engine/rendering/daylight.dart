import 'dart:collection';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:my_portfolio/features/neon_protocol/domain/entities/level_definition.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/level_dressing.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/tile_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/level_grid.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/distance_fog.dart';

typedef LightColor = ({double red, double green, double blue});

/// The light in each place: the sun's own colour in the open, and under a
/// roof a cool shade that warms towards the windows and brightens under the
/// lamps.
class Daylight {
  Daylight.of(
    LevelGrid grid,
    LevelTheme theme, {
    List<CeilingLamp> lamps = const [],
  }) : _grid = grid,
       _width = grid.width,
       _height = grid.height,
       _lamps = lamps,
       sunlight = _sunlightOf(theme),
       _brightness = _spreadUnderRoofs(grid) {
    _ambient = _ambientOf(grid);
  }

  /// The way the afternoon sun travels over the map, towards the north-east.
  static const double sunTravelX = 0.8;
  static const double sunTravelY = -0.6;

  /// How far a shadow reaches for each unit of height.
  static const double shadowPerHeight = 2.3;

  static const LightColor fullLight = (red: 1, green: 1, blue: 1);
  static const LightColor shade = (red: 0.47, green: 0.53, blue: 0.64);
  static const LightColor skylight = (red: 0.86, green: 0.84, blue: 0.75);
  static const LightColor lamplight = (red: 0.36, green: 0.35, blue: 0.27);

  /// What the sun's light is multiplied by in the shadow of a wall.
  static const LightColor castShadow = (red: 0.6, green: 0.66, blue: 0.82);

  /// How tall whatever stands is taken to be, where a wall is 1.
  static const double _standingHeight = 0.6;

  static const double _dimmest = 0.54;
  static const double _lostPerCell = 0.27;
  static const double _lampReachAlong = 2.2;
  static const double _lampReachAcross = 1.8;
  static const double _lampBrightness = 0.3;

  final LightColor sunlight;
  final LevelGrid _grid;
  final int _width;
  final int _height;
  final List<CeilingLamp> _lamps;
  final Float32List _brightness;

  /// Red, green and blue for each cell, without the lamps.
  late final Float32List _ambient;

  static LightColor _sunlightOf(LevelTheme theme) => switch (theme) {
    LevelTheme.playground => (red: 1, green: 1, blue: 1),
    LevelTheme.corridors => (red: 0.93, green: 0.98, blue: 1),
    LevelTheme.frontYard => (red: 1, green: 0.94, blue: 0.84),
  };

  /// Walls catch the light but do not pass it on.
  static Float32List _spreadUnderRoofs(LevelGrid grid) {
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
        if (isLit || _isOpenAir(grid, x, y)) reach(x, y, 1);
      }
    }
    while (spreading.isNotEmpty) {
      final (x, y) = spreading.removeFirst();
      final lost = _isOpenAir(grid, x, y) ? 0 : _lostPerCell;
      final strength = light[y * grid.width + x] - lost;
      for (final (dx, dy) in const [(1, 0), (-1, 0), (0, 1), (0, -1)]) {
        reach(x + dx, y + dy, strength);
      }
    }
    return light;
  }

  static bool castsShadow(TileType tile) => switch (tile) {
    TileType.fence || TileType.climbingFrame => false,
    _ => tile.isWall,
  };

  static bool _isOpenAir(LevelGrid grid, int x, int y) =>
      !grid.isRoofed(x, y) && !grid.tileAt(x, y).isWall;

  Float32List _ambientOf(LevelGrid grid) {
    final ambient = Float32List(_width * _height * 3);
    for (var y = 0; y < _height; y++) {
      for (var x = 0; x < _width; x++) {
        final cell = y * _width + x;
        final daylight = _brightness[cell];
        final color = grid.isRoofed(x, y)
            ? _mixColors(shade, skylight, daylight)
            : sunlight;
        ambient
          ..[cell * 3] = color.red
          ..[cell * 3 + 1] = color.green
          ..[cell * 3 + 2] = color.blue;
      }
    }
    return ambient;
  }

  static LightColor _mixColors(LightColor from, LightColor to, double share) =>
      (
        red: _mix(from.red, to.red, share),
        green: _mix(from.green, to.green, share),
        blue: _mix(from.blue, to.blue, share),
      );

  /// The light on a wall or a person here.
  int colorAt(
    double x,
    double y, {
    required double alpha,
    double brightness = 1,
  }) => _colorAt(x, y, alpha, brightness, lampGlowAt(x, y));

  /// The light on what stands here: the colour that the walls have, cooled
  /// by any shadow that falls across it, and a little brighter than they are
  /// so that nobody has to be guessed at in the dark.
  LightColor lightOnWhatStandsAt(double x, double y) {
    final lampGlow = lampGlowAt(x, y);
    final inShadow = _shareInShadowAt(x, y);
    final red =
        (_ambientAt(x, y, 0) + lampGlow * lamplight.red) *
        _mix(1, castShadow.red, inShadow);
    final green =
        (_ambientAt(x, y, 1) + lampGlow * lamplight.green) *
        _mix(1, castShadow.green, inShadow);
    final blue =
        (_ambientAt(x, y, 2) + lampGlow * lamplight.blue) *
        _mix(1, castShadow.blue, inShadow);
    final brightest = math.max(red, math.max(green, blue));
    final lift = math.min(1, math.sqrt(brightest)) / brightest;
    return (
      red: math.min(1, red * lift),
      green: math.min(1, green * lift),
      blue: math.min(1, blue * lift),
    );
  }

  /// How much of what stands in the open here is in the shadow of a wall,
  /// from the ground up.
  double _shareInShadowAt(double x, double y) {
    if (_grid.isRoofed(x.floor(), y.floor())) return 0;
    const step = 0.05;
    for (var toSun = step; toSun < shadowPerHeight; toSun += step) {
      final tile = _grid.tileAt(
        (x - sunTravelX * toSun).floor(),
        (y - sunTravelY * toSun).floor(),
      );
      if (!castsShadow(tile)) continue;
      final shadowTop = 1 - toSun / shadowPerHeight;
      return math.min(1, shadowTop / _standingHeight);
    }
    return 0;
  }

  /// The light without the lamps, for what shows them in its own picture.
  int ambientAt(
    double x,
    double y, {
    required double alpha,
    double brightness = 1,
  }) => _colorAt(x, y, alpha, brightness, 0);

  /// What falls on a wall in the open, more of it the more the wall faces
  /// the sun.
  int sunlightOn({
    required double facingX,
    required double facingY,
    required double alpha,
  }) {
    const inShade = 0.66;
    final towardsSun = math.max(
      0,
      -(facingX * sunTravelX + facingY * sunTravelY),
    );
    final light = inShade + (1 - inShade) * math.sqrt(towardsSun);
    return packColor(
      alpha,
      light * sunlight.red,
      light * sunlight.green,
      light * sunlight.blue,
    );
  }

  int _colorAt(
    double x,
    double y,
    double alpha,
    double brightness,
    double lampGlow,
  ) => packColor(
    alpha,
    brightness * (_ambientAt(x, y, 0) + lampGlow * lamplight.red),
    brightness * (_ambientAt(x, y, 1) + lampGlow * lamplight.green),
    brightness * (_ambientAt(x, y, 2) + lampGlow * lamplight.blue),
  );

  /// From 0 to 1, blended between cell centres so that no cell edges show.
  double brightnessAt(double x, double y) {
    final daylight =
        _dimmest + (1 - _dimmest) * _blended(_brightness, x, y, 1, 0);
    return math.min(1, daylight + _lampBrightness * lampGlowAt(x, y));
  }

  /// From 0 away from every lamp to 1 right under one.
  double lampGlowAt(double x, double y) {
    var glow = 0.0;
    for (final lamp in _lamps) {
      final along =
          (lamp.runsNorth ? y - lamp.y : x - lamp.x) / _lampReachAlong;
      final across =
          (lamp.runsNorth ? x - lamp.x : y - lamp.y) / _lampReachAcross;
      final away = along * along + across * across;
      if (away < 1) glow = math.max(glow, (1 - away) * (1 - away));
    }
    return glow;
  }

  double _ambientAt(double x, double y, int channel) =>
      _blended(_ambient, x, y, 3, channel);

  double _blended(
    Float32List values,
    double x,
    double y,
    int stride,
    int channel,
  ) {
    final column = (x - 0.5).clamp(0.0, _width - 1.001);
    final row = (y - 0.5).clamp(0.0, _height - 1.001);
    final cell = (row.floor() * _width + column.floor()) * stride + channel;
    final towardsRight = column - column.floor();
    final towardsBottom = row - row.floor();
    final top = _mix(values[cell], values[cell + stride], towardsRight);
    final bottom = _mix(
      values[cell + _width * stride],
      values[cell + (_width + 1) * stride],
      towardsRight,
    );
    return _mix(top, bottom, towardsBottom);
  }

  static double _mix(double from, double to, double share) =>
      from + (to - from) * share;
}
