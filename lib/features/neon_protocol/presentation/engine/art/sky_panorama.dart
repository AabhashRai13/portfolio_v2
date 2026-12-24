import 'dart:math' as math;
import 'dart:ui';

import 'package:my_portfolio/features/neon_protocol/domain/entities/level_definition.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/game_palette.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/pixel_painter.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/school_colors.dart';

/// The sky all the way round, with the horizon along its lower edge.
const Size skySize = Size(2048, 512);

final double skyTexelsPerRadian = skySize.width / (2 * math.pi);

Picture paintSky(LevelTheme theme) {
  final colors = SchoolColors.sky(theme);
  final haze = GamePalette.haze(theme);
  final landscape = recordPixels((pixels) {
    _paintClouds(pixels, colors);
    _paintFarTrees(pixels, colors.farTrees);
    _paintHouses(pixels, colors);
    _paintNearTrees(pixels, colors);
  });
  final recorder = PictureRecorder();
  final canvas = Canvas(recorder);
  PixelPainter(canvas).fade(
    0,
    0,
    skySize.width,
    skySize.height,
    colors.zenith,
    haze,
    step: 16,
  );
  _drawWrapped(canvas, landscape);
  PixelPainter(canvas).fade(
    0,
    skySize.height - 32,
    skySize.width,
    32,
    haze.withValues(alpha: 0),
    haze.withValues(alpha: 0.85),
    step: 4,
  );
  landscape.dispose();
  return recorder.endRecording();
}

/// What leaves one side comes back in on the other, so there is no seam.
void _drawWrapped(Canvas canvas, Picture landscape) {
  for (final shift in [0.0, -skySize.width, skySize.width]) {
    canvas
      ..save()
      ..translate(shift, 0)
      ..drawPicture(landscape)
      ..restore();
  }
}

/// Alternately low, where they are mostly seen, and high overhead.
const List<double> _cloudHeights = [84, 250, 118, 360, 100, 190, 140, 440];

void _paintClouds(PixelPainter pixels, SkyColors colors) {
  final random = math.Random(4);
  const clouds = 34;
  for (var cloud = 0; cloud < clouds; cloud++) {
    final x = (cloud + random.nextDouble() * 0.7) * skySize.width / clouds;
    final height = _cloudHeights[cloud % _cloudHeights.length];
    final size = 0.5 + height / 420 + random.nextDouble() * 0.4;
    _paintCloud(pixels, colors, random, x, skySize.height - height, size);
  }
}

void _paintCloud(
  PixelPainter pixels,
  SkyColors colors,
  math.Random random,
  double x,
  double base,
  double size,
) {
  final puffs = [
    for (var puff = -3; puff <= 3; puff++)
      (
        x: puff * 20 * size,
        radius: (24 - puff.abs() * 4 + random.nextInt(8)) * size,
      ),
  ];
  for (final (drop, color) in [
    (0.0, colors.cloudShade),
    (4.0, colors.cloud),
    (9.0, colors.cloudLight),
  ]) {
    for (final (x: offset, :radius) in puffs) {
      _paintPuff(
        pixels,
        x + offset,
        base,
        radius - drop * size * 0.8,
        base - drop * size,
        color,
      );
    }
  }
}

/// A half disc of coarse pixels, flat along [bottom].
void _paintPuff(
  PixelPainter pixels,
  double x,
  double base,
  double radius,
  double bottom,
  Color color,
) {
  const pixel = 4.0;
  double snapped(double value) => (value / pixel).round() * pixel;
  for (var rise = 0.0; rise < radius; rise += pixel) {
    final y = snapped(base - rise) - pixel;
    if (y >= bottom) continue;
    final half = math.sqrt(radius * radius - rise * rise);
    final left = snapped(x - half);
    pixels.box(left, y, snapped(x + half) - left, pixel, color);
  }
}

void _paintFarTrees(PixelPainter pixels, Color color) {
  for (var x = 0.0; x < skySize.width; x += 4) {
    final around = x / skySize.width * 2 * math.pi;
    final height =
        32 +
        8 * math.sin(around * 5) +
        6 * math.sin(around * 13 + 1) +
        4 * math.sin(around * 41);
    final rounded = (height / 2).round() * 2.0;
    pixels.box(x, skySize.height - rounded, 4, rounded, color);
  }
}

void _paintHouses(PixelPainter pixels, SkyColors colors) {
  final random = math.Random(17);
  for (final start in const [180.0, 760.0, 1240.0, 1720.0]) {
    var x = start;
    for (var house = 0; house < 4; house++) {
      final width = 34.0 + random.nextInt(3) * 6;
      _paintHouse(pixels, colors, x, width, 24.0 + random.nextInt(8));
      x += width;
    }
  }
}

void _paintHouse(
  PixelPainter pixels,
  SkyColors colors,
  double x,
  double width,
  double height,
) {
  final eaves = skySize.height - height;
  pixels
    ..box(x, eaves, width, height, colors.house)
    ..box(x + width - 10, eaves - 18, 5, 12, colors.roof);
  for (var row = 0.0; row < 14; row += 2) {
    pixels.box(x + row, eaves - row - 2, width - row * 2, 2, colors.roof);
  }
  for (var window = x + 6; window < x + width - 6; window += 11) {
    pixels.box(window, eaves + 5, 5, 6, colors.roof);
  }
}

void _paintNearTrees(PixelPainter pixels, SkyColors colors) {
  final random = math.Random(29);
  var x = 0.0;
  while (x < skySize.width - 20) {
    final radius = 12.0 + random.nextInt(14);
    final rise = 6.0 + random.nextInt(18);
    final y = skySize.height - rise;
    pixels
      ..disc(x, y, radius, colors.nearTrees)
      ..disc(x + radius * 0.8, y + 5, radius * 0.7, colors.nearTrees)
      ..disc(x - 3, y - 4, radius * 0.6, colors.nearTreesLight)
      ..box(x - radius, y, radius * 2.4, rise, colors.nearTrees);
    final isGap = random.nextInt(4) == 0;
    x += radius + (isGap ? 60 + random.nextInt(60) : 6);
  }
}
