import 'dart:math' as math;
import 'dart:ui';

import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/pixel_painter.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/school_colors.dart';

/// What stands as tall as the walls: the shelves of the library, the desks of
/// the staff room, the cupboards of the classrooms and the inside of the
/// caretaker's shed. A desk or a cupboard is painted over its room's wall.

const List<Color> _libraryBooks = [
  SchoolColors.playRed,
  SchoolColors.playBlue,
  SchoolColors.leaf,
  SchoolColors.posterAmber,
  SchoolColors.paper,
  SchoolColors.brickDark,
  SchoolColors.hallTeal,
  SchoolColors.posterNavy,
  SchoolColors.carpetRed,
];

const List<Color> _officeBooks = [
  SchoolColors.carpetRedDark,
  SchoolColors.carpetGreenDark,
  SchoolColors.posterNavy,
  SchoolColors.mahoganyShade,
];

void paintFictionShelves(PixelPainter pixels) =>
    _paintLibraryShelves(pixels, 'FICTION', 11);
void paintHistoryShelves(PixelPainter pixels) =>
    _paintLibraryShelves(pixels, 'HISTORY', 23);
void paintScienceShelves(PixelPainter pixels) =>
    _paintLibraryShelves(pixels, 'SCIENCE', 37);

void _paintLibraryShelves(PixelPainter pixels, String section, int seed) {
  _paintBookcase(
    pixels,
    seed: seed,
    books: _libraryBooks,
    wood: SchoolColors.wood,
    woodLight: SchoolColors.woodLight,
    woodShade: SchoolColors.woodShade,
  );
  final width = section.length * 4.0 + 5;
  pixels
    ..box(32 - width / 2, 1, width, 7, SchoolColors.brass)
    ..box(32 - width / 2, 1, width, 1, SchoolColors.brassLight)
    ..centredText(32, 2, section, SchoolColors.woodGap);
}

/// Bound sets behind Dr Grimsby's desk, and what he keeps beside them.
void paintOfficeBookcase(PixelPainter pixels) {
  _paintBookcase(
    pixels,
    seed: 5,
    books: _officeBooks,
    wood: SchoolColors.mahogany,
    woodLight: SchoolColors.mahoganyLight,
    woodShade: SchoolColors.mahoganyShade,
    hasGiltBands: true,
  );
  pixels
    ..box(40, 24, 20, 11, SchoolColors.woodGap)
    ..box(44, 28, 5, 7, SchoolColors.glassReflection.withValues(alpha: 0.8))
    ..box(45, 25, 3, 3, SchoolColors.glassReflection.withValues(alpha: 0.8))
    ..box(44, 31, 5, 4, SchoolColors.posterAmber.withValues(alpha: 0.8))
    ..box(52, 30, 5, 5, SchoolColors.brass)
    ..box(53, 27, 3, 3, SchoolColors.brass)
    ..box(51, 28, 1, 2, SchoolColors.brass)
    ..box(57, 28, 1, 2, SchoolColors.brass);
}

