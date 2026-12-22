import 'dart:math' as math;
import 'dart:ui';

import 'package:my_portfolio/features/neon_protocol/domain/entities/enemy_type.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/neon_palette.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/sprite_brush.dart';

/// Width and height of one robot frame. Every frame stands on the floor.
const double robotFrameSize = 96;

const double _centre = robotFrameSize / 2;
const double _floor = 94;

/// [stand] and [stride] alternate to walk, with every other stride mirrored.
enum RobotPose { stand, stride, attack, hurt, burst, shatter, wreck }

Rect robotFrame(EnemyType type, RobotPose pose) => Rect.fromLTWH(
  pose.index * robotFrameSize,
  type.index * robotFrameSize,
  robotFrameSize,
  robotFrameSize,
);

void paintRobots(SpriteSheet sheet) {
  for (final type in EnemyType.values) {
    final rimLight = NeonPalette.robotLight(type).withValues(alpha: 0.5);
    for (final pose in RobotPose.values) {
      sheet.add(
        robotFrame(type, pose),
        (brush) => _paintRobot(brush, type, pose),
        rimLight: rimLight,
      );
    }
  }
}

void _paintRobot(SpriteBrush brush, EnemyType type, RobotPose pose) {
  switch (pose) {
    case RobotPose.stand ||
        RobotPose.stride ||
        RobotPose.attack ||
        RobotPose.hurt:
      _paintWhole(brush, type, pose);
    case RobotPose.burst || RobotPose.shatter || RobotPose.wreck:
      _paintBreakUp(brush, type, pose);
  }
}

void _paintWhole(SpriteBrush brush, EnemyType type, RobotPose pose) =>
    switch (type) {
      EnemyType.scout => _paintScout(brush, pose),
      EnemyType.guardian => _paintGuardian(brush, pose),
      EnemyType.sentinel => _paintSentinel(brush, pose),
    };

/// A low hull slung between two tall, backward-bent legs.
void _paintScout(SpriteBrush brush, RobotPose pose) {
  final isAttacking = pose == RobotPose.attack;
  _paintScoutLeg(brush, lift: pose == RobotPose.stride ? 11 : 0);
  brush.flipped(_centre, () => _paintScoutLeg(brush, lift: 0));
  brush.moved(
    0,
    isAttacking ? 7 : 0,
    () {
      _paintScoutHull(brush);
      _paintScoutProngs(brush, areCharged: isAttacking);
      _paintScoutEye(brush, pose);
    },
    turn: pose == RobotPose.hurt ? 0.3 : 0,
    pivot: (_centre, 58),
  );
  brush.shade(_wholeFrame, top: 0, bottom: 0.45);
}

void _paintScoutLeg(SpriteBrush brush, {required double lift}) {
  final knee = (13.0, 27 - lift * 0.4);
  final ankle = (20.0, 84 - lift);
  brush
    ..strut((37, 52), knee, 9, NeonPalette.steelDark)
    ..strut((36, 49), (knee.$1, knee.$2 - 1), 4, NeonPalette.steelLight)
    ..strut(knee, ankle, 7, NeonPalette.steel)
    ..strut((knee.$1 - 2, knee.$2 + 4), (18, 82 - lift), 2, NeonPalette.ceramic)
    ..disc(knee, 6, NeonPalette.steelShadow)
    ..disc(knee, 4, NeonPalette.ceramic)
    ..lampDisc(knee, 1.5, NeonPalette.cyan)
    ..plate([
      (17, 82 - lift),
      (25, 82 - lift),
      (32, _floor - lift),
      (10, _floor - lift),
    ], NeonPalette.ceramicShade)
    ..box(10, 91 - lift, 22, 3, NeonPalette.steelShadow);
}

