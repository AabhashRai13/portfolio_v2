import 'dart:ui';

import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/hallway_textures.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/pixel_painter.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/school_colors.dart';

/// The walls of the rooms, each in its own colours, and what hangs only in
/// one of them. Whatever hangs is painted over a wall that is already there.

void paintLibraryWall(PixelPainter pixels) => _paintPanelledWall(
  pixels,
  upper: SchoolColors.libraryCream,
  railTop: 36,
  wood: SchoolColors.wood,
  woodLight: SchoolColors.woodLight,
  woodShade: SchoolColors.woodShade,
);

void paintAssemblyWall(PixelPainter pixels) => _paintPanelledWall(
  pixels,
  upper: SchoolColors.hallCream,
  railTop: 30,
  wood: SchoolColors.oak,
  woodLight: SchoolColors.oakLight,
  woodShade: SchoolColors.oakShade,
);

void paintOfficeWall(PixelPainter pixels) {
  _paintPanelledWall(
    pixels,
    upper: SchoolColors.officeGreen,
    railTop: 36,
    wood: SchoolColors.mahogany,
    woodLight: SchoolColors.mahoganyLight,
    woodShade: SchoolColors.mahoganyShade,
  );
  for (var x = 3.0; x < 64; x += 8) {
    pixels
      ..box(x, 3, 1, 33, SchoolColors.officeGreenLight)
      ..box(x + 4, 3, 1, 33, SchoolColors.shadow.withValues(alpha: 0.12));
  }
}

void paintStaffWall(PixelPainter pixels) => paintTwoToneWall(
  pixels,
  upper: SchoolColors.magnolia,
  upperLight: SchoolColors.hallCreamLight,
  upperShade: SchoolColors.hallCreamShade,
  lower: SchoolColors.olive,
  lowerLight: SchoolColors.oliveLight,
  lowerShade: SchoolColors.oliveShade,
  rail: SchoolColors.oliveRail,
  railLight: SchoolColors.oliveLight,
);

void paintClassWall(PixelPainter pixels) => paintTwoToneWall(
  pixels,
  upper: SchoolColors.hallCream,
  upperLight: SchoolColors.hallCreamLight,
  upperShade: SchoolColors.hallCreamShade,
  lower: SchoolColors.butter,
  lowerLight: SchoolColors.butterLight,
  lowerShade: SchoolColors.butterShade,
  rail: SchoolColors.butterRail,
  railLight: SchoolColors.butterLight,
);

/// Paint above, and below it a row of sunk wooden panels under a rail.
void _paintPanelledWall(
  PixelPainter pixels, {
  required Color upper,
  required double railTop,
  required Color wood,
  required Color woodLight,
  required Color woodShade,
}) {
  const skirtingTop = 58.0;
  final panelTop = railTop + 6;
  final panelHeight = skirtingTop - panelTop - 3;
  pixels
    ..box(0, 0, 64, railTop, upper)
    ..box(0, 0, 64, 2, SchoolColors.shadow.withValues(alpha: 0.14))
    ..box(0, railTop, 64, 64 - railTop, wood);
  for (var x = 0.0; x < 64; x += 16) {
    pixels
      ..box(x + 3, panelTop, 11, panelHeight, Color.lerp(wood, woodShade, 0.3)!)
      ..bevel(
        x + 3,
        panelTop,
        11,
        panelHeight,
        light: woodShade,
        shade: woodLight,
      )
      ..box(
        x + 6,
        panelTop + 3,
        1,
        panelHeight - 7,
        woodShade.withValues(alpha: 0.45),
      )
      ..box(
        x + 10,
        panelTop + 5,
        1,
        panelHeight - 12,
        woodLight.withValues(alpha: 0.35),
      )
      ..box(x, railTop + 3, 1, skirtingTop - railTop - 3, woodShade);
  }
  pixels
    ..box(0, railTop, 64, 3, woodLight)
    ..box(0, railTop + 2, 64, 1, woodShade)
    ..box(0, railTop + 3, 64, 1, SchoolColors.shadow.withValues(alpha: 0.25))
    ..box(0, skirtingTop, 64, 6, woodShade)
    ..box(0, skirtingTop, 64, 1, woodLight);
}

