import 'dart:math' as math;
import 'dart:ui';

import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/pixel_painter.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/school_colors.dart';

/// The walls of the corridors, cream over teal, and what hangs on a wall in
/// any room. Every texture is 64 pixels square, and whatever hangs is painted
/// over a wall that is already there.

const double _railTop = 36;
const double _skirtingTop = 58;

void paintHallWall(PixelPainter pixels) => paintTwoToneWall(
  pixels,
  upper: SchoolColors.hallCream,
  upperLight: SchoolColors.hallCreamLight,
  upperShade: SchoolColors.hallCreamShade,
  lower: SchoolColors.hallTeal,
  lowerLight: SchoolColors.hallTealLight,
  lowerShade: SchoolColors.hallTealShade,
  rail: SchoolColors.hallRail,
  railLight: SchoolColors.hallRailLight,
);

/// Paint above a rail and a tougher colour below it, scuffed where bags and
/// shoes have caught it.
void paintTwoToneWall(
  PixelPainter pixels, {
  required Color upper,
  required Color upperLight,
  required Color upperShade,
  required Color lower,
  required Color lowerLight,
  required Color lowerShade,
  required Color rail,
  required Color railLight,
}) {
  pixels
    ..box(0, 0, 64, _railTop, upper)
    ..box(0, 0, 64, 2, upperShade)
    ..box(0, 2, 64, 1, upperLight)
    ..fade(0, 39, 64, 19, lowerLight, lower)
    ..speckle(seed: 5, marks: 46, strength: 0.05)
    ..box(0, _railTop, 64, 3, rail)
    ..box(0, _railTop, 64, 1, railLight)
    ..box(0, 39, 64, 1, lowerShade)
    ..box(0, _skirtingTop, 64, 6, SchoolColors.hallSkirting)
    ..box(0, _skirtingTop, 64, 1, SchoolColors.hallSkirtingLight);
  for (final (x, y, length) in const [
    (9.0, 53.0, 6.0),
    (38.0, 55.0, 9.0),
    (51.0, 50.0, 4.0),
    (22.0, 47.0, 3.0),
  ]) {
    pixels.box(x, y, length, 1, lowerShade);
  }
}

void paintRadiator(PixelPainter pixels) {
  pixels
    ..box(12, 36, 42, 23, SchoolColors.shadow.withValues(alpha: 0.28))
    ..box(10, 35, 42, 22, SchoolColors.enamelGap);
  for (var x = 10.0; x < 52; x += 4) {
    pixels
      ..box(x, 34, 3, 24, SchoolColors.enamel)
      ..box(x, 34, 1, 24, SchoolColors.enamelLight)
      ..box(x + 2, 35, 1, 22, SchoolColors.enamelShade);
  }
  pixels
    ..box(10, 37, 42, 1, SchoolColors.enamelShade)
    ..box(10, 54, 42, 1, SchoolColors.enamelShade)
    ..box(13, 58, 2, 4, SchoolColors.metalDark)
    ..box(47, 58, 2, 4, SchoolColors.metalDark)
    ..box(52, 51, 4, 4, SchoolColors.brass)
    ..box(52, 51, 4, 1, SchoolColors.brassLight)
    ..box(55, 55, 2, 7, SchoolColors.metalDark);
}

void paintClock(PixelPainter pixels) {
  pixels
    ..disc(25, 16, 10, SchoolColors.shadow.withValues(alpha: 0.2))
    ..disc(24, 15, 10, SchoolColors.plastic)
    ..disc(24, 15, 8, SchoolColors.paper);
  for (final (x, y) in const [
    (24.0, 8.0),
    (31.0, 15.0),
    (24.0, 22.0),
    (17.0, 15.0),
  ]) {
    pixels.box(x - 0.5, y - 0.5, 1, 1, SchoolColors.ink);
  }
  pixels
    ..line(const Offset(24, 15), const Offset(28.5, 16), 1, SchoolColors.ink)
    ..line(const Offset(24, 15), const Offset(27, 20.5), 1, SchoolColors.ink)
    ..box(23.5, 14.5, 1, 1, SchoolColors.playRed);
  _paintBell(pixels, 46, 14);
}

/// The bell that ends the last period.
void _paintBell(PixelPainter pixels, double x, double y) => pixels
  ..box(x - 6, y - 7, 12, 3, SchoolColors.metalDark)
  ..disc(x + 1, y + 1, 6, SchoolColors.shadow.withValues(alpha: 0.2))
  ..disc(x, y, 6, SchoolColors.playRedShade)
  ..disc(x, y, 5, SchoolColors.playRed)
  ..disc(x - 1.5, y - 1.5, 1.5, SchoolColors.white.withValues(alpha: 0.5))
  ..disc(x, y, 1.5, SchoolColors.brass);

