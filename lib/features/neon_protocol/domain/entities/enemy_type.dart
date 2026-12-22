enum EnemyType {
  scout(
    health: 40,
    speed: 2.6,
    damage: 8,
    attackRange: 1.1,
    attackInterval: 0.8,
    radius: 0.25,
    score: 100,
  ),
  guardian(
    health: 160,
    speed: 1.1,
    damage: 22,
    attackRange: 1.5,
    attackInterval: 1.5,
    radius: 0.4,
    score: 250,
  ),
  sentinel(
    health: 80,
    speed: 1.4,
    damage: 12,
    attackRange: 9,
    attackInterval: 1.6,
    radius: 0.3,
    score: 200,
  );

  const EnemyType({
    required this.health,
    required this.speed,
    required this.damage,
    required this.attackRange,
    required this.attackInterval,
    required this.radius,
    required this.score,
  });

  final double health;
  final double speed;
  final double damage;
  final double attackRange;
  final double attackInterval;
  final double radius;
  final int score;
}
