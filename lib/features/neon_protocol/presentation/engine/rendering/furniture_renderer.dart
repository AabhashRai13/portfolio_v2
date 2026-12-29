import 'dart:math' as math;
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
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/render_detail.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/scene_dressing.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/wall_columns.dart';

/// Draws the desks, cupboards and planters, which people can stand behind.
/// Each is cut into columns that wait for whoever is farther away to be drawn.
class FurnitureRenderer {
  FurnitureRenderer(this._art);

  static const double _nearest = 0.05;
  static const double _sideBrightness = 0.8;
  static const double _undersideBrightness = 0.35;
  static const double _topRows = textureSize / 2;

  /// A top is cut across, finer up close, because a texture does not shrink
  /// with distance within one piece.
  static const int _cutsUpClose = 4;
  static const double _upClose = 3;

  /// How much of what is in front of the player is left once it has faded.
  static const double _leftOfAVeil = 0.45;

  final GameArt _art;
  final WallColumns _near = _roomForALayer();
  final WallColumns _far = _roomForALayer();
  final List<List<_Piece>> _waiting = List.generate(
    RenderDetail.high.rayCount,
    (_) => [],
  );
  final List<_Piece> _pool = [];
  int _used = 0;

  late LevelTheme _theme;
  late Daylight _daylight;
  late DistanceFog _fog;
  late Color _openHaze;
  late SceneDressing _dressing;
  late LevelGrid _grid;
  late CameraView _camera;
  double _columnWidth = 0;
  int _columns = 0;

  static WallColumns _roomForALayer() =>
      WallColumns(RenderDetail.high.rayCount * (_cutsUpClose + 1));

  void enter(
    LevelTheme theme,
    Daylight daylight,
    DistanceFog fog,
    Color openHaze,
    SceneDressing dressing,
  ) {
    _theme = theme;
    _daylight = daylight;
    _fog = fog;
    _openHaze = openHaze;
    _dressing = dressing;
  }

  /// Finds what stands in front of the walls, whose [depth] in each column is
  /// known.
  void collect(
    double width,
    LevelGrid grid,
    CameraView camera,
    int columns,
    Float32List depth,
  ) {
    _grid = grid;
    _camera = camera;
    _columns = columns;
    _columnWidth = width / columns;
    _used = 0;
    if (!grid.hasLowTiles) return;
    for (var column = 0; column < columns; column++) {
      _collectColumn(column, depth[column]);
    }
  }

  void _collectColumn(int column, double wallDepth) {
    final across = _camera.planeHalfWidth * (2 * (column + 0.5) / _columns - 1);
    final dirX = _camera.forwardX + _camera.rightX * across;
    final dirY = _camera.forwardY + _camera.rightY * across;
    final waiting = _waiting[column]..clear();
    eachLowTileOn(
      _grid,
      _camera.x,
      _camera.y,
      dirX,
      dirY,
      (cellX, cellY, entry, exit, {required crossedVertical}) => waiting.add(
        _nextPiece()
          ..cellX = cellX
          ..cellY = cellY
          ..dirX = dirX
          ..dirY = dirY
          ..entry = entry
          ..exit = exit
          ..crossedVertical = crossedVertical,
      ),
      maxDistance: math.min(wallDepth, _fog.viewDistance),
      withStart: true,
    );
  }

  _Piece _nextPiece() {
    if (_used == _pool.length) _pool.add(_Piece());
    return _pool[_used++];
  }

  /// Draws what reaches farther than [depth] and has not been drawn yet,
  /// farthest first.
  void drawBeyond(Canvas canvas, double depth) {
    if (_used == 0) return;
    while (_addLayerBeyond(depth)) {
      _far.draw(canvas, _art.walls(isShrunk: true));
      _near.draw(canvas, _art.walls(isShrunk: false));
    }
  }

  /// One piece in each column, so that none covers another.
  bool _addLayerBeyond(double depth) {
    var hasAny = false;
    for (var column = 0; column < _columns; column++) {
      final waiting = _waiting[column];
      if (waiting.isEmpty || waiting.last.exit <= depth) continue;
      _add(waiting.removeLast(), column * _columnWidth);
      hasAny = true;
    }
    return hasAny;
  }