void _paintScoutHull(SpriteBrush brush) {
  brush.mirrored(_centre, () {
    brush
      ..plate([
        (49, 30),
        (37, 32),
        (24, 45),
        (28, 60),
        (39, 68),
        (49, 68),
      ], NeonPalette.ceramicShade)
      ..plate([(49, 30), (37, 32), (25, 45), (49, 42)], NeonPalette.ceramic)
      ..strut((38, 33), (34, 42), 2, NeonPalette.steelDark)
      ..plate([(49, 62), (33, 60), (39, 68), (49, 68)], NeonPalette.steelDark)
      ..plate([(49, 43), (29, 46), (33, 58), (49, 60)], NeonPalette.recess);
  });
  brush
    ..box(44, 25, 8, 6, NeonPalette.steelDark)
    ..strut((51, 27), (57, 12), 2, NeonPalette.steelLight)
    ..lamp(56, 10, 3, 3, NeonPalette.cyan);
}

void _paintScoutProngs(SpriteBrush brush, {required bool areCharged}) {
  final tip = areCharged ? (27.0, 76.0) : (41.0, 77.0);
  final elbow = areCharged ? (24.0, 66.0) : (38.0, 71.0);
  brush.mirrored(_centre, () {
    brush
      ..strut((38, 64), elbow, 5, NeonPalette.steelDark)
      ..strut(elbow, tip, 4, NeonPalette.ceramic);
    if (areCharged) brush.lampDisc(tip, 3, NeonPalette.cyanCore);
  });
  if (!areCharged) return;
  _paintSparkBetween(brush, tip, (robotFrameSize - tip.$1, tip.$2));
}

void _paintSparkBetween(SpriteBrush brush, Corner from, Corner to) {
  const kinks = [-4.0, 5.0, -5.0, 4.0, 0.0];
  brush.halo((_centre, from.$2), 26, NeonPalette.cyan, strength: 0.7);
  var last = from;
  for (var kink = 0; kink < kinks.length; kink++) {
    final along = (kink + 1) / kinks.length;
    final next = (
      from.$1 + (to.$1 - from.$1) * along,
      from.$2 + kinks[kink],
    );
    brush.lampStrut(last, next, 2, NeonPalette.cyanCore);
    last = next;
  }
}

void _paintScoutEye(SpriteBrush brush, RobotPose pose) {
  const eye = (_centre, 51.0);
  if (pose == RobotPose.hurt) {
    brush.lamp(39, 50, 18, 2, NeonPalette.cyanDim);
    return;
  }
  final isAttacking = pose == RobotPose.attack;
  brush
    ..halo(eye, isAttacking ? 24 : 18, NeonPalette.cyan)
    ..lampDisc(eye, isAttacking ? 8 : 6.5, NeonPalette.cyan)
    ..lampDisc(eye, isAttacking ? 5 : 3, NeonPalette.cyanCore);
}

/// A walking bulkhead: two slab shields around an exposed core.
void _paintGuardian(SpriteBrush brush, RobotPose pose) {
  final isAttacking = pose == RobotPose.attack;
  final isHurt = pose == RobotPose.hurt;
  final lift = pose == RobotPose.stride ? 8.0 : 0.0;
  _paintGuardianLeg(brush, lift: lift);
  brush
    ..flipped(_centre, () => _paintGuardianLeg(brush, lift: 0))
    ..moved(
      isHurt ? 2 : 0,
      isAttacking ? 7 : 0,
      () {
        _paintGuardianTorso(brush);
        _paintGuardianCore(brush, pose);
        _paintGuardianArm(brush, swing: -lift, isRaised: isAttacking);
        brush.flipped(
          _centre,
          () => _paintGuardianArm(
            brush,
            swing: lift,
            isRaised: isAttacking,
          ),
        );
      },
      turn: isHurt ? -0.11 : 0,
      pivot: (_centre, 76),
    )
    ..shade(_wholeFrame, top: 0, bottom: 0.45);
}

void _paintGuardianLeg(SpriteBrush brush, {required double lift}) => brush
  ..box(32, 68 - lift / 2, 11, 18, NeonPalette.graphite)
  ..box(33, 70 - lift / 2, 3, 14, NeonPalette.graphiteLight)
  ..plate([
    (29, 80 - lift),
    (43, 80 - lift),
    (46, _floor - lift),
    (23, _floor - lift),
  ], NeonPalette.steel)
  ..box(24, 90 - lift, 22, 4, NeonPalette.steelShadow);

