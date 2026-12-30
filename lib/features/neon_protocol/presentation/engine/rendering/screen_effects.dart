import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_world.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/hunter.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/game_palette.dart';

/// Shows how close the hunters are to recognising the player, and from where,
/// and the water coming down while the sprinklers are on over his head.
class ScreenEffects {
  static const int _drops = 90;
  static const double _dropLength = 0.05;
  static const double _fallsPerSecond = 1.6;
  static const double _secondsOfHurt = 0.4;
  static const double _secondsOutOfDetention = 1.5;

  /// How dark the edges go when somebody who has not found the player is
  /// right on top of him, and how fast they then throb.
  static const double _dreadAtItsWorst = 0.5;
  static const double _slowestThrob = 5;
  static const double _quickestThrob = 11;

  static const double _arcRadius = 92;
  static const double _footfallRadius = 108;
  static const double _narrowestArc = 0.25;
  static const double _widestArc = 1.1;

  final Paint _stroke = Paint()..style = PaintingStyle.stroke;
  final Paint _aimPaint = Paint()..color = GamePalette.chalk;
  final Paint _aimEdgePaint = Paint()
    ..color = GamePalette.ink.withValues(alpha: 0.6);
  final Paint _edgePaint = Paint();
  final Paint _waterPaint = Paint()
    ..color = GamePalette.chalk.withValues(alpha: 0.4)
    ..strokeWidth = 1.5;
  final Float32List _water = Float32List(_drops * 4);
  final Paint _wash = Paint();
  Gradient? _edge;
  Size? _edgeSize;

  /// How far through a beat the dread is, and when it was last moved on.
  double _throb = 0;
  double _throbbedAt = 0;

  /// Whether the view is still coming back after a detention.
  static bool isDark(GameWorld world) =>
      world.secondsSinceDetention < _secondsOutOfDetention;

  /// The edges hold steady where the view [isStill].
  void render(
    Canvas canvas,
    Size size,
    GameWorld world, {
    bool isStill = false,
  }) {
    if (_isUnderSprinklers(world)) _drawWater(canvas, size, world.elapsed);
    _drawEdge(
      canvas,
      size,
      math.max(world.danger, _dreadOf(world, isStill: isStill)),
    );
    _washOver(
      canvas,
      size,
      GamePalette.alarm,
      strength: 0.4,
      since: world.player.secondsSinceHurt,
      seconds: _secondsOfHurt,
    );
    _washOver(
      canvas,
      size,
      GamePalette.ink,
      strength: 1,
      since: world.secondsSinceDetention,
      seconds: _secondsOutOfDetention,
    );
    canvas
      ..save()
      ..translate(size.width / 2, size.height / 2)
      ..scale(math.min(1.4, math.max(1, size.shortestSide / 500)));
    for (final hunter in world.hunters) {
      if (hunter.suspicion <= 0) continue;
      final towardsMan = hunter.position - world.player.position;
      _drawArc(canvas, world.player.bearingOf(towardsMan), hunter.suspicion);
    }
    for (final hunter in world.heardOnly) {
      if (hunter.suspicion > 0) continue;
      _drawFootfalls(canvas, world, hunter);
    }
    _drawAim(canvas);
    canvas.restore();
  }

  void dispose() {
    _edgePaint.shader = null;
    _edge?.dispose();
    _edge = null;
    _edgeSize = null;
  }

  /// A colour over the whole view, gone once [seconds] have passed [since]
  /// it came: red for a blow, black for being marched off.
  void _washOver(
    Canvas canvas,
    Size size,
    Color color, {
    required double strength,
    required double since,
    required double seconds,
  }) {
    if (since >= seconds) return;
    _wash.color = color.withValues(alpha: strength * (1 - since / seconds));
    canvas.drawRect(Offset.zero & size, _wash);
  }

  /// Closes in and throbs like a pulse as somebody comes near who does not
  /// know that the player is there.
  double _dreadOf(GameWorld world, {required bool isStill}) {
    final closeness = world.closeness;
    final isBesideThePoint =
        world.awareness == Awareness.chased || isDark(world);
    if (closeness <= 0 || isBesideThePoint) return 0;
    final rate = lerpDouble(_slowestThrob, _quickestThrob, closeness)!;
    final throb = isStill ? 0.8 : _throbAt(world.elapsed, rate: rate);
    return closeness * _dreadAtItsWorst * throb;
  }

