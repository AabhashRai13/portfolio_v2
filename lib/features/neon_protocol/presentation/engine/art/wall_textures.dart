import 'dart:math' as math;
import 'dart:ui';

import 'package:my_portfolio/features/neon_protocol/domain/entities/level_definition.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/tile_type.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/neon_palette.dart';

/// Width and height of one texture, which covers one cell.
const double textureSize = 64;

const int _framesPerWall = 2;

const List<TileType> _paintedWalls = [
  TileType.steelWall,
  TileType.neonWall,
  TileType.hazardWall,
  TileType.serverWall,
  TileType.shieldCharger,
  TileType.door,
];

final int wallAtlasWidth =
    _paintedWalls.length * _framesPerWall * textureSize.toInt();

/// The atlas column showing the point [along] a wall, from 0 at its left end
/// to 1 at its right. It never leaves the wall's own texture.
double wallAtlasU(
  TileType wall, {
  required int frame,
  required double along,
}) {
  final slot =
      _paintedWalls.indexOf(wall) * _framesPerWall + frame % _framesPerWall;
  return slot * textureSize +
      (along * textureSize).clamp(0.5, textureSize - 0.5);
}

bool wallGlows(TileType wall) => wall != TileType.steelWall;

/// Each wall's two frames side by side, wall after wall.
Picture paintWallAtlas() => _paintAtlas((pixels, wall, {required isBright}) {
  _paintWallBody(pixels, wall);
  _paintWallLights(pixels, wall, isBright: isBright);
});

/// The same layout with only the lights, which shine through the fog.
Picture paintWallGlowAtlas() => _paintAtlas(_paintWallLights);

Picture _paintAtlas(
  void Function(_Pixels pixels, TileType wall, {required bool isBright}) paint,
) {
  final recorder = PictureRecorder();
  final canvas = Canvas(recorder);
  for (final wall in _paintedWalls) {
    for (var frame = 0; frame < _framesPerWall; frame++) {
      canvas
        ..save()
        ..clipRect(const Rect.fromLTWH(0, 0, textureSize, textureSize));
      paint(_Pixels(canvas), wall, isBright: frame == 0);
      canvas
        ..restore()
        ..translate(textureSize, 0);
    }
  }
  return recorder.endRecording();
}

Picture paintFloor(LevelTheme theme) {
  final recorder = PictureRecorder();
  final colors = NeonPalette.floor(theme);
  final pixels = _Pixels(Canvas(recorder))..box(0, 0, 64, 64, colors.plate);
  for (final (x, y) in const [(0.0, 0.0), (32.0, 32.0)]) {
    pixels.box(x, y, 32, 32, colors.worn);
  }
  pixels.scuff(seed: 11, marks: 90);
  for (final edge in const [0.0, 32.0]) {
    pixels
      ..box(edge, 0, 2, 64, colors.seam)
      ..box(0, edge, 64, 2, colors.seam)
      ..box(edge + 2, 0, 1, 64, colors.edge.withValues(alpha: 0.5))
      ..box(0, edge + 2, 64, 1, colors.edge.withValues(alpha: 0.5));
  }
  _paintGrating(pixels, colors);
  return recorder.endRecording();
}

Picture paintCeiling(LevelTheme theme) {
  final recorder = PictureRecorder();
  final colors = NeonPalette.ceiling(theme);
  _Pixels(Canvas(recorder))
    ..box(0, 0, 64, 64, colors.plate)
    ..box(0, 0, 64, 14, colors.worn)
    ..scuff(seed: 23, marks: 60)
    ..box(0, 0, 64, 3, colors.seam)
    ..box(0, 0, 3, 64, colors.seam)
    ..box(3, 3, 61, 1, colors.edge)
    ..box(0, 14, 64, 2, colors.seam)
    ..box(18, 32, 30, 12, colors.seam)
    ..box(20, 34, 26, 8, colors.inlay)
    ..box(20, 37, 26, 2, colors.edge);
  return recorder.endRecording();
}

void _paintGrating(_Pixels pixels, SurfaceColors colors) {
  pixels.box(38, 6, 22, 22, colors.seam);
  for (var y = 8.0; y < 27; y += 5) {
    pixels.box(40, y, 18, 3, colors.edge);
  }
  pixels.box(6, 47, 22, 2, colors.inlay);
}

void _paintWallBody(_Pixels pixels, TileType wall) {
  switch (wall) {
    case TileType.serverWall:
      _paintServerRack(pixels);
    case TileType.door:
      _paintDoor(pixels);
    case TileType.neonWall:
      _paintSteel(pixels);
      _paintNeonChannel(pixels);
    case TileType.hazardWall:
      _paintSteel(pixels);
      _paintHazardStripes(pixels);
    case TileType.shieldCharger:
      _paintSteel(pixels);
      _paintChargerRecess(pixels);
    case TileType.steelWall || TileType.floor || TileType.extraction:
      _paintSteel(pixels);
  }
}