void _paintGuardianTorso(SpriteBrush brush) {
  brush.mirrored(_centre, () {
    brush
      ..plate([
        (49, 20),
        (35, 22),
        (28, 40),
        (34, 66),
        (40, 74),
        (49, 74),
      ], NeonPalette.graphite)
      ..plate([(49, 20), (35, 22), (32, 28), (49, 27)], NeonPalette.steelLight)
      ..plate([(49, 62), (35, 62), (40, 74), (49, 74)], NeonPalette.steelDark)
      ..box(41, 64, 8, 2, NeonPalette.steelLight)
      ..box(42, 69, 7, 2, NeonPalette.steelLight);
  });
  brush
    ..plate([(40, 12), (56, 12), (59, 22), (37, 22)], NeonPalette.steelDark)
    ..box(40, 11, 16, 2, NeonPalette.steelEdge)
    ..box(39, 15, 18, 4, NeonPalette.recess)
    ..lamp(41, 16, 14, 2, NeonPalette.red);
}

void _paintGuardianCore(SpriteBrush brush, RobotPose pose) {
  const core = (_centre, 46.0);
  final isAttacking = pose == RobotPose.attack;
  brush
    ..disc(core, 14, NeonPalette.steelLight)
    ..disc(core, 12, NeonPalette.recess);
  if (pose == RobotPose.hurt) {
    brush.lampRing(core, 9, 7, NeonPalette.redDim);
    return;
  }
  brush
    ..halo(core, isAttacking ? 34 : 24, NeonPalette.red, strength: 0.7)
    ..lampDisc(core, isAttacking ? 11 : 9, NeonPalette.red)
    ..lampDisc(core, isAttacking ? 7 : 4, NeonPalette.redCore);
  for (final y in const [41.0, 50.0]) {
    brush.box(38, y, 20, 1, NeonPalette.steelShadow);
  }
}

void _paintGuardianArm(
  SpriteBrush brush, {
  required double swing,
  required bool isRaised,
}) => brush.moved(
  0,
  swing / 2,
  () {
    _paintGuardianFist(brush, isRaised: isRaised);
    _paintGuardianSlab(brush);
  },
  turn: isRaised ? 0.12 : 0,
  pivot: (33, 40),
);

void _paintGuardianFist(SpriteBrush brush, {required bool isRaised}) {
  final top = isRaised ? -2.0 : 60.0;
  brush
    ..strut(
      (16, isRaised ? 20 : 50),
      (15, isRaised ? 6 : 64),
      9,
      NeonPalette.graphite,
    )
    ..plate([
      (6, top + 3),
      (9, top),
      (23, top),
      (26, top + 3),
      (26, top + 17),
      (5, top + 17),
    ], NeonPalette.steel)
    ..box(8, top + 1, 15, 3, NeonPalette.steelEdge)
    ..box(6, top + 8, 20, 2, NeonPalette.steelShadow)
    ..box(6, top + 13, 20, 2, NeonPalette.steelShadow);
}

void _paintGuardianSlab(SpriteBrush brush) => brush
  ..plate([
    (35, 15),
    (15, 16),
    (5, 27),
    (5, 48),
    (12, 58),
    (25, 58),
    (32, 48),
    (31, 30),
  ], NeonPalette.oxide)
  ..plate([(35, 15), (15, 16), (5, 27), (32, 24)], NeonPalette.oxideLight)
  ..plate([(5, 48), (12, 58), (25, 58), (32, 48)], NeonPalette.oxideShade)
  ..box(9, 30, 19, 14, NeonPalette.oxideShade)
  ..box(10, 31, 17, 12, NeonPalette.oxide)
  ..strut((12, 43), (20, 31), 3, NeonPalette.ceramic)
  ..strut((19, 43), (27, 31), 3, NeonPalette.ceramic)
  ..box(8, 26, 2, 2, NeonPalette.steelEdge)
  ..box(28, 26, 2, 2, NeonPalette.steelEdge)
  ..lamp(12, 51, 12, 2, NeonPalette.red);