  /// Moved on from where it was and not worked out from the clock, which a
  /// change of pace late in a level would send it leaping round.
  double _throbAt(double elapsed, {required double rate}) {
    final sinceLast = (elapsed - _throbbedAt).clamp(0, GameWorld.longestStep);
    _throbbedAt = elapsed;
    _throb = (_throb + rate * sinceLast) % (2 * math.pi);
    return 0.6 + 0.4 * math.sin(_throb);
  }

  static bool _isUnderSprinklers(GameWorld world) {
    final at = world.player.position;
    return world.haze.sprinklersAreOn &&
        world.grid.isRoofed(at.x.floor(), at.y.floor());
  }

  /// Each drop keeps to its own column and falls at its own speed.
  void _drawWater(Canvas canvas, Size size, double time) {
    for (var drop = 0; drop < _drops; drop++) {
      final x = (drop * 0.6180339887 % 1) * size.width;
      final speed = _fallsPerSecond * (0.7 + 0.6 * (drop * 0.3819 % 1));
      final y = ((drop * 0.7548 + time * speed) % 1) * size.height;
      _water
        ..[drop * 4] = x
        ..[drop * 4 + 1] = y
        ..[drop * 4 + 2] = x
        ..[drop * 4 + 3] = y + _dropLength * size.height;
    }
    canvas.drawRawPoints(PointMode.lines, _water, _waterPaint);
  }

  /// Three short strokes on the side that his steps come from, plainer the
  /// nearer he is.
  void _drawFootfalls(Canvas canvas, GameWorld world, Hunter hunter) {
    final towardsHim = hunter.position - world.player.position;
    final bearing = world.player.bearingOf(towardsHim) - math.pi / 2;
    final nearness = 1 - towardsHim.length / GameWorld.hearingRange;
    final color = hunter.profile.isStaff
        ? GamePalette.staff
        : GamePalette.alarm;
    for (var step = -1; step <= 1; step++) {
      canvas.drawArc(
        Rect.fromCircle(center: Offset.zero, radius: _footfallRadius),
        bearing + step * 0.12 - 0.04,
        0.08,
        false,
        _stroke
          ..color = color.withValues(
            alpha: lerpDouble(0.25, 0.9, nearness.clamp(0, 1)),
          )
          ..strokeWidth = 5,
      );
    }
  }

  void _drawArc(Canvas canvas, double bearing, double suspicion) {
    final sweep = lerpDouble(_narrowestArc, _widestArc, suspicion)!;
    final color = Color.lerp(
      GamePalette.pencil,
      GamePalette.alarm,
      suspicion,
    )!;
    for (final (tint, width) in [(GamePalette.ink, 11.0), (color, 6.0)]) {
      canvas.drawArc(
        Rect.fromCircle(center: Offset.zero, radius: _arcRadius),
        bearing - math.pi / 2 - sweep / 2,
        sweep,
        false,
        _stroke
          ..color = tint.withValues(alpha: math.min(1, 0.35 + suspicion))
          ..strokeWidth = width,
      );
    }
  }

  void _drawAim(Canvas canvas) => canvas
    ..drawCircle(Offset.zero, 3.4, _aimEdgePaint)
    ..drawCircle(Offset.zero, 2, _aimPaint);

  void _drawEdge(Canvas canvas, Size size, double danger) {
    if (danger <= 0) return;
    if (size != _edgeSize) {
      dispose();
      _edgeSize = size;
      _edgePaint.shader = _edge = _edgeGradient(size);
    }
    canvas.drawRect(
      Offset.zero & size,
      _edgePaint..color = GamePalette.ink.withValues(alpha: danger),
    );
  }

  static Gradient _edgeGradient(Size size) => Gradient.radial(
    size.center(Offset.zero),
    size.longestSide * 0.62,
    [
      GamePalette.ink.withValues(alpha: 0),
      GamePalette.ink.withValues(alpha: 0.25),
      GamePalette.ink,
    ],
    const [0.35, 0.65, 1],
  );
}
