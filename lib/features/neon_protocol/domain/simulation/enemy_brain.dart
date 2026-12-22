import 'dart:math' as math;

import 'package:my_portfolio/features/neon_protocol/domain/entities/enemy_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/collision.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/enemy.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/energy_bolt.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/flow_field.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/level_grid.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/ray_caster.dart';
import 'package:vector_math/vector_math.dart';

sealed class EnemyAction {
  const EnemyAction();
}

class MeleeStrike extends EnemyAction {
  const MeleeStrike(this.damage);

  final double damage;
}

class FireBolt extends EnemyAction {
  const FireBolt(this.bolt);

  final EnergyBolt bolt;
}

class EnemyBrain {
  EnemyBrain(this._random);

  static const double _shortestRest = 1;
  static const double _longestRest = 3;
  static const int _patrolRange = 4;
  static const double _longestPatrol = 5;
  static const double _detectSeconds = 0.35;
  static const double _hurtSeconds = 0.18;
  static const double _secondsToLoseTrack = 5;
  static const double _sentinelComfortDistance = 4;
  static const double _arrivalDistance = 0.1;

  final math.Random _random;

  EnemyAction? update(
    Enemy enemy, {
    required LevelGrid grid,
    required Player player,
    required FlowField field,
    required List<Enemy> others,
    required bool heardShot,
    required double dt,
  }) {
    enemy.advance(dt);
    if (enemy.state == EnemyState.destroyed) return null;

    final turn = _Turn(enemy, grid, player, field, dt, heardShot: heardShot);
    final action = _act(turn);
    _keepClearOf(others, turn);
    return action;
  }

  EnemyAction? _act(_Turn turn) {
    switch (turn.enemy.state) {
      case EnemyState.idle:
        _idle(turn);
      case EnemyState.patrol:
        _patrol(turn);
      case EnemyState.detect:
        _detect(turn);
      case EnemyState.chase:
        _chase(turn);
      case EnemyState.attack:
        return _attack(turn);
      case EnemyState.hurt:
        _recover(turn);
      case EnemyState.destroyed:
        break;
    }
    return null;
  }

  void _idle(_Turn turn) {
    final enemy = turn.enemy;
    if (turn.noticesPlayer) return enemy.enter(EnemyState.detect);
    final restSeconds = enemy.restSeconds ??= _randomRest();
    if (enemy.stateTime < restSeconds) return;
    enemy.restSeconds = null;
    _startPatrol(turn);
  }

  void _patrol(_Turn turn) {
    final enemy = turn.enemy;
    if (turn.noticesPlayer) return enemy.enter(EnemyState.detect);
    final goal = enemy.patrolGoal;
    if (goal != null) turn.walkTo(goal);
    final isDone =
        goal == null ||
        enemy.position.distanceTo(goal) < _arrivalDistance ||
        enemy.stateTime >= _longestPatrol;
    if (isDone) enemy.enter(EnemyState.idle);
  }

  void _detect(_Turn turn) {
    turn.facePlayer();
    if (turn.enemy.stateTime >= _detectSeconds) _startChase(turn.enemy);
  }

  void _chase(_Turn turn) {
    final enemy = turn.enemy;
    if (turn.canAttack) return enemy.enter(EnemyState.attack);
    enemy.secondsWithoutSight = turn.hasSight
        ? 0
        : enemy.secondsWithoutSight + turn.dt;
    if (enemy.secondsWithoutSight >= _secondsToLoseTrack) {
      return _startPatrol(turn);
    }
    turn.closeIn();
  }

  EnemyAction? _attack(_Turn turn) {
    final enemy = turn.enemy;
    if (!turn.canAttack) {
      _startChase(enemy);
      return null;
    }
    final action = enemy.isReadyToStrike ? _strike(turn) : null;
    if (enemy.type == EnemyType.sentinel &&
        turn.distance < _sentinelComfortDistance) {
      turn.backAway();
    }
    turn.facePlayer();
    return action;
  }

  void _recover(_Turn turn) {
    if (turn.enemy.stateTime >= _hurtSeconds) _startChase(turn.enemy);
  }

  void _startPatrol(_Turn turn) => turn.enemy
    ..patrolGoal = _randomPatrolGoal(turn)
    ..enter(EnemyState.patrol);

  void _startChase(Enemy enemy) => enemy
    ..secondsWithoutSight = 0
    ..enter(EnemyState.chase);

  EnemyAction _strike(_Turn turn) {
    final enemy = turn.enemy..beginStrikeCooldown();
    return switch (enemy.type) {
      EnemyType.scout || EnemyType.guardian => MeleeStrike(enemy.damage),
      EnemyType.sentinel => FireBolt(
        EnergyBolt.aimed(
          from: enemy.position,
          at: turn.player.position,
          damage: enemy.damage,
        ),
      ),
    };
  }

