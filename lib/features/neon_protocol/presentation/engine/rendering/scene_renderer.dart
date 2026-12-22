import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:my_portfolio/features/neon_protocol/domain/entities/level_definition.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/tile_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/level_grid.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/ray_caster.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/game_art.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/neon_palette.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/wall_textures.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/camera_view.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/quad_batch.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/render_detail.dart';

const double _viewDistance = 24;
const double _fogDensity = 0.16;

// Lower than the fog's, so neon still burns where its wall has faded.
const double _glowFogDensity = 0.07;

/// Draws the walls, floor and ceiling of a level as the player sees them.
class SceneRenderer {
  SceneRenderer(this._art);

  static const double _sideWallBrightness = 0.78;
  static const double _wallFramesPerSecond = 2.5;

  /// Rows are split so that neon light can vary across the screen.
  static const int _rowSegments = 12;

  final GameArt _art;
  final Float32List _depth = Float32List(RenderDetail.high.rayCount);
  final QuadBatch _walls = QuadBatch(RenderDetail.high.rayCount);
  final QuadBatch _wallBacking = QuadBatch(RenderDetail.high.rayCount);
  final QuadBatch _wallGlow = QuadBatch(RenderDetail.high.rayCount);
  final QuadBatch _rows = QuadBatch(RenderDetail.high.floorRows * _rowSegments);
  final Paint _fogPaint = Paint();
  final Paint _untexturedPaint = Paint()..color = const Color(0xFFFFFFFF);
  final RayHit _hit = RayHit();

  LevelGrid? _litGrid;
  late _NeonLight _light;

  /// Distance to the wall in each column, infinite where there is none.
  Float32List get depth => _depth;

  void render(
    Canvas canvas,
    Size size,
    LevelGrid grid,
    CameraView camera,
    RenderDetail detail,
    LevelTheme theme,
    double time,
  ) {
    if (!identical(grid, _litGrid)) {
      _light = _NeonLight.of(grid);
      _litGrid = grid;
    }
    _fogPaint.color = NeonPalette.fog(theme);
    canvas.drawRect(Offset.zero & size, _fogPaint);
    _addRows(size.width, size.height, camera, detail.floorRows);
    _rows.draw(canvas, _art.floor(theme));
    _addRows(size.width, 0, camera, detail.floorRows);
    _rows.draw(canvas, _art.ceiling(theme));
    _addWalls(size.width, grid, camera, detail.rayCount, time);
    _wallBacking.draw(canvas, _untexturedPaint);
    _walls.draw(canvas, _art.walls);
    _wallGlow.draw(canvas, _art.wallGlow);
  }

  /// Fills the screen between the horizon and [screenEdge], its top for the
  /// ceiling or its bottom for the floor.
  void _addRows(
    double width,
    double screenEdge,
    CameraView camera,
    int rowCount,
  ) {
    final rowHeight = (screenEdge - camera.horizon) / rowCount;
    for (var row = 0; row < rowCount; row++) {
      final fromHorizon = rowHeight.abs() * (row + 0.5);
      final distance = 0.5 * camera.focalLength / fromHorizon;
      if (distance > _viewDistance) continue;
      final depthSpan = distance / (row + 0.5);
      _addRow(
        width,
        camera.horizon + rowHeight * row,
        camera.horizon + rowHeight * (row + 1),
        camera,
        distance,
        depthSpan,
      );
    }
  }

  /// Shifting the texture by the row's [depthSpan] tells the GPU how much floor
  /// each pixel covers, so far rows are smoothed instead of shimmering.
  void _addRow(
    double width,
    double farEdge,
    double nearEdge,
    CameraView camera,
    double distance,
    double depthSpan,
  ) {
    final alpha = _fogAlpha(distance);
    final reach = distance * camera.planeHalfWidth;
    final towardsEyeX = -camera.forwardX * depthSpan;
    final towardsEyeY = -camera.forwardY * depthSpan;
    final stepX = camera.rightX * reach * 2 / _rowSegments;
    final stepY = camera.rightY * reach * 2 / _rowSegments;
    var worldX = camera.x + camera.forwardX * distance - camera.rightX * reach;
    var worldY = camera.y + camera.forwardY * distance - camera.rightY * reach;
    var color = _light.colorAt(worldX, worldY, alpha: alpha);
    for (var segment = 0; segment < _rowSegments; segment++) {
      final nextX = worldX + stepX;
      final nextY = worldY + stepY;
      final nextColor = _light.colorAt(nextX, nextY, alpha: alpha);
      _rows.add(
        width * segment / _rowSegments,
        farEdge,
        width * (segment + 1) / _rowSegments,
        nearEdge,
        u0: (worldX - towardsEyeX / 2) * textureSize,
        v0: (worldY - towardsEyeY / 2) * textureSize,
        u1: (nextX - towardsEyeX / 2) * textureSize,
        v1: (nextY - towardsEyeY / 2) * textureSize,
        uDown: towardsEyeX * textureSize,
        vDown: towardsEyeY * textureSize,
        color: color,
        rightColor: nextColor,
        alongRow: true,
      );
      worldX = nextX;
      worldY = nextY;
      color = nextColor;
    }
  }

