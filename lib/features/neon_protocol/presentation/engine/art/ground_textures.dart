import 'dart:math' as math;
import 'dart:ui';

import 'package:my_portfolio/features/neon_protocol/domain/entities/level_definition.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/pixel_painter.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/school_colors.dart';

/// Width and height of the ground, which repeats every eight cells so that its
/// markings do not look like a grid.
const double groundSize = 512;

/// Width and height of the ceiling, which repeats every two cells.
const double ceilingSize = 128;

Picture paintGround(LevelTheme theme) => recordPixels(
  switch (theme) {
    LevelTheme.playground => _paintTarmac,
    LevelTheme.corridors => _paintLino,
    LevelTheme.frontYard => _paintPaving,
  },
);

void _paintTarmac(PixelPainter pixels) {
  pixels.box(0, 0, groundSize, groundSize, SchoolColors.tarmac);
  _paintCourt(pixels);
  _paintHopscotch(pixels, left: 288, top: 74);
  _paintSnake(pixels, left: 296, top: 400);
  _wearDown(pixels);
}

/// Its long lines run on into the next repeat.
void _paintCourt(PixelPainter pixels) => pixels
  ..box(0, 252, groundSize, 5, SchoolColors.paintWhite)
  ..box(28, 0, 5, groundSize, SchoolColors.paintWhite)
  ..circle(140, 254, 70, 5, SchoolColors.paintWhite)
  ..disc(140, 254, 6, SchoolColors.paintWhite);

void _paintHopscotch(
  PixelPainter pixels, {
  required double left,
  required double top,
}) {
  const square = 26.0;
  void outline(double column, double row, Color color) {
    final x = left + column * square;
    final y = top + row * square;
    pixels
      ..box(x, y, square, 4, color)
      ..box(x, y + square, square, 4, color)
      ..box(x, y, 4, square + 4, color)
      ..box(x + square, y, 4, square + 4, color);
  }

  for (final (column, isPair) in const [
    (0.0, false),
    (1.0, true),
    (2.0, false),
    (3.0, true),
    (4.0, false),
    (5.0, true),
  ]) {
    if (isPair) {
      outline(column, -0.5, SchoolColors.paintYellow);
      outline(column, 0.5, SchoolColors.paintYellow);
    } else {
      outline(column, 0, SchoolColors.paintYellow);
    }
  }
  pixels.disc(
    left + 6.7 * square,
    top + square / 2 + 2,
    15,
    SchoolColors.paintYellow,
  );
}

void _paintSnake(
  PixelPainter pixels, {
  required double left,
  required double top,
}) {
  const colors = [
    SchoolColors.playBlue,
    SchoolColors.paintYellow,
    SchoolColors.playRed,
    SchoolColors.leafLight,
  ];
  for (var link = 0; link < 9; link++) {
    pixels.disc(
      left + link * 20,
      top + math.sin(link * 0.8) * 18,
      11,
      Color.lerp(colors[link % 4], SchoolColors.tarmac, 0.25)!,
    );
  }
}

void _wearDown(PixelPainter pixels) {
  final random = math.Random(21);
  double anywhere() => random.nextInt(groundSize.toInt()).toDouble();
  for (var chip = 0; chip < 2600; chip++) {
    pixels.box(
      anywhere(),
      anywhere(),
      1.0 + random.nextInt(3),
      1.0 + random.nextInt(2),
      SchoolColors.tarmac,
    );
  }
  for (var stone = 0; stone < 7000; stone++) {
    pixels.box(
      anywhere(),
      anywhere(),
      2,
      1,
      (random.nextBool() ? SchoolColors.tarmacLight : SchoolColors.tarmacDark)
          .withValues(alpha: 0.6),
    );
  }
  for (var fallen = 0; fallen < 36; fallen++) {
    pixels.box(
      anywhere(),
      anywhere(),
      3,
      2,
      random.nextBool() ? SchoolColors.playYellowShade : SchoolColors.wood,
    );
  }
}

void _paintLino(PixelPainter pixels) {
  const tile = 32.0;
  for (var y = 0.0; y < groundSize; y += tile) {
    for (var x = 0.0; x < groundSize; x += tile) {
      final isDark = ((x + y) / tile).round().isOdd;
      pixels
        ..box(
          x,
          y,
          tile,
          tile,
          isDark ? SchoolColors.linoDark : SchoolColors.lino,
        )
        ..box(x, y, tile, 1, SchoolColors.linoSeam)
        ..box(x, y, 1, tile, SchoolColors.linoSeam);
    }
  }
  pixels
    ..speckle(seed: 9, marks: 2600, size: groundSize, strength: 0.16)
    ..speckle(
      seed: 10,
      marks: 60,
      size: groundSize,
      strength: 0.2,
      longest: 26,
    );
}

void _paintPaving(PixelPainter pixels) {
  final random = math.Random(6);
  const slab = 32.0;
  pixels.box(0, 0, groundSize, groundSize, SchoolColors.pavingSeam);
  for (var row = 0; row < groundSize / slab; row++) {
    final shift = row.isOdd ? -slab / 2 : 0.0;
    final split = _slabColor(random);
    for (var x = shift; x < groundSize; x += slab) {
      final crossesEdge = x < 0 || x + slab > groundSize;
      final y = row * slab;
      pixels
        ..box(
          x,
          y,
          slab - 2,
          slab - 2,
          crossesEdge ? split : _slabColor(random),
        )
        ..box(x, y, slab - 2, 1, SchoolColors.white.withValues(alpha: 0.25));
    }
  }
  pixels.speckle(seed: 12, marks: 3200, size: groundSize, strength: 0.16);
  _paintMoss(pixels, random, slab);
}

Color _slabColor(math.Random random) => switch (random.nextInt(5)) {
  0 => SchoolColors.pavingWarm,
  1 => SchoolColors.pavingCool,
  _ => SchoolColors.paving,
};

void _paintMoss(PixelPainter pixels, math.Random random, double slab) {
  for (var tuft = 0; tuft < 90; tuft++) {
    pixels.box(
      random.nextInt(groundSize.toInt()).toDouble(),
      (1 + random.nextInt(groundSize ~/ slab)) * slab - 2,
      3.0 + random.nextInt(8),
      2,
      SchoolColors.leaf,
    );
  }
}

Picture paintCeiling() => recordPixels((pixels) {
  pixels
    ..box(0, 0, ceilingSize, ceilingSize, SchoolColors.ceilingTile)
    ..speckle(seed: 23, marks: 500, size: ceilingSize, longest: 2);
  for (var edge = 0.0; edge < ceilingSize; edge += 32) {
    pixels
      ..box(edge, 0, 2, ceilingSize, SchoolColors.ceilingSeam)
      ..box(0, edge, ceilingSize, 2, SchoolColors.ceilingSeam);
  }
  pixels
    ..box(32, 32, 66, 34, SchoolColors.metalDark)
    ..box(34, 34, 62, 30, SchoolColors.lampOff);
  for (var x = 38.0; x < 94; x += 8) {
    pixels.box(x, 34, 1, 30, SchoolColors.metal);
  }
});
