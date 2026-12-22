import 'package:my_portfolio/features/neon_protocol/domain/simulation/level_grid.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/ray_caster.dart';
import 'package:vector_math/vector_math.dart';

class EnergyBolt {
  EnergyBolt({
    required this.position,
    required this.velocity,
    required this.damage,
  });

  EnergyBolt.aimed({
    required Vector2 from,
    required Vector2 at,
    required double damage,
  }) : this(
         position: from.clone(),
         velocity: (at - from).normalized() * speed,
         damage: damage,
       );

  static const double speed = 7;
  static final RayHit _wallHit = RayHit();

  Vector2 position;
  Vector2 velocity;
  double damage;
  bool spent = false;
  late Vector2 _previousPosition = position;

  void update(double dt, LevelGrid grid) {
    if (spent) return;
    _previousPosition = position;
    final hitsWall = castRay(
      grid,
      position.x,
      position.y,
      velocity.x,
      velocity.y,
      _wallHit,
      maxDistance: dt,
    );
    position += velocity * (hitsWall ? _wallHit.distance : dt);
    // The next ray would skip a wall or door that this step ended inside.
    spent = hitsWall || grid.blocks(position.x.floor(), position.y.floor());
  }

  /// Whether the last step's path came within [radius] of [centre].
  bool crossed(Vector2 centre, double radius) {
    final path = position - _previousPosition;
    final toCentre = centre - _previousPosition;
    final along = path.length2 == 0
        ? 0.0
        : (toCentre.dot(path) / path.length2).clamp(0.0, 1.0);
    return (path * along).distanceTo(toCentre) < radius;
  }
}