  void _add(_Piece piece, double left) {
    final texture = WallTexture.at(
      _grid.tileAt(piece.cellX, piece.cellY),
      _theme,
      piece.cellX,
      piece.cellY,
      underRoof: _grid.isRoofed(piece.cellX, piece.cellY),
      facing: _dressing.areaAt(piece.cellX, piece.cellY),
    );
    final isSeenFromAbove = _camera.eyeHeight > TileType.lowHeight;
    _addLevel(
      piece,
      texture,
      left,
      brightness: isSeenFromAbove ? 1 : _undersideBrightness,
    );
    if (piece.entry > _nearest) _addFront(piece, texture, left);
  }

  void _addFront(_Piece piece, WallTexture texture, double left) {
    final distance = piece.entry;
    _batchAt(distance).add(
      left,
      _topAt(distance),
      left + _columnWidth,
      _camera.floorAt(distance),
      u: texture.atlasU(piece.alongFront(_camera)),
      v: texture.atlasTop + _topRows,
      down: textureSize - _topRows,
      light: _lightAt(
        piece,
        distance,
        piece.crossedVertical ? _sideBrightness : 1,
      ),
      haze: _hazeAt(piece, distance),
    );
  }

  void _addLevel(
    _Piece piece,
    WallTexture texture,
    double left, {
    required double brightness,
  }) {
    final from = math.max(_nearest, piece.entry);
    final span = piece.exit - from;
    if (span <= 0) return;
    final cuts = from < _upClose ? _cutsUpClose : 1;
    for (var cut = 0; cut < cuts; cut++) {
      final near = from + span * cut / cuts;
      final far = from + span * (cut + 1) / cuts;
      final (nearEdge, farEdge) = (_topAt(near), _topAt(far));
      final isFromAbove = farEdge < nearEdge;
      final (nearPoint, farPoint) = (
        _pointOnTop(piece, texture, near),
        _pointOnTop(piece, texture, far),
      );
      _batchAt(near).addLevel(
        left,
        math.min(nearEdge, farEdge),
        left + _columnWidth,
        math.max(nearEdge, farEdge),
        far: isFromAbove ? farPoint : nearPoint,
        near: isFromAbove ? nearPoint : farPoint,
        light: _lightAt(piece, (near + far) / 2, brightness),
        haze: _hazeAt(piece, near),
      );
    }
  }

  Offset _pointOnTop(_Piece piece, WallTexture texture, double distance) {
    final alongX = _camera.x + piece.dirX * distance - piece.cellX;
    final alongY = _camera.y + piece.dirY * distance - piece.cellY;
    return Offset(
      texture.atlasU(alongX),
      texture.atlasTop + (alongY * _topRows).clamp(0.5, _topRows - 0.5),
    );
  }

  double _topAt(double distance) =>
      _camera.floorAt(distance) -
      TileType.lowHeight * _camera.focalLength / distance;

  WallColumns _batchAt(double distance) =>
      _camera.focalLength / distance < textureSize ? _far : _near;

  int _lightAt(_Piece piece, double distance, double brightness) =>
      _daylight.colorAt(
        _camera.x + piece.dirX * distance,
        _camera.y + piece.dirY * distance,
        alpha: _isInFrontOfHim(piece)
            ? 1 - _camera.veil * (1 - _leftOfAVeil)
            : 1,
        brightness: brightness,
      );

  bool _isInFrontOfHim(_Piece piece) =>
      _camera.veil > 0 && piece.entry < _camera.playerDepth;

  int _hazeAt(_Piece piece, double distance) {
    final haze = _grid.isRoofed(piece.cellX, piece.cellY)
        ? GamePalette.indoorHaze
        : _openHaze;
    return packColor(1 - _fog.visibilityAt(distance), haze.r, haze.g, haze.b);
  }
}

/// Where one column of the view passes over one piece of furniture. Mutable,
/// so that each frame can reuse the last one's.
class _Piece {
  int cellX = 0;
  int cellY = 0;
  double dirX = 0;
  double dirY = 0;
  double entry = 0;
  double exit = 0;
  bool crossedVertical = false;

  /// From 0 at the left end of the side that is seen to 1 at its right.
  double alongFront(CameraView camera) {
    final along = crossedVertical
        ? camera.y + dirY * entry - cellY
        : camera.x + dirX * entry - cellX;
    final isMirrored = crossedVertical ? dirX < 0 : dirY > 0;
    return isMirrored ? 1 - along : along;
  }
}
