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

/// The stretches of columns where no wall stands in front of a sprite. One
/// instance serves every sprite of a frame.
class VisibleRuns {
  static const int _none = -1;

  /// Two edges for each run, and at most every other column starts one.
  final Int32List _edges = Int32List(RenderDetail.high.rayCount + 2);
  int _count = 0;

  int get count => _count;

  int startOf(int run) => _edges[run * 2];

  int endOf(int run) => _edges[run * 2 + 1];

  /// Looks at the columns from [first] up to [last].
  void find({
    required Float32List depth,
    required int first,
    required int last,
    required double spriteDepth,
  }) {
    _count = 0;
    var start = _none;
    for (var column = first; column < last; column++) {
      final isVisible = depth[column] > spriteDepth;
      if (isVisible && start == _none) start = column;
      if (isVisible || start == _none) continue;
      _add(start, column);
      start = _none;
    }
    if (start != _none) _add(start, last);
  }

  void _add(int start, int end) {
    _edges[_count * 2] = start;
    _edges[_count * 2 + 1] = end;
    _count++;
  }
}

/// Draws the hunters, the items and the exit sign, cut off where walls hide
/// them.
class SpriteRenderer {
  SpriteRenderer(this._art) : _sprites = LevelSprites(_art);

  final GameArt _art;
  final LevelSprites _sprites;
  final QuadBatch _bodies = QuadBatch(RenderDetail.high.rayCount);
  final QuadBatch _glows = QuadBatch(RenderDetail.high.rayCount);
  final VisibleRuns _runs = VisibleRuns();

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
      _runs.find(
        depth: depth,
        first: first,
        last: last,
        spriteDepth: sprite.depth,
      );
      if (_runs.count == 0) continue;
      if (sprite.hasBody) {
        _addRuns(_bodies, sprite, _runs, columnWidth, sprite.bodyTint(fog));
        _bodies.draw(canvas, _artOf(sprite), colorBlend: BlendMode.dstATop);
      }
      if (sprite.glow > 0) {
        _addRuns(_glows, sprite, _runs, columnWidth, sprite.glowTint(fog));
        _glows.draw(canvas, _art.spriteLight);
      }
    }
  }

  Paint _artOf(Billboard sprite) =>
      sprite.sheet ?? _art.sprites(isShrunk: _isShrunk(sprite));

  static bool _isShrunk(Billboard sprite) =>
      sprite.height < sprite.frame.height;

  static void _addRuns(
    QuadBatch batch,
    Billboard sprite,
    VisibleRuns runs,
    double columnWidth,
    int color,
  ) {
    final frame = sprite.frame;
    final isMirrored = sprite.isMirrored;
    final textureStart = isMirrored ? frame.right : frame.left;
    final texelsPerPixel =
        (isMirrored ? -frame.width : frame.width) / sprite.width;
    for (var run = 0; run < runs.count; run++) {
      final left = math.max(sprite.left, runs.startOf(run) * columnWidth);
      final right = math.min(sprite.right, runs.endOf(run) * columnWidth);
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
