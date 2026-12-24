import 'dart:typed_data';
import 'dart:ui';

import 'package:my_portfolio/features/neon_protocol/domain/entities/level_definition.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/tile_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/level_grid.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/ray_caster.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/game_art.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/game_palette.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/wall_textures.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/camera_view.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/daylight.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/distance_fog.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/quad_batch.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/render_detail.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/sky_renderer.dart';

/// Draws the walls, the ground and the sky or ceiling of a level as the player
/// sees them.
class SceneRenderer {
  SceneRenderer(this._art) : _sky = SkyRenderer(_art);

  static const double _sideWallBrightness = 0.8;

  /// Rows are split so that daylight can vary across the screen.
  static const int _rowSegments = 16;
  static const int _piecesPerSegment = 6;

  /// How much of its brightness a floor keeps where the indoor haze hides it.
  static const double _brightnessInHaze = 0.33;

  final GameArt _art;
  final SkyRenderer _sky;
  final Float32List _depth = Float32List(RenderDetail.high.rayCount);
  final _WallColumns _nearWalls = _WallColumns();
  final _WallColumns _farWalls = _WallColumns();
  final _Rows _ceiling = _Rows();
  final _Rows _roofedGround = _Rows();
  final _Rows _openGround = _Rows();
  final Paint _hazePaint = Paint();
  final RayHit _hit = RayHit();
  final _WallFace _face = _WallFace();
  final _Row _row = _Row();

