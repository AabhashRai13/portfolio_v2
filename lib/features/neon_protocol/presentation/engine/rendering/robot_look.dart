import 'dart:math' as math;

import 'package:my_portfolio/features/neon_protocol/domain/entities/enemy_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/enemy.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/robot_sprites.dart';

/// How a robot appears at one moment, so that its state shows at a glance.
class RobotLook {
  const RobotLook(
    this.pose, {
    this.isMirrored = false,
    this.lift = 0,
    this.shift = 0,
    this.size = 1,
    this.light = _restingLight,
    this.charge = 0,
    this.heat = 0,
  });

  factory RobotLook.of(Enemy enemy, {required double time}) =>
      switch (enemy.state) {
        EnemyState.idle => RobotLook._idle(enemy, time),
        EnemyState.patrol ||
        EnemyState.chase => RobotLook._walking(enemy, time),
        EnemyState.detect => RobotLook._alerted(enemy),
        EnemyState.attack => RobotLook._attacking(enemy, time),
        EnemyState.hurt => RobotLook._staggered(enemy),
        EnemyState.destroyed => RobotLook._breakingUp(enemy),
      };

  factory RobotLook._idle(Enemy enemy, double time) => RobotLook(
    RobotPose.stand,
    lift: _hover(enemy, time),
    light: 0.75 + 0.15 * math.sin(time * 2 + enemy.position.x),
  );

  factory RobotLook._walking(Enemy enemy, double time) {
    final step = (time * _stepsPerSecond(enemy.type)).floor() % 4;
    final isStriding = step.isOdd;
    return RobotLook(
      isStriding ? RobotPose.stride : RobotPose.stand,
      isMirrored: step == 3,
      lift: _hover(enemy, time) + (isStriding ? 0.012 : 0),
    );
  }

  factory RobotLook._alerted(Enemy enemy) {
    final progress = math.min(1, enemy.stateTime / _alertSeconds);
    return RobotLook(
      RobotPose.stand,
      lift: math.sin(progress * math.pi) * 0.07,
      light: 1,
      charge: 1 - progress.toDouble(),
    );
  }

  factory RobotLook._attacking(Enemy enemy, double time) {
    final toStrike = enemy.secondsToStrike!;
    final sinceStrike = enemy.type.attackInterval - toStrike;
    // A hit during the wind-up restarts the interval without a strike.
    final hasStruck = enemy.stateTime - sinceStrike >= Enemy.windUpSeconds;
    if (hasStruck && sinceStrike < _lungeSeconds) {
      final reach = 1 - sinceStrike / _lungeSeconds;
      return RobotLook(RobotPose.attack, size: 1 + 0.16 * reach, light: 1);
    }
    if (toStrike > Enemy.windUpSeconds) {
      return RobotLook(RobotPose.stand, lift: _hover(enemy, time));
    }
    final charge = (1 - toStrike / Enemy.windUpSeconds).clamp(0.0, 1.0);
    return RobotLook(
      RobotPose.attack,
      size: 1 - 0.05 * charge,
      light: 1,
      charge: charge,
    );
  }

  factory RobotLook._staggered(Enemy enemy) {
    final fading = math.max<double>(0, 1 - enemy.stateTime / _staggerSeconds);
    return RobotLook(
      RobotPose.hurt,
      shift: math.sin(enemy.stateTime * 90) * 0.04 * fading,
      light: 0.6,
      heat: 0.7 * fading,
    );
  }

  factory RobotLook._breakingUp(Enemy enemy) {
    final elapsed = enemy.stateTime;
    if (elapsed < _burstSeconds) {
      return const RobotLook(
        RobotPose.burst,
        size: 1.12,
        light: 1,
        charge: 0.25,
        heat: 0.15,
      );
    }
    if (elapsed < _shatterSeconds) {
      final progress =
          (elapsed - _burstSeconds) / (_shatterSeconds - _burstSeconds);
      return RobotLook(
        RobotPose.shatter,
        size: 1.1 + 0.25 * progress,
        lift: 0.06 - 0.12 * progress * progress,
        light: 1,
        heat: 0.35 * (1 - progress),
      );
    }
    return RobotLook(
      RobotPose.wreck,
      light: math.max(0, 1 - elapsed / _embersSeconds),
    );
  }

  static const double _restingLight = 0.95;
  static const double _lungeSeconds = 0.18;
  static const double _alertSeconds = 0.35;
  static const double _staggerSeconds = 0.18;
  static const double _burstSeconds = 0.09;
  static const double _shatterSeconds = 0.34;
  static const double _embersSeconds = 4;

  final RobotPose pose;
  final bool isMirrored;

  /// Rise above the floor and offset to the side, in cells.
  final double lift;
  final double shift;
  final double size;

  /// Brightness of the robot's lamps, from 0 to 1.
  final double light;

  /// Build-up towards the next strike, from 0 to 1.
  final double charge;

  /// How white-hot the armour is, from 0 to 1.
  final double heat;

  static double _hover(Enemy enemy, double time) =>
      enemy.type == EnemyType.sentinel
      ? 0.03 + 0.025 * math.sin(time * 2.4 + enemy.position.y)
      : 0;

  static double _stepsPerSecond(EnemyType type) => switch (type) {
    EnemyType.scout => 12,
    EnemyType.guardian => 6,
    EnemyType.sentinel => 10,
  };
}