void _paintWallLights(
  _Pixels pixels,
  TileType wall, {
  required bool isBright,
}) {
  switch (wall) {
    case TileType.serverWall:
      _paintServerLights(pixels, isBright: isBright);
    case TileType.door:
      _paintDoorLight(pixels);
    case TileType.neonWall:
      _paintNeonTube(pixels, isBright: isBright);
    case TileType.hazardWall:
      _paintHazardLamp(pixels);
    case TileType.shieldCharger:
      _paintChargerShield(pixels, isBright: isBright);
    case TileType.steelWall || TileType.floor || TileType.extraction:
      break;
  }
}

void _paintSteel(_Pixels pixels) {
  pixels
    ..fade(0, 0, 64, 64, NeonPalette.steelLight, NeonPalette.steelDark)
    ..scuff(seed: 5, marks: 220)
    ..plate(1, 6, 62, 34)
    ..plate(1, 41, 30, 15)
    ..plate(32, 41, 31, 15)
    ..box(0, 0, 64, 5, NeonPalette.steelShadow)
    ..box(0, 4, 64, 1, NeonPalette.steelEdge.withValues(alpha: 0.35))
    ..box(0, 57, 64, 7, NeonPalette.steelShadow)
    ..box(0, 57, 64, 1, NeonPalette.steelEdge.withValues(alpha: 0.5));
  for (final x in const [4.0, 58.0]) {
    for (final y in const [9.0, 35.0, 52.0]) {
      pixels.rivet(x, y);
    }
  }
}

void _paintNeonChannel(_Pixels pixels) {
  pixels.box(0, 17, 64, 10, NeonPalette.recess);
  for (final x in const [0.0, 60.0]) {
    pixels.box(x, 15, 4, 14, NeonPalette.steelDark);
  }
}

void _paintNeonTube(_Pixels pixels, {required bool isBright}) {
  final light = isBright ? NeonPalette.cyan : NeonPalette.cyanDim;
  pixels
    ..glow(0, 22, 64, light, spread: 14, strength: isBright ? 0.5 : 0.35)
    ..box(4, 19, 56, 6, light)
    ..box(4, 21, 56, 2, isBright ? NeonPalette.cyanCore : NeonPalette.cyan);
}

void _paintHazardStripes(_Pixels pixels) {
  pixels
    ..box(0, 18, 64, 20, NeonPalette.recess)
    ..slantedStripes(20, 36, 16, NeonPalette.redDim)
    ..box(0, 18, 64, 1, NeonPalette.steelEdge)
    ..box(0, 37, 64, 1, NeonPalette.steelShadow)
    ..box(0, 45, 64, 5, NeonPalette.recess);
}

void _paintHazardLamp(_Pixels pixels) {
  pixels
    ..glow(0, 47, 64, NeonPalette.red, spread: 9, strength: 0.45)
    ..box(0, 46, 64, 3, NeonPalette.red)
    ..box(0, 47, 64, 1, NeonPalette.redCore);
}

const double _serverUnitHeight = 10;

void _paintServerRack(_Pixels pixels) {
  pixels
    ..fade(0, 0, 64, 64, NeonPalette.rackLight, NeonPalette.rack)
    ..box(0, 0, 4, 64, NeonPalette.steelDark)
    ..box(60, 0, 4, 64, NeonPalette.steelDark)
    ..box(3, 0, 1, 64, NeonPalette.steelLight)
    ..box(60, 0, 1, 64, NeonPalette.steelShadow);
  for (var y = 3.0; y < 60; y += _serverUnitHeight) {
    pixels
      ..box(5, y, 54, 9, NeonPalette.recess)
      ..box(6, y, 52, 7, NeonPalette.rackLight)
      ..box(6, y, 52, 1, NeonPalette.steel)
      ..box(32, y + 2, 25, 4, NeonPalette.recess);
    for (var x = 9.0; x < 28; x += 3) {
      pixels.box(x, y + 2, 2, 4, NeonPalette.recess);
    }
  }
}

void _paintServerLights(_Pixels pixels, {required bool isBright}) {
  final random = math.Random(isBright ? 31 : 47);
  for (var y = 3.0; y < 60; y += _serverUnitHeight) {
    for (var x = 33.0; x < 56; x += 4) {
      final light = _serverLight(random.nextInt(8));
      if (light != null) pixels.box(x, y + 3, 2, 2, light);
    }
  }
}

Color? _serverLight(int roll) => switch (roll) {
  < 3 => NeonPalette.cyan,
  3 => NeonPalette.amber,
  4 => NeonPalette.red,
  _ => null,
};