void _paintPoster(
  PixelPainter pixels, {
  required double left,
  required double top,
  required double width,
  required double height,
  required Color color,
}) {
  pixels
    ..box(
      left + 1,
      top + 1,
      width,
      height,
      SchoolColors.shadow.withValues(alpha: 0.22),
    )
    ..box(left, top, width, height, color);
  for (final x in [left, left + width - 3]) {
    pixels.box(
      x,
      top - 1,
      3,
      2,
      SchoolColors.hallCreamLight.withValues(alpha: 0.8),
    );
  }
}

void paintCupPoster(PixelPainter pixels) {
  _paintPoster(
    pixels,
    left: 7,
    top: 3,
    width: 50,
    height: 31,
    color: SchoolColors.posterNavy,
  );
  pixels
    ..box(8, 4, 48, 1, SchoolColors.posterAmber)
    ..box(8, 32, 48, 1, SchoolColors.posterAmber)
    ..centredText(32, 7, 'SCHOOLS CUP', SchoolColors.paper)
    ..centredText(32, 14, 'FINAL', SchoolColors.posterAmber, scale: 2)
    ..centredText(32, 26, 'V ST ALDRICS', SchoolColors.paper);
}

void paintSportsPoster(PixelPainter pixels) {
  _paintPoster(
    pixels,
    left: 9,
    top: 3,
    width: 46,
    height: 31,
    color: SchoolColors.paper,
  );
  const flags = [
    SchoolColors.playRed,
    SchoolColors.playBlue,
    SchoolColors.posterAmber,
    SchoolColors.leaf,
  ];
  for (var flag = 0; flag < 9; flag++) {
    final x = 10.0 + flag * 5;
    pixels.shape([
      Offset(x, 4),
      Offset(x + 4, 4),
      Offset(x + 2, 9),
    ], flags[flag % flags.length]);
  }
  pixels
    ..centredText(32, 11, 'SPORTS DAY', SchoolColors.posterNavy)
    ..centredText(32, 18, 'SIGN UP NOW', SchoolColors.playRed)
    ..box(9, 26, 46, 1, SchoolColors.paperShade);
  for (var x = 14.0; x < 54; x += 5) {
    pixels.box(x, 27, 1, 7, SchoolColors.paperShade);
  }
  pixels
    ..box(24, 27, 5, 7, SchoolColors.hallCream)
    ..box(44, 27, 5, 7, SchoolColors.hallCream);
}

void _paintSignature(PixelPainter pixels, double left, double y) {
  const heights = [1, 0, 2, 1, 0, 1, 2, 0, 1, 1, 0, 2, 1, 0];
  for (final (step, height) in heights.indexed) {
    pixels.box(left + step * 2, y + height, 2, 1, SchoolColors.posterNavy);
  }
}

/// Mr Stroud's rules.
void paintRules(PixelPainter pixels) {
  _paintPoster(
    pixels,
    left: 13,
    top: 2,
    width: 38,
    height: 33,
    color: SchoolColors.paper,
  );
  pixels
    ..box(13, 2, 38, 8, SchoolColors.playRed)
    ..centredText(32, 4, 'NOTICE', SchoolColors.paper);
  for (final (line, rule) in const ['RUNNING', 'PHONES', 'BALLS'].indexed) {
    final y = 12.0 + line * 6;
    pixels
      ..text(15, y, 'X', SchoolColors.playRed)
      ..text(21, y, rule, SchoolColors.ink);
  }
  _paintSignature(pixels, 20, 30);
  pixels.disc(32, 2, 1.5, SchoolColors.playBlue);
}

/// Where Mr Stroud keeps what he takes.
void paintConfiscated(PixelPainter pixels) {
  _paintPoster(
    pixels,
    left: 9,
    top: 2,
    width: 46,
    height: 33,
    color: SchoolColors.paper,
  );
  pixels
    ..box(9, 2, 46, 8, SchoolColors.posterAmber)
    ..centredText(32, 4, 'CONFISCATED', SchoolColors.ink)
    ..centredText(32, 12, 'ITEMS KEPT', SchoolColors.ink)
    ..centredText(32, 18, 'STAFF ROOM', SchoolColors.playRed)
    ..centredText(27, 24, 'MR STROUD', SchoolColors.ink)
    ..box(47, 26, 5, 1, SchoolColors.playRed)
    ..box(50, 25, 1, 3, SchoolColors.playRed)
    ..box(51, 26, 2, 1, SchoolColors.playRed);
  _paintSignature(pixels, 14, 31);
  pixels.disc(32, 2, 1.5, SchoolColors.playRed);
}

/// Dr Grimsby, who watches the corridor even when he is not in it.
void paintPortrait(PixelPainter pixels) {
  pixels
    ..box(18, 1, 30, 29, SchoolColors.shadow.withValues(alpha: 0.25))
    ..box(17, 0, 30, 29, SchoolColors.brassShade)
    ..box(18, 1, 28, 27, SchoolColors.brass)
    ..box(18, 1, 28, 1, SchoolColors.brassLight)
    ..box(20, 3, 24, 23, SchoolColors.brassShade)
    ..fade(21, 4, 22, 21, SchoolColors.portraitBackdrop, SchoolColors.shadow);
  _paintGrimsby(pixels);
  pixels
    ..box(20, 30, 24, 6, SchoolColors.brassShade)
    ..box(20, 30, 24, 5, SchoolColors.brass)
    ..centredText(32, 30, 'GRIMSBY', SchoolColors.woodGap);
}

