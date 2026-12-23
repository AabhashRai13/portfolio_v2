import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:my_portfolio/features/neon_protocol/domain/entities/level_dressing.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/ground_textures.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/wall_textures.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/camera_view.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/distance_fog.dart';

/// Lays the strip lights flat on the ceiling. They are drawn before the
/// walls, which then hide whatever hangs behind them.
class CeilingLampRenderer {
  /// A lamp is cut into pieces small enough to be drawn without perspective.
  static const int _piecesAlong = 10;
  static const int _piecesAcross = 3;
  static const int _mostLamps = 64;
  static const int _cornersAlong = _piecesAlong + 1;
  static const int _cornersAcross = _piecesAcross + 1;
  static const int _cornersPerLamp = _cornersAlong * _cornersAcross;

  /// Anything nearer is above the top of the screen.
  static const double _nearestDepth = 0.3;

  static final double _halfLength = lampFrameSize.width / textureSize / 2;
  static final double _halfWidth = lampFrameSize.height / textureSize / 2;

  final Float32List _positions = Float32List(_mostLamps * _cornersPerLamp * 2);
  final Float32List _texels = Float32List(_mostLamps * _cornersPerLamp * 2);
  final Int32List _colors = Int32List(_mostLamps * _cornersPerLamp);
  final Float32List _depths = Float32List(_mostLamps * _cornersPerLamp);
  final Uint16List _indices = Uint16List(
    _mostLamps * _piecesAlong * _piecesAcross * 6,
  );

  void render(
    Canvas canvas,
    CameraView camera,
    List<CeilingLamp> lamps,
    DistanceFog fog,
    Paint art,
  ) {
    var corners = 0;
    var indices = 0;
    for (final lamp in lamps.take(_mostLamps)) {
      if (!_isInSight(lamp, camera, fog)) continue;
      _addCorners(lamp, camera, fog, corners);
      indices = _addPieces(corners, indices);
      corners += _cornersPerLamp;
    }
    if (indices == 0) return;
    final vertices = Vertices.raw(
      VertexMode.triangles,
      Float32List.sublistView(_positions, 0, corners * 2),
      textureCoordinates: Float32List.sublistView(_texels, 0, corners * 2),
      colors: Int32List.sublistView(_colors, 0, corners),
      indices: Uint16List.sublistView(_indices, 0, indices),
    );
    canvas.drawVertices(vertices, BlendMode.modulate, art);
    vertices.dispose();
  }

  /// Some of it in front of the eye and out of the haze.
  bool _isInSight(CeilingLamp lamp, CameraView camera, DistanceFog fog) {
    final depth = camera.depthOf(lamp.x, lamp.y);
    final reach = math.sqrt(
      _halfLength * _halfLength + _halfWidth * _halfWidth,
    );
    return depth + reach > _nearestDepth && depth - reach < fog.viewDistance;
  }

  void _addCorners(
    CeilingLamp lamp,
    CameraView camera,
    DistanceFog fog,
    int first,
  ) {
    for (var across = 0; across < _cornersAcross; across++) {
      for (var along = 0; along < _cornersAlong; along++) {
        final alongShare = along / _piecesAlong;
        final acrossShare = across / _piecesAcross;
        final alongLamp = (alongShare * 2 - 1) * _halfLength;
        final acrossLamp = (acrossShare * 2 - 1) * _halfWidth;
        final x = lamp.x + (lamp.runsNorth ? acrossLamp : alongLamp);
        final y = lamp.y + (lamp.runsNorth ? alongLamp : acrossLamp);
        final depth = camera.depthOf(x, y);
        final corner = first + across * _cornersAlong + along;
        _depths[corner] = depth;
        if (depth < _nearestDepth) continue;
        _positions
          ..[corner * 2] = camera.screenXOf(x, y, depth)
          ..[corner * 2 + 1] =
              camera.horizon - 0.5 * camera.focalLength / depth;
        _texels
          ..[corner * 2] = alongShare * lampFrameSize.width
          ..[corner * 2 + 1] = acrossShare * lampFrameSize.height;
        _colors[corner] = packColor(fog.visibilityAt(depth), 1, 1, 1);
      }
    }
  }

  int _addPieces(int firstCorner, int firstIndex) {
    var next = firstIndex;
    for (var across = 0; across < _piecesAcross; across++) {
      for (var along = 0; along < _piecesAlong; along++) {
        final corner = firstCorner + across * _cornersAlong + along;
        if (!_isInFront(corner)) continue;
        _indices
          ..[next++] = corner
          ..[next++] = corner + 1
          ..[next++] = corner + _cornersAlong + 1
          ..[next++] = corner
          ..[next++] = corner + _cornersAlong + 1
          ..[next++] = corner + _cornersAlong;
      }
    }
    return next;
  }

  /// Whether the piece whose first corner this is lies wholly before the eye.
  bool _isInFront(int corner) =>
      math.min(
        math.min(_depths[corner], _depths[corner + 1]),
        math.min(
          _depths[corner + _cornersAlong],
          _depths[corner + _cornersAlong + 1],
        ),
      ) >=
      _nearestDepth;
}