  double _randomRest() =>
      _shortestRest + _random.nextDouble() * (_longestRest - _shortestRest);

  Vector2? _randomPatrolGoal(_Turn turn) {
    final cellX = turn.enemy.position.x.floor();
    final cellY = turn.enemy.position.y.floor();
    final goals = [
      for (var dy = -_patrolRange; dy <= _patrolRange; dy++)
        for (var dx = -_patrolRange; dx <= _patrolRange; dx++)
          if ((dx != 0 || dy != 0) &&
              dx * dx + dy * dy <= _patrolRange * _patrolRange &&
              !turn.grid.blocks(cellX + dx, cellY + dy) &&
              turn.grid.doorAt(cellX + dx, cellY + dy) == null)
            Vector2(cellX + dx + 0.5, cellY + dy + 0.5),
    ].where(turn.canWalkStraightTo).toList();
    return goals.isEmpty ? null : goals[_random.nextInt(goals.length)];
  }

  void _keepClearOf(List<Enemy> others, _Turn turn) {
    for (final other in others) {
      if (identical(other, turn.enemy) || !other.canBeHit) continue;
      turn.stepOutOf(other.position, other.radius, share: 0.5);
    }
    turn.stepOutOf(turn.player.position, Player.radius);
  }
}

/// What one enemy knows and can do during one step.
class _Turn {
  _Turn(
    this.enemy,
    this.grid,
    this.player,
    this.field,
    this.dt, {
    required this.heardShot,
  });

  static const double _sightRange = 10;
  static const double _hearingRange = 8;
  static final double _cosHalfSightCone = math.cos(math.pi / 3);
  static const double _straightWalkTolerance = 0.2;

  final Enemy enemy;
  final LevelGrid grid;
  final Player player;
  final FlowField field;
  final double dt;
  final bool heardShot;

  late final Vector2 toPlayer = player.position - enemy.position;
  late final double distance = toPlayer.length;
  late final bool hasSight = hasLineOfSight(
    grid,
    enemy.position,
    player.position,
  );

  bool get canAttack => distance <= enemy.type.attackRange && hasSight;

  bool get noticesPlayer =>
      (heardShot && distance <= _hearingRange) || _seesPlayer;

  bool get _seesPlayer =>
      distance <= _sightRange && _isPlayerInSightCone && hasSight;

  bool get _isPlayerInSightCone {
    final ahead = Vector2(math.cos(enemy.facing), math.sin(enemy.facing));
    return ahead.dot(toPlayer) >= distance * _cosHalfSightCone;
  }

  void facePlayer() => _face(toPlayer);

  void closeIn() {
    if (hasSight && canWalkStraightTo(player.position)) {
      return walkTo(player.position);
    }
    final direction = field.directionFrom(enemy.position);
    if (direction != null) walk(direction);
  }

  /// Stays put rather than back out of sight, or a robot at a corner would
  /// step in and out of view without ever striking.
  void backAway() {
    final start = enemy.position;
    walk(-toPlayer);
    if (!hasLineOfSight(grid, enemy.position, player.position)) {
      enemy.position = start;
    }
  }

  /// Sight alone is not enough: a wide body can catch on a corner that its
  /// centre sees past.
  bool canWalkStraightTo(Vector2 goal) {
    final end = moveCircle(
      grid,
      enemy.position,
      goal - enemy.position,
      radius: enemy.radius,
    );
    return end.distanceTo(goal) < _straightWalkTolerance;
  }

  void walkTo(Vector2 goal) {
    final offset = goal - enemy.position;
    walk(offset, atMost: offset.length);
  }

  void walk(Vector2 heading, {double atMost = double.infinity}) {
    _face(heading);
    _move(heading.normalized() * math.min(enemy.type.speed * dt, atMost));
  }

  void stepOutOf(Vector2 centre, double radius, {double share = 1}) {
    final away = enemy.position - centre;
    final gap = away.length;
    final overlap = enemy.radius + radius - gap;
    if (overlap <= 0) return;
    final direction = gap == 0 ? Vector2(1, 0) : away / gap;
    _move(direction * (overlap * share));
  }

  void _face(Vector2 heading) {
    if (heading.length2 == 0) return;
    enemy.facing = math.atan2(heading.y, heading.x);
  }

  void _move(Vector2 delta) => enemy.position = moveCircle(
    grid,
    enemy.position,
    delta,
    radius: enemy.radius,
  );
}