void _paintGrimsby(PixelPainter pixels) => pixels
  ..shape(const [
    Offset(21, 25),
    Offset(22, 20),
    Offset(27, 17),
    Offset(37, 17),
    Offset(42, 20),
    Offset(43, 25),
  ], SchoolColors.gownPurple)
  ..box(22, 21, 2, 4, SchoolColors.gownPurpleLight)
  ..box(27, 18, 1, 7, SchoolColors.brass)
  ..box(36, 18, 1, 7, SchoolColors.brass)
  ..box(29, 18, 6, 7, SchoolColors.timber)
  ..box(30, 17, 4, 2, SchoolColors.paper)
  ..box(30, 18, 4, 2, SchoolColors.playRed)
  ..box(31.5, 18, 1, 2, SchoolColors.playRedShade)
  ..oval(27, 6, 10, 12, SchoolColors.skin)
  ..box(27, 6, 10, 2, SchoolColors.skinLight)
  ..box(26, 9, 2, 5, SchoolColors.hairGrey)
  ..box(36, 9, 2, 5, SchoolColors.hairGrey)
  ..box(28, 10, 3, 1, SchoolColors.ink)
  ..box(33, 10, 3, 1, SchoolColors.ink)
  ..circle(29.5, 12, 1.5, 1, SchoolColors.ink)
  ..circle(34.5, 12, 1.5, 1, SchoolColors.ink)
  ..box(31, 12, 2, 1, SchoolColors.ink)
  ..box(31.5, 13, 1, 2, SchoolColors.skinShade)
  ..box(28, 15, 8, 2, SchoolColors.hairGrey)
  ..box(27, 16, 2, 1, SchoolColors.hairGrey)
  ..box(35, 16, 2, 1, SchoolColors.hairGrey);

/// The cabinet has a gap where the schools cup should stand.
void paintTrophies(PixelPainter pixels) {
  pixels
    ..box(5, 5, 54, 30, SchoolColors.woodShade)
    ..box(5, 5, 54, 1, SchoolColors.woodLight)
    ..box(7, 7, 50, 26, SchoolColors.woodGap)
    ..box(7, 19, 50, 2, SchoolColors.wood)
    ..box(7, 19, 50, 1, SchoolColors.woodLight);
  _paintCup(pixels, 13, 18, height: 9);
  _paintCup(pixels, 24, 18, height: 6);
  _paintShield(pixels, 34, 9);
  _paintCup(pixels, 49, 18, height: 8);
  _paintCup(pixels, 14, 32, height: 7);
  _paintShield(pixels, 22, 22);
  pixels
    ..box(32, 30, 10, 2, SchoolColors.wood)
    ..box(34, 28, 6, 2, SchoolColors.paper)
    ..box(35, 29, 4, 1, SchoolColors.ink.withValues(alpha: 0.6));
  _paintCup(pixels, 50, 32, height: 6);
  for (final (x, length) in const [(10.0, 9.0), (40.0, 12.0)]) {
    for (var step = 0.0; step < length; step++) {
      pixels.box(
        x + step,
        8 + length - step,
        2,
        1,
        SchoolColors.white.withValues(alpha: 0.16),
      );
    }
  }
}

/// Stands with its foot on [base].
void _paintCup(
  PixelPainter pixels,
  double middle,
  double base, {
  required double height,
}) => pixels
  ..box(middle - 3, base - 1, 6, 1, SchoolColors.brassShade)
  ..box(middle - 2, base - 2, 4, 1, SchoolColors.woodShade)
  ..box(middle - 0.5, base - 4, 1, 2, SchoolColors.brass)
  ..box(middle - 3, base - height, 6, height - 4, SchoolColors.brass)
  ..box(middle - 2, base - 5, 4, 1, SchoolColors.brass)
  ..box(middle - 3, base - height, 1, height - 4, SchoolColors.brassLight)
  ..box(middle - 5, base - height + 1, 2, 1, SchoolColors.brass)
  ..box(middle + 3, base - height + 1, 2, 1, SchoolColors.brass)
  ..box(middle - 5, base - height + 2, 1, 2, SchoolColors.brass)
  ..box(middle + 4, base - height + 2, 1, 2, SchoolColors.brass);

void _paintShield(PixelPainter pixels, double left, double top) => pixels
  ..shape([
    Offset(left, top),
    Offset(left + 8, top),
    Offset(left + 8, top + 5),
    Offset(left + 4, top + 9),
    Offset(left, top + 5),
  ], SchoolColors.woodShade)
  ..box(left + 1, top + 1, 6, 4, SchoolColors.wood)
  ..box(left + 2, top + 2, 4, 2, SchoolColors.metalLight);

