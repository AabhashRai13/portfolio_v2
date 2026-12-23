import 'dart:ui';

import 'package:my_portfolio/features/neon_protocol/domain/entities/level_dressing.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/school_colors.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/sprite_brush.dart';

/// One prop frame, a cell and a half wide and two tall, so that a prop's
/// pixels are as large as a wall's. Each prop stands in the middle of the
/// bottom edge of its frame.
const Size propFrameSize = Size(96, 128);

/// How many texture pixels make one cell.
const double propPixelsPerCell = 64;

/// The things left about the school, and the trees around it.
enum PropSprite {
  bench(_paintBench, shadowWidth: 0.8),
  bin(_paintBin, shadowWidth: 0.3),
  backpack(_paintBackpack, shadowWidth: 0.36),
  books(_paintBooks),
  wetFloorSign(_paintWetFloorSign, shadowWidth: 0.34),
  mopBucket(_paintMopBucket, shadowWidth: 0.34),
  swivelChair(_paintSwivelChair, shadowWidth: 0.4),
  readingTable(_paintReadingTable, shadowWidth: 0.8),
  pupilDesk(_paintPupilDesk, shadowWidth: 0.5),
  plant(_paintPlant, shadowWidth: 0.3),
  tree(_paintTree, depthSlack: 0.85);

  const PropSprite(
    this._paint, {
    this.shadowWidth = 0,
    this.depthSlack = 0.45,
  });

  factory PropSprite.of(PropKind kind) => switch (kind) {
    PropKind.bench => bench,
    PropKind.bin => bin,
    PropKind.backpack => backpack,
    PropKind.books => books,
    PropKind.wetFloorSign => wetFloorSign,
    PropKind.mopBucket => mopBucket,
    PropKind.swivelChair => swivelChair,
    PropKind.readingTable => readingTable,
    PropKind.pupilDesk => pupilDesk,
    PropKind.plant => plant,
    PropKind.tree => tree,
  };

  final void Function(SpriteBrush brush) _paint;

  /// In cells; nothing for what lies flat or stands in a wall.
  final double shadowWidth;

  /// How far behind it a wall may begin without hiding it: enough for a prop
  /// against a wall to keep the side that turns into it, and more for a tree,
  /// which stands inside the hedge or fence that it grows from.
  final double depthSlack;

  Rect get frame => Offset(index * propFrameSize.width, 0) & propFrameSize;
}

final Size propSheetSize = Size(
  PropSprite.values.length * propFrameSize.width,
  propFrameSize.height,
);