/// Four shelves of books of every height, some leaning, some lying flat and
/// here and there a gap where one is out on loan.
void _paintBookcase(
  PixelPainter pixels, {
  required int seed,
  required List<Color> books,
  required Color wood,
  required Color woodLight,
  required Color woodShade,
  bool hasGiltBands = false,
}) {
  final random = math.Random(seed);
  const shelfHeight = 11.0;
  pixels.box(0, 0, 64, 64, woodShade);
  for (final top in const [10.0, 23.0, 36.0, 49.0]) {
    final floor = top + shelfHeight;
    pixels.box(3, top, 58, shelfHeight, SchoolColors.woodGap);
    var x = 4.0;
    while (x < 57) {
      final thickness = 2.0 + random.nextInt(3);
      final color = books[random.nextInt(books.length)];
      switch (random.nextInt(12)) {
        case 0:
          x += 3;
        case 1 when x < 50:
          for (var flat = 0; flat < 3; flat++) {
            pixels.box(
              x,
              floor - 2 - flat * 2,
              8,
              2,
              books[(random.nextInt(books.length) + flat) % books.length],
            );
          }
          x += 9;
        case 2 when x < 52:
          pixels.shape([
            Offset(x + 3, floor - 9),
            Offset(x + 5.5, floor - 8),
            Offset(x + 2.5, floor),
            Offset(x, floor),
          ], color);
          x += 6;
        case _:
          final height = 6.0 + random.nextInt(5);
          pixels
            ..box(x, floor - height, thickness, height, color)
            ..box(
              x + thickness - 1,
              floor - height,
              1,
              height,
              SchoolColors.shadow.withValues(alpha: 0.35),
            );
          if (hasGiltBands || random.nextInt(3) == 0) {
            pixels.box(
              x,
              floor - height + 2,
              thickness - 1,
              1,
              hasGiltBands
                  ? SchoolColors.brass
                  : SchoolColors.paper.withValues(alpha: 0.7),
            );
          }
          x += thickness;
      }
    }
    pixels
      ..box(0, floor, 64, 2, woodLight)
      ..box(0, floor + 1, 64, 1, wood);
  }
  pixels
    ..box(0, 0, 64, 10, wood)
    ..box(0, 0, 64, 1, woodLight)
    ..box(0, 9, 64, 1, woodShade)
    ..box(0, 0, 3, 64, wood)
    ..box(61, 0, 3, 64, wood)
    ..box(2, 10, 1, 52, woodShade)
    ..box(0, 62, 64, 2, woodShade);
}

void paintStaffDesk(PixelPainter pixels) => _paintDesk(pixels, isTurned: false);
void paintStaffDeskTurned(PixelPainter pixels) =>
    _paintDesk(pixels, isTurned: true);

/// The cloth screen that a staff desk stands against, with a few things
/// pinned to it.
void paintDeskScreen(PixelPainter pixels) {
  pixels
    ..box(0, 0, 64, 64, SchoolColors.screenCloth)
    ..speckle(seed: 19, marks: 220, strength: 0.07, longest: 1)
    ..box(0, 0, 64, 2, SchoolColors.metal)
    ..box(0, 0, 2, 64, SchoolColors.metalDark)
    ..box(62, 0, 2, 64, SchoolColors.metalDark)
    ..box(4, 16, 8, 9, SchoolColors.playYellow)
    ..box(5, 18, 5, 1, SchoolColors.ink.withValues(alpha: 0.5))
    ..box(5, 20, 4, 1, SchoolColors.ink.withValues(alpha: 0.5))
    ..box(14, 17, 10, 8, SchoolColors.paper)
    ..box(15, 18, 8, 4, SchoolColors.mapSea)
    ..box(15, 21, 8, 2, SchoolColors.leafLight)
    ..box(18, 16, 2, 2, SchoolColors.playRed);
}