void _paintPaper(
  PixelPainter pixels,
  double left,
  double top,
  double width,
  double height,
  Color color,
) => pixels
  ..box(
    left + 1,
    top + 1,
    width,
    height,
    SchoolColors.shadow.withValues(alpha: 0.22),
  )
  ..box(left, top, width, height, color);

/// The library's one rule.
void paintQuietSign(PixelPainter pixels) {
  _paintPaper(pixels, 10, 5, 44, 26, SchoolColors.paper);
  pixels
    ..box(10, 5, 44, 2, SchoolColors.posterNavy)
    ..box(10, 29, 44, 2, SchoolColors.posterNavy)
    ..centredText(32, 9, 'QUIET', SchoolColors.posterNavy, scale: 2)
    ..centredText(32, 22, 'PLEASE', SchoolColors.playRed)
    ..disc(32, 5, 1.5, SchoolColors.playRed);
}

void paintReadPoster(PixelPainter pixels) {
  _paintPaper(pixels, 13, 3, 38, 31, SchoolColors.posterAmber);
  pixels
    ..centredText(32, 6, 'READ', SchoolColors.posterNavy, scale: 2)
    ..shape(const [
      Offset(18, 21),
      Offset(31, 23),
      Offset(31, 31),
      Offset(18, 29),
    ], SchoolColors.paper)
    ..shape(const [
      Offset(46, 21),
      Offset(33, 23),
      Offset(33, 31),
      Offset(46, 29),
    ], SchoolColors.paperShade)
    ..box(31, 22, 2, 10, SchoolColors.posterNavy);
  for (final y in const [24.0, 26.0, 28.0]) {
    pixels
      ..box(20, y, 9, 1, SchoolColors.ink.withValues(alpha: 0.45))
      ..box(35, y, 9, 1, SchoolColors.ink.withValues(alpha: 0.45));
  }
}

/// Where the staff find their post, and where some of it has waited a term.
void paintPigeonholes(PixelPainter pixels) {
  pixels
    ..box(8, 5, 50, 30, SchoolColors.shadow.withValues(alpha: 0.22))
    ..box(7, 4, 50, 30, SchoolColors.woodShade)
    ..box(7, 4, 50, 1, SchoolColors.woodLight);
  const papers = [
    SchoolColors.paper,
    SchoolColors.playYellow,
    null,
    SchoolColors.paper,
    null,
    SchoolColors.paperShade,
  ];
  for (var row = 0; row < 3; row++) {
    for (var column = 0; column < 4; column++) {
      final x = 9.0 + column * 12;
      final y = 6.0 + row * 9;
      pixels.box(x, y, 10, 7, SchoolColors.woodGap);
      final paper = papers[(row * 5 + column * 3) % papers.length];
      if (paper != null) {
        pixels
          ..box(x + 1, y + 4, 8, 3, paper)
          ..box(x + 1, y + 3, 5, 1, SchoolColors.paperShade);
      }
      pixels.box(x + 2, y + 7, 6, 1, SchoolColors.paper);
    }
  }
}

