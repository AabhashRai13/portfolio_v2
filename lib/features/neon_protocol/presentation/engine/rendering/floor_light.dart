import 'dart:typed_data';
import 'dart:ui';

import 'package:my_portfolio/features/neon_protocol/domain/entities/level_dressing.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/tile_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/level_grid.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/wall_textures.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/daylight.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/scene_dressing.dart';
import 'package:vector_math/vector_math_64.dart' show Matrix4;

/// The light that lies on the ground of a level, painted once: the shade
/// under the roofs, the sun through each window, the pool under each lamp
/// and the shadows of the walls. The ground is multiplied by it.
class FloorLight {
  FloorLight.of(LevelGrid grid, Daylight daylight, SceneDressing dressing)
    : _image = _paint(grid, daylight, dressing) {
    paint
      ..blendMode = BlendMode.multiply
      ..shader = _shader = ImageShader(
        _image,
        TileMode.clamp,
        TileMode.clamp,
        // Drawn with the ground's own texture coordinates.
        Matrix4.diagonal3Values(
          textureSize / _texelsPerCell,
          textureSize / _texelsPerCell,
          1,
        ).storage,
        filterQuality: FilterQuality.low,
      );
  }

  static const double _texelsPerCell = 32;

  /// Where the glass of a window starts and ends: along the wall, and up it.
  static const List<(double, double)> _panes = [
    (0.14, 0.34),
    (0.4, 0.6),
    (0.66, 0.86),
  ];
  static const double _sillHeight = 0.34;
  static const double _lintelHeight = 0.84;

  /// A floor indoors takes a little less light than the walls, so that the
  /// sun through a window stands out on it.
  static const double _indoorFloor = 0.86;

  static const Color _sunPatch = Color(0xFFFFF2D0);
  static const Color _castShadow = Color(0xFF9AA8D1);
  static const List<(double, int)> _wallShadowBands = [
    (0.4, 0xF2),
    (0.26, 0xE4),
    (0.14, 0xCC),
    (0.06, 0xB4),
  ];

  final Image _image;
  late final ImageShader _shader;
  final Paint paint = Paint();

  void dispose() {
    _shader.dispose();
    _image.dispose();
  }

  static Image _paint(
    LevelGrid grid,
    Daylight daylight,
    SceneDressing dressing,
  ) {
    final recorder = PictureRecorder();
    final canvas = Canvas(recorder)..scale(_texelsPerCell);
    _paintAmbient(canvas, grid, daylight);
    _paintCastShadows(canvas, grid);
    for (final lamp in dressing.lamps) {
      _paintLampPool(canvas, lamp, dressing);
    }
    _paintSunPatches(canvas, grid);
    _paintWallShadows(canvas, grid);
    _paintShadeUnderFurniture(canvas, grid);
    final picture = recorder.endRecording();
    final image = picture.toImageSync(
      (grid.width * _texelsPerCell).toInt(),
      (grid.height * _texelsPerCell).toInt(),
    );
    picture.dispose();
    return image;
  }