/// A desk against its screen with an old computer on it, under a shelf of
/// box files. The turned one has everything on the other side.
void _paintDesk(PixelPainter pixels, {required bool isTurned}) {
  double at(double x, double width) => isTurned ? 64 - x - width : x;
  void box(double x, double y, double width, double height, Color color) =>
      pixels.box(at(x, width), y, width, height, color);

  box(2, 12, 60, 2, SchoolColors.wood);
  box(2, 12, 60, 1, SchoolColors.woodLight);
  box(2, 14, 60, 1, SchoolColors.shadow.withValues(alpha: 0.3));
  for (final (file, color) in const [
    SchoolColors.posterNavy,
    SchoolColors.carpetRed,
    SchoolColors.posterNavy,
    SchoolColors.leafDark,
    SchoolColors.metalDark,
  ].indexed) {
    final x = 5.0 + file * 6;
    box(x, 2, 5, 10, color);
    box(x + 1, 4, 3, 3, SchoolColors.paper);
    box(x + 2, 9, 1, 1, SchoolColors.metalLight);
  }
  box(40, 6, 16, 6, SchoolColors.cardboard);
  box(40, 6, 16, 1, SchoolColors.cardboardShade);

  box(34, 20, 22, 17, SchoolColors.shadow.withValues(alpha: 0.2));
  box(32, 19, 22, 17, SchoolColors.computerBeige);
  box(32, 19, 22, 1, SchoolColors.enamelLight);
  box(53, 19, 1, 17, SchoolColors.computerShade);
  box(34, 21, 16, 11, SchoolColors.shadow);
  for (final (line, length) in const [8.0, 12.0, 5.0, 10.0].indexed) {
    box(35, 22.0 + line * 2, length, 1, SchoolColors.screenGreen);
  }
  box(34, 33, 4, 2, SchoolColors.computerShade);
  box(50, 33, 2, 1, SchoolColors.screenGreen);
  box(38, 36, 10, 2, SchoolColors.computerShade);

  box(9, 32, 6, 6, SchoolColors.paper);
  box(9, 32, 6, 2, SchoolColors.playRed);
  box(15, 33, 2, 3, SchoolColors.paper);
  box(11, 29, 1, 2, SchoolColors.white.withValues(alpha: 0.35));
  box(13, 28, 1, 3, SchoolColors.white.withValues(alpha: 0.35));
  box(19, 35, 10, 1, SchoolColors.paperShade);
  box(19, 36, 11, 1, SchoolColors.paper);
  box(20, 37, 10, 1, SchoolColors.paperShade);
  box(56, 34, 6, 4, SchoolColors.computerShade);
  box(57, 35, 4, 1, SchoolColors.ink);

  box(0, 38, 64, 3, SchoolColors.woodLight);
  box(0, 40, 64, 1, SchoolColors.woodShade);
  box(0, 41, 64, 21, SchoolColors.shadow);
  box(24, 41, 38, 10, SchoolColors.wood);
  box(24, 50, 38, 1, SchoolColors.woodShade);
  box(2, 41, 20, 21, SchoolColors.wood);
  for (final y in const [42.0, 49.0, 56.0]) {
    box(3, y, 18, 6, SchoolColors.woodLight);
    box(3, y + 5, 18, 1, SchoolColors.woodShade);
    box(9, y + 2, 6, 1, SchoolColors.metalDark);
  }
  box(0, 62, 64, 2, SchoolColors.hallSkirting);
}

/// Trays with a name on each, under a globe and a pile of marking.
void paintClassCupboard(PixelPainter pixels) {
  const trays = [
    SchoolColors.playRed,
    SchoolColors.playBlue,
    SchoolColors.playYellow,
    SchoolColors.leaf,
  ];
  pixels
    ..box(2, 22, 60, 40, SchoolColors.enamel)
    ..box(2, 22, 60, 2, SchoolColors.enamelLight)
    ..box(2, 24, 60, 1, SchoolColors.enamelShade);
  for (var row = 0; row < 4; row++) {
    for (var column = 0; column < 4; column++) {
      final x = 4.0 + column * 14.5;
      final y = 26.0 + row * 9;
      final color = trays[(row * 3 + column) % trays.length];
      pixels
        ..box(x, y, 13, 8, SchoolColors.enamelGap)
        ..box(x, y + 1, 13, 6, color)
        ..box(x, y + 6, 13, 1, SchoolColors.shadow.withValues(alpha: 0.3))
        ..box(x + 3, y + 3, 7, 2, SchoolColors.paper);
    }
  }
  pixels
    ..box(0, 62, 64, 2, SchoolColors.hallSkirting)
    ..box(12, 20, 6, 2, SchoolColors.woodShade)
    ..box(14, 17, 2, 3, SchoolColors.brass)
    ..disc(15, 11, 7, SchoolColors.mapSea)
    ..oval(10, 7, 6, 5, SchoolColors.leafLight)
    ..oval(15, 11, 5, 6, SchoolColors.leaf)
    ..circle(15, 11, 7.5, 1, SchoolColors.brass)
    ..box(30, 19, 16, 3, SchoolColors.playBlue)
    ..box(31, 16, 15, 3, SchoolColors.paper)
    ..box(31, 17, 15, 1, SchoolColors.paperShade)
    ..box(30, 13, 15, 3, SchoolColors.posterAmber)
    ..box(52, 15, 6, 7, SchoolColors.metal)
    ..box(53, 9, 1, 6, SchoolColors.playYellow)
    ..box(55, 10, 1, 5, SchoolColors.playRed)
    ..box(56.5, 8, 1, 7, SchoolColors.playBlue);
}

