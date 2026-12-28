import 'dart:ui';

import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/pixel_painter.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/school_colors.dart';

/// What stands half as tall as the walls. The upper half of each picture is
/// its top seen from above and the lower half its front, see-through between
/// the legs of a table.

const double _front = 32;

/// Two pupils' desks pushed together, with a chair tucked under each.
void paintClassDesks(PixelPainter pixels) {
  _paintTable(
    pixels,
    top: SchoolColors.wood,
    light: SchoolColors.woodLight,
    shade: SchoolColors.woodShade,
    legs: SchoolColors.metalDark,
  );
  pixels
    ..box(31, 0, 1, 38, SchoolColors.woodGap)
    ..box(6, 8, 12, 15, SchoolColors.shadow.withValues(alpha: 0.2))
    ..box(5, 7, 12, 15, SchoolColors.paper)
    ..box(7, 10, 8, 1, SchoolColors.ink.withValues(alpha: 0.5))
    ..box(7, 13, 7, 1, SchoolColors.ink.withValues(alpha: 0.5))
    ..box(7, 16, 8, 1, SchoolColors.ink.withValues(alpha: 0.5))
    ..box(20, 9, 1, 11, SchoolColors.playYellow)
    ..box(40, 6, 14, 10, SchoolColors.playBlue)
    ..box(40, 6, 14, 1, SchoolColors.white.withValues(alpha: 0.4))
    ..box(44, 20, 10, 6, SchoolColors.playRed);
  for (final x in const [10.0, 42.0]) {
    pixels
      ..box(x, 45, 12, 3, SchoolColors.playBlueShade)
      ..box(x + 1, 48, 1, 16, SchoolColors.metal)
      ..box(x + 10, 48, 1, 16, SchoolColors.metal);
  }
}

/// A long table with something left open on it.
void paintReadingTable(PixelPainter pixels) {
  _paintTable(
    pixels,
    top: SchoolColors.oak,
    light: SchoolColors.oakLight,
    shade: SchoolColors.oakShade,
    legs: SchoolColors.oakShade,
  );
  pixels
    ..box(19, 10, 24, 13, SchoolColors.shadow.withValues(alpha: 0.25))
    ..box(18, 9, 24, 13, SchoolColors.carpetRedDark)
    ..box(19, 9, 11, 12, SchoolColors.paper)
    ..box(31, 9, 10, 12, SchoolColors.paper);
  for (final y in const [11.0, 13.0, 15.0, 17.0]) {
    pixels
      ..box(21, y, 7, 1, SchoolColors.ink.withValues(alpha: 0.4))
      ..box(33, y, 6, 1, SchoolColors.ink.withValues(alpha: 0.4));
  }
  pixels
    ..box(50, 14, 8, 11, SchoolColors.playBlueShade)
    ..box(51, 11, 8, 11, SchoolColors.leaf);
}

/// Weathered planks, with the bench on this side of it.
void paintPicnicTable(PixelPainter pixels) {
  _paintTable(
    pixels,
    top: SchoolColors.timber,
    light: SchoolColors.timberLight,
    shade: SchoolColors.timberShade,
    legs: SchoolColors.timberShade,
  );
  for (final y in const [7.0, 15.0, 23.0]) {
    pixels.box(0, y, 64, 1, SchoolColors.woodGap);
  }
  pixels
    ..box(0, 48, 64, 4, SchoolColors.timberLight)
    ..box(0, 51, 64, 1, SchoolColors.woodGap);
}

void _paintTable(
  PixelPainter pixels, {
  required Color top,
  required Color light,
  required Color shade,
  required Color legs,
}) {
  pixels
    ..box(0, 0, 64, _front, top)
    ..box(0, 0, 64, 1, light)
    ..box(0, 12, 64, 1, shade.withValues(alpha: 0.35))
    ..box(0, 24, 64, 1, shade.withValues(alpha: 0.35))
    ..box(0, _front, 64, 6, shade)
    ..box(0, _front, 64, 2, light);
  for (final x in const [1.0, 60.0]) {
    pixels
      ..box(x, _front + 6, 3, 26, legs)
      ..box(x, _front + 6, 1, 26, light.withValues(alpha: 0.4));
  }
}

/// Books on this side of it and more laid along the top.
void paintLowBookcase(PixelPainter pixels) {
  _paintCarcass(
    pixels,
    top: SchoolColors.wood,
    light: SchoolColors.woodLight,
    front: SchoolColors.woodShade,
  );
  pixels.box(3, 37, 58, 23, SchoolColors.woodGap);
  const spines = [
    SchoolColors.playRed,
    SchoolColors.leaf,
    SchoolColors.posterAmber,
    SchoolColors.playBlue,
    SchoolColors.paper,
    SchoolColors.hallTeal,
    SchoolColors.brickDark,
  ];
  for (var book = 0; book < 15; book++) {
    final height = 16.0 + book * 5 % 6;
    final spine = spines[book * 3 % spines.length];
    pixels
      ..box(4.0 + book * 3.7, 60 - height, 3, height, spine)
      ..box(4.0 + book * 3.7, 63 - height, 3, 1, SchoolColors.brass);
  }
  pixels
    ..box(8, 9, 15, 11, SchoolColors.posterNavy)
    ..box(10, 7, 15, 11, SchoolColors.playRed)
    ..box(40, 12, 14, 9, SchoolColors.leaf);
}

