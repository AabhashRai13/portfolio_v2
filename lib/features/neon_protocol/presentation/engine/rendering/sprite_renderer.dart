import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_world.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/game_art.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/billboard.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/camera_view.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/distance_fog.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/furniture_renderer.dart';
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
    List<bool> wallsUnderRoof,
    int columns,
    double time, {
    FurnitureRenderer? furniture,
  }) {
    final fog = DistanceFog.of(world.level.theme);
    final columnWidth = size.width / columns;
    for (final sprite in _sprites.inSight(world, camera, time)) {
      if (!sprite.isFlat) furniture?.drawBeyond(canvas, sprite.depth);
      final first = math.max(0, (sprite.left / columnWidth).floor());
      final last = math.min(columns, (sprite.right / columnWidth).ceil());
      if (first >= last) continue;
      _runs.find(
        depth: depth,
        first: first,
        last: last,
        spriteDepth: sprite.depth - sprite.depthSlack,
      );
      final risesOverWalls = sprite.isProp;
      if (_runs.count == 0 && !risesOverWalls) continue;
      if (sprite.hasBody) {
        final addBody = sprite.isFaceDown ? _addFaceDown : _addRuns;
        addBody(_bodies, sprite, _runs, columnWidth, sprite.bodyTint(fog));
        if (risesOverWalls) {
          _addTopsOverWalls(
            _bodies,
            sprite,
            camera,
            depth,
            wallsUnderRoof,
            first: first,
            last: last,
            columnWidth: columnWidth,
            color: sprite.bodyTint(fog),
          );
        }
        _bodies.draw(canvas, _artOf(sprite), colorBlend: BlendMode.dstATop);
      }
      if (sprite.glow > 0) {
        _addRuns(_glows, sprite, _runs, columnWidth, sprite.glowTint(fog));
        _glows.draw(canvas, _art.spriteLight);
      }
    }
    furniture?.drawBeyond(canvas, 0);
  }

  Paint _artOf(Billboard sprite) {
    if (sprite.sheet case final sheet?) return sheet;
    final isShrunk = _isShrunk(sprite);
    return sprite.isProp
        ? _art.props(isShrunk: isShrunk)
        : _art.sprites(isShrunk: isShrunk);
  }

  static bool _isShrunk(Billboard sprite) =>
      sprite.height < sprite.frame.height;

  /// A wall hides only what is no taller than itself, so a tree behind one
  /// still shows above it, unless a ceiling meets the wall there.
  static void _addTopsOverWalls(
    QuadBatch batch,
    Billboard sprite,
    CameraView camera,
    Float32List depth,
    List<bool> wallsUnderRoof, {
    required int first,
    required int last,
    required double columnWidth,
    required int color,
  }) {
    final frame = sprite.frame;
    final texelsPerPixel = frame.width / sprite.width;
    final texelsPerRow = frame.height / sprite.height;
    for (var column = first; column < last && !batch.isFull; column++) {
      final isHidden = depth[column] <= sprite.depth - sprite.depthSlack;
      if (!isHidden || wallsUnderRoof[column]) continue;
      final wallTop = camera.wallTopAt(depth[column]);
      final bottom = math.min(wallTop, sprite.bottom);
      if (bottom <= sprite.top) continue;
      final left = math.max(sprite.left, column * columnWidth);
      final right = math.min(sprite.right, (column + 1) * columnWidth);
      batch.add(
        left,
        sprite.top,
        right,
        bottom,
        u0: frame.left + (left - sprite.left) * texelsPerPixel,
        v0: frame.top,
        u1: frame.left + (right - sprite.left) * texelsPerPixel,
        v1: frame.top + (bottom - sprite.top) * texelsPerRow,
        color: color,
      );
    }
  }

  /// A quarter turn puts the head at one side and the front at the bottom.
  static void _addFaceDown(
    QuadBatch batch,
    Billboard sprite,
    VisibleRuns runs,
    double columnWidth,
    int color,
  ) {
    final frame = sprite.frame;
    final (atLeft, atRight) = sprite.isMirrored
        ? (frame.top, frame.bottom)
        : (frame.bottom, frame.top);
    for (var run = 0; run < runs.count; run++) {
      final left = math.max(sprite.left, runs.startOf(run) * columnWidth);
      final right = math.min(sprite.right, runs.endOf(run) * columnWidth);
      double rowAt(double x) =>
          atLeft + (atRight - atLeft) * (x - sprite.left) / sprite.width;
      batch.add(
        left,
        sprite.top,
        right,
        sprite.bottom,
        u0: frame.left,
        v0: rowAt(left),
        u1: frame.left,
        v1: rowAt(right),
        uDown: frame.width,
        color: color,
        alongRow: true,
      );
    }
  }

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