/// Weathered boards from the inside, where the damp gets in at the foot.
void paintShedInside(PixelPainter pixels) {
  final random = math.Random(77);
  for (var board = 0; board < 8; board++) {
    final x = board * 8.0;
    final color = Color.lerp(
      SchoolColors.timber,
      random.nextBool() ? SchoolColors.timberShade : SchoolColors.timberLight,
      random.nextDouble() * 0.5,
    )!;
    pixels
      ..box(x, 0, 8, 64, color)
      ..box(x + 7, 0, 1, 64, SchoolColors.woodGap)
      ..box(x, 0, 1, 64, SchoolColors.timberLight.withValues(alpha: 0.5))
      ..box(
        x + 2 + random.nextInt(4),
        6.0 + random.nextInt(20),
        1,
        16,
        SchoolColors.timberShade,
      )
      ..box(
        x + 2 + random.nextInt(4),
        34.0 + random.nextInt(8),
        1,
        12,
        SchoolColors.timberShade,
      );
    if (random.nextInt(3) == 0) {
      pixels.oval(x + 2, 14.0 + random.nextInt(30), 3, 4, SchoolColors.woodGap);
    }
    for (final y in const [5.0, 58.0]) {
      pixels.box(x + 3, y, 1, 1, SchoolColors.metalDark);
    }
  }
  pixels
    ..fade(
      0,
      48,
      64,
      16,
      SchoolColors.leafShadow.withValues(alpha: 0),
      SchoolColors.leafShadow.withValues(alpha: 0.45),
    )
    ..fade(
      0,
      0,
      64,
      10,
      SchoolColors.shadow.withValues(alpha: 0.4),
      SchoolColors.shadow.withValues(alpha: 0),
    );
}

void _paintShelf(PixelPainter pixels, double y) => pixels
  ..box(0, y, 64, 3, SchoolColors.wood)
  ..box(0, y, 64, 1, SchoolColors.woodLight)
  ..box(0, y + 3, 64, 2, SchoolColors.shadow.withValues(alpha: 0.35))
  ..box(8, y + 3, 2, 5, SchoolColors.metalDark)
  ..box(54, y + 3, 2, 5, SchoolColors.metalDark);

void _paintTin(PixelPainter pixels, double x, double floor, Color paint) =>
    pixels
      ..box(x, floor - 8, 7, 8, SchoolColors.metal)
      ..box(x, floor - 8, 7, 1, SchoolColors.metalLight)
      ..box(x, floor - 6, 7, 4, paint)
      ..box(x + 2, floor - 8, 2, 3, paint)
      ..box(x + 6, floor - 8, 1, 8, SchoolColors.metalDark);

void _paintPots(PixelPainter pixels, double x, double floor) {
  for (var pot = 0; pot < 3; pot++) {
    final top = floor - 7 - pot * 3;
    pixels
      ..shape([
        Offset(x, top),
        Offset(x + 9, top),
        Offset(x + 7.5, top + 7),
        Offset(x + 1.5, top + 7),
      ], SchoolColors.terracotta)
      ..box(x - 0.5, top, 10, 2, SchoolColors.terracottaShade);
  }
}