void _paintCorkboard(PixelPainter pixels) => pixels
  ..box(5, 5, 55, 30, SchoolColors.shadow.withValues(alpha: 0.22))
  ..box(4, 4, 56, 30, SchoolColors.woodShade)
  ..box(4, 4, 56, 1, SchoolColors.woodLight)
  ..box(6, 6, 52, 26, SchoolColors.cork)
  ..box(6, 6, 52, 1, SchoolColors.corkShade);

void paintNoticeboard(PixelPainter pixels) {
  _paintCorkboard(pixels);
  pixels.box(8, 8, 17, 14, SchoolColors.paper);
  for (var column = 0; column < 4; column++) {
    for (var row = 0; row < 3; row++) {
      final busy = (column * 3 + row * 5) % 4;
      pixels.box(
        9.0 + column * 4,
        11.0 + row * 4,
        3,
        3,
        const [
          SchoolColors.paperShade,
          SchoolColors.hallTealLight,
          SchoolColors.posterAmber,
          SchoolColors.paperShade,
        ][busy],
      );
    }
  }
  pixels
    ..box(8, 8, 17, 2, SchoolColors.posterNavy)
    ..box(27, 7, 13, 10, SchoolColors.playYellow)
    ..text(28, 9, 'LOST', SchoolColors.ink)
    ..box(29, 15, 9, 1, SchoolColors.ink.withValues(alpha: 0.5))
    ..box(42, 8, 14, 11, SchoolColors.paper)
    ..box(43, 9, 12, 6, SchoolColors.glassReflection)
    ..box(43, 13, 12, 2, SchoolColors.leaf)
    ..box(44, 17, 9, 1, SchoolColors.ink.withValues(alpha: 0.5))
    ..box(27, 19, 11, 11, SchoolColors.playRed)
    ..centredText(33, 21, 'NO', SchoolColors.paper)
    ..box(29, 27, 7, 1, SchoolColors.paper)
    ..box(40, 21, 9, 9, SchoolColors.hallTealLight)
    ..box(51, 21, 6, 6, SchoolColors.paper)
    ..box(9, 24, 15, 7, SchoolColors.paper);
  for (final y in const [26.0, 28.0]) {
    pixels.box(10, y, 12, 1, SchoolColors.ink.withValues(alpha: 0.45));
  }
  for (final (x, y, color) in const [
    (16.0, 8.0, SchoolColors.playRed),
    (33.0, 7.0, SchoolColors.playBlue),
    (49.0, 8.0, SchoolColors.playRed),
    (32.0, 19.0, SchoolColors.paper),
    (44.0, 21.0, SchoolColors.playYellow),
    (16.0, 24.0, SchoolColors.playBlue),
  ]) {
    pixels.box(x, y, 2, 2, color);
  }
}

/// Which teacher is on duty where. There is only room to hint at the places,
/// so Rice reads them out.
void paintRota(PixelPainter pixels) {
  _paintCorkboard(pixels);
  pixels
    ..box(4, 0, 56, 7, SchoolColors.posterNavy)
    ..centredText(32, 1, 'DUTY', SchoolColors.paper)
    ..box(8, 9, 48, 21, SchoolColors.paper)
    ..box(8, 19, 48, 1, SchoolColors.paperShade)
    ..box(39, 9, 1, 21, SchoolColors.paperShade);
  _paintDuty(pixels, 'STROUD', 12, wordsOfThePlace: const [6, 5]);
  _paintDuty(pixels, 'GRIMSBY', 22, wordsOfThePlace: const [4, 7]);
}

void _paintDuty(
  PixelPainter pixels,
  String teacher,
  double y, {
  required List<double> wordsOfThePlace,
}) {
  pixels.text(10, y, teacher, SchoolColors.ink);
  var x = 41.0;
  for (final width in wordsOfThePlace) {
    pixels.box(x, y + 2, width, 2, SchoolColors.posterNavy);
    x += width + 1;
  }
}

void paintWayToStaffRoom(PixelPainter pixels) => _paintWaySign(
  pixels,
  const ['STAFF ROOM', 'PLAYGROUND'],
  pointsRight: false,
);

void paintWayOut(PixelPainter pixels) =>
    _paintWaySign(pixels, const ['WAY OUT', 'FRONT GATE'], pointsRight: true);

/// A board at eye level that points along the corridor.
void _paintWaySign(
  PixelPainter pixels,
  List<String> places, {
  required bool pointsRight,
}) {
  const left = 5.0;
  const top = 8.0;
  const width = 54.0;
  const height = 19.0;
  final tip = pointsRight ? left + width - 3 : left + 3;
  final barb = pointsRight ? -4.0 : 4.0;
  final words = pointsRight ? left + 3 : left + 10;
  pixels
    ..box(left, top + 1, width, height, SchoolColors.shadow)
    ..box(left, top, width, height, SchoolColors.posterNavy)
    ..box(left, top, width, 1, SchoolColors.white.withValues(alpha: 0.3))
    ..shape([
      Offset(tip, top + height / 2),
      Offset(tip + barb, top + height / 2 - 4),
      Offset(tip + barb, top + height / 2 + 4),
    ], SchoolColors.playYellow);
  for (final (line, place) in places.indexed) {
    pixels.text(words, top + 3 + line * 8, place, SchoolColors.paper);
  }
}