  void _addWalls(
    double width,
    LevelGrid grid,
    CameraView camera,
    int rayCount,
    double time,
  ) {
    final frame = (time * _wallFramesPerSecond).floor();
    for (var column = 0; column < rayCount; column++) {
      final across =
          camera.planeHalfWidth * (2 * (column + 0.5) / rayCount - 1);
      final dirX = camera.forwardX + camera.rightX * across;
      final dirY = camera.forwardY + camera.rightY * across;
      final isWall = castRay(grid, camera.x, camera.y, dirX, dirY, _hit);
      _depth[column] = isWall ? _hit.distance : double.infinity;
      if (!isWall) continue;
      _addWallColumn(
        width * column / rayCount,
        width * (column + 1) / rayCount,
        camera,
        dirX,
        dirY,
        frame,
      );
    }
  }

  void _addWallColumn(
    double left,
    double right,
    CameraView camera,
    double dirX,
    double dirY,
    int frame,
  ) {
    final distance = _hit.distance;
    final halfHeight = camera.focalLength / distance / 2;
    final top = camera.horizon - halfHeight;
    final bottom = camera.horizon + halfHeight;
    final u = wallAtlasU(
      _hit.tile,
      frame: frame + _hit.cellX + _hit.cellY,
      along: _alongAsSeen(dirX, dirY),
    );
    _wallBacking.add(
      left,
      top,
      right,
      bottom,
      u0: 0,
      v0: 0,
      u1: 0,
      v1: 0,
      color: _fogPaint.color.toARGB32(),
    );
    _walls.add(
      left,
      top,
      right,
      bottom,
      u0: u,
      v0: 0,
      u1: u,
      v1: textureSize,
      color: _light.colorAt(
        camera.x + dirX * distance,
        camera.y + dirY * distance,
        alpha: _fogAlpha(distance),
        brightness: _hit.crossedVertical ? _sideWallBrightness : 1,
      ),
    );
    if (!wallGlows(_hit.tile)) return;
    _wallGlow.add(
      left,
      top,
      right,
      bottom,
      u0: u,
      v0: 0,
      u1: u,
      v1: textureSize,
      color: _argb(math.exp(-_glowFogDensity * distance), 1, 1, 1),
    );
  }

  /// [RayHit.textureU] follows the map axes, which run right to left on the
  /// two faces seen while looking towards -x or +y.
  double _alongAsSeen(double dirX, double dirY) {
    final isMirrored = _hit.crossedVertical ? dirX < 0 : dirY > 0;
    return isMirrored ? 1 - _hit.textureU : _hit.textureU;
  }

  static double _fogAlpha(double distance) => math.exp(-_fogDensity * distance);
}

/// How much cyan and red light reaches each cell from the walls around it.
class _NeonLight {
  _NeonLight.of(LevelGrid grid)
    : _width = grid.width,
      _height = grid.height,
      _cyan = _strengths(grid, TileType.neonWall),
      _red = _strengths(grid, TileType.hazardWall);

  static const int _reach = 3;
  static const double _ambient = 0.66;

  final int _width;
  final int _height;
  final Float32List _cyan;
  final Float32List _red;

  static Float32List _strengths(LevelGrid grid, TileType source) {
    final strengths = Float32List(grid.width * grid.height);
    for (var y = 0; y < grid.height; y++) {
      for (var x = 0; x < grid.width; x++) {
        strengths[y * grid.width + x] = _strengthAt(grid, x, y, source);
      }
    }
    return strengths;
  }

  static double _strengthAt(LevelGrid grid, int x, int y, TileType source) {
    var strongest = 0.0;
    for (var dy = -_reach; dy <= _reach; dy++) {
      for (var dx = -_reach; dx <= _reach; dx++) {
        if (grid.tileAt(x + dx, y + dy) != source) continue;
        final distance = math.sqrt(dx * dx + dy * dy);
        strongest = math.max(strongest, 1 - distance / _reach);
      }
    }
    return strongest;
  }

  /// Blends between cell centres so that light has no visible cell edges.
  int colorAt(
    double x,
    double y, {
    required double alpha,
    double brightness = 1,
  }) {
    final column = (x - 0.5).clamp(0.0, _width - 1.001);
    final row = (y - 0.5).clamp(0.0, _height - 1.001);
    final cell = row.floor() * _width + column.floor();
    final towardsRight = column - column.floor();
    final towardsBottom = row - row.floor();
    final cyan = _blend(_cyan, cell, towardsRight, towardsBottom);
    final red = _blend(_red, cell, towardsRight, towardsBottom);
    return _argb(
      alpha,
      brightness * (_ambient + (1 - _ambient) * red - 0.3 * cyan),
      brightness * (_ambient + (1 - _ambient) * cyan - 0.4 * red),
      brightness * (_ambient + (1 - _ambient) * cyan - 0.35 * red),
    );
  }

  double _blend(
    Float32List strengths,
    int cell,
    double towardsRight,
    double towardsBottom,
  ) {
    final top =
        strengths[cell] * (1 - towardsRight) +
        strengths[cell + 1] * towardsRight;
    final bottom =
        strengths[cell + _width] * (1 - towardsRight) +
        strengths[cell + _width + 1] * towardsRight;
    return top * (1 - towardsBottom) + bottom * towardsBottom;
  }
}

int _argb(double alpha, double red, double green, double blue) =>
    _channel(alpha) << 24 |
    _channel(red) << 16 |
    _channel(green) << 8 |
    _channel(blue);

int _channel(double value) => (value * 255).round().clamp(0, 255);
