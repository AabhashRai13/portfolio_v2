import 'dart:typed_data';
import 'dart:ui';

import 'package:my_portfolio/features/neon_protocol/domain/entities/level_definition.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/level_grid.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/ray_caster.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/game_art.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/game_palette.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/ground_textures.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/wall_textures.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/camera_view.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/ceiling_lamp_renderer.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/daylight.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/distance_fog.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/floor_light.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/furniture_renderer.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/quad_batch.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/render_detail.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/scene_dressing.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/sky_renderer.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/wall_columns.dart';

/// Draws the walls, the ground and the sky or ceiling of a level as the player
/// sees them, in the light that falls on each.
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
  final CeilingLampRenderer _lamps = CeilingLampRenderer();
  final Float32List _depth = Float32List(RenderDetail.high.rayCount);
  final List<bool> _wallsUnderRoof = List.filled(
    RenderDetail.high.rayCount,
    false,
  );
  final WallColumns _nearWalls = WallColumns(RenderDetail.high.rayCount);
  final WallColumns _farWalls = WallColumns(RenderDetail.high.rayCount);
  late final FurnitureRenderer _furniture = FurnitureRenderer(_art);
  final _Rows _ceiling = _Rows();

  /// The rows of each kind of ground that the level has, apart under a roof
  /// and in the open.
  final Map<_Surface, _Rows> _ground = {};
  final Paint _hazePaint = Paint();
  final RayHit _hit = RayHit();
  final RayHit _sightHit = RayHit();
  final _WallFace _face = _WallFace();
  final _Row _row = _Row();

  LevelGrid? _grid;
  SceneDressing? _dressing;
  FloorLight? _floorLight;
  late LevelTheme _theme;
  late Daylight _daylight;
  late List<_Surface> _surfaces;
  late _Surface _edgeSurface;

  /// What the player whom the eye follows stands on.
  late _Surface _hisSurface;
  late DistanceFog _fog;
  late Color _haze;

  /// Distance to the wall in each column, infinite where there is none. Only
  /// the first [RenderDetail.rayCount] entries belong to the last frame.
  Float32List get depth => _depth;

  /// Waiting to be drawn in between the people and things of the last frame.
  FurnitureRenderer get furniture => _furniture;

  /// Whether a ceiling meets the wall in each column. Means nothing where
  /// [depth] is infinite.
  List<bool> get wallsUnderRoof => _wallsUnderRoof;

  void render(
    Canvas canvas,
    Size size,
    LevelGrid grid,
    CameraView camera,
    RenderDetail detail,
    LevelTheme theme, {
    SceneDressing dressing = const SceneDressing.none(),
  }) {
    final hasChanged =
        !identical(grid, _grid) || !identical(dressing, _dressing);
    if (hasChanged) _enter(grid, theme, dressing);
    _hisSurface = _surfaceOf(camera.playerX.floor(), camera.playerY.floor());
    canvas.drawRect(Offset.zero & size, _hazePaint..color = _haze);
    if (theme.isOutdoors) _sky.render(canvas, size, camera, theme);
    _addRows(size.width, 0, camera, detail.floorRows);
    _ceiling.draw(canvas, _art.ceiling);
    _lamps.render(canvas, camera, dressing.lamps, _fog, _art.lamp);
    _addRows(size.width, size.height, camera, detail.floorRows);
    _drawGround(canvas);
    _addWalls(size.width, camera, detail.rayCount);
    _farWalls.draw(canvas, _art.walls(isShrunk: true));
    _nearWalls.draw(canvas, _art.walls(isShrunk: false));
    _furniture.collect(size.width, grid, camera, detail.rayCount, _depth);
  }

  void dispose() {
    _floorLight?.dispose();
    _floorLight = null;
  }

  void _enter(LevelGrid grid, LevelTheme theme, SceneDressing dressing) {
    _grid = grid;
    _dressing = dressing;
    _theme = theme;
    _daylight = Daylight.of(grid, theme, lamps: dressing.lamps);
    _fog = DistanceFog.of(theme);
    _haze = GamePalette.haze(theme);
    _furniture.enter(theme, _daylight, _fog, _haze, dressing);
    _floorLight?.dispose();
    _floorLight = FloorLight.of(grid, _daylight, dressing);
    _surfaces = [
      for (var y = 0; y < grid.height; y++)
        for (var x = 0; x < grid.width; x++)
          (
            ground: GroundKind.of(
              theme,
              dressing.areaAt(x, y),
              isRoofed: grid.isRoofed(x, y),
            ),
            isRoofed: grid.isRoofed(x, y),
          ),
    ];
    _edgeSurface = (
      ground: GroundKind.of(theme, null, isRoofed: false),
      isRoofed: false,
    );
  }

  /// The ground at its full brightness, then the light that lies on it.
  void _drawGround(Canvas canvas) {
    final light = _floorLight!.paint;
    for (final MapEntry(key: surface, value: rows) in _ground.entries) {
      final darkens = surface.isRoofed && _roofedFloorDarkens;
      rows
        ..draw(
          canvas,
          ({required isShrunk}) =>
              _art.ground(surface.ground, isShrunk: isShrunk),
          colorBlend: darkens ? BlendMode.src : BlendMode.modulate,
          stay: true,
        )
        ..draw(canvas, ({required isShrunk}) => light);
    }
  }

  /// The open ground thins out into the haze behind it. A floor under a roof
  /// cannot, because that haze is the wrong colour, so it darkens instead.
  bool get _roofedFloorDarkens => _theme.isOutdoors;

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
        isNearACut:
            camera.cut > 0 && distance < camera.cut + thickestWallLookedThrough,
      );
      _addRow(_row);
    }
  }

  /// A segment in which the roof ends or the ground changes is cut into finer
  /// pieces, so that the edge stays where the walls are.
  void _addRow(_Row row) {
    for (var segment = 0; segment < _rowSegments; segment++) {
      final from = segment / _rowSegments;
      final to = (segment + 1) / _rowSegments;
      if (_hasOneSurface(row, from, to)) {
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

  bool _hasOneSurface(_Row row, double from, double to) {
    final surface = _surfaceAt(row, from);
    return _surfaceAt(row, (from + to) / 2) == surface &&
        _surfaceAt(row, to) == surface;
  }

  /// What is under a wall shows only where the wall is cut away. There his
  /// own floor goes on, so that the cut leaves no edge.
  _Surface _surfaceAt(_Row row, double along) {
    final (x, y) = (row.xAt(along).floor(), row.yAt(along).floor());
    final isCutAway = row.isNearACut && _grid!.tileAt(x, y).isWall;
    return isCutAway ? _hisSurface : _surfaceOf(x, y);
  }

  _Surface _surfaceOf(int x, int y) {
    final grid = _grid!;
    final isOnMap = x >= 0 && y >= 0 && x < grid.width && y < grid.height;
    return isOnMap ? _surfaces[y * grid.width + x] : _edgeSurface;
  }

  /// The part of a row between two points [from] its left end [to] its right
  /// one, each from 0 to 1. Only ceilings hang overhead, and only where there
  /// is a roof.
  void _addStretch(_Row row, double from, double to) {
    final surface = _surfaceAt(row, (from + to) / 2);
    final isRoofed = surface.isRoofed;
    if (row.isOverhead && !isRoofed) return;
    final rows = row.isOverhead ? _ceiling : _ground[surface] ??= _Rows();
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
      color: row.isOverhead
          ? _ceilingLight(fromX, fromY, row.visibility)
          : _groundFade(row.visibility, isRoofed: isRoofed),
      rightColor: row.isOverhead
          ? _ceilingLight(toX, toY, row.visibility)
          : null,
      alongRow: true,
    );
  }

  /// How much of the ground shows. Its light is laid over it afterwards, in
  /// these same colours, so a darkened floor must not be darkened twice.
  int _groundFade(double visibility, {required bool isRoofed}) {
    final fadesIntoHaze = !isRoofed || !_roofedFloorDarkens;
    if (fadesIntoHaze) return packColor(visibility, 1, 1, 1);
    final brightness = visibility + (1 - visibility) * _brightnessInHaze;
    return packColor(1, brightness, brightness, brightness);
  }

  int _ceilingLight(double x, double y, double visibility) =>
      _roofedFloorDarkens
      ? _daylight.ambientAt(
          x,
          y,
          alpha: 1,
          brightness: visibility + (1 - visibility) * _brightnessInHaze,
        )
      : _daylight.ambientAt(x, y, alpha: visibility);

  void _addWalls(double width, CameraView camera, int rayCount) {
    for (var column = 0; column < rayCount; column++) {
      final across =
          camera.planeHalfWidth * (2 * (column + 0.5) / rayCount - 1);
      final dirX = camera.forwardX + camera.rightX * across;
      final dirY = camera.forwardY + camera.rightY * across;
      final isWall = _castFrom(camera, dirX, dirY);
      _depth[column] = isWall ? _hit.distance : double.infinity;
      if (!isWall) continue;
      _face.lookAt(_hit, dirX, dirY, _grid!);
      _wallsUnderRoof[column] = _face.isUnderRoof;
      _addWallColumn(
        width * column / rayCount,
        width * (column + 1) / rayCount,
        camera,
        dirX,
        dirY,
      );
    }
  }

  bool _castFrom(CameraView camera, double dirX, double dirY) {
    if (camera.cut <= 0) {
      return castRay(
        _grid!,
        camera.x,
        camera.y,
        dirX,
        dirY,
        _hit,
        maxDistance: _fog.viewDistance,
      );
    }
    return castRayPastCut(
      _grid!,
      camera.x,
      camera.y,
      dirX,
      dirY,
      _hit,
      cut: camera.cut,
      isOnThisSide: (x, y) => _isInHisSight(camera, x, y),
      maxDistance: _fog.viewDistance,
    );
  }

  bool _isInHisSight(CameraView camera, double x, double y) => !castRay(
    _grid!,
    camera.playerX,
    camera.playerY,
    x - camera.playerX,
    y - camera.playerY,
    _sightHit,
    maxDistance: 1,
  );

  void _addWallColumn(
    double left,
    double right,
    CameraView camera,
    double dirX,
    double dirY,
  ) {
    final distance = _hit.distance;
    final isShrunk = camera.focalLength / distance < textureSize;
    final haze = _face.isUnderRoof ? GamePalette.indoorHaze : _haze;
    final texture = _textureOf(_face);
    (isShrunk ? _farWalls : _nearWalls).add(
      left,
      camera.wallTopAt(distance),
      right,
      camera.floorAt(distance),
      u: texture.atlasU(_alongAsSeen(dirX, dirY)),
      v: texture.atlasTop,
      light: _face.isUnderRoof
          ? _daylight.colorAt(
              camera.x + dirX * distance,
              camera.y + dirY * distance,
              alpha: 1,
              brightness: _hit.crossedVertical ? _sideWallBrightness : 1,
            )
          : _daylight.sunlightOn(
              facingX: _face.facingX,
              facingY: _face.facingY,
              alpha: 1,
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
          facing: _dressing!.areaAt(face.frontX, face.frontY),
          decor: _dressing!.decorAt(_hit.cellX, _hit.cellY),
        );

  /// [RayHit.textureU] follows the map axes, which run right to left on the
  /// two faces seen while looking towards -x or +y.
  double _alongAsSeen(double dirX, double dirY) {
    final isMirrored = _hit.crossedVertical ? dirX < 0 : dirY > 0;
    return isMirrored ? 1 - _hit.textureU : _hit.textureU;
  }
}

/// What a cell has underfoot and whether it has a roof overhead.
typedef _Surface = ({GroundKind ground, bool isRoofed});

/// The side of a wall that a ray struck, told by the cell in front of it.
/// Mutable so that one instance serves every column of a frame.
class _WallFace {
  /// The cell that the face looks onto.
  int frontX = 0;
  int frontY = 0;

  /// The way the face looks, as a step along one axis.
  double facingX = 0;
  double facingY = 0;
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
    this.frontX = frontX;
    this.frontY = frontY;
    facingX = -stepX.toDouble();
    facingY = -stepY.toDouble();
    isUnderRoof = grid.isRoofed(frontX, frontY);
    isWayOut = isAtEdge && grid.tileAt(frontX, frontY).isWayOut;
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

  /// Whether it lies where a wall may have been cut away.
  bool isNearACut = false;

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
    required bool isNearACut,
  }) {
    this.width = width;
    this.isNearACut = isNearACut;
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

  void draw(
    Canvas canvas,
    Paint Function({required bool isShrunk}) art, {
    BlendMode colorBlend = BlendMode.modulate,
    bool stay = false,
  }) {
    far.draw(canvas, art(isShrunk: true), colorBlend: colorBlend, stay: stay);
    near.draw(canvas, art(isShrunk: false), colorBlend: colorBlend, stay: stay);
  }

  /// Room for every row and for the pieces at the edges of the roofs.
  static QuadBatch _create() =>
      QuadBatch(RenderDetail.high.floorRows * SceneRenderer._rowSegments * 2);
}
