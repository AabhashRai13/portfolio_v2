import 'dart:math' as math;
import 'dart:ui';

import 'package:my_portfolio/features/neon_protocol/domain/entities/pickup_type.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/school_colors.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/sprite_brush.dart';

/// Width and height of one item frame.
const double itemFrameSize = 48;

const Corner _centre = (itemFrameSize / 2, itemFrameSize / 2);

/// The glow is white, for the renderer to colour.
enum ItemSprite {
  radio(_paintRadio),
  keys(_paintKeys),
  phone(_paintPhone),
  frontDoorKey(_paintFrontDoorKey),
  boltCutters(_paintBoltCutters),
  ball(_paintBall),
  marbles(_paintMarbles),
  duster(_paintDuster),
  spiltMarbles(_paintSpiltMarbles),
  openExit(_paintOpenExit),
  closedExit(_paintClosedExit),
  alarm(_paintAlarm),
  query(_paintQuery),
  stars(_paintStars),
  burst(_paintBurst),
  swoosh(_paintSwoosh),
  puff(_paintPuff, isOutlined: false),
  sweat(_paintSweat),
  stone(_paintStone),
  shadow(_paintShadow, isOutlined: false),
  glow(_paintGlow, isOutlined: false),
  landing(_paintLanding, isOutlined: false),
  aimDot(_paintAimDot, isOutlined: false);

  const ItemSprite(this._paint, {this.isOutlined = true});

  factory ItemSprite.of(PickupType type) => switch (type) {
    PickupType.radio => radio,
    PickupType.keys => keys,
    PickupType.phone => phone,
    PickupType.frontDoorKey => frontDoorKey,
    PickupType.boltCutters => boltCutters,
    PickupType.ball => ball,
    PickupType.marbles => marbles,
    PickupType.duster => duster,
  };

  final void Function(SpriteBrush brush) _paint;
  final bool isOutlined;

  /// Where it sits in the row of items.
  Rect get frame =>
      Rect.fromLTWH(index * itemFrameSize, 0, itemFrameSize, itemFrameSize);
}

void paintItems(SpriteSheet sheet) {
  for (final item in ItemSprite.values) {
    sheet.add(item.frame, item._paint, isOutlined: item.isOutlined);
  }
}

/// Stands over the head of a hunter who has noticed something.
void _paintAlarm(SpriteBrush brush) => brush
  ..plate(const [(19, 4), (29, 4), (27, 30), (21, 30)], SchoolColors.playYellow)
  ..disc(const (24, 39), 4.5, SchoolColors.playYellow)
  ..halo(_centre, 22, SchoolColors.playYellow, strength: 0.5);

/// Stands over the head of a hunter who is not sure what he has noticed.
void _paintQuery(SpriteBrush brush) {
  const hook = [
    (15.0, 13.0),
    (18.0, 7.0),
    (24.0, 5.0),
    (30.0, 7.0),
    (33.0, 13.0),
    (30.0, 19.0),
    (24.0, 24.0),
    (24.0, 30.0),
  ];
  for (var bend = 0; bend < hook.length - 1; bend++) {
    brush
      ..strut(hook[bend], hook[bend + 1], 6, SchoolColors.paintWhite)
      ..disc(hook[bend + 1], 3, SchoolColors.paintWhite);
  }
  brush
    ..disc(const (24, 39), 4.5, SchoolColors.paintWhite)
    ..halo(_centre, 22, SchoolColors.paintWhite, strength: 0.4);
}

/// Go round the head of a hunter whom a ball has knocked silly.
void _paintStars(SpriteBrush brush) {
  _paintStar(brush, const (11, 30), 8, SchoolColors.playYellow);
  _paintStar(brush, const (25, 14), 10, SchoolColors.paintWhite);
  _paintStar(brush, const (38, 31), 8, SchoolColors.playYellow);
  brush.halo(_centre, 22, SchoolColors.playYellow, strength: 0.35);
}

/// Shows for a moment where a ball lands on somebody.
void _paintBurst(SpriteBrush brush) {
  _paintStar(brush, _centre, 23, SchoolColors.playYellow, points: 9);
  _paintStar(brush, _centre, 15, SchoolColors.paintWhite, points: 9);
  brush.halo(_centre, 24, SchoolColors.white, strength: 0.7);
}

