import 'dart:math' as math;
import 'dart:ui';

import 'package:my_portfolio/features/neon_protocol/domain/entities/level_area.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/level_definition.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/pixel_painter.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/school_colors.dart';

/// Width and height of the ground, which repeats every eight cells so that its
/// markings do not look like a grid.
const double groundSize = 512;

/// Width and height of the ceiling, which repeats every two cells.
const double ceilingSize = 128;

/// What lies underfoot. Each part of a level has its own, and a level's
/// theme decides for whatever belongs to no part.
enum GroundKind {
  paving(_paintPaving),
  tarmac(_paintTarmac),
  grass(_paintGrass),
  earth(_paintEarth),
  lino(_paintLino),
  parquet(_paintParquet),
  libraryCarpet(_paintLibraryCarpet),
  staffCarpet(_paintStaffCarpet),
  officeCarpet(_paintOfficeCarpet);

  const GroundKind(this._paint);

  factory GroundKind.of(
    LevelTheme theme,
    AreaKind? area, {
    required bool isRoofed,
  }) => isRoofed ? _underRoof(area) : _inTheOpen(theme, area);

  static GroundKind _underRoof(AreaKind? area) => switch (area) {
    AreaKind.library => libraryCarpet,
    AreaKind.staffRoom => staffCarpet,
    AreaKind.office => officeCarpet,
    AreaKind.hall => parquet,
    _ => lino,
  };

  static GroundKind _inTheOpen(LevelTheme theme, AreaKind? area) =>
      switch (area) {
        AreaKind.playground => tarmac,
        AreaKind.lawn => grass,
        AreaKind.shed => earth,
        _ => switch (theme) {
          LevelTheme.playground => tarmac,
          LevelTheme.corridors => lino,
          LevelTheme.frontYard => paving,
        },
      };

  final void Function(PixelPainter pixels) _paint;
}

Picture paintGround(GroundKind kind) => recordPixels(kind._paint);

void _paintTarmac(PixelPainter pixels) {
  pixels.box(0, 0, groundSize, groundSize, SchoolColors.tarmac);
  _paintCourt(pixels);
  _paintHopscotch(pixels, left: 288, top: 74);
  _paintSnake(pixels, left: 296, top: 400);
  _wearDown(pixels);
}

/// Faded by years of weather and feet. Its long lines run on into the next
/// repeat.
void _paintCourt(PixelPainter pixels) {
  final paint = SchoolColors.paintWhite.withValues(alpha: 0.62);
  pixels
    ..box(0, 252, groundSize, 5, paint)
    ..box(28, 0, 5, groundSize, paint)
    ..circle(140, 254, 70, 5, paint)
    ..disc(140, 254, 6, paint)
    ..box(28, 120, 80, 5, paint)
    ..box(28, 384, 80, 5, paint)
    ..box(104, 120, 5, 269, paint);
}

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
  final random = math.Random(17);
  for (var y = 0.0; y < groundSize; y += tile) {
    for (var x = 0.0; x < groundSize; x += tile) {
      final isDark = ((x + y) / tile).round().isOdd;
      final worn = random.nextDouble() * 0.08;
      final base = isDark ? SchoolColors.linoDark : SchoolColors.lino;
      final color = random.nextInt(22) == 0
          ? Color.lerp(base, SchoolColors.white, 0.16)!
          : Color.lerp(base, SchoolColors.linoSeam, worn)!;
      pixels
        ..box(x, y, tile, tile, color)
        ..box(x, y, tile, 1, SchoolColors.linoSeam)
        ..box(x, y, 1, tile, SchoolColors.linoSeam)
        ..box(
          x + 1,
          y + 1,
          tile - 1,
          1,
          SchoolColors.white.withValues(alpha: 0.1),
        )
        ..box(
          x + 1,
          y + 1,
          1,
          tile - 1,
          SchoolColors.white.withValues(alpha: 0.1),
        );
    }
  }
  pixels.speckle(seed: 9, marks: 3400, size: groundSize, strength: 0.13);
  _scuff(pixels, random);
}

