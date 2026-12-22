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
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/distance_fog.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/neon_light.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/quad_batch.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/render_detail.dart';

/// Draws the walls, floor and ceiling of a level as the player sees them.
class SceneRenderer {
  SceneRenderer(this._art);

  static const double _sideWallBrightness = 0.78;
  static const double _spentBrightness = 0.4;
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
  final Paint _untexturedPaint = Paint()..color = NeonPalette.white;
  final RayHit _hit = RayHit();

  bool Function(int x, int y) _isChargerSpent = _neverSpent;
  LevelGrid? _litGrid;
  int _fogColor = 0;
  late NeonLight _light;

  /// Distance to the wall in each column, infinite where there is none. Only
  /// the first [RenderDetail.rayCount] entries belong to the last frame.
  Float32List get depth => _depth;

  void render(
    Canvas canvas,
    Size size,
    LevelGrid grid,
    CameraView camera,
    RenderDetail detail,
    LevelTheme theme,
    double time, {
    bool Function(int x, int y) isChargerSpent = _neverSpent,
  }) {
    if (!identical(grid, _litGrid)) {
      _light = NeonLight.of(grid);
      _litGrid = grid;
    }
    final fog = NeonPalette.fog(theme);
    _fogPaint.color = fog;
    _fogColor = fog.toARGB32();
    canvas.drawRect(Offset.zero & size, _fogPaint);
    _addRows(size.width, size.height, camera, detail.floorRows);
    _rows.draw(canvas, _art.floor(theme));
    _addRows(size.width, 0, camera, detail.floorRows);
    _rows.draw(canvas, _art.ceiling(theme));
    _isChargerSpent = isChargerSpent;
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
      if (distance > viewDistance) continue;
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
    final alpha = surfaceVisibility(distance);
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
      final isWall = castRay(
        grid,
        camera.x,
        camera.y,
        dirX,
        dirY,
        _hit,
        // castRay's default must be free to differ from what the scene draws.
        // ignore: avoid_redundant_argument_values
        maxDistance: viewDistance,
      );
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
    final halfHeight = camera.focalLength / _hit.distance / 2;
    final top = camera.horizon - halfHeight;
    final bottom = camera.horizon + halfHeight;
    final u = wallAtlasU(
      _hit.tile,
      frame: frame + _hit.cellX + _hit.cellY,
      along: _alongAsSeen(dirX, dirY),
    );
    final isPowered = !_hitsSpentCharger;
    final surface = _light.colorAt(
      camera.x + dirX * _hit.distance,
      camera.y + dirY * _hit.distance,
      alpha: surfaceVisibility(_hit.distance),
      brightness: _sideBrightness * (isPowered ? 1 : _spentBrightness),
    );
    _addColumn(_wallBacking, left, top, right, bottom, u: 0, color: _fogColor);
    _addColumn(_walls, left, top, right, bottom, u: u, color: surface);
    if (!isPowered || !wallGlows(_hit.tile)) return;
    final glow = packColor(glowVisibility(_hit.distance), 1, 1, 1);
    _addColumn(_wallGlow, left, top, right, bottom, u: u, color: glow);
  }

  bool get _hitsSpentCharger =>
      _hit.tile == TileType.shieldCharger &&
      _isChargerSpent(_hit.cellX, _hit.cellY);

  double get _sideBrightness => _hit.crossedVertical ? _sideWallBrightness : 1;

  static void _addColumn(
    QuadBatch batch,
    double left,
    double top,
    double right,
    double bottom, {
    required double u,
    required int color,
  }) => batch.add(
    left,
    top,
    right,
    bottom,
    u0: u,
    v0: 0,
    u1: u,
    v1: textureSize,
    color: color,
  );

  /// [RayHit.textureU] follows the map axes, which run right to left on the
  /// two faces seen while looking towards -x or +y.
  double _alongAsSeen(double dirX, double dirY) {
    final isMirrored = _hit.crossedVertical ? dirX < 0 : dirY > 0;
    return isMirrored ? 1 - _hit.textureU : _hit.textureU;
  }

  static bool _neverSpent(int x, int y) => false;
}