/// A turret hanging inside a hovering ring.
void _paintSentinel(SpriteBrush brush, RobotPose pose) {
  final isAttacking = pose == RobotPose.attack;
  brush
    ..moved(
      0,
      0,
      () {
        _paintSentinelKeel(brush, isDamaged: pose == RobotPose.hurt);
        _paintSentinelRing(brush, pose);
        _paintSentinelPod(brush, pose, reach: isAttacking ? 2 : 0);
      },
      turn: pose == RobotPose.hurt ? 0.35 : 0,
      pivot: _ringCentre,
    )
    ..shade(_wholeFrame, top: 0, bottom: 0.5);
}

const Corner _ringCentre = (_centre, 38);

void _paintSentinelKeel(SpriteBrush brush, {required bool isDamaged}) {
  brush
    ..plate([(40, 50), (56, 50), (54, 74), (42, 74)], NeonPalette.graphite)
    ..plate([(40, 66), (56, 66), (51, 86), (45, 86)], NeonPalette.sandShade)
    ..box(42, 70, 12, 2, NeonPalette.steelShadow)
    ..box(43, 75, 10, 2, NeonPalette.steelShadow);
  if (isDamaged) return;
  brush
    ..halo((_centre, 87), 14, NeonPalette.amber, strength: 0.55)
    ..lamp(45, 85, 6, 3, NeonPalette.amberCore);
}

void _paintSentinelRing(SpriteBrush brush, RobotPose pose) {
  final isSpun = pose == RobotPose.stride;
  final isAttacking = pose == RobotPose.attack;
  brush
    ..strut((14, 38), (82, 38), 5, NeonPalette.graphiteLight)
    ..ring(_ringCentre, 34, 25, NeonPalette.sand)
    ..ring(_ringCentre, 28, 25, NeonPalette.sandShade)
    ..ring(_ringCentre, 35, 33, NeonPalette.graphiteLight);
  for (var clamp = 0; clamp < 6; clamp++) {
    _onRing(brush, (clamp + (isSpun ? 0.5 : 0)) / 6, () {
      brush
        ..box(43, 2, 10, 13, NeonPalette.graphite)
        ..box(44, 3, 8, 2, NeonPalette.graphiteLight)
        ..lamp(
          45,
          7,
          6,
          3,
          pose == RobotPose.hurt ? NeonPalette.ember : NeonPalette.amber,
        );
      if (isAttacking) brush.halo((_centre, 8), 9, NeonPalette.amber);
    });
  }
}

void _onRing(SpriteBrush brush, double turn, void Function() paint) =>
    brush.moved(0, 0, paint, turn: turn * 2 * math.pi, pivot: _ringCentre);

void _paintSentinelPod(
  SpriteBrush brush,
  RobotPose pose, {
  required double reach,
}) {
  brush
    ..disc(_ringCentre, 17 + reach, NeonPalette.graphiteLight)
    ..disc((_centre, 40), 15 + reach, NeonPalette.graphite)
    ..disc(_ringCentre, 12 + reach, NeonPalette.steelEdge)
    ..disc(_ringCentre, 10 + reach, NeonPalette.recess);
  if (pose == RobotPose.hurt) {
    brush
      ..lampStrut((42, 32), (54, 44), 2, NeonPalette.ember)
      ..lampStrut((54, 33), (46, 38), 2, NeonPalette.ember);
    return;
  }
  brush
    ..halo(_ringCentre, 20 + reach * 6, NeonPalette.amber, strength: 0.7)
    ..lampDisc(_ringCentre, 7 + reach * 2, NeonPalette.amber)
    ..lampDisc(_ringCentre, 3.5 + reach * 2, NeonPalette.amberCore);
}