  /// Flat cells first, for the rim of the map, then the same colours blended
  /// between the cell centres.
  static void _paintAmbient(Canvas canvas, LevelGrid grid, Daylight daylight) {
    final (width, height) = (grid.width, grid.height);
    final positions = Float32List(width * height * 2);
    final colors = Int32List(width * height);
    final flat = Paint();
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final cell = y * width + x;
        final color = daylight.ambientAt(
          x + 0.5,
          y + 0.5,
          alpha: 1,
          brightness: grid.isRoofed(x, y) ? _indoorFloor : 1,
        );
        positions
          ..[cell * 2] = x + 0.5
          ..[cell * 2 + 1] = y + 0.5;
        colors[cell] = color;
        canvas.drawRect(
          Rect.fromLTWH(x.toDouble(), y.toDouble(), 1, 1),
          flat..color = Color(color),
        );
      }
    }
    final blended = Vertices.raw(
      VertexMode.triangles,
      positions,
      colors: colors,
      indices: _betweenCentres(width, height),
    );
    canvas.drawVertices(blended, BlendMode.dst, Paint());
    blended.dispose();
  }

  static Uint16List _betweenCentres(int width, int height) {
    final indices = Uint16List((width - 1) * (height - 1) * 6);
    var next = 0;
    for (var y = 0; y < height - 1; y++) {
      for (var x = 0; x < width - 1; x++) {
        final corner = y * width + x;
        indices
          ..[next++] = corner
          ..[next++] = corner + 1
          ..[next++] = corner + width + 1
          ..[next++] = corner
          ..[next++] = corner + width + 1
          ..[next++] = corner + width;
      }
    }
    return indices;
  }

  /// Everything solid throws one shared shadow over the open ground, away
  /// from the sun.
  static void _paintCastShadows(Canvas canvas, LevelGrid grid) {
    const reachX = Daylight.sunTravelX * Daylight.shadowPerHeight;
    const reachY = Daylight.sunTravelY * Daylight.shadowPerHeight;
    final shadows = Path();
    final openGround = Path();
    for (var y = 0; y < grid.height; y++) {
      for (var x = 0; x < grid.width; x++) {
        final tile = grid.tileAt(x, y);
        if (!tile.isWall && !grid.isRoofed(x, y)) {
          openGround.addRect(Rect.fromLTWH(x.toDouble(), y.toDouble(), 1, 1));
        }
        if (!_castsShadow(tile)) continue;
        shadows.addPolygon([
          Offset(x.toDouble(), y + 1),
          Offset(x + 1, y + 1),
          Offset(x + 1 + reachX, y + 1 + reachY),
          Offset(x + 1 + reachX, y + reachY),
          Offset(x + reachX, y + reachY),
          Offset(x.toDouble(), y.toDouble()),
        ], true);
      }
    }
    canvas
      ..save()
      ..clipPath(openGround, doAntiAlias: false)
      ..drawPath(
        shadows,
        Paint()
          ..color = _castShadow
          ..blendMode = BlendMode.multiply,
      )
      ..restore();
  }

  static bool _castsShadow(TileType tile) => switch (tile) {
    TileType.fence || TileType.climbingFrame => false,
    _ => tile.isWall,
  };

  static void _paintLampPool(
    Canvas canvas,
    CeilingLamp lamp,
    SceneDressing dressing,
  ) {
    const reachAlong = 2.3;
    const reachAcross = 1.7;
    final light = Color.from(
      alpha: 1,
      red: Daylight.lamplight.red,
      green: Daylight.lamplight.green,
      blue: Daylight.lamplight.blue,
    );
    canvas.save();
    final room = dressing.areaOf(lamp.x.floor(), lamp.y.floor());
    if (room != null) {
      canvas.clipRect(
        Rect.fromLTRB(
          room.left.toDouble(),
          room.top.toDouble(),
          room.right + 1,
          room.bottom + 1,
        ),
      );
    }
    canvas
      ..translate(lamp.x, lamp.y)
      ..scale(
        lamp.runsNorth ? reachAcross : reachAlong,
        lamp.runsNorth ? reachAlong : reachAcross,
      )
      ..drawCircle(
        Offset.zero,
        1,
        Paint()
          ..blendMode = BlendMode.plus
          ..shader = Gradient.radial(
            Offset.zero,
            1,
            [light, light.withValues(alpha: 0.55), light.withValues(alpha: 0)],
            const [0, 0.45, 1],
          ),
      )
      ..restore();
  }

  static void _paintSunPatches(Canvas canvas, LevelGrid grid) {
    final soft = Paint()
      ..color = _sunPatch.withValues(alpha: 0.5)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 0.09);
    final bright = Paint()..color = _sunPatch;
    for (var y = 0; y < grid.height; y++) {
      for (var x = 0; x < grid.width; x++) {
        if (grid.tileAt(x, y) != TileType.windowWall) continue;
        for (final patch in _patchesThrough(grid, x, y)) {
          canvas
            ..drawPath(patch, soft)
            ..drawPath(patch, bright);
        }
      }
    }
  }

  /// One patch for each pane of each side of the window that the sun shines
  /// out of into a room.
  static Iterable<Path> _patchesThrough(
    LevelGrid grid,
    int x,
    int y,
  ) sync* {
    for (final (stepX, stepY) in const [(1, 0), (0, -1)]) {
      final (insideX, insideY) = (x + stepX, y + stepY);
      final isRoom =
          grid.isRoofed(insideX, insideY) &&
          !grid.tileAt(insideX, insideY).isWall;
      if (!isRoom) continue;
      for (final (from, to) in _panes) {
        final patch = _patch(grid, x, y, stepX, from, to);
        if (patch != null) yield patch;
      }
    }
  }

  static Path? _patch(
    LevelGrid grid,
    int x,
    int y,
    int stepX,
    double from,
    double to,
  ) {
    final facesEast = stepX == 1;
    Offset onGlass(double along) =>
        facesEast ? Offset(x + 1, y + along) : Offset(x + along, y.toDouble());
    const travel = Offset(Daylight.sunTravelX, Daylight.sunTravelY);
    const nearest = _sillHeight * Daylight.shadowPerHeight;
    const farthest = _lintelHeight * Daylight.shadowPerHeight;
    final reach = _clearReach(grid, onGlass((from + to) / 2), travel, farthest);
    if (reach <= nearest) return null;
    return Path()..addPolygon([
      onGlass(from) + travel * nearest,
      onGlass(to) + travel * nearest,
      onGlass(to) + travel * reach,
      onGlass(from) + travel * reach,
    ], true);
  }

  /// How far the light gets before a wall stops it.
  static double _clearReach(
    LevelGrid grid,
    Offset from,
    Offset travel,
    double farthest,
  ) {
    const step = 0.05;
    for (var reach = step; reach < farthest; reach += step) {
      final at = from + travel * reach;
      if (grid.tileAt(at.dx.floor(), at.dy.floor()).isWall) return reach - step;
    }
    return farthest;
  }

  /// Darker bands along the foot of every wall.
  static void _paintWallShadows(Canvas canvas, LevelGrid grid) {
    final band = Paint()..blendMode = BlendMode.multiply;
    for (var y = 0; y < grid.height; y++) {
      for (var x = 0; x < grid.width; x++) {
        if (grid.tileAt(x, y).isWall) continue;
        for (final (dx, dy) in const [(1, 0), (-1, 0), (0, 1), (0, -1)]) {
          if (!grid.tileAt(x + dx, y + dy).isWall) continue;
          for (final (depth, grey) in _wallShadowBands) {
            canvas.drawRect(
              _alongEdge(x, y, dx, dy, depth),
              band..color = Color.fromARGB(0xFF, grey, grey, grey),
            );
          }
        }
      }
    }
  }

  /// Little light gets under the furniture.
  static void _paintShadeUnderFurniture(Canvas canvas, LevelGrid grid) {
    final shade = Paint()
      ..blendMode = BlendMode.multiply
      ..color = _castShadow
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 0.06);
    for (var y = 0; y < grid.height; y++) {
      for (var x = 0; x < grid.width; x++) {
        if (!grid.tileAt(x, y).isLow) continue;
        canvas.drawRect(Rect.fromLTWH(x.toDouble(), y.toDouble(), 1, 1), shade);
      }
    }
  }

  /// The strip of a cell that reaches [depth] in from the edge on one side.
  static Rect _alongEdge(int x, int y, int dx, int dy, double depth) {
    final left = dx == 1 ? x + 1 - depth : x.toDouble();
    final top = dy == 1 ? y + 1 - depth : y.toDouble();
    return Rect.fromLTWH(
      left,
      top,
      dx == 0 ? 1 : depth,
      dy == 0 ? 1 : depth,
    );
  }
}
