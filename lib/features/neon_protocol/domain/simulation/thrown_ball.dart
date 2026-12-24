import 'dart:math' as math;

import 'package:my_portfolio/features/neon_protocol/domain/simulation/level_grid.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player.dart';
import 'package:vector_math/vector_math.dart';

class ThrownBall {
  ThrownBall.from(Player player)
    : position = player.position.clone(),
      _velocity =
          Vector2(math.cos(player.angle), math.sin(player.angle)) *
          (_throwSpeed * math.cos(player.pitch)),
      _climb = _throwSpeed * math.sin(player.pitch) + _loft;

  static const double _throwSpeed = 8;
  static const double _loft = 1.4;
  static const double _gravity = 6;
  static const double _bounce = 0.45;
  static const double _slowestRoll = 0.6;

  final Vector2 position;
  Vector2 _velocity;
  double _climb;

  /// Above the floor, in cells.
  double height = 0.45;

  bool get isAtRest => height <= 0 && _velocity.length < _slowestRoll;

  /// Whether the ball struck anything hard enough to be heard.
  bool update(double dt, LevelGrid grid) {
    final hitsWall = _flyAcross(dt, grid);
    final hitsFloor = _fall(dt, grid);
    return hitsWall || hitsFloor;
  }

  bool _flyAcross(double dt, LevelGrid grid) {
    final step = _velocity * dt;
    final hitsSide = _isBlocked(grid, position.x + step.x, position.y);
    if (hitsSide) _velocity.x *= -_bounce;
    final x = hitsSide ? position.x : position.x + step.x;
    final hitsEnd = _isBlocked(grid, x, position.y + step.y);
    if (hitsEnd) _velocity.y *= -_bounce;
    position.setValues(x, hitsEnd ? position.y : position.y + step.y);
    return hitsSide || hitsEnd;
  }

  bool _fall(double dt, LevelGrid grid) {
    _climb -= _gravity * dt;
    height += _climb * dt;
    final isUnderRoof = grid.isRoofed(position.x.floor(), position.y.floor());
    if (isUnderRoof && height > 0.95) {
      height = 0.95;
      _climb = -_climb.abs() * _bounce;
    }
    if (height > 0) return false;
    final isHardLanding = _climb < -1;
    height = 0;
    _climb = isHardLanding ? -_climb * _bounce : 0;
    _velocity *= isHardLanding ? _bounce : math.exp(-3 * dt);
    return isHardLanding;
  }

  static bool _isBlocked(LevelGrid grid, double x, double y) =>
      grid.blocks(x.floor(), y.floor());
}