/// The small props are drawn on a square of one cell, which sits at the foot
/// of the frame.
void paintProps(SpriteSheet sheet) {
  for (final prop in PropSprite.values) {
    sheet.add(
      prop.frame,
      prop == PropSprite.tree
          ? prop._paint
          : (brush) => brush.moved(16, 64, () => prop._paint(brush)),
    );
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

/// The caretaker's, left where he stopped mopping.
void _paintMopBucket(SpriteBrush brush) => brush
  ..strut(const (38, 18), const (31, 52), 2, SchoolColors.woodLight)
  ..plate(const [
    (22, 48),
    (42, 48),
    (40, 64),
    (24, 64),
  ], SchoolColors.playYellow)
  ..plate(const [
    (37, 48),
    (42, 48),
    (40, 64),
    (36, 64),
  ], SchoolColors.playYellowShade)
  ..box(21, 46, 22, 3, SchoolColors.playYellowShade)
  ..box(24, 49, 16, 2, SchoolColors.screenLight)
  ..box(27, 50, 9, 6, SchoolColors.paper)
  ..box(27, 54, 9, 2, SchoolColors.paperShade)
  ..box(26, 62, 3, 2, SchoolColors.plastic)
  ..box(36, 62, 3, 2, SchoolColors.plastic);

void _paintSwivelChair(SpriteBrush brush) => brush
  ..box(22, 61, 20, 2, SchoolColors.plastic)
  ..box(21, 62, 3, 2, SchoolColors.metalDark)
  ..box(40, 62, 3, 2, SchoolColors.metalDark)
  ..box(31, 62, 3, 2, SchoolColors.metalDark)
  ..box(31, 50, 2, 12, SchoolColors.metal)
  ..box(22, 46, 20, 5, SchoolColors.playBlueShade)
  ..box(22, 46, 20, 1, SchoolColors.playBlue)
  ..box(31, 42, 2, 4, SchoolColors.plastic)
  ..plate(const [
    (24, 24),
    (40, 24),
    (41, 43),
    (23, 43),
  ], SchoolColors.playBlueShade)
  ..plate(const [(26, 26), (38, 26), (39, 41), (25, 41)], SchoolColors.playBlue)
  ..box(19, 40, 4, 2, SchoolColors.plastic)
  ..box(41, 40, 4, 2, SchoolColors.plastic);

/// With a lamp left on and a book left open.
void _paintReadingTable(SpriteBrush brush) => brush
  ..box(10, 47, 3, 17, SchoolColors.woodShade)
  ..box(51, 47, 3, 17, SchoolColors.woodShade)
  ..box(12, 56, 40, 2, SchoolColors.woodShade)
  ..box(7, 46, 50, 2, SchoolColors.woodShade)
  ..box(7, 43, 50, 3, SchoolColors.wood)
  ..box(7, 43, 50, 1, SchoolColors.woodLight)
  ..box(14, 41, 8, 2, SchoolColors.brassShade)
  ..box(17, 32, 2, 9, SchoolColors.brass)
  ..plate(const [(11, 27), (25, 27), (27, 33), (9, 33)], SchoolColors.leaf)
  ..box(11, 33, 14, 1, SchoolColors.brassLight)
  ..halo(const (18, 38), 12, SchoolColors.lampGlow, strength: 0.5)
  ..plate(const [(28, 41), (37, 40), (37, 43), (28, 43)], SchoolColors.paper)
  ..plate(const [
    (46, 41),
    (37, 40),
    (37, 43),
    (46, 43),
  ], SchoolColors.paperShade)
  ..box(47, 39, 8, 2, SchoolColors.playRed)
  ..box(48, 37, 7, 2, SchoolColors.posterNavy)
  ..box(47, 41, 9, 2, SchoolColors.posterAmber);

void _paintPupilDesk(SpriteBrush brush) => brush
  ..box(19, 49, 2, 15, SchoolColors.metalDark)
  ..box(43, 49, 2, 15, SchoolColors.metalDark)
  ..box(19, 55, 26, 2, SchoolColors.metalDark)
  ..box(18, 50, 28, 4, SchoolColors.woodShade)
  ..box(16, 46, 32, 4, SchoolColors.woodLight)
  ..box(16, 46, 32, 1, SchoolColors.hallCreamLight)
  ..box(16, 49, 32, 1, SchoolColors.wood)
  ..box(22, 44, 10, 2, SchoolColors.playBlue)
  ..box(23, 44, 3, 1, SchoolColors.paper)
  ..box(36, 45, 7, 1, SchoolColors.playYellow)
  ..box(42, 45, 1, 1, SchoolColors.ink);

void _paintPlant(SpriteBrush brush) => brush
  ..plate(const [
    (25, 50),
    (39, 50),
    (37, 64),
    (27, 64),
  ], SchoolColors.terracotta)
  ..box(24, 49, 16, 3, SchoolColors.terracottaShade)
  ..strut(const (32, 50), const (32, 30), 2, SchoolColors.leafDark)
  ..plate(const [(32, 44), (20, 36), (22, 31), (33, 39)], SchoolColors.leaf)
  ..plate(const [(32, 40), (45, 31), (44, 26), (32, 35)], SchoolColors.leaf)
  ..plate(const [
    (31, 33),
    (22, 22),
    (26, 19),
    (33, 28),
  ], SchoolColors.leafLight)
  ..plate(const [(33, 30), (40, 17), (36, 15), (31, 26)], SchoolColors.leaf)
  ..plate(const [
    (32, 47),
    (42, 44),
    (43, 40),
    (33, 43),
  ], SchoolColors.leafDark);

/// Twice as tall as the walls, so that it stands against the sky.
void _paintTree(SpriteBrush brush) => brush
  ..strut(const (48, 92), const (34, 70), 5, SchoolColors.woodShade)
  ..strut(const (48, 88), const (63, 68), 5, SchoolColors.woodShade)
  ..box(43, 76, 10, 52, SchoolColors.woodShade)
  ..box(43, 76, 4, 52, SchoolColors.timber)
  ..box(49, 90, 1, 30, SchoolColors.woodGap)
  ..disc(const (48, 46), 32, SchoolColors.leafDark)
  ..disc(const (26, 56), 19, SchoolColors.leafDark)
  ..disc(const (70, 56), 19, SchoolColors.leafDark)
  ..disc(const (48, 22), 20, SchoolColors.leafDark)
  ..disc(const (42, 40), 25, SchoolColors.leaf)
  ..disc(const (63, 50), 15, SchoolColors.leaf)
  ..disc(const (27, 52), 13, SchoolColors.leaf)
  ..disc(const (46, 20), 15, SchoolColors.leaf)
  ..disc(const (35, 31), 12, SchoolColors.leafLight)
  ..disc(const (51, 16), 8, SchoolColors.leafLight)
  ..disc(const (23, 47), 7, SchoolColors.leafLight)
  ..disc(const (60, 42), 6, SchoolColors.leafLight);
