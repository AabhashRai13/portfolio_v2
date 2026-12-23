import 'dart:math' as math;
import 'dart:ui';

import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_world.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/game_palette.dart';

/// Shows how close the hunters are to recognising the player, and from where.
class ScreenEffects {
  static const double _arcRadius = 92;
  static const double _narrowestArc = 0.25;
  static const double _widestArc = 1.1;

  final Paint _stroke = Paint()..style = PaintingStyle.stroke;
  final Paint _aimPaint = Paint()..color = GamePalette.chalk;
  final Paint _aimEdgePaint = Paint()
    ..color = GamePalette.ink.withValues(alpha: 0.6);
  final Paint _edgePaint = Paint();
  Gradient? _edge;
  Size? _edgeSize;

  void render(Canvas canvas, Size size, GameWorld world) {
    _drawEdge(canvas, size, world.danger);
    canvas
      ..save()
      ..translate(size.width / 2, size.height / 2)
      ..scale(math.min(1.4, math.max(1, size.shortestSide / 500)));
    for (final hunter in world.hunters) {
      if (hunter.suspicion <= 0) continue;
      final towardsMan = hunter.position - world.player.position;
      _drawArc(canvas, world.player.bearingOf(towardsMan), hunter.suspicion);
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
