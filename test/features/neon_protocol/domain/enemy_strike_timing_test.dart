import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/enemy_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/enemy.dart';
import 'package:vector_math/vector_math.dart';

void main() {
  Enemy sentinelIn(EnemyState state) =>
      Enemy(type: EnemyType.sentinel, position: Vector2.zero())..enter(state);

  test('only an attacking enemy counts down to a strike', () {
    expect(sentinelIn(EnemyState.chase).secondsToStrike, isNull);
    expect(
      sentinelIn(EnemyState.attack).secondsToStrike,
      Enemy.windUpSeconds,
    );
  });

  test('an enemy may strike once its wind-up is over', () {
    final enemy = sentinelIn(EnemyState.attack)..advance(0.29);
    expect(enemy.isReadyToStrike, isFalse);
    enemy.advance(0.02);
    expect(enemy.isReadyToStrike, isTrue);
  });

  test('the next strike waits for the cooldown', () {
    final enemy = sentinelIn(EnemyState.attack)
      ..advance(Enemy.windUpSeconds)
      ..beginStrikeCooldown();
    expect(enemy.secondsToStrike, EnemyType.sentinel.attackInterval);
    expect(enemy.isReadyToStrike, isFalse);
  });
}