  LevelGrid? _grid;
  late LevelTheme _theme;
  late Daylight _daylight;
  late DistanceFog _fog;
  late Color _haze;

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
  ) {
    if (!identical(grid, _grid)) _enter(grid, theme);
    canvas.drawRect(Offset.zero & size, _hazePaint..color = _haze);
    if (theme.isOutdoors) _sky.render(canvas, size, camera, theme);
    _addRows(size.width, 0, camera, detail.floorRows);
    _ceiling.draw(canvas, _art.ceiling);
    _addRows(size.width, size.height, camera, detail.floorRows);
    _openGround.draw(
      canvas,
      ({required isShrunk}) => _art.ground(theme, isShrunk: isShrunk),
    );
    _roofedGround.draw(canvas, _art.floor);
    _addWalls(size.width, camera, detail.rayCount);
    _farWalls.draw(canvas, _art.walls(isShrunk: true));
    _nearWalls.draw(canvas, _art.walls(isShrunk: false));
  }

  void _enter(LevelGrid grid, LevelTheme theme) {
    _grid = grid;
    _theme = theme;
    _daylight = Daylight.of(grid, theme);
    _fog = DistanceFog.of(theme);
    _haze = GamePalette.haze(theme);
  }

  /// Fills the screen between the horizon and [screenEdge], its top for the
  /// ceilings or its bottom for the ground.
  void _addRows(
    double width,
    double screenEdge,
    CameraView camera,
    int rowCount,
  ) {
    final rowHeight = (screenEdge - camera.horizon) / rowCount;
    for (var row = 0; row < rowCount; row++) {
      final fromHorizon = rowHeight.abs() * (row + 0.5);
      final fromEye = rowHeight < 0 ? 1 - camera.eyeHeight : camera.eyeHeight;
      final distance = fromEye * camera.focalLength / fromHorizon;
      if (distance > _fog.viewDistance) continue;
      _row.place(
        camera,
        width: width,
        farEdge: camera.horizon + rowHeight * row,
        nearEdge: camera.horizon + rowHeight * (row + 1),
        distance: distance,
        depthSpan: distance / (row + 0.5),
        visibility: _fog.visibilityAt(distance),
      );
      _addRow(_row);
    }
  }

  /// A segment that a roof ends in is cut into finer pieces, so that the
  /// roof's edge stays where the walls are.
  void _addRow(_Row row) {
    for (var segment = 0; segment < _rowSegments; segment++) {
      final from = segment / _rowSegments;
      final to = (segment + 1) / _rowSegments;
      if (_hasOneRoof(row, from, to)) {
        _addStretch(row, from, to);
        continue;
      }
      for (var piece = 0; piece < _piecesPerSegment; piece++) {
        _addStretch(
          row,
          lerpDouble(from, to, piece / _piecesPerSegment)!,
          lerpDouble(from, to, (piece + 1) / _piecesPerSegment)!,
        );
      }
    }
  }

  bool _hasOneRoof(_Row row, double from, double to) {
    final isRoofed = _isRoofedAt(row, from);
    return _isRoofedAt(row, (from + to) / 2) == isRoofed &&
        _isRoofedAt(row, to) == isRoofed;
  }

  bool _isRoofedAt(_Row row, double along) =>
      _grid!.isRoofed(row.xAt(along).floor(), row.yAt(along).floor());

  /// The part of a row between two points [from] its left end [to] its right
  /// one, each from 0 to 1. Only ceilings hang overhead, and only where there
  /// is a roof.
  void _addStretch(_Row row, double from, double to) {
    final isRoofed = _isRoofedAt(row, (from + to) / 2);
    if (row.isOverhead && !isRoofed) return;
    final rows = row.isOverhead
        ? _ceiling
        : (isRoofed ? _roofedGround : _openGround);
    final batch = row.isShrunk ? rows.far : rows.near;
    if (batch.isFull) return;
    final (fromX, fromY) = (row.xAt(from), row.yAt(from));
    final (toX, toY) = (row.xAt(to), row.yAt(to));
    batch.add(
      row.width * from,
      row.farEdge,
      row.width * to,
      row.nearEdge,
      u0: (fromX - row.towardsEyeX / 2) * textureSize,
      v0: (fromY - row.towardsEyeY / 2) * textureSize,
      u1: (toX - row.towardsEyeX / 2) * textureSize,
      v1: (toY - row.towardsEyeY / 2) * textureSize,
      uDown: row.towardsEyeX * textureSize,
      vDown: row.towardsEyeY * textureSize,
      color: _rowLight(fromX, fromY, row.visibility, isRoofed: isRoofed),
      rightColor: _rowLight(toX, toY, row.visibility, isRoofed: isRoofed),
      alongRow: true,
    );
  }

  /// The open ground thins out into the haze behind it. A floor under a roof
  /// cannot, because that haze is the wrong colour, so it darkens instead.
  int _rowLight(
    double x,
    double y,
    double visibility, {
    required bool isRoofed,
  }) => isRoofed && _theme.isOutdoors
      ? _daylight.colorAt(
          x,
          y,
          alpha: 1,
          brightness: visibility + (1 - visibility) * _brightnessInHaze,
        )
      : _daylight.colorAt(x, y, alpha: visibility);

  void _addWalls(double width, CameraView camera, int rayCount) {
    for (var column = 0; column < rayCount; column++) {
      final across =
          camera.planeHalfWidth * (2 * (column + 0.5) / rayCount - 1);
      final dirX = camera.forwardX + camera.rightX * across;
      final dirY = camera.forwardY + camera.rightY * across;
      final isWall = castRay(
        _grid!,
        camera.x,
        camera.y,
        dirX,
        dirY,
        _hit,
        maxDistance: _fog.viewDistance,
      );
      _depth[column] = isWall ? _hit.distance : double.infinity;
      if (!isWall) continue;
      _addWallColumn(
        width * column / rayCount,
        width * (column + 1) / rayCount,
        camera,
        dirX,
        dirY,
      );
    }
  }

  void _addWallColumn(
    double left,
    double right,
    CameraView camera,
    double dirX,
    double dirY,
  ) {
    final distance = _hit.distance;
    final isShrunk = camera.focalLength / distance < textureSize;
    _face.lookAt(_hit, dirX, dirY, _grid!);
    final haze = _face.isUnderRoof ? GamePalette.indoorHaze : _haze;
    (isShrunk ? _farWalls : _nearWalls).add(
      left,
      camera.wallTopAt(distance),
      right,
      camera.floorAt(distance),
      u: _textureOf(_face).atlasU(_alongAsSeen(dirX, dirY)),
      light: _daylight.colorAt(
        camera.x + dirX * distance,
        camera.y + dirY * distance,
        alpha: 1,
        brightness: _hit.crossedVertical ? _sideWallBrightness : 1,
      ),
      haze: packColor(1 - _fog.visibilityAt(distance), haze.r, haze.g, haze.b),
    );
  }

  WallTexture _textureOf(_WallFace face) => face.isWayOut
      ? WallTexture.pastExit(_theme)
      : WallTexture.at(
          _hit.tile,
          _theme,
          _hit.cellX,
          _hit.cellY,
          underRoof: face.isUnderRoof,
        );

  /// [RayHit.textureU] follows the map axes, which run right to left on the
  /// two faces seen while looking towards -x or +y.
  double _alongAsSeen(double dirX, double dirY) {
    final isMirrored = _hit.crossedVertical ? dirX < 0 : dirY > 0;
    return isMirrored ? 1 - _hit.textureU : _hit.textureU;
  }
}