void _paintStar(
  SpriteBrush brush,
  Corner centre,
  double radius,
  Color color, {
  int points = 5,
}) {
  final (x, y) = centre;
  brush.plate([
    for (var corner = 0; corner < points * 2; corner++)
      (
        x + math.sin(corner * math.pi / points) * _reachOf(corner, radius),
        y - math.cos(corner * math.pi / points) * _reachOf(corner, radius),
      ),
  ], color);
}

double _reachOf(int corner, double radius) =>
    corner.isEven ? radius : radius * 0.45;

/// The arc that an arm leaves in the air as it throws.
void _paintSwoosh(SpriteBrush brush) {
  Corner on(double turn, double reach) => (
    24 + math.cos(turn) * reach,
    28 - math.sin(turn) * reach,
  );
  brush.plate([
    for (var step = 0; step <= 8; step++) on(0.3 + step * 0.3, 21),
    for (var step = 8; step >= 0; step--)
      on(0.3 + step * 0.3, 21 - 6 * math.sin(step * math.pi / 8)),
  ], SchoolColors.paintWhite);
}

/// One billow of the powder out of a fire extinguisher.
void _paintPuff(SpriteBrush brush) => brush
  ..disc(const (24, 27), 19, SchoolColors.enamelShade)
  ..disc(const (15, 30), 12, SchoolColors.enamelShade)
  ..disc(const (34, 31), 12, SchoolColors.enamelShade)
  ..disc(const (23, 24), 18, SchoolColors.enamelLight)
  ..disc(const (14, 27), 11, SchoolColors.enamelLight)
  ..disc(const (33, 27), 11, SchoolColors.enamelLight)
  ..disc(const (20, 19), 8, SchoolColors.white);

/// Flies off whoever runs for his life.
void _paintSweat(SpriteBrush brush) {
  for (final (x, y) in const [(13.0, 28.0), (30.0, 14.0), (38.0, 34.0)]) {
    brush
      ..plate([
        (x, y - 9),
        (x + 5, y),
        (x - 5, y),
      ], SchoolColors.glassFromInside)
      ..disc((x, y + 1), 5, SchoolColors.glassFromInside)
      ..disc((x - 2, y), 1.5, SchoolColors.white);
  }
}

/// On the floor where an aimed ball would come down.
void _paintLanding(SpriteBrush brush) => brush
  ..ring(_centre, 21, 15, SchoolColors.playYellow)
  ..disc(_centre, 5, SchoolColors.playYellow);

/// One of many along the way that it would take.
void _paintAimDot(SpriteBrush brush) =>
    brush.disc(_centre, 16, SchoolColors.paintWhite);

/// What a slingshot sends.
void _paintStone(SpriteBrush brush) => brush
  ..disc(_centre, 20, SchoolColors.metalDark)
  ..disc(const (22, 22), 15, SchoolColors.metal)
  ..disc(const (18, 17), 5, SchoolColors.metalLight);

void _paintRadio(SpriteBrush brush) {
  brush
    ..box(16, 2, 4, 16, SchoolColors.plasticLight)
    ..box(29, 9, 5, 6, SchoolColors.plasticLight)
    ..plate(const [
      (15, 14),
      (34, 14),
      (36, 17),
      (36, 43),
      (33, 46),
      (16, 46),
      (13, 43),
      (13, 17),
    ], SchoolColors.playYellow)
    ..box(32, 16, 4, 28, SchoolColors.playYellowShade)
    ..box(16, 17, 16, 9, SchoolColors.plastic)
    ..box(18, 19, 12, 5, SchoolColors.leafLight);
  for (var y = 30.0; y < 42; y += 3) {
    brush.box(17, y, 14, 2, SchoolColors.plastic);
  }
}

void _paintKeys(SpriteBrush brush) {
  brush.ring(const (24, 12), 10, 7, SchoolColors.metal);
  _paintKey(brush, const (17, 20), const (12, 42), SchoolColors.brass);
  _paintKey(brush, const (31, 20), const (37, 41), SchoolColors.metalLight);
  _paintKey(brush, const (24, 22), const (24, 45), SchoolColors.brassLight);
}

void _paintKey(SpriteBrush brush, Corner bow, Corner tip, Color color) {
  final (tipX, tipY) = tip;
  brush
    ..strut(bow, tip, 3.5, color)
    ..box(tipX, tipY - 3, 5, 2, color)
    ..box(tipX, tipY - 7, 4, 2, color)
    ..disc(bow, 5, color)
    ..disc(bow, 2, SchoolColors.outline);
}

