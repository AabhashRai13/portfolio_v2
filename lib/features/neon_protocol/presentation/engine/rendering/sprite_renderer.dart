import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_world.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/game_art.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/billboard.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/camera_view.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/distance_fog.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/level_sprites.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/quad_batch.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/render_detail.dart';

/// The stretches of columns from [first] up to [last] where no wall stands in
/// front of a sprite.
List<({int start, int end})> visibleRuns({
  required Float32List depth,
  required int first,
  required int last,
  required double spriteDepth,
}) {
  final runs = <({int start, int end})>[];
  int? start;
  for (var column = first; column < last; column++) {
    final isVisible = depth[column] > spriteDepth;
    if (isVisible) {
      start ??= column;
    } else if (start != null) {
      runs.add((start: start, end: column));
      start = null;
    }
  }
  if (start != null) runs.add((start: start, end: last));
  return runs;
}

/// Draws the hunters, the items and the exit sign, cut off where walls hide
/// them.
class SpriteRenderer {
  SpriteRenderer(this._art) : _sprites = LevelSprites(_art);

  final GameArt _art;
  final LevelSprites _sprites;
  final QuadBatch _bodies = QuadBatch(RenderDetail.high.rayCount);
  final QuadBatch _glows = QuadBatch(RenderDetail.high.rayCount);

  void render(
    Canvas canvas,
    Size size,
    GameWorld world,
    CameraView camera,
    Float32List depth,
    int columns,
    double time,
  ) {
    final fog = DistanceFog.of(world.level.theme);
    final columnWidth = size.width / columns;
    for (final sprite in _sprites.inSight(world, camera, time)) {
      final first = math.max(0, (sprite.left / columnWidth).floor());
      final last = math.min(columns, (sprite.right / columnWidth).ceil());
      if (first >= last) continue;
      final runs = visibleRuns(
        depth: depth,
        first: first,
        last: last,
        spriteDepth: sprite.depth - sprite.depthSlack,
      );
      if (runs.isEmpty) continue;
      if (sprite.hasBody) {
        _addRuns(_bodies, sprite, runs, columnWidth, sprite.bodyTint(fog));
        _bodies.draw(canvas, _artOf(sprite), colorBlend: BlendMode.dstATop);
      }
      if (sprite.glow > 0) {
        _addRuns(_glows, sprite, runs, columnWidth, sprite.glowTint(fog));
        _glows.draw(canvas, _art.spriteLight);
      }
    }
  }

  Paint _artOf(Billboard sprite) => switch (sprite.hunter) {
    final hunter? => _art.hunter(hunter),
    null when sprite.isProp => _art.props(isShrunk: _isShrunk(sprite)),
    null => _art.sprites(isShrunk: _isShrunk(sprite)),
  };

  static bool _isShrunk(Billboard sprite) =>
      sprite.height < sprite.frame.height;

  static void _addRuns(
    QuadBatch batch,
    Billboard sprite,
    List<({int start, int end})> runs,
    double columnWidth,
    int color,
  ) {
    final frame = sprite.frame;
    final isMirrored = sprite.isMirrored;
    final textureStart = isMirrored ? frame.right : frame.left;
    final texelsPerPixel =
        (isMirrored ? -frame.width : frame.width) / sprite.width;
    for (final run in runs) {
      final left = math.max(sprite.left, run.start * columnWidth);
      final right = math.min(sprite.right, run.end * columnWidth);
      batch.add(
        left,
        sprite.top,
        right,
        sprite.bottom,
        u0: textureStart + (left - sprite.left) * texelsPerPixel,
        v0: frame.top,
        u1: textureStart + (right - sprite.left) * texelsPerPixel,
        v1: frame.bottom,
        color: color,
      );
    }
  }
}