/// The side of a wall that a ray struck, told by the cell in front of it.
/// Mutable so that one instance serves every column of a frame.
class _WallFace {
  bool isUnderRoof = false;

  /// Whether the wall stands between an exit and the edge of the map.
  bool isWayOut = false;

  void lookAt(RayHit hit, double dirX, double dirY, LevelGrid grid) {
    final stepX = hit.crossedVertical ? dirX.sign.toInt() : 0;
    final stepY = hit.crossedVertical ? 0 : dirY.sign.toInt();
    final frontX = hit.cellX - stepX;
    final frontY = hit.cellY - stepY;
    final beyondX = hit.cellX + stepX;
    final beyondY = hit.cellY + stepY;
    final isAtEdge =
        beyondX < 0 ||
        beyondX >= grid.width ||
        beyondY < 0 ||
        beyondY >= grid.height;
    isUnderRoof = grid.isRoofed(frontX, frontY);
    isWayOut = isAtEdge && grid.tileAt(frontX, frontY) == TileType.exit;
  }
}

/// One line of the floor or ceiling across the screen, which lies at one
/// distance in front of the eye. Mutable so that one instance serves every
/// row of a frame.
class _Row {
  double width = 0;
  double farEdge = 0;
  double nearEdge = 0;
  double visibility = 0;

  /// Whether several texels share a pixel here.
  bool isShrunk = false;

  /// Shifting the texture by this much from the far edge to the near one
  /// tells the GPU how much floor each pixel covers, so far rows are
  /// smoothed instead of shimmering.
  double towardsEyeX = 0;
  double towardsEyeY = 0;
  double _acrossX = 0;
  double _acrossY = 0;
  double _leftX = 0;
  double _leftY = 0;

  void place(
    CameraView camera, {
    required double width,
    required double farEdge,
    required double nearEdge,
    required double distance,
    required double depthSpan,
    required double visibility,
  }) {
    this.width = width;
    this.farEdge = farEdge;
    this.nearEdge = nearEdge;
    this.visibility = visibility;
    isShrunk = depthSpan * textureSize > (nearEdge - farEdge).abs();
    towardsEyeX = -camera.forwardX * depthSpan;
    towardsEyeY = -camera.forwardY * depthSpan;
    _acrossX = camera.rightX * distance * camera.planeHalfWidth * 2;
    _acrossY = camera.rightY * distance * camera.planeHalfWidth * 2;
    _leftX =
        camera.x +
        (camera.forwardX - camera.rightX * camera.planeHalfWidth) * distance;
    _leftY =
        camera.y +
        (camera.forwardY - camera.rightY * camera.planeHalfWidth) * distance;
  }

  bool get isOverhead => nearEdge < farEdge;

  /// Where in the level the row is at a point [along] it, from 0 to 1.
  double xAt(double along) => _leftX + _acrossX * along;
  double yAt(double along) => _leftY + _acrossY * along;
}

/// The rows of one kind of floor or ceiling, apart where their texture is
/// shrunk and where it is not.
class _Rows {
  final QuadBatch near = _create();
  final QuadBatch far = _create();

  void draw(Canvas canvas, Paint Function({required bool isShrunk}) art) {
    far.draw(canvas, art(isShrunk: true));
    near.draw(canvas, art(isShrunk: false));
  }

  /// Room for every row and for the pieces at the edges of the roofs.
  static QuadBatch _create() =>
      QuadBatch(RenderDetail.high.floorRows * SceneRenderer._rowSegments * 2);
}

/// Wall columns with the haze in front of them, which leaves out whatever the
/// wall's texture leaves see-through.
class _WallColumns {
  final QuadBatch _lit = QuadBatch(RenderDetail.high.rayCount);
  final QuadBatch _hazy = QuadBatch(RenderDetail.high.rayCount);

  void add(
    double left,
    double top,
    double right,
    double bottom, {
    required double u,
    required int light,
    required int haze,
  }) {
    _addTo(_lit, left, top, right, bottom, u, light);
    _addTo(_hazy, left, top, right, bottom, u, haze);
  }

  void draw(Canvas canvas, Paint walls) {
    _lit.draw(canvas, walls);
    _hazy.draw(canvas, walls, colorBlend: BlendMode.dstIn);
  }

  static void _addTo(
    QuadBatch batch,
    double left,
    double top,
    double right,
    double bottom,
    double u,
    int color,
  ) => batch.add(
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
}