void _paintPhone(SpriteBrush brush) => brush
  ..plate(const [
    (14, 3),
    (34, 3),
    (36, 5),
    (36, 43),
    (34, 45),
    (14, 45),
    (12, 43),
    (12, 5),
  ], SchoolColors.plastic)
  ..box(14, 7, 20, 33, SchoolColors.screenLight)
  ..box(14, 7, 20, 7, SchoolColors.playBlue)
  ..box(17, 18, 14, 3, SchoolColors.white)
  ..box(17, 24, 10, 3, SchoolColors.white)
  ..disc(const (24, 34), 4, SchoolColors.signGreen)
  ..box(21, 42, 6, 1, SchoolColors.plasticLight)
  ..halo(const (24, 23), 22, SchoolColors.screenLight, strength: 0.3);

void _paintFrontDoorKey(SpriteBrush brush) => brush
  ..box(22, 18, 5, 28, SchoolColors.brass)
  ..box(22, 18, 2, 28, SchoolColors.brassLight)
  ..box(27, 35, 8, 4, SchoolColors.brass)
  ..box(27, 41, 6, 4, SchoolColors.brass)
  ..box(27, 38, 8, 1, SchoolColors.brassShade)
  ..ring(const (24, 11), 10, 5, SchoolColors.brass)
  ..box(19, 21, 11, 2, SchoolColors.brassShade)
  ..strut(const (30, 14), const (39, 18), 1.5, SchoolColors.metalDark)
  ..plate(const [(36, 17), (43, 17), (45, 29), (36, 29)], SchoolColors.playRed)
  ..box(38, 21, 4, 4, SchoolColors.paintWhite);

void _paintBoltCutters(SpriteBrush brush) {
  void paintHalf() => brush
    ..strut(const (24, 20), const (14, 45), 5, SchoolColors.playRed)
    ..strut(const (15, 38), const (12, 46), 6, SchoolColors.plastic)
    ..plate(const [
      (24, 21),
      (18, 16),
      (17, 6),
      (21, 2),
      (22, 8),
      (24, 11),
    ], SchoolColors.metal)
    ..strut(const (18, 8), const (19, 15), 1, SchoolColors.metalLight);

  brush.flipped(24, paintHalf);
  paintHalf();
  brush
    ..disc(const (24, 19), 4, SchoolColors.metalDark)
    ..disc(const (24, 19), 1.5, SchoolColors.metalLight);
}

void _paintBall(SpriteBrush brush) =>
    paintFootball(brush, centre: _centre, radius: 22);

void paintFootball(
  SpriteBrush brush, {
  required Corner centre,
  required double radius,
}) {
  brush
    ..disc(centre, radius, SchoolColors.ballWhite)
    ..withinDisc(
      centre,
      radius,
      () => _paintFootballPatches(brush, centre, radius),
    );
}

void _paintFootballPatches(SpriteBrush brush, Corner centre, double radius) {
  final (x, y) = centre;
  Corner around(double turn, double reach) => (
    x + math.sin(turn) * radius * reach,
    y - math.cos(turn) * radius * reach,
  );
  brush
    ..plate([
      around(0.8, 1.2),
      around(1.6, 1.2),
      around(2.4, 1.2),
      around(3.4, 1.2),
      around(2.7, 0.72),
      around(1.7, 0.66),
    ], SchoolColors.ballShade)
    ..plate([
      for (var corner = 0; corner < 5; corner++)
        around(corner * 2 * math.pi / 5, 0.36),
    ], SchoolColors.ballPatch);
  for (var seam = 0; seam < 5; seam++) {
    final turn = seam * 2 * math.pi / 5;
    brush
      ..strut(
        around(turn, 0.3),
        around(turn, 0.8),
        radius * 0.07,
        SchoolColors.ballPatch,
      )
      ..plate([
        around(turn, 0.68),
        around(turn + 0.36, 0.86),
        around(turn + 0.3, 1.1),
        around(turn - 0.3, 1.1),
        around(turn - 0.36, 0.86),
      ], SchoolColors.ballPatch);
  }
}