/// The marks that years of school shoes leave.
void _scuff(PixelPainter pixels, math.Random random) {
  for (var mark = 0; mark < 90; mark++) {
    final x = random.nextInt(groundSize.toInt()).toDouble();
    final y = random.nextInt(groundSize.toInt()).toDouble();
    final length = 4 + random.nextInt(9);
    final slope = random.nextInt(3) - 1;
    for (var step = 0; step < length; step++) {
      pixels.box(
        x + step,
        y + (step * slope / 3).roundToDouble(),
        1,
        1,
        SchoolColors.shadow.withValues(alpha: 0.22),
      );
    }
  }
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

/// Mown in stripes, with a bald patch where the goal always is.
void _paintGrass(PixelPainter pixels) {
  final random = math.Random(41);
  double anywhere() => random.nextInt(groundSize.toInt()).toDouble();
  const stripe = 64.0;
  for (var x = 0.0; x < groundSize; x += stripe) {
    final isLight = (x / stripe).round().isEven;
    pixels.box(
      x,
      0,
      stripe,
      groundSize,
      isLight ? SchoolColors.grass : SchoolColors.grassDark,
    );
  }
  for (var blade = 0; blade < 9000; blade++) {
    pixels.box(
      anywhere(),
      anywhere(),
      1,
      2.0 + random.nextInt(2),
      (random.nextBool() ? SchoolColors.grassLight : SchoolColors.leafDark)
          .withValues(alpha: 0.55),
    );
  }
  for (var clump = 0; clump < 240; clump++) {
    pixels.box(anywhere(), anywhere(), 3, 2, SchoolColors.grassLight);
  }
  for (var daisy = 0; daisy < 70; daisy++) {
    final (x, y) = (anywhere(), anywhere());
    pixels
      ..box(x, y, 2, 2, SchoolColors.paintWhite)
      ..box(x + 0.5, y + 0.5, 1, 1, SchoolColors.playYellow);
  }
  pixels
    ..oval(300, 180, 90, 46, SchoolColors.earth.withValues(alpha: 0.5))
    ..oval(318, 190, 54, 26, SchoolColors.earthLight.withValues(alpha: 0.5));
}

/// The trodden floor of the caretaker's store.
void _paintEarth(PixelPainter pixels) {
  final random = math.Random(52);
  double anywhere() => random.nextInt(groundSize.toInt()).toDouble();
  pixels.box(0, 0, groundSize, groundSize, SchoolColors.earth);
  for (var patch = 0; patch < 160; patch++) {
    pixels.oval(
      anywhere(),
      anywhere(),
      10.0 + random.nextInt(30),
      6.0 + random.nextInt(14),
      (random.nextBool() ? SchoolColors.earthLight : SchoolColors.earthDark)
          .withValues(alpha: 0.35),
    );
  }
  for (var stone = 0; stone < 900; stone++) {
    pixels.box(
      anywhere(),
      anywhere(),
      2,
      1.0 + random.nextInt(2),
      random.nextBool() ? SchoolColors.stoneShade : SchoolColors.earthDark,
    );
  }
  for (var straw = 0; straw < 260; straw++) {
    pixels.box(anywhere(), anywhere(), 4, 1, SchoolColors.playYellowShade);
  }
}

/// Blocks laid four to a square, each square turned against its neighbours.
void _paintParquet(PixelPainter pixels) {
  final random = math.Random(63);
  const square = 32.0;
  const block = 8.0;
  pixels.box(0, 0, groundSize, groundSize, SchoolColors.parquetGap);
  for (var y = 0.0; y < groundSize; y += square) {
    for (var x = 0.0; x < groundSize; x += square) {
      final liesAcross = ((x + y) / square).round().isEven;
      for (var plank = 0; plank < 4; plank++) {
        final color = switch (random.nextInt(5)) {
          0 => SchoolColors.parquetLight,
          1 => SchoolColors.parquetDark,
          _ => SchoolColors.parquet,
        };
        final (left, top) = liesAcross
            ? (x, y + plank * block)
            : (x + plank * block, y);
        final (width, height) = liesAcross ? (square, block) : (block, square);
        pixels
          ..box(left, top, width - 1, height - 1, color)
          ..box(
            left,
            top,
            width - 1,
            1,
            SchoolColors.white.withValues(alpha: 0.14),
          );
      }
    }
  }
  pixels.speckle(seed: 64, marks: 1800, size: groundSize, strength: 0.1);
  _scuff(pixels, random);
}

void _paintLibraryCarpet(PixelPainter pixels) {
  _paintCarpet(
    pixels,
    seed: 71,
    pile: SchoolColors.carpetRed,
    pileDark: SchoolColors.carpetRedDark,
  );
  for (var y = 16.0; y < groundSize; y += 32) {
    for (var x = 16.0; x < groundSize; x += 32) {
      final isOffset = (y / 32).floor().isOdd;
      final middle = x + (isOffset ? 16 : 0);
      pixels
        ..box(middle - 1, y - 3, 2, 6, SchoolColors.carpetGold)
        ..box(middle - 3, y - 1, 6, 2, SchoolColors.carpetGold)
        ..box(middle - 1, y - 1, 2, 2, SchoolColors.carpetRedDark);
    }
  }
}

/// Brown carpet tiles that nobody has chosen since they were laid.
void _paintStaffCarpet(PixelPainter pixels) {
  _paintCarpet(
    pixels,
    seed: 82,
    pile: SchoolColors.carpetBrown,
    pileDark: SchoolColors.carpetBrownDark,
  );
  for (var y = 0.0; y < groundSize; y += 64) {
    for (var x = 0.0; x < groundSize; x += 64) {
      pixels
        ..box(
          x + 8,
          y + 8,
          20,
          20,
          SchoolColors.carpetOrange.withValues(alpha: 0.5),
        )
        ..box(
          x + 36,
          y + 36,
          20,
          20,
          SchoolColors.carpetOrange.withValues(alpha: 0.5),
        )
        ..box(x + 12, y + 12, 12, 12, SchoolColors.carpetBrownDark)
        ..box(x + 40, y + 40, 12, 12, SchoolColors.carpetBrownDark);
    }
  }
}

void _paintOfficeCarpet(PixelPainter pixels) {
  _paintCarpet(
    pixels,
    seed: 93,
    pile: SchoolColors.carpetGreen,
    pileDark: SchoolColors.carpetGreenDark,
  );
  for (var y = 0.0; y < groundSize; y += 16) {
    for (var x = (y / 16).round().isEven ? 0.0 : 8.0; x < groundSize; x += 16) {
      pixels.box(x, y, 2, 2, SchoolColors.carpetGold.withValues(alpha: 0.7));
    }
  }
}

/// Squares of pile that lie in turn one way and the other.
void _paintCarpet(
  PixelPainter pixels, {
  required int seed,
  required Color pile,
  required Color pileDark,
}) {
  final random = math.Random(seed);
  const square = 64.0;
  for (var y = 0.0; y < groundSize; y += square) {
    for (var x = 0.0; x < groundSize; x += square) {
      final liesAway = ((x + y) / square).round().isOdd;
      pixels.box(
        x,
        y,
        square,
        square,
        liesAway ? Color.lerp(pile, pileDark, 0.45)! : pile,
      );
    }
  }
  for (var tuft = 0; tuft < 14000; tuft++) {
    pixels.box(
      random.nextInt(groundSize.toInt()).toDouble(),
      random.nextInt(groundSize.toInt()).toDouble(),
      1,
      1,
      (random.nextBool() ? pileDark : SchoolColors.white).withValues(
        alpha: 0.18,
      ),
    );
  }
}

Picture paintCeiling() => recordPixels((pixels) {
  pixels
    ..box(0, 0, ceilingSize, ceilingSize, SchoolColors.ceilingTile)
    ..speckle(seed: 23, marks: 700, size: ceilingSize, longest: 2);
  _stainCeiling(pixels, 74, 20);
  for (var edge = 0.0; edge < ceilingSize; edge += 32) {
    pixels
      ..box(edge, 0, 2, ceilingSize, SchoolColors.ceilingSeam)
      ..box(0, edge, ceilingSize, 2, SchoolColors.ceilingSeam)
      ..box(
        edge + 2,
        0,
        1,
        ceilingSize,
        SchoolColors.white.withValues(alpha: 0.2),
      )
      ..box(
        0,
        edge + 2,
        ceilingSize,
        1,
        SchoolColors.white.withValues(alpha: 0.2),
      );
  }
  _paintVent(pixels, 6, 70);
});

/// Where the roof once leaked.
void _stainCeiling(PixelPainter pixels, double x, double y) => pixels
  ..oval(x, y, 16, 10, SchoolColors.cork.withValues(alpha: 0.2))
  ..oval(x + 2, y + 1, 11, 7, SchoolColors.ceilingTile.withValues(alpha: 0.7))
  ..oval(x + 7, y + 4, 9, 7, SchoolColors.cork.withValues(alpha: 0.16));

void _paintVent(PixelPainter pixels, double x, double y) {
  pixels
    ..box(x, y, 22, 20, SchoolColors.metal)
    ..box(x, y, 22, 1, SchoolColors.metalLight);
  for (var slat = 2.0; slat < 19; slat += 3) {
    pixels.box(x + 2, y + slat, 18, 2, SchoolColors.metalDark);
  }
}

/// A strip light with the glow it throws on the ceiling around it. The frame
/// is as large as the lamp, with room for the glow on every side.
const Size lampFrameSize = Size(112, 48);
const double lampGlowRoom = 16;

Picture paintLamp() => recordPixels((pixels) {
  for (var ring = 0; ring < 8; ring++) {
    final inset = ring * 2.0;
    pixels.oval(
      inset * 2,
      inset,
      lampFrameSize.width - inset * 4,
      lampFrameSize.height - inset * 2,
      SchoolColors.lampGlow.withValues(alpha: 0.07),
    );
  }
  pixels
    ..box(lampGlowRoom, 14, 80, 20, SchoolColors.metalDark)
    ..box(lampGlowRoom + 1, 15, 78, 18, SchoolColors.lampGlass)
    ..box(lampGlowRoom + 1, 23.5, 78, 1, SchoolColors.lampGlow)
    ..box(lampGlowRoom, 14, 3, 20, SchoolColors.metal)
    ..box(lampGlowRoom + 77, 14, 3, 20, SchoolColors.metal);
  for (var x = lampGlowRoom + 11; x < lampGlowRoom + 76; x += 8) {
    pixels.box(x, 15, 1, 18, SchoolColors.lampGlow);
  }
});
