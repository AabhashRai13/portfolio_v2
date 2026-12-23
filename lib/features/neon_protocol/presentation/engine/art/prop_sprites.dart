import 'dart:ui';

import 'package:my_portfolio/features/neon_protocol/domain/entities/level_dressing.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/school_colors.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/sprite_brush.dart';

/// Width and height of one prop frame, which is a cell wide and tall, so a
/// prop's pixels are as large as a wall's. Each prop stands on the bottom
/// edge of its frame.
const double propFrameSize = 64;

/// The things left about the school.
enum PropSprite {
  bench(_paintBench, shadowWidth: 0.8),
  bin(_paintBin, shadowWidth: 0.3),
  backpack(_paintBackpack, shadowWidth: 0.36),
  books(_paintBooks, shadowWidth: 0),
  wetFloorSign(_paintWetFloorSign, shadowWidth: 0.34);

  const PropSprite(this._paint, {required this.shadowWidth});

  factory PropSprite.of(PropKind kind) => switch (kind) {
    PropKind.bench => bench,
    PropKind.bin => bin,
    PropKind.backpack => backpack,
    PropKind.books => books,
    PropKind.wetFloorSign => wetFloorSign,
  };

  final void Function(SpriteBrush brush) _paint;

  /// In cells; nothing for what lies flat on the floor.
  final double shadowWidth;

  Rect get frame =>
      Rect.fromLTWH(index * propFrameSize, 0, propFrameSize, propFrameSize);
}

final Size propSheetSize = Size(
  PropSprite.values.length * propFrameSize,
  propFrameSize,
);

void paintProps(SpriteSheet sheet) {
  for (final prop in PropSprite.values) {
    sheet.add(prop.frame, prop._paint);
  }
}

/// With a lunchbox that somebody will be back for.
void _paintBench(SpriteBrush brush) => brush
  ..box(12, 53, 3, 11, SchoolColors.metalDark)
  ..box(49, 53, 3, 11, SchoolColors.metalDark)
  ..box(13, 59, 38, 1, SchoolColors.metalDark)
  ..box(8, 51, 48, 3, SchoolColors.woodShade)
  ..box(8, 47, 48, 4, SchoolColors.wood)
  ..box(8, 47, 48, 1, SchoolColors.woodLight)
  ..box(24, 47, 1, 4, SchoolColors.woodShade)
  ..box(40, 47, 1, 4, SchoolColors.woodShade)
  ..box(36, 41, 11, 6, SchoolColors.playBlue)
  ..box(36, 41, 11, 2, SchoolColors.playBlueShade)
  ..box(40, 39, 3, 2, SchoolColors.plasticLight);

void _paintBin(SpriteBrush brush) {
  brush
    ..plate(const [(25, 45), (39, 45), (37, 64), (27, 64)], SchoolColors.metal)
    ..plate(const [
      (36, 45),
      (39, 45),
      (37, 64),
      (35, 64),
    ], SchoolColors.metalDark)
    ..box(24, 43, 16, 3, SchoolColors.metalDark)
    ..box(24, 43, 16, 1, SchoolColors.metalLight);
  for (final x in const [28.0, 31.0, 34.0]) {
    brush.box(x, 48, 1, 14, SchoolColors.metalDark);
  }
  brush
    ..disc(const (30, 42), 3, SchoolColors.paper)
    ..disc(const (35, 42), 2.5, SchoolColors.paperShade)
    ..disc(const (44, 62), 2, SchoolColors.paper);
}

void _paintBackpack(SpriteBrush brush) => brush
  ..ring(const (32, 44), 4, 2.5, SchoolColors.plastic)
  ..plate(const [
    (25, 46),
    (28, 43),
    (37, 43),
    (40, 46),
    (42, 64),
    (22, 64),
  ], SchoolColors.playBlue)
  ..plate(const [
    (37, 43),
    (40, 46),
    (42, 64),
    (38, 64),
  ], SchoolColors.playBlueShade)
  ..box(25, 49, 13, 1, SchoolColors.metalLight)
  ..box(26, 54, 11, 9, SchoolColors.playBlueShade)
  ..box(26, 54, 11, 1, SchoolColors.metalLight)
  ..box(29, 57, 4, 4, SchoolColors.posterAmber)
  ..strut(const (23, 62), const (18, 64), 2.5, SchoolColors.plastic);

/// Exercise books, dropped by somebody in a hurry.
void _paintBooks(SpriteBrush brush) => brush
  ..plate(const [(13, 62), (25, 60), (27, 63), (15, 64)], SchoolColors.paper)
  ..box(21, 60, 18, 2, SchoolColors.playBlue)
  ..box(21, 61.5, 18, 0.5, SchoolColors.paper)
  ..box(23, 57, 17, 3, SchoolColors.posterAmber)
  ..box(23, 59.5, 17, 0.5, SchoolColors.paper)
  ..box(27, 58, 7, 1, SchoolColors.paper)
  ..plate(const [(40, 61), (52, 59), (54, 63), (42, 64)], SchoolColors.paper)
  ..strut(const (47, 60), const (48, 63.5), 1, SchoolColors.paperShade)
  ..box(43, 62, 3, 0.5, SchoolColors.ink)
  ..box(50, 61, 2, 0.5, SchoolColors.ink);

void _paintWetFloorSign(SpriteBrush brush) => brush
  ..strut(const (37, 41), const (45, 64), 2.5, SchoolColors.playYellowShade)
  ..plate(const [
    (28, 39),
    (36, 39),
    (41, 64),
    (23, 64),
  ], SchoolColors.playYellow)
  ..box(30, 41, 4, 2, SchoolColors.playYellowShade)
  ..plate(const [(32, 46), (37, 56), (27, 56)], SchoolColors.ink)
  ..plate(const [(32, 48.5), (35, 55), (29, 55)], SchoolColors.playYellow)
  ..box(31.5, 50, 1, 3, SchoolColors.ink)
  ..box(31.5, 54, 1, 0.6, SchoolColors.ink)
  ..box(27, 59, 10, 1, SchoolColors.ink)
  ..box(29, 61, 6, 1, SchoolColors.ink);