void _paintChargerRecess(_Pixels pixels) {
  pixels
    ..box(14, 8, 36, 44, NeonPalette.steelShadow)
    ..box(16, 10, 32, 40, NeonPalette.recess);
}

void _paintChargerShield(_Pixels pixels, {required bool isBright}) {
  final light = isBright ? NeonPalette.cyan : NeonPalette.cyanDim;
  final cross = isBright ? NeonPalette.cyanCore : light;
  pixels
    ..box(16, 10, 32, 1, light)
    ..box(16, 49, 32, 1, light)
    ..box(16, 10, 1, 40, light)
    ..box(47, 10, 1, 40, light)
    ..shield(32, 29, light.withValues(alpha: 0.35), halfWidth: 13)
    ..shield(32, 29, light, halfWidth: 10)
    ..shield(32, 29, NeonPalette.recess, halfWidth: 7)
    ..box(31, 23, 2, 12, cross)
    ..box(26, 28, 12, 2, cross);
}

void _paintDoor(_Pixels pixels) {
  pixels
    ..fade(0, 0, 64, 64, NeonPalette.doorLight, NeonPalette.doorDark)
    ..scuff(seed: 17, marks: 80)
    ..box(0, 0, 64, 4, NeonPalette.steelShadow)
    ..box(0, 60, 64, 4, NeonPalette.steelShadow)
    ..plate(3, 6, 58, 16)
    ..plate(3, 42, 58, 16)
    ..box(3, 25, 58, 14, NeonPalette.recess)
    ..box(0, 0, 3, 64, NeonPalette.steelShadow)
    ..box(61, 0, 3, 64, NeonPalette.steelShadow);
  for (final y in const [11.0, 15.0, 47.0, 51.0]) {
    pixels.box(12, y, 40, 2, NeonPalette.steelShadow.withValues(alpha: 0.7));
  }
}

void _paintDoorLight(_Pixels pixels) {
  pixels
    ..glow(8, 32, 48, NeonPalette.cyan, spread: 5, strength: 0.4)
    ..box(8, 31, 48, 2, NeonPalette.cyan);
}

/// Hard-edged painting on the texture's own pixel grid.
class _Pixels {
  _Pixels(this._canvas);

  final Canvas _canvas;

  void box(double x, double y, double width, double height, Color color) =>
      _canvas.drawRect(
        Rect.fromLTWH(x, y, width, height),
        Paint()
          ..color = color
          ..isAntiAlias = false,
      );

  void fade(
    double x,
    double y,
    double width,
    double height,
    Color top,
    Color bottom,
  ) {
    for (var row = 0.0; row < height; row++) {
      box(x, y + row, width, 1, Color.lerp(top, bottom, row / height)!);
    }
  }

  void scuff({required int seed, required int marks}) {
    final random = math.Random(seed);
    for (var mark = 0; mark < marks; mark++) {
      final shade = random.nextBool()
          ? NeonPalette.steelEdge
          : NeonPalette.recess;
      box(
        random.nextInt(64).toDouble(),
        random.nextInt(64).toDouble(),
        1.0 + random.nextInt(4),
        1,
        shade.withValues(alpha: 0.04 + random.nextDouble() * 0.12),
      );
    }
  }

  void plate(double x, double y, double width, double height) {
    final lit = NeonPalette.steelEdge.withValues(alpha: 0.55);
    const shade = NeonPalette.steelShadow;
    box(x, y, width, 1, lit);
    box(x, y, 1, height, lit);
    box(x, y + height - 1, width, 1, shade);
    box(x + width - 1, y, 1, height, shade);
  }

  void rivet(double x, double y) {
    box(x, y, 3, 3, NeonPalette.steelShadow);
    box(x, y, 2, 2, NeonPalette.steelEdge);
  }

  void glow(
    double x,
    double y,
    double width,
    Color color, {
    required int spread,
    required double strength,
  }) {
    for (var offset = -spread; offset <= spread; offset++) {
      final falloff = 1 - offset.abs() / (spread + 1);
      box(
        x,
        y + offset,
        width,
        1,
        color.withValues(alpha: strength * falloff * falloff),
      );
    }
  }

  void slantedStripes(double top, double bottom, double pitch, Color color) {
    for (var y = top; y < bottom; y++) {
      for (var x = -pitch * 2; x < textureSize; x += pitch) {
        box(x + (y - top), y, pitch / 2, 1, color);
      }
    }
  }

  void shield(
    double centreX,
    double centreY,
    Color color, {
    required double halfWidth,
  }) {
    final shoulder = centreY - halfWidth;
    for (var row = 0.0; row < halfWidth * 2.2; row++) {
      final taper = math.max(0, row / halfWidth - 1) / 1.2;
      final half = (halfWidth * math.sqrt(1 - taper * taper)).roundToDouble();
      box(centreX - half, shoulder + row, half * 2, 1, color);
    }
  }
}
