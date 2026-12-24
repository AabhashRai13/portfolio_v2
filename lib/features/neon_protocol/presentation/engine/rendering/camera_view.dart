import 'dart:math' as math;
import 'dart:ui';

import 'package:my_portfolio/features/neon_protocol/domain/simulation/level_grid.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/ray_caster.dart';

/// The eye that the level is seen through, projected onto the screen. Walls
/// are one unit tall.
class CameraView {
  static const double _minFocalLengthPerHeight = 0.6;
  static const double _playersEyeHeight = 0.5;

  /// Where the eye goes to follow the player, in cells.
  static const double _behind = 2.3;
  static const double _toTheRight = 0.4;
  static const double _heightBehind = 0.74;

  /// Radians.
  static const double _lookDown = 0.17;
  static const double _roomFromWalls = 0.3;

  double x = 0;
  double y = 0;
  double forwardX = 1;
  double forwardY = 0;
  double focalLength = 1;
  double planeHalfWidth = 1;
  double horizon = 0;

  /// How high the eye is, from 0 on the floor to 1 at the top of the walls.
  double eyeHeight = _playersEyeHeight;

  final RayHit _wallBehind = RayHit();
  double _screenCentreX = 0;

  double get rightX => -forwardY;
  double get rightY => forwardX;

  /// Looks out of the player's own eyes.
  void update({
    required Size size,
    required double fovDegrees,
    required Player player,
    double horizonShift = 0,
  }) => _look(
    size,
    fovDegrees,
    x: player.position.x,
    y: player.position.y,
    along: player.angle,
    pitch: player.pitch,
    height: _playersEyeHeight,
    horizonShift: horizonShift,
  );

  /// Looks over the player's right shoulder from behind and above, and comes
  /// in closer wherever a wall of [grid] is in the way.
  void follow({
    required Size size,
    required double fovDegrees,
    required Player player,
    required LevelGrid grid,
    double horizonShift = 0,
  }) {
    final (aheadX, aheadY) = (math.cos(player.angle), math.sin(player.angle));
    final awayX = -aheadX * _behind - aheadY * _toTheRight;
    final awayY = -aheadY * _behind + aheadX * _toTheRight;
    final share = _clearShareOf(awayX, awayY, player, grid);
    _look(
      size,
      fovDegrees,
      x: player.position.x + awayX * share,
      y: player.position.y + awayY * share,
      along: player.angle,
      pitch: player.pitch - _lookDown * share,
      height: lerpDouble(_playersEyeHeight, _heightBehind, share)!,
      horizonShift: horizonShift,
    );
  }

  /// How much of the way to its place behind the player the eye can go, from
  /// 0 to 1, before it comes too near a wall.
  double _clearShareOf(
    double awayX,
    double awayY,
    Player player,
    LevelGrid grid,
  ) {
    final length = math.sqrt(awayX * awayX + awayY * awayY);
    final isBlocked = castRay(
      grid,
      player.position.x,
      player.position.y,
      awayX / length,
      awayY / length,
      _wallBehind,
      maxDistance: length + _roomFromWalls,
    );
    if (!isBlocked) return 1;
    return math.max(0, _wallBehind.distance - _roomFromWalls) / length;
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