/// Paint, pots and seed on the shelves, and compost underneath.
void paintShedShelves(PixelPainter pixels) {
  paintShedInside(pixels);
  _paintShelf(pixels, 20);
  _paintShelf(pixels, 40);
  _paintTin(pixels, 5, 20, SchoolColors.hallTeal);
  _paintTin(pixels, 14, 20, SchoolColors.hallCream);
  _paintTin(pixels, 23, 20, SchoolColors.playRed);
  pixels
    ..box(36, 11, 6, 9, SchoolColors.glassReflection.withValues(alpha: 0.75))
    ..box(36, 10, 6, 2, SchoolColors.metalDark)
    ..box(37, 15, 4, 5, SchoolColors.metalLight.withValues(alpha: 0.8))
    ..box(46, 13, 13, 7, SchoolColors.cardboard)
    ..box(46, 13, 13, 1, SchoolColors.cardboardShade)
    ..box(49, 15, 7, 3, SchoolColors.leafLight);
  _paintPots(pixels, 6, 40);
  _paintPots(pixels, 20, 40);
  pixels
    ..box(36, 33, 9, 7, SchoolColors.paper)
    ..box(36, 33, 9, 3, SchoolColors.leaf)
    ..box(47, 34, 9, 6, SchoolColors.paper)
    ..box(47, 34, 9, 2, SchoolColors.playYellow)
    ..shape(const [
      Offset(4, 48),
      Offset(26, 47),
      Offset(28, 64),
      Offset(3, 64),
    ], SchoolColors.paper)
    ..box(4, 52, 23, 7, SchoolColors.leaf)
    ..centredText(15.5, 53, 'PEAT', SchoolColors.paper)
    ..box(36, 50, 16, 14, SchoolColors.hoseGreen)
    ..box(36, 50, 16, 2, SchoolColors.leafDark)
    ..line(
      const Offset(52, 56),
      const Offset(60, 49),
      3,
      SchoolColors.hoseGreen,
    )
    ..box(58, 47, 5, 3, SchoolColors.leafDark)
    ..circle(44, 47, 5, 2, SchoolColors.leafDark);
}

void _paintHandle(PixelPainter pixels, double x, double top, double length) =>
    pixels
      ..box(x, top, 2, length, SchoolColors.woodLight)
      ..box(x + 1, top, 1, length, SchoolColors.woodShade);

/// The tools on their nails, and the hose that never gets put away properly.
void paintShedTools(PixelPainter pixels) {
  paintShedInside(pixels);
  pixels
    ..box(0, 7, 64, 3, SchoolColors.woodShade)
    ..box(0, 7, 64, 1, SchoolColors.wood);
  _paintHandle(pixels, 8, 9, 30);
  pixels
    ..box(5, 8, 8, 2, SchoolColors.woodShade)
    ..shape(const [
      Offset(4, 39),
      Offset(14, 39),
      Offset(13, 51),
      Offset(9, 54),
      Offset(5, 51),
    ], SchoolColors.metal)
    ..box(5, 39, 1, 12, SchoolColors.metalLight);
  _paintHandle(pixels, 22, 9, 28);
  pixels
    ..box(19, 8, 8, 2, SchoolColors.woodShade)
    ..box(18, 37, 10, 2, SchoolColors.metalDark);
  for (final x in const [18.0, 21.0, 24.0, 27.0]) {
    pixels.box(x, 39, 1, 13, SchoolColors.metal);
  }
  _paintHandle(pixels, 35, 14, 44);
  pixels.box(29, 10, 14, 2, SchoolColors.metalDark);
  for (var x = 29.0; x < 43; x += 2) {
    pixels.box(x, 12, 1, 4, SchoolColors.metal);
  }
  pixels
    ..line(
      const Offset(48, 12),
      const Offset(54, 30),
      2,
      SchoolColors.metalLight,
    )
    ..line(const Offset(56, 12), const Offset(50, 30), 2, SchoolColors.metal)
    ..box(47, 30, 3, 9, SchoolColors.playRed)
    ..box(54, 30, 3, 9, SchoolColors.playRed)
    ..box(51, 20, 2, 2, SchoolColors.metalDark)
    ..circle(51, 51, 8, 3, SchoolColors.hoseGreen)
    ..circle(51, 51, 4, 2, SchoolColors.leafDark)
    ..box(58, 53, 4, 2, SchoolColors.brass);
}