const Rect _wholeFrame = Rect.fromLTWH(0, 0, robotFrameSize, robotFrameSize);

typedef _BreakUp = ({double spread, double fall, double spin, double size});

const _breakUps = <RobotPose, _BreakUp>{
  RobotPose.burst: (spread: 0.02, fall: 0, spin: 0.18, size: 0.88),
  RobotPose.shatter: (spread: 0.05, fall: 3, spin: 0.8, size: 0.5),
};

/// Every robot breaks along the same jagged grid, so its own armour is what
/// flies apart.
void _paintBreakUp(SpriteBrush brush, EnemyType type, RobotPose pose) {
  final light = NeonPalette.robotLight(type);
  final centre = (_centre, type == EnemyType.scout ? 52.0 : 44.0);
  for (final shard in _shardsOf(type)) {
    final (dx, dy, spin, size) = pose == RobotPose.wreck
        ? shard.onFloor()
        : shard.thrownFrom(centre, _breakUps[pose]!);
    brush.moved(
      dx,
      dy,
      () => brush.within(
        shard.corners,
        () => _paintWhole(brush, type, RobotPose.hurt),
      ),
      turn: spin,
      pivot: shard.centre,
      size: size,
    );
  }
  switch (pose) {
    case RobotPose.burst:
      brush
        ..halo(centre, 40, light, strength: 0.5)
        ..halo(centre, 22, NeonPalette.ember, strength: 0.9)
        ..lampDisc(centre, 5, NeonPalette.amberCore);
    case RobotPose.shatter:
      brush
        ..halo(centre, 44, NeonPalette.ember)
        ..halo((_centre, 80), 30, light, strength: 0.4);
    case _:
      brush
        ..halo((_centre, 79), 16, NeonPalette.ember)
        ..lamp(38, 88, 4, 1, NeonPalette.ember)
        ..lamp(52, 85, 3, 1, NeonPalette.amber)
        ..lamp(61, 90, 4, 1, NeonPalette.ember);
  }
}

const int _shardColumns = 4;
const int _shardRows = 4;

List<_Shard> _shardsOf(EnemyType type) {
  final random = math.Random(7 + type.index);
  const width = robotFrameSize / _shardColumns;
  const height = robotFrameSize / _shardRows;
  Corner jittered(int column, int row) => (
    column * width + _jitter(random, column, _shardColumns),
    row * height + _jitter(random, row, _shardRows),
  );
  final corners = [
    for (var row = 0; row <= _shardRows; row++)
      [
        for (var column = 0; column <= _shardColumns; column++)
          jittered(column, row),
      ],
  ];
  return [
    for (var row = 0; row < _shardRows; row++)
      for (var column = 0; column < _shardColumns; column++)
        _Shard(
          [
            corners[row][column],
            corners[row][column + 1],
            corners[row + 1][column + 1],
            corners[row + 1][column],
          ],
          spin: random.nextDouble() * 2 - 1,
        ),
  ];
}

double _jitter(math.Random random, int line, int lineCount) =>
    line == 0 || line == lineCount ? 0 : (random.nextDouble() - 0.5) * 14;

class _Shard {
  const _Shard(this.corners, {required this.spin});

  final List<Corner> corners;
  final double spin;

  Corner get centre => (
    corners.map((corner) => corner.$1).reduce((a, b) => a + b) / corners.length,
    corners.map((corner) => corner.$2).reduce((a, b) => a + b) / corners.length,
  );

  (double dx, double dy, double spin, double size) thrownFrom(
    Corner origin,
    _BreakUp breakUp,
  ) {
    final (x, y) = centre;
    return (
      (x - origin.$1) * breakUp.spread,
      (y - origin.$2) * breakUp.spread + breakUp.fall,
      spin * breakUp.spin,
      breakUp.size,
    );
  }

  (double dx, double dy, double spin, double size) onFloor() {
    final (x, y) = centre;
    final pile = 87 - y * 0.12;
    return ((_centre - x) * 0.12, pile - y, spin * 2.2, 0.72);
  }
}
