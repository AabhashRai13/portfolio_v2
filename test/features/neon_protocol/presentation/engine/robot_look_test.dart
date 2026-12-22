import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/enemy_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/enemy.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/robot_sprites.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/robot_look.dart';
import 'package:vector_math/vector_math.dart';

void main() {
  Enemy enemyIn(EnemyState state, {EnemyType type = EnemyType.guardian}) =>
      Enemy(type: type, position: Vector2.zero())..enter(state);

  RobotLook lookOf(Enemy enemy, {double time = 0}) =>
      RobotLook.of(enemy, time: time);

  test('a robot steps while it walks and stands still while it rests', () {
    Set<(RobotPose, bool)> posesOver(EnemyState state) => {
      for (var time = 0.0; time < 2; time += 0.05)
        (
          lookOf(enemyIn(state), time: time).pose,
          lookOf(enemyIn(state), time: time).isMirrored,
        ),
    };
    expect(posesOver(EnemyState.chase), {
      (RobotPose.stand, false),
      (RobotPose.stride, false),
      (RobotPose.stride, true),
    });
    expect(posesOver(EnemyState.idle), {(RobotPose.stand, false)});
  });

  test('a strike is announced by a growing charge', () {
    final enemy = enemyIn(EnemyState.attack)..advance(0.1);
    final early = lookOf(enemy);
    final late = lookOf(enemy..advance(0.15));
    expect(early.pose, RobotPose.attack);
    expect(late.charge, greaterThan(early.charge));
  });

  test('a robot lunges as it strikes, then waits for the next wind-up', () {
    final enemy = enemyIn(EnemyState.attack)
      ..advance(0.3)
      ..beginStrikeCooldown();
    expect(lookOf(enemy).size, greaterThan(1.1));

    enemy.advance(0.6);
    expect(lookOf(enemy).pose, RobotPose.stand);

    enemy.advance(0.75);
    expect(lookOf(enemy).pose, RobotPose.attack);
    expect(lookOf(enemy).charge, greaterThan(0));
  });

  test('a wind-up broken by a hit does not end in a lunge', () {
    final enemy = enemyIn(EnemyState.attack)
      ..advance(0.2)
      ..takeDamage(1);
    expect(enemy.state, EnemyState.attack);
    expect(lookOf(enemy).pose, RobotPose.stand);
  });

  test('a staggered robot flashes, then cools', () {
    final enemy = enemyIn(EnemyState.hurt, type: EnemyType.scout);
    final struck = lookOf(enemy);
    expect(struck.pose, RobotPose.hurt);
    expect(struck.heat, greaterThan(0.5));
    expect(lookOf(enemy..advance(0.15)).heat, lessThan(struck.heat / 2));
  });

  test('a destroyed robot breaks up and leaves a wreck that goes cold', () {
    final enemy = enemyIn(EnemyState.destroyed);
    final poses = [lookOf(enemy).pose];
    for (var i = 0; i < 300; i++) {
      final pose = lookOf(enemy..advance(1 / 60)).pose;
      if (pose != poses.last) poses.add(pose);
    }
    expect(poses, [RobotPose.burst, RobotPose.shatter, RobotPose.wreck]);
    expect(lookOf(enemy).light, 0);
  });
}