/// A brick pier, standing a little proud of the painted wall.
void paintBrickPillar(PixelPainter pixels) {
  final random = math.Random(31);
  const bricks = [
    SchoolColors.brick,
    SchoolColors.brick,
    SchoolColors.brickLight,
    SchoolColors.brickDark,
  ];
  pixels.box(0, 0, 64, 64, SchoolColors.mortar);
  for (var course = 0; course < 16; course++) {
    final y = course * 4.0;
    for (var x = course.isOdd ? -4.0 : 0.0; x < 64; x += 8) {
      pixels.box(x, y, 7, 3, bricks[random.nextInt(bricks.length)]);
    }
  }
  pixels
    ..box(0, 0, 64, 4, SchoolColors.stone)
    ..box(0, 4, 64, 1, SchoolColors.stoneShade)
    ..box(0, _railTop, 64, 3, SchoolColors.stone)
    ..box(0, _railTop, 64, 1, SchoolColors.white)
    ..box(0, _railTop + 3, 64, 1, SchoolColors.stoneShade)
    ..box(0, _skirtingTop - 2, 64, 8, SchoolColors.stoneShade)
    ..box(0, _skirtingTop - 2, 64, 1, SchoolColors.stone)
    ..box(0, 0, 2, 64, SchoolColors.white.withValues(alpha: 0.22))
    ..box(61, 0, 3, 64, SchoolColors.shadow.withValues(alpha: 0.3));
}

void paintFirePoint(PixelPainter pixels) {
  _paintBell(pixels, 22, 13);
  pixels
    ..box(34, 7, 21, 9, SchoolColors.playRed)
    ..box(34, 7, 21, 1, SchoolColors.white.withValues(alpha: 0.35))
    ..centredText(45, 9, 'FIRE', SchoolColors.paper)
    ..box(39, 21, 8, 9, SchoolColors.playRedShade)
    ..box(40, 22, 6, 7, SchoolColors.paper)
    ..box(42, 24, 2, 3, SchoolColors.ink)
    ..box(19, 38, 12, 2, SchoolColors.metalDark)
    ..box(26, 41, 9, 19, SchoolColors.shadow.withValues(alpha: 0.25))
    ..box(21, 42, 8, 17, SchoolColors.playRed)
    ..box(21, 42, 2, 17, SchoolColors.white.withValues(alpha: 0.3))
    ..box(27, 42, 2, 17, SchoolColors.playRedShade)
    ..box(23, 39, 4, 3, SchoolColors.metalDark)
    ..box(22, 47, 6, 5, SchoolColors.paper)
    ..box(23, 49, 4, 1, SchoolColors.ink)
    ..box(27, 40, 5, 1, SchoolColors.ink)
    ..box(31, 40, 1, 12, SchoolColors.ink);
}

/// A bell and a box to break the glass of, for whoever wants the school out
/// in the yard.
void paintAlarmPoint(PixelPainter pixels) {
  _paintBell(pixels, 32, 12);
  _paintFireSign(pixels);
  pixels
    ..box(23, 35, 18, 18, SchoolColors.shadow.withValues(alpha: 0.25))
    ..box(22, 34, 18, 18, SchoolColors.playRedShade)
    ..box(23, 35, 16, 16, SchoolColors.playRed)
    ..box(23, 35, 16, 1, SchoolColors.white.withValues(alpha: 0.35))
    ..box(26, 38, 10, 10, SchoolColors.glassFromInside)
    ..box(26, 38, 10, 1, SchoolColors.white)
    ..disc(31, 43, 2, SchoolColors.ink);
}

/// The same once somebody has: the glass is gone and the bell is going.
void paintSoundedAlarm(PixelPainter pixels) {
  _paintBell(pixels, 32, 12);
  for (final (from, to) in const [
    (Offset(21, 6), Offset(18, 4)),
    (Offset(20, 12), Offset(16, 12)),
    (Offset(21, 18), Offset(18, 20)),
    (Offset(43, 6), Offset(46, 4)),
    (Offset(44, 12), Offset(48, 12)),
    (Offset(43, 18), Offset(46, 20)),
  ]) {
    pixels.line(from, to, 1, SchoolColors.playRedShade);
  }
  _paintFireSign(pixels);
  pixels
    ..box(22, 34, 18, 18, SchoolColors.playRedShade)
    ..box(23, 35, 16, 16, SchoolColors.playRed)
    ..box(26, 38, 10, 10, SchoolColors.ink)
    ..shape(const [
      Offset(26, 38),
      Offset(30, 38),
      Offset(27, 42),
    ], SchoolColors.glassFromInside)
    ..shape(const [
      Offset(36, 48),
      Offset(36, 44),
      Offset(33, 48),
    ], SchoolColors.glassFromInside)
    ..disc(31, 43, 2, SchoolColors.playYellow);
}

