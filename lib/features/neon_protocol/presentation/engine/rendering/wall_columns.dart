import 'dart:ui';

import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/quad_batch.dart';

/// Upright strips cut from the wall textures, with the haze in front of them,
/// which leaves out whatever the texture leaves see-through.
class WallColumns {
  WallColumns(int capacity)
    : _lit = QuadBatch(capacity),
      _hazy = QuadBatch(capacity);

  final QuadBatch _lit;
  final QuadBatch _hazy;

  /// One column of the texture, from [v] at the top [down] by so many rows.
  void add(
    double left,
    double top,
    double right,
    double bottom, {
    required double u,
    required double v,
    required int light,
    required int haze,
    double down = 64,
  }) {
    for (final (batch, color) in [(_lit, light), (_hazy, haze)]) {
      batch.add(
        left,
        top,
        right,
        bottom,
        u0: u,
        v0: v,
        u1: u,
        v1: v + down,
        color: color,
      );
    }
  }

  /// A strip that lies level, between two points of the texture.
  void addLevel(
    double left,
    double top,
    double right,
    double bottom, {
    required Offset far,
    required Offset near,
    required int light,
    required int haze,
  }) {
    for (final (batch, color) in [(_lit, light), (_hazy, haze)]) {
      batch.add(
        left,
        top,
        right,
        bottom,
        u0: far.dx,
        v0: far.dy,
        u1: far.dx,
        v1: far.dy,
        uDown: near.dx - far.dx,
        vDown: near.dy - far.dy,
        color: color,
        alongRow: true,
      );
    }
  }

  void draw(Canvas canvas, Paint walls) {
    _lit.draw(canvas, walls);
    _hazy.draw(canvas, walls, colorBlend: BlendMode.dstIn);
  }
}