/// What Mr Stroud has taken this term, your phone not among it: that is on
/// his desk.
void paintConfiscatedShelf(PixelPainter pixels) {
  _paintPaper(pixels, 10, 2, 44, 8, SchoolColors.posterAmber);
  pixels
    ..centredText(32, 3.5, 'CONFISCATED', SchoolColors.ink)
    ..box(6, 30, 52, 3, SchoolColors.wood)
    ..box(6, 30, 52, 1, SchoolColors.woodLight)
    ..box(6, 33, 52, 1, SchoolColors.shadow.withValues(alpha: 0.3))
    ..box(10, 33, 2, 4, SchoolColors.metalDark)
    ..box(52, 33, 2, 4, SchoolColors.metalDark)
    ..box(9, 17, 22, 13, SchoolColors.cardboard)
    ..box(9, 17, 22, 2, SchoolColors.cardboardShade)
    ..box(30, 17, 1, 13, SchoolColors.cardboardShade)
    ..line(
      const Offset(14, 17),
      const Offset(11, 12),
      2,
      SchoolColors.woodShade,
    )
    ..line(
      const Offset(14, 17),
      const Offset(17, 12),
      2,
      SchoolColors.woodShade,
    )
    ..box(21, 12, 6, 5, SchoolColors.plastic)
    ..box(22, 13, 4, 3, SchoolColors.screenLight)
    ..disc(40, 24, 6, SchoolColors.ballWhite)
    ..disc(40, 24, 2, SchoolColors.ballPatch)
    ..box(36, 27, 3, 2, SchoolColors.ballPatch)
    ..box(43, 20, 2, 2, SchoolColors.ballPatch)
    ..disc(51, 27, 3, SchoolColors.playRed)
    ..disc(51, 27, 1, SchoolColors.playYellow)
    ..box(48, 22, 7, 2, SchoolColors.playBlue)
    ..box(47, 24, 9, 1, SchoolColors.playBlueShade);
}

/// Coats, a blazer and somebody's bag on a row of pegs.
void paintCoatPegs(PixelPainter pixels) {
  pixels
    ..box(5, 13, 54, 3, SchoolColors.woodShade)
    ..box(5, 13, 54, 1, SchoolColors.woodLight);
  for (var x = 9.0; x < 58; x += 10) {
    pixels.box(x, 14, 2, 3, SchoolColors.metalDark);
  }
  _paintCoat(pixels, 6, SchoolColors.playRed, SchoolColors.playRedShade, 30);
  _paintCoat(pixels, 26, SchoolColors.posterNavy, SchoolColors.shadow, 26);
  _paintCoat(
    pixels,
    46,
    SchoolColors.playYellow,
    SchoolColors.playYellowShade,
    22,
  );
  pixels
    ..box(39, 17, 1, 9, SchoolColors.plastic)
    ..box(36, 26, 8, 10, SchoolColors.leaf)
    ..box(36, 26, 8, 2, SchoolColors.leafDark)
    ..box(38, 30, 4, 3, SchoolColors.leafLight);
}

void _paintCoat(
  PixelPainter pixels,
  double left,
  Color color,
  Color shade,
  double length,
) => pixels
  ..shape([
    Offset(left + 4, 16),
    Offset(left + 8, 16),
    Offset(left + 12, 20),
    Offset(left + 11, 17 + length),
    Offset(left + 1, 17 + length),
    Offset(left, 20),
  ], color)
  ..box(left + 6, 18, 1, length - 2, shade)
  ..box(left + 9, 20, 2, length - 4, shade)
  ..box(left + 1, 16 + length, 10, 1, shade);

void paintBlackboard(PixelPainter pixels) {
  final chalk = SchoolColors.paper.withValues(alpha: 0.85);
  pixels
    ..box(3, 4, 59, 30, SchoolColors.shadow.withValues(alpha: 0.22))
    ..box(2, 3, 60, 30, SchoolColors.woodShade)
    ..box(2, 3, 60, 1, SchoolColors.woodLight)
    ..box(4, 5, 56, 26, SchoolColors.blackboard)
    ..box(4, 5, 56, 1, SchoolColors.shadow.withValues(alpha: 0.3))
    ..box(30, 12, 22, 9, SchoolColors.paper.withValues(alpha: 0.08))
    ..text(7, 8, 'PERIOD 6', chalk)
    ..box(7, 14, 31, 1, chalk)
    ..text(7, 17, '12 X 7', chalk)
    ..text(7, 24, 'NO TALKING', chalk)
    ..circle(52, 20, 4, 1, chalk)
    ..box(50, 19, 1, 1, chalk)
    ..box(53, 19, 1, 1, chalk)
    ..box(50, 22, 4, 1, chalk)
    ..box(2, 33, 60, 2, SchoolColors.wood)
    ..box(2, 33, 60, 1, SchoolColors.woodLight)
    ..box(12, 32, 4, 1, SchoolColors.paper)
    ..box(19, 32, 3, 1, SchoolColors.playYellow)
    ..box(44, 31, 8, 2, SchoolColors.metalDark)
    ..box(44, 31, 8, 1, SchoolColors.stone);
}