void _paintFireSign(PixelPainter pixels) => pixels
  ..box(21, 21, 22, 9, SchoolColors.playRed)
  ..box(21, 21, 22, 1, SchoolColors.white.withValues(alpha: 0.35))
  ..centredText(32, 23, 'FIRE', SchoolColors.paper);

/// An extinguisher on its bracket, under the sign that says where it is.
void paintExtinguisherPoint(PixelPainter pixels) {
  paintEmptyBracket(pixels);
  pixels
    ..box(34, 30, 9, 27, SchoolColors.shadow.withValues(alpha: 0.25))
    ..box(26, 31, 12, 26, SchoolColors.playRed)
    ..box(26, 31, 3, 26, SchoolColors.white.withValues(alpha: 0.3))
    ..box(35, 31, 3, 26, SchoolColors.playRedShade)
    ..box(26, 56, 12, 1, SchoolColors.playRedShade)
    ..box(29, 26, 6, 5, SchoolColors.metalDark)
    ..box(27, 24, 12, 2, SchoolColors.ink)
    ..box(28, 38, 8, 8, SchoolColors.paper)
    ..box(29, 40, 6, 1, SchoolColors.ink)
    ..box(29, 43, 4, 1, SchoolColors.ink)
    ..line(const Offset(38, 27), const Offset(42, 30), 1.5, SchoolColors.ink)
    ..box(41, 30, 2, 16, SchoolColors.ink);
}

/// What is left on the wall once the extinguisher has been let off.
void paintEmptyBracket(PixelPainter pixels) => pixels
  ..box(24, 8, 16, 12, SchoolColors.playRed)
  ..box(24, 8, 16, 1, SchoolColors.white.withValues(alpha: 0.35))
  ..box(30, 10, 4, 6, SchoolColors.paper)
  ..box(31, 9, 2, 1, SchoolColors.paper)
  ..box(34, 11, 3, 1, SchoolColors.paper)
  ..box(23, 33, 18, 2, SchoolColors.metalDark)
  ..box(23, 50, 18, 2, SchoolColors.metalDark)
  ..box(31, 33, 2, 19, SchoolColors.metalDark);

/// The glass matches the panes that the floor's light is cut to.
void paintSunnyWindow(PixelPainter pixels) {
  pixels
    ..box(5, 8, 54, 36, SchoolColors.windowFrameShade)
    ..fade(7, 10, 50, 32, SchoolColors.sunGlare, SchoolColors.sunHaze)
    ..box(7, 33, 50, 9, SchoolColors.glassTrees.withValues(alpha: 0.55))
    ..disc(16, 33, 5, SchoolColors.glassTrees.withValues(alpha: 0.55))
    ..disc(35, 32, 7, SchoolColors.glassTrees.withValues(alpha: 0.55))
    ..disc(51, 34, 5, SchoolColors.glassTrees.withValues(alpha: 0.55));
  for (final x in const [5.0, 22.0, 38.0, 55.0]) {
    pixels
      ..box(x, 8, 4, 36, SchoolColors.windowFrame)
      ..box(x + 3, 8, 1, 36, SchoolColors.windowFrameShade);
  }
  for (final y in const [8.0, 19.0, 42.0]) {
    pixels
      ..box(5, y, 54, 2, SchoolColors.windowFrame)
      ..box(
        9,
        y + 2,
        46,
        1,
        SchoolColors.windowFrameShade.withValues(alpha: 0.6),
      );
  }
  pixels
    ..box(3, 44, 58, 3, SchoolColors.windowFrame)
    ..box(3, 47, 58, 1, SchoolColors.shadow.withValues(alpha: 0.3))
    ..box(51, 28, 2, 4, SchoolColors.metalDark);
}

enum _OnTop { nothing, box, cones, books }

void paintLockersA(PixelPainter pixels) =>
    _paintLockers(pixels, firstNumber: 101, openAt: 2, onTop: _OnTop.box);
void paintLockersB(PixelPainter pixels) =>
    _paintLockers(pixels, firstNumber: 117, openAt: 0, onTop: _OnTop.cones);
void paintLockersC(PixelPainter pixels) =>
    _paintLockers(pixels, firstNumber: 132, openAt: 3, onTop: _OnTop.books);
void paintLockersD(PixelPainter pixels) =>
    _paintLockers(pixels, firstNumber: 148, openAt: 1, onTop: _OnTop.nothing);

const double _lockerTop = 18;
const double _lockerWidth = 16;

