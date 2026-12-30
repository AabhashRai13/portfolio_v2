import 'dart:math' as math;
import 'dart:ui';

import 'package:my_portfolio/features/neon_protocol/domain/simulation/player.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/shoulder_eye.dart';

/// The eye that the level is seen through, projected onto the screen. Walls
/// are one unit tall.
class CameraView {
  static const double _minFocalLengthPerHeight = 0.6;
  static const double _playersEyeHeight = 0.5;

  double x = 0;
  double y = 0;
  double forwardX = 1;
  double forwardY = 0;
  double focalLength = 1;
  double planeHalfWidth = 1;
  double horizon = 0;

  /// How high the eye is, from 0 on the floor to 1 at the top of the walls.
  double eyeHeight = _playersEyeHeight;

  /// The depth from which on there is anything to see.
  double cut = 0;

  /// Where the player is whom the eye follows, and how far whatever low thing
  /// is nearer than him has faded, from 0 to 1.
  double playerX = 0;
  double playerY = 0;
  double playerDepth = 0;
  double veil = 0;

  double _screenCentreX = 0;

  double get rightX => -forwardY;
  double get rightY => forwardX;

  /// Looks out of the player's own eyes.
  void update({
    required Size size,
    required double fovDegrees,
    required Player player,
    double horizonShift = 0,
  }) {
    _look(
      size,
      fovDegrees,
      x: player.position.x,
      y: player.position.y,
      along: player.angle,
      pitch: player.pitch,
      height: _playersEyeHeight,
      horizonShift: horizonShift,
    );
    cut = 0;
    veil = 0;
    playerDepth = 0;
  }

  /// Looks from where the player is watched from, the way he looks.
  void follow({
    required Size size,
    required double fovDegrees,
    required Player player,
    required ShoulderEye eye,
    double horizonShift = 0,
  }) {
    _look(
      size,
      fovDegrees,
      x: eye.x,
      y: eye.y,
      along: player.angle,
      pitch: eye.pitch,
      height: eye.height,
      horizonShift: horizonShift,
    );
    cut = eye.cut;
    veil = eye.veil;
    playerX = player.position.x;
    playerY = player.position.y;
    playerDepth = depthOf(playerX, playerY);
  }

  void _look(
    Size size,
    double fovDegrees, {
    required double x,
    required double y,
    required double along,
    required double pitch,
    required double height,
    required double horizonShift,
  }) {
    this.x = x;
    this.y = y;
    forwardX = math.cos(along);
    forwardY = math.sin(along);
    eyeHeight = height;
    final halfFov = fovDegrees * math.pi / 360;
    focalLength = math.max(
      size.width / (2 * math.tan(halfFov)),
      _minFocalLengthPerHeight * size.height,
    );
    planeHalfWidth = size.width / (2 * focalLength);
    horizon = size.height / 2 + math.tan(pitch) * focalLength + horizonShift;
    _screenCentreX = size.width / 2;
  }

  /// Where the floor meets the eye's sight at a [depth] in front of it.
  double floorAt(double depth) => horizon + eyeHeight * focalLength / depth;

  /// Where the top of a wall does.
  double wallTopAt(double depth) =>
      horizon - (1 - eyeHeight) * focalLength / depth;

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