/// Sliding doors, scuffed along the bottom by every pair of shoes in school.
void paintLowCupboard(PixelPainter pixels) {
  _paintCarcass(
    pixels,
    top: SchoolColors.enamel,
    light: SchoolColors.enamelLight,
    front: SchoolColors.hallTeal,
  );
  for (final x in const [2.0, 33.0]) {
    pixels
      ..box(x, 37, 29, 22, SchoolColors.hallTealLight)
      ..bevel(
        x,
        37,
        29,
        22,
        light: SchoolColors.hallRailLight,
        shade: SchoolColors.hallTealShade,
      );
  }
  pixels
    ..box(27, 45, 2, 6, SchoolColors.metalDark)
    ..box(35, 45, 2, 6, SchoolColors.metalDark)
    ..box(9, 8, 16, 13, SchoolColors.cardboardShade)
    ..box(9, 8, 16, 10, SchoolColors.cardboard)
    ..box(16, 8, 2, 10, SchoolColors.paperShade)
    ..box(40, 14, 11, 8, SchoolColors.playYellowShade);
}

/// The padded top and the slotted sides of the box from the gym.
void paintVaultingBox(PixelPainter pixels) {
  pixels
    ..box(0, 0, 64, _front, SchoolColors.carpetBrown)
    ..box(0, 0, 64, 2, SchoolColors.carpetOrange)
    ..box(0, 15, 64, 1, SchoolColors.carpetBrownDark)
    ..box(0, _front, 64, 7, SchoolColors.carpetBrownDark)
    ..box(0, _front, 64, 2, SchoolColors.carpetOrange)
    ..box(0, 39, 64, 25, SchoolColors.wood);
  for (final y in const [39.0, 51.0]) {
    pixels
      ..box(0, y, 64, 1, SchoolColors.woodLight)
      ..box(0, y + 11, 64, 1, SchoolColors.woodGap)
      ..box(25, y + 4, 14, 4, SchoolColors.woodGap);
  }
}

/// Railway sleepers around a bed of shrubs.
void paintPlanter(PixelPainter pixels) {
  pixels
    ..box(0, 0, 64, _front, SchoolColors.leafDark)
    ..box(0, _front, 64, 32, SchoolColors.timberShade);
  for (var shrub = 0; shrub < 22; shrub++) {
    final x = shrub * 23 % 61.0;
    final y = shrub * 11 % 29.0;
    pixels
      ..disc(x + 1, y + 2, 5, SchoolColors.leaf)
      ..disc(x, y, 2, SchoolColors.leafLight);
  }
  for (final y in const [38.0, 47.0, 56.0]) {
    pixels
      ..box(0, y, 64, 8, SchoolColors.timber)
      ..box(0, y, 64, 1, SchoolColors.timberLight)
      ..box(0, y + 7, 64, 1, SchoolColors.woodGap);
  }
  for (var leaf = 0; leaf < 11; leaf++) {
    pixels.disc(
      leaf * 6.0 + 2,
      _front + 1 + leaf * 5 % 4,
      4,
      leaf.isEven ? SchoolColors.leaf : SchoolColors.leafDark,
    );
  }
}

void _paintCarcass(
  PixelPainter pixels, {
  required Color top,
  required Color light,
  required Color front,
}) => pixels
  ..box(0, 0, 64, _front, top)
  ..box(0, 0, 64, 1, light)
  ..box(0, _front, 64, 32, front)
  ..box(0, _front, 64, 3, top)
  ..box(0, _front, 64, 1, light)
  ..box(0, 61, 64, 3, SchoolColors.shadow);

/// Painted over the foot of a wall: a hole to crawl through, with its cover
/// unscrewed and stood beside it.
void paintHatch(PixelPainter pixels) {
  pixels
    ..box(9, 32, 40, 32, SchoolColors.metalDark)
    ..box(9, 32, 40, 1, SchoolColors.metalLight)
    ..box(12, 35, 34, 29, SchoolColors.shadow)
    ..box(12, 58, 34, 6, SchoolColors.metalDark.withValues(alpha: 0.35))
    ..box(51, 37, 11, 27, SchoolColors.metal)
    ..box(51, 37, 1, 27, SchoolColors.metalLight);
  for (var slot = 0; slot < 6; slot++) {
    pixels.box(53, 40.0 + slot * 4, 7, 2, SchoolColors.metalDark);
  }
}