/// A bank of four, with one door left open to hide behind. The numbers seed
/// the wear, so no two banks age alike.
void _paintLockers(
  PixelPainter pixels, {
  required int firstNumber,
  required int openAt,
  required _OnTop onTop,
}) {
  final random = math.Random(firstNumber);
  pixels
    ..box(0, 0, 64, _lockerTop, SchoolColors.hallCream)
    ..box(0, 0, 64, 2, SchoolColors.hallCreamShade)
    ..box(0, 2, 64, 1, SchoolColors.hallCreamLight)
    ..box(
      0,
      _lockerTop - 4,
      64,
      4,
      SchoolColors.hallCreamShade.withValues(alpha: 0.5),
    );
  _paintOnTop(pixels, onTop);
  pixels
    ..box(0, _lockerTop, 64, 46, SchoolColors.lockerShade)
    ..box(0, _lockerTop, 64, 2, SchoolColors.metalLight)
    ..box(0, _lockerTop + 2, 64, 1, SchoolColors.metalDark)
    ..box(0, 60, 64, 4, SchoolColors.metalDark)
    ..box(0, 60, 64, 1, SchoolColors.shadow);
  for (var locker = 0; locker < 4; locker++) {
    final x = locker * _lockerWidth;
    if (locker == openAt) {
      _paintOpenLocker(pixels, x);
    } else {
      _paintLockerDoor(pixels, x, firstNumber + locker, random);
    }
  }
}

void _paintOnTop(PixelPainter pixels, _OnTop onTop) {
  switch (onTop) {
    case _OnTop.nothing:
      break;
    case _OnTop.box:
      pixels
        ..box(8, 8, 17, 10, SchoolColors.cardboard)
        ..box(8, 8, 17, 2, SchoolColors.cardboardShade)
        ..box(15, 8, 3, 10, SchoolColors.paperShade.withValues(alpha: 0.7))
        ..box(24, 9, 1, 9, SchoolColors.cardboardShade);
    case _OnTop.cones:
      for (final x in const [38.0, 47.0]) {
        pixels
          ..shape([
            Offset(x + 3, 6),
            Offset(x + 5, 6),
            Offset(x + 8, 17),
            Offset(x, 17),
          ], SchoolColors.posterAmber)
          ..box(x + 1.5, 11, 5, 2, SchoolColors.paper)
          ..box(x - 1, 16, 10, 2, SchoolColors.playRedShade);
      }
    case _OnTop.books:
      pixels
        ..box(30, 15, 16, 3, SchoolColors.playBlue)
        ..box(31, 12, 14, 3, SchoolColors.playRed)
        ..box(33, 10, 13, 2, SchoolColors.posterAmber)
        ..box(30, 16, 16, 1, SchoolColors.paper)
        ..box(31, 13, 14, 1, SchoolColors.paper);
  }
}

void _paintLockerDoor(
  PixelPainter pixels,
  double x,
  int number,
  math.Random random,
) {
  final paint = Color.lerp(
    SchoolColors.locker,
    random.nextBool() ? SchoolColors.hallTeal : SchoolColors.lockerShade,
    random.nextDouble() * 0.22,
  )!;
  pixels
    ..box(x + 1, 22, 14, 37, paint)
    ..bevel(
      x + 1,
      22,
      14,
      37,
      light: SchoolColors.lockerLight,
      shade: SchoolColors.lockerShade,
    );
  for (final y in const [25.0, 27.0, 29.0, 53.0, 55.0]) {
    pixels
      ..box(x + 4, y, 8, 1, SchoolColors.shadow.withValues(alpha: 0.75))
      ..box(x + 4, y + 1, 8, 1, SchoolColors.lockerLight);
  }
  pixels
    ..box(x + 2, 32, 12, 7, SchoolColors.lockerLight)
    ..box(x + 2, 38, 12, 1, SchoolColors.lockerShade)
    ..text(x + 3, 33, '$number', SchoolColors.lockerInk)
    ..box(x + 11, 42, 2, 6, SchoolColors.metalLight)
    ..box(x + 11, 47, 2, 1, SchoolColors.metalDark);
  _wearLocker(pixels, x, random);
}

void _wearLocker(PixelPainter pixels, double x, math.Random random) {
  switch (random.nextInt(6)) {
    case 0:
      pixels
        ..box(x + 4, 43, 5, 5, SchoolColors.playYellow)
        ..box(x + 5, 44, 1, 1, SchoolColors.ink)
        ..box(x + 7, 44, 1, 1, SchoolColors.ink)
        ..box(x + 5, 46, 3, 1, SchoolColors.ink);
    case 1:
      pixels
        ..box(x + 3, 44, 6, 3, SchoolColors.playRed)
        ..box(x + 4, 45, 4, 1, SchoolColors.paper);
    case 2:
      pixels
        ..box(x + 10, 47, 3, 3, SchoolColors.brass)
        ..box(x + 10.5, 45, 2, 2, SchoolColors.metalDark)
        ..box(x + 11, 46, 1, 1, SchoolColors.locker);
    case 3:
      pixels
        ..box(x + 3, 41, 7, 2, SchoolColors.paper)
        ..box(
          x + 4,
          41.5,
          4,
          1,
          SchoolColors.posterNavy.withValues(alpha: 0.7),
        );
    case _:
      break;
  }
  final scratches = random.nextInt(3);
  for (var scratch = 0; scratch < scratches; scratch++) {
    final left = x + 3 + random.nextInt(7);
    final top = 40.0 + random.nextInt(11);
    for (var step = 0.0; step < 3; step++) {
      pixels.box(
        left + step,
        top + step,
        1,
        1,
        SchoolColors.lockerLight.withValues(alpha: 0.8),
      );
    }
  }
  if (random.nextInt(4) == 0) {
    pixels.box(x + 3, 50, 4, 2, SchoolColors.shadow.withValues(alpha: 0.18));
  }
}

