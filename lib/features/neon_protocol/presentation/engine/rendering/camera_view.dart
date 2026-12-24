import 'dart:math' as math;
import 'dart:ui';

import 'package:my_portfolio/features/neon_protocol/domain/simulation/player.dart';

/// The player's eye projected onto the screen. Walls are one unit tall and
/// the eye sits halfway up them.
class CameraView {
  static const double _minFocalLengthPerHeight = 0.6;

  double x = 0;
  double y = 0;
  double forwardX = 1;
  double forwardY = 0;
  double focalLength = 1;
  double planeHalfWidth = 1;
  double horizon = 0;

  double _screenCentreX = 0;

  double get rightX => -forwardY;
  double get rightY => forwardX;

  void update({
    required Size size,
    required double fovDegrees,
    required Player player,
    double horizonShift = 0,
  }) {
    x = player.position.x;
    y = player.position.y;
    forwardX = math.cos(player.angle);
    forwardY = math.sin(player.angle);
    final halfFov = fovDegrees * math.pi / 360;
    focalLength = math.max(
      size.width / (2 * math.tan(halfFov)),
      _minFocalLengthPerHeight * size.height,
    );
    planeHalfWidth = size.width / (2 * focalLength);
    horizon =
        size.height / 2 + math.tan(player.pitch) * focalLength + horizonShift;
    _screenCentreX = size.width / 2;
  }

  /// A point beside or behind the eye has a depth of zero or less and no
  /// meaningful screen position.
  ({double depth, double screenX}) project(double worldX, double worldY) {
    final depth = depthOf(worldX, worldY);
    return (depth: depth, screenX: screenXOf(worldX, worldY, depth));
  }

  double depthOf(double worldX, double worldY) =>
      (worldX - x) * forwardX + (worldY - y) * forwardY;

  double screenXOf(double worldX, double worldY, double depth) {
    final sideways = (worldX - x) * rightX + (worldY - y) * rightY;
    return _screenCentreX + sideways / depth * focalLength;
  }
}