/// Mr Okafor's keys. The hook for the gate key is the empty one.
void paintShedKeys(PixelPainter pixels) {
  paintShedInside(pixels);
  pixels
    ..box(11, 9, 44, 28, SchoolColors.shadow.withValues(alpha: 0.3))
    ..box(10, 8, 44, 28, SchoolColors.woodShade)
    ..box(11, 9, 42, 26, SchoolColors.wood)
    ..box(11, 9, 42, 1, SchoolColors.woodLight)
    ..centredText(32, 11, 'KEYS', SchoolColors.woodGap);
  const tags = [
    SchoolColors.playRed,
    SchoolColors.playBlue,
    SchoolColors.paper,
    SchoolColors.leafLight,
    SchoolColors.playYellow,
  ];
  for (var hook = 0; hook < 5; hook++) {
    final x = 15.0 + hook * 8;
    pixels.box(x, 19, 2, 2, SchoolColors.metalDark);
    final isGateKey = hook == 3;
    if (isGateKey) {
      pixels.box(x - 2, 30, 6, 3, SchoolColors.playYellow);
      continue;
    }
    pixels
      ..circle(x + 1, 23, 2, 1, SchoolColors.brass)
      ..box(x + 0.5, 25, 1, 5, SchoolColors.brass)
      ..box(x + 1.5, 28, 2, 1, SchoolColors.brass)
      ..box(x - 1, 30, 4, 3, tags[hook]);
  }
  pixels
    ..box(13, 41, 38, 9, SchoolColors.brassShade)
    ..box(14, 42, 36, 7, SchoolColors.brass)
    ..centredText(32, 43, 'MR OKAFOR', SchoolColors.woodGap)
    ..box(4, 3, 1, 9, SchoolColors.paper.withValues(alpha: 0.35))
    ..box(2, 5, 7, 1, SchoolColors.paper.withValues(alpha: 0.35))
    ..line(
      const Offset(1, 2),
      const Offset(9, 11),
      1,
      SchoolColors.paper.withValues(alpha: 0.3),
    );
}

/// Painted over brick, where the rain comes down from the gutter.
void paintDrainpipe(PixelPainter pixels) {
  pixels
    ..box(47, 0, 2, 64, SchoolColors.shadow.withValues(alpha: 0.25))
    ..box(42, 0, 5, 64, SchoolColors.metalDark)
    ..box(42, 0, 1, 64, SchoolColors.metal);
  for (final y in const [10.0, 40.0]) {
    pixels
      ..box(40, y, 9, 3, SchoolColors.plastic)
      ..box(40, y, 9, 1, SchoolColors.metal);
  }
  pixels
    ..box(40, 58, 9, 6, SchoolColors.plastic)
    ..box(38, 62, 13, 2, SchoolColors.stoneShade);
}

