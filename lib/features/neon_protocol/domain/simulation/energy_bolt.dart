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

  void update(double dt, LevelGrid grid) {
    if (spent) return;
    spent = castRay(
      grid,
      position.x,
      position.y,
      velocity.x,
      velocity.y,
      _wallHit,
      maxDistance: dt,
    );
    position += velocity * (spent ? _wallHit.distance : dt);
  }
}
