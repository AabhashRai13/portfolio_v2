import 'dart:math' as math;

import 'package:my_portfolio/features/neon_protocol/domain/entities/tile_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/level_grid.dart';
import 'package:vector_math/vector_math.dart';

class ThrownBall {
  /// Leaves the hand at [from] and comes down through [target].
  ThrownBall({
    required Vector2 from,
    required Vector2 target,
    required double targetHeight,
    required double facing,
    double speed = hardestThrow,
  }) : position = from.clone(),
       thrownFrom = from.clone(),
       _start = from.clone(),
       _velocity = Vector2.zero() {
    final across = target - from;
    final distance = across.length;
    final seconds = math.max(distance, _shortestThrow) / speed;
    _velocity = distance == 0
        ? Vector2(math.cos(facing), math.sin(facing)) * speed
        : across * (speed / distance);
    _climb = (targetHeight - handHeight) / seconds + _gravity * seconds / 2;
  }

  /// Fast enough to lob a ball over [distance] under a ceiling.
  static double speedOfALob(double distance) =>
      math.max(_slowestLob, distance / _longestLobSeconds);

  /// In cells per second, along the floor.
  static const double hardestThrow = 14;
  static const double _slowestLob = 9;
  static const double _longestLobSeconds = 0.85;
  static const double handHeight = 0.45;
  static const double radius = 0.1;
  static const double _shortestThrow = 0.5;
  static const double _clearsFurniture = TileType.lowHeight - 0.1;
  static const double _gravity = 6;
  static const double _bounce = 0.45;

  /// Less than it keeps off a wall, so that it stays near where it came down.
  static const double _speedKeptOffTheFloor = 0.3;
  static const double _slowestRoll = 0.6;
  static const double _slowestBlow = 2.5;
  static const double _speedKeptOffABody = 0.2;

  final Vector2 position;
  final Vector2 thrownFrom;

  /// Where it was a step ago.
  final Vector2 _start;
  Vector2 _velocity;
  double _climb = 0;

  /// Above the floor, in cells.
  double height = handHeight;

  /// What it would come to rest on here: the floor, or the top of a desk.
  double _ground = 0;

  bool get isAtRest => height <= _ground && _velocity.length < _slowestRoll;

  /// Whether the ball struck anything hard enough to be heard.
  bool update(double dt, LevelGrid grid) {
    _start.setFrom(position);
    final hitsWall = _flyAcross(dt, grid);
    final hitsFloor = _fall(dt, grid);
    return hitsWall || hitsFloor;
  }

  /// Whether its last step took it, still fast enough to hurt, into somebody
  /// who stands at [centre] and is [tall].
  bool strikes(Vector2 centre, {required double within, required double tall}) {
    if (_velocity.length < _slowestBlow || height > tall) return false;
    final step = position - _start;
    final toCentre = centre - _start;
    final share = step.length2 == 0
        ? 0.0
        : (toCentre.dot(step) / step.length2).clamp(0.0, 1.0);
    return (_start + step * share).distanceTo(centre) < within + radius;
  }

  /// Drops off whoever stands at [centre], with most of its speed gone.
  void glanceOff(Vector2 centre) {
    final away = position - centre;
    final direction = away.length2 == 0
        ? -_velocity.normalized()
        : away.normalized();
    _velocity = direction * (_velocity.length * _speedKeptOffABody);
    _climb = 1;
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
    final isOverFurniture = grid
        .tileAt(position.x.floor(), position.y.floor())
        .isLow;
    _ground = isOverFurniture ? TileType.lowHeight : 0;
    if (height > _ground) return false;
    final isHardLanding = _climb < -1;
    height = _ground;
    _climb = isHardLanding ? -_climb * _bounce : 0;
    _velocity *= isHardLanding ? _speedKeptOffTheFloor : math.exp(-3 * dt);
    return isHardLanding;
  }

  /// Only a ball that has come down low runs into the furniture.
  bool _isBlocked(LevelGrid grid, double x, double y) {
    final (cellX, cellY) = (x.floor(), y.floor());
    return grid.blocksFlight(cellX, cellY) ||
        height < _clearsFurniture && grid.tileAt(cellX, cellY).isLow;
  }
}