/// Stands in the corridor, wide enough to wait behind.
void paintVendingMachine(PixelPainter pixels) {
  pixels
    ..box(0, 0, 64, 64, SchoolColors.posterNavy)
    ..box(0, 0, 3, 64, SchoolColors.white.withValues(alpha: 0.12))
    ..box(60, 0, 4, 64, SchoolColors.shadow.withValues(alpha: 0.35))
    ..box(0, 0, 64, 8, SchoolColors.playRed)
    ..box(0, 7, 64, 1, SchoolColors.playRedShade)
    ..centredText(32, 2, 'SNACKS', SchoolColors.paper)
    ..box(4, 11, 39, 37, SchoolColors.metalDark)
    ..box(5, 12, 37, 35, SchoolColors.ink);
  _paintSnackShelves(pixels);
  pixels
    ..box(5, 12, 37, 35, SchoolColors.glassReflection.withValues(alpha: 0.12))
    ..line(
      const Offset(9, 46),
      const Offset(22, 13),
      3,
      SchoolColors.white.withValues(alpha: 0.1),
    )
    ..box(46, 11, 14, 24, SchoolColors.metalDark)
    ..box(48, 13, 10, 5, SchoolColors.screenGreen)
    ..box(55, 30, 3, 1, SchoolColors.ink)
    ..box(4, 51, 39, 9, SchoolColors.metalDark)
    ..box(6, 53, 35, 5, SchoolColors.ink)
    ..box(0, 62, 64, 2, SchoolColors.shadow);
  for (var button = 0; button < 6; button++) {
    pixels.box(
      48.0 + button % 2 * 6,
      20.0 + button ~/ 2 * 3,
      4,
      2,
      SchoolColors.metalLight,
    );
  }
}

void _paintSnackShelves(PixelPainter pixels) {
  const wrappers = [
    SchoolColors.playYellow,
    SchoolColors.playRed,
    SchoolColors.leafLight,
    SchoolColors.playBlue,
    SchoolColors.posterAmber,
    SchoolColors.paper,
  ];
  for (var shelf = 0; shelf < 4; shelf++) {
    final y = 14.0 + shelf * 8.5;
    for (var slot = 0; slot < 6; slot++) {
      final wrapper = wrappers[(shelf * 5 + slot * 2) % wrappers.length];
      pixels
        ..box(7.0 + slot * 6, y, 4, 6, wrapper)
        ..box(
          7.0 + slot * 6,
          y,
          4,
          1,
          SchoolColors.white.withValues(alpha: 0.4),
        );
    }
    pixels.box(5, y + 6, 37, 1, SchoolColors.metal);
  }
}

/// A tiled block with a basin on each side, and the tap left running.
void paintWaterFountain(PixelPainter pixels) {
  pixels.box(0, 0, 64, 64, SchoolColors.enamel);
  for (var line = 0.0; line < 64; line += 8) {
    pixels
      ..box(line, 0, 1, 64, SchoolColors.enamelGap.withValues(alpha: 0.5))
      ..box(0, line, 64, 1, SchoolColors.enamelGap.withValues(alpha: 0.5));
  }
  pixels
    ..box(60, 0, 4, 64, SchoolColors.shadow.withValues(alpha: 0.2))
    ..box(18, 5, 28, 9, SchoolColors.playBlue)
    ..box(18, 5, 28, 1, SchoolColors.white.withValues(alpha: 0.35))
    ..centredText(32, 7, 'WATER', SchoolColors.paper)
    ..box(14, 40, 38, 24, SchoolColors.shadow.withValues(alpha: 0.2))
    ..box(16, 38, 32, 26, SchoolColors.metal)
    ..box(16, 38, 3, 26, SchoolColors.metalLight)
    ..box(44, 38, 4, 26, SchoolColors.metalDark)
    ..box(10, 30, 44, 8, SchoolColors.metalLight)
    ..box(10, 36, 44, 2, SchoolColors.metalDark)
    ..oval(15, 31, 34, 5, SchoolColors.metalDark)
    ..oval(18, 32, 28, 3, SchoolColors.playBlue.withValues(alpha: 0.6))
    ..box(44, 24, 4, 7, SchoolColors.metalDark)
    ..box(41, 23, 6, 2, SchoolColors.metalDark)
    ..disc(27, 46, 3, SchoolColors.metalDark)
    ..disc(27, 46, 2, SchoolColors.metalLight);
  for (final (x, y) in const [
    (39.0, 23.0),
    (36.0, 22.0),
    (33.0, 23.0),
    (31.0, 25.0),
    (29.0, 28.0),
    (28.0, 31.0),
  ]) {
    pixels.box(x, y, 2, 2, SchoolColors.glassFromInside);
  }
}