/// A drawstring bag, with two that have got out of it.
void _paintMarbles(SpriteBrush brush) => brush
  ..plate(const [(17, 5), (31, 5), (29, 15), (19, 15)], SchoolColors.playBlue)
  ..plate(const [
    (15, 17),
    (33, 17),
    (40, 38),
    (35, 45),
    (13, 45),
    (8, 38),
  ], SchoolColors.playBlue)
  ..plate(const [
    (29, 17),
    (33, 17),
    (40, 38),
    (35, 45),
    (30, 45),
  ], SchoolColors.playBlueShade)
  ..box(16, 14, 16, 3, SchoolColors.paintYellow)
  ..disc(const (9, 42), 4.5, SchoolColors.playRed)
  ..disc(const (8, 41), 1.5, SchoolColors.white)
  ..disc(const (40, 43), 4, SchoolColors.playYellow)
  ..disc(const (39, 42), 1.3, SchoolColors.white);

/// A block of felt on a wooden back, white with chalk underneath.
void _paintDuster(SpriteBrush brush) => brush
  ..box(5, 13, 38, 10, SchoolColors.wood)
  ..box(5, 13, 38, 3, SchoolColors.woodLight)
  ..box(5, 23, 38, 13, SchoolColors.plastic)
  ..box(5, 23, 38, 3, SchoolColors.plasticLight)
  ..box(5, 32, 38, 4, SchoolColors.enamelLight)
  ..disc(const (11, 40), 3, SchoolColors.enamelLight)
  ..disc(const (24, 42), 2.5, SchoolColors.enamelLight)
  ..disc(const (37, 40), 3, SchoolColors.enamelLight);

/// A bagful all over the floor, from above.
void _paintSpiltMarbles(SpriteBrush brush) {
  const colors = [
    SchoolColors.playRed,
    SchoolColors.playBlue,
    SchoolColors.playYellow,
    SchoolColors.glassFromInside,
    SchoolColors.signGreen,
  ];
  const marbles = 14;
  const goldenAngle = 2.4;
  for (var marble = 0; marble < marbles; marble++) {
    final reach = 4 + 16 * math.sqrt(marble / marbles);
    final x = 24 + math.cos(marble * goldenAngle) * reach;
    final y = 24 + math.sin(marble * goldenAngle) * reach;
    brush
      ..disc((x, y), 2.6, colors[marble % colors.length])
      ..disc((x - 0.8, y - 0.8), 0.9, SchoolColors.white);
  }
}

void _paintOpenExit(SpriteBrush brush) {
  _paintExitSign(
    brush,
    face: SchoolColors.signGreen,
    edge: SchoolColors.signGreenLight,
    mark: SchoolColors.white,
  );
  brush.halo(_centre, 24, SchoolColors.signGreenLight, strength: 0.4);
}

void _paintClosedExit(SpriteBrush brush) => _paintExitSign(
  brush,
  face: SchoolColors.signUnlit,
  edge: SchoolColors.metalDark,
  mark: SchoolColors.signUnlitMark,
);

void _paintExitSign(
  SpriteBrush brush, {
  required Color face,
  required Color edge,
  required Color mark,
}) {
  brush
    ..box(8, 1, 2, 12, SchoolColors.metalDark)
    ..box(38, 1, 2, 12, SchoolColors.metalDark)
    ..box(2, 11, 44, 26, edge)
    ..box(4, 13, 40, 22, face)
    ..box(29, 15, 12, 19, mark)
    ..box(31, 17, 8, 17, face);
  _paintRunner(brush, mark);
}

void _paintRunner(SpriteBrush brush, Color mark) => brush
  ..disc(const (21, 17), 2.5, mark)
  ..strut(const (19, 20), const (16, 26), 4, mark)
  ..strut(const (19, 21), const (24, 24), 2, mark)
  ..strut(const (18, 21), const (12, 22), 2, mark)
  ..strut(const (16, 26), const (21, 29), 2.5, mark)
  ..strut(const (21, 28), const (20, 33), 2.5, mark)
  ..strut(const (16, 26), const (13, 31), 2.5, mark)
  ..strut(const (13, 30.5), const (8, 31), 2.5, mark);

void _paintShadow(SpriteBrush brush) {
  for (var radius = 23.0; radius > 4; radius -= 2) {
    brush.disc(_centre, radius, SchoolColors.shadow.withValues(alpha: 0.075));
  }
}

void _paintGlow(SpriteBrush brush) =>
    brush.halo(_centre, 24, SchoolColors.white, strength: 0.9);
