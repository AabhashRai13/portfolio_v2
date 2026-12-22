import 'dart:math' as math;

import 'package:my_portfolio/features/neon_protocol/domain/simulation/level_grid.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/ray_caster.dart';
import 'package:vector_math/vector_math.dart';

abstract interface class ShotTarget {
  Vector2 get position;
  double get radius;
  bool get canBeHit;
}

class ShotResult {
  const ShotResult({
    required this.distance,
    required this.target,
    required this.point,
  });

  final double distance;
  final ShotTarget? target;
  final Vector2 point;
}

final _wallHit = RayHit();

ShotResult resolveShot({
  required LevelGrid grid,
  required Vector2 origin,
  required double angle,
  required double range,
  required Iterable<ShotTarget> targets,
}) {
  final direction = Vector2(math.cos(angle), math.sin(angle));
  final hitsWall = castRay(
    grid,
    origin.x,
    origin.y,
    direction.x,
    direction.y,
    _wallHit,
    maxDistance: range,
  );
  var distance = hitsWall ? _wallHit.distance : range;
  ShotTarget? nearest;
  for (final target in targets) {
    if (!target.canBeHit) continue;
    final entry = _distanceToCircle(origin, direction, target);
    if (entry != null && entry < distance) {
      distance = entry;
      nearest = target;
    }
  }
  return ShotResult(
    distance: distance,
    target: nearest,
    point: origin + direction * distance,
  );
}

double? _distanceToCircle(
  Vector2 origin,
  Vector2 direction,
  ShotTarget target,
) {
  final toCentre = target.position - origin;
  final radiusSquared = target.radius * target.radius;
  if (toCentre.length2 <= radiusSquared) return 0;
  final along = toCentre.dot(direction);
  final missSquared = toCentre.length2 - along * along;
  final halfChordSquared = radiusSquared - missSquared;
  if (along < 0 || halfChordSquared < 0) return null;
  return along - math.sqrt(halfChordSquared);
}