void _paintOpenLocker(PixelPainter pixels, double x) {
  pixels
    ..box(x + 1, 22, 14, 37, SchoolColors.shadow)
    ..box(x + 1, 29, 10, 1, SchoolColors.metalDark)
    ..box(x + 3, 30, 1, 4, SchoolColors.metal)
    ..box(x + 2, 34, 4, 9, SchoolColors.sleeveShade)
    ..box(x + 2, 52, 8, 6, SchoolColors.woodGap)
    ..shape([
      Offset(x + 11, 22),
      Offset(x + 16, 20),
      Offset(x + 16, 61),
      Offset(x + 11, 59),
    ], SchoolColors.lockerLight)
    ..box(x + 11, 22, 1, 37, SchoolColors.white.withValues(alpha: 0.5))
    ..box(x + 15, 21, 1, 40, SchoolColors.lockerShade);
}

void paintSchoolDoor(PixelPainter pixels) => _paintDoor(pixels, '');
void paintHallDoor(PixelPainter pixels) => _paintDoor(pixels, 'HALL');
void paintLibraryDoor(PixelPainter pixels) => _paintDoor(pixels, 'LIBRARY');
void paintStaffDoor(PixelPainter pixels) => _paintDoor(pixels, 'STAFF');
void paintRoomOneDoor(PixelPainter pixels) => _paintDoor(pixels, 'ROOM 1');
void paintRoomTwoDoor(PixelPainter pixels) => _paintDoor(pixels, 'ROOM 2');
void paintHeadDoor(PixelPainter pixels) => _paintDoor(pixels, 'HEAD');

/// Double doors in their frame, under a plate that names the room.
void _paintDoor(PixelPainter pixels, String name) {
  pixels
    ..box(0, 0, 64, 64, SchoolColors.windowFrame)
    ..box(0, 0, 64, 1, SchoolColors.hallCreamShade)
    ..box(3, 10, 58, 1, SchoolColors.windowFrameShade)
    ..box(2, 0, 1, 64, SchoolColors.windowFrameShade)
    ..box(61, 0, 1, 64, SchoolColors.windowFrameShade);
  if (name.isNotEmpty) {
    final width = name.length * 4.0 + 5;
    pixels
      ..box(32 - width / 2, 1.5, width, 8, SchoolColors.ink)
      ..box(32 - width / 2, 1.5, width, 1, SchoolColors.metalDark)
      ..centredText(32, 3, name, SchoolColors.paper);
  }
  for (final (x, glass, plate) in const [(3.0, 17.0, 26.0), (32.0, 5.0, 1.0)]) {
    pixels
      ..box(x, 11, 29, 53, SchoolColors.doorWood)
      ..bevel(
        x,
        11,
        29,
        53,
        light: SchoolColors.doorWoodLight,
        shade: SchoolColors.doorWoodShade,
      )
      ..box(
        x + 5,
        13,
        1,
        38,
        SchoolColors.doorWoodShade.withValues(alpha: 0.35),
      )
      ..box(
        x + 22,
        20,
        1,
        30,
        SchoolColors.doorWoodLight.withValues(alpha: 0.4),
      )
      ..box(x + glass - 1, 15, 9, 26, SchoolColors.doorWoodShade)
      ..box(x + glass, 16, 7, 24, SchoolColors.glassFromOutside)
      ..box(x + glass + 1, 17, 2, 7, SchoolColors.glassReflection)
      ..box(x + plate, 33, 2, 9, SchoolColors.metalLight)
      ..box(x + plate, 41, 2, 1, SchoolColors.metalDark)
      ..box(x + 1, 55, 27, 8, SchoolColors.metal)
      ..box(x + 1, 55, 27, 1, SchoolColors.metalLight)
      ..box(x + 1, 62, 27, 1, SchoolColors.metalDark);
    for (var wire = 19.0; wire < 40; wire += 4) {
      pixels.box(
        x + glass,
        wire,
        7,
        1,
        SchoolColors.glassReflection.withValues(alpha: 0.35),
      );
    }
  }
  pixels.box(31.5, 11, 1, 53, SchoolColors.shadow);
}