void paintWorldMap(PixelPainter pixels) {
  pixels
    ..box(8, 5, 50, 28, SchoolColors.shadow.withValues(alpha: 0.22))
    ..box(7, 4, 50, 28, SchoolColors.mapSea)
    ..oval(11, 9, 12, 8, SchoolColors.leafLight)
    ..oval(15, 16, 7, 12, SchoolColors.leafLight)
    ..oval(28, 8, 9, 7, SchoolColors.leaf)
    ..oval(29, 14, 8, 13, SchoolColors.posterAmber)
    ..oval(37, 7, 16, 11, SchoolColors.leaf)
    ..oval(45, 20, 8, 6, SchoolColors.playRed)
    ..box(7, 17, 50, 1, SchoolColors.paper.withValues(alpha: 0.35))
    ..box(6, 3, 52, 2, SchoolColors.woodShade)
    ..box(6, 31, 52, 2, SchoolColors.woodShade)
    ..box(31, 1, 2, 2, SchoolColors.metalDark);
}

void paintTimesTable(PixelPainter pixels) {
  _paintPaper(pixels, 13, 3, 38, 31, SchoolColors.paper);
  pixels
    ..box(13, 3, 38, 7, SchoolColors.playRed)
    ..centredText(32, 4, 'TABLES', SchoolColors.paper);
  for (final (row, sums) in const [
    '2 4 6 8',
    '3 6 9 12',
    '4 8 12 16',
    '5 10 15',
  ].indexed) {
    pixels.text(
      15,
      12.0 + row * 5.5,
      sums,
      row.isEven ? SchoolColors.ink : SchoolColors.posterNavy,
    );
  }
}

/// The names of head pupils in gold, on the wall of the assembly hall.
void paintHonoursBoard(PixelPainter pixels) {
  pixels
    ..box(7, 3, 52, 26, SchoolColors.shadow.withValues(alpha: 0.25))
    ..box(6, 2, 52, 26, SchoolColors.brassShade)
    ..box(7, 3, 50, 24, SchoolColors.woodGap)
    ..centredText(32, 5, 'HONOURS', SchoolColors.brassLight)
    ..box(14, 11, 36, 1, SchoolColors.brass);
  for (final (row, year) in const ['1997', '1998', '1999'].indexed) {
    final y = 13.0 + row * 5;
    pixels
      ..text(10, y, year, SchoolColors.brass)
      ..box(29, y + 2, 12.0 + row * 5 % 9, 1, SchoolColors.brassLight)
      ..box(29, y + 4, 8.0 + row * 7 % 11, 1, SchoolColors.brassShade);
  }
}

void paintCertificates(PixelPainter pixels) {
  for (final (left, top) in const [(7.0, 5.0), (25.0, 9.0), (43.0, 4.0)]) {
    pixels
      ..box(
        left + 1,
        top + 1,
        15,
        19,
        SchoolColors.shadow.withValues(alpha: 0.25),
      )
      ..box(left, top, 15, 19, SchoolColors.brassShade)
      ..box(left + 1, top + 1, 13, 17, SchoolColors.paper)
      ..box(left + 3, top + 3, 9, 2, SchoolColors.posterNavy)
      ..box(left + 3, top + 7, 9, 1, SchoolColors.ink.withValues(alpha: 0.4))
      ..box(left + 3, top + 9, 7, 1, SchoolColors.ink.withValues(alpha: 0.4))
      ..box(left + 3, top + 11, 9, 1, SchoolColors.ink.withValues(alpha: 0.4))
      ..disc(left + 10.5, top + 15, 2, SchoolColors.playRed);
  }
}
