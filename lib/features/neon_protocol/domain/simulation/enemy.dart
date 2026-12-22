import 'dart:math' as math;

import 'package:my_portfolio/features/neon_protocol/domain/entities/enemy_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/shot.dart';
import 'package:vector_math/vector_math.dart';

enum EnemyState { idle, patrol, detect, chase, attack, hurt, destroyed }

class Enemy implements ShotTarget {
  Enemy({required this.type, required this.position, double difficulty = 1})
    : health = type.health * difficulty,
      damage = type.damage * difficulty;

  static const double windUpSeconds = 0.3;
  static const double _guardianStaggerDamage = 40;

  final EnemyType type;
  final double damage;

  @override
  Vector2 position;
  double facing = 0;
  double health;
  EnemyState state = EnemyState.idle;
  double stateTime = 0;

  double? restSeconds;
  Vector2? patrolGoal;
  double secondsWithoutSight = 0;
  double _strikeCooldown = 0;

  @override
  double get radius => type.radius;

  @override
  bool get canBeHit => state != EnemyState.destroyed;

  /// Null unless this enemy is attacking; zero or less once it may strike.
  double? get secondsToStrike => state == EnemyState.attack
      ? math.max(windUpSeconds - stateTime, _strikeCooldown)
      : null;

  bool get isReadyToStrike => (secondsToStrike ?? 1) <= 0;

  bool get _isWindingUp =>
      state == EnemyState.attack && stateTime < windUpSeconds;

  void enter(EnemyState next) {
    state = next;
    stateTime = 0;
  }

  void advance(double dt) {
    stateTime += dt;
    _strikeCooldown = math.max(0, _strikeCooldown - dt);
  }

  void beginStrikeCooldown() => _strikeCooldown = type.attackInterval;

  void takeDamage(double amount) {
    if (state == EnemyState.destroyed) return;
    health = math.max(0, health - amount);
    if (_isWindingUp) beginStrikeCooldown();
    if (health == 0) {
      enter(EnemyState.destroyed);
    } else if (_isStaggeredBy(amount)) {
      enter(EnemyState.hurt);
    } else if (_isUnaware) {
      enter(EnemyState.detect);
    }
  }

  bool get _isUnaware => state == EnemyState.idle || state == EnemyState.patrol;

  bool _isStaggeredBy(double amount) =>
      type != EnemyType.guardian || amount >= _guardianStaggerDamage;
}
