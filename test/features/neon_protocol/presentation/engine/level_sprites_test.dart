import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/enemy_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/pickup_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/enemy.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_world.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/pickup.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/game_art.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/billboard.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/camera_view.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/level_sprites.dart';
import 'package:vector_math/vector_math.dart';

import '../../helpers/test_levels.dart';

void main() {
  late GameWorld world;
  late LevelSprites sprites;

  Future<void> openLevel(WidgetTester tester) async {
    final art = (await tester.runAsync(GameArt.paint))!;
    addTearDown(art.dispose);
    sprites = LevelSprites(art);
    world = GameWorld(levelOf(openField))..player.angle = 0;
  }

  Vector2 ahead(double distance) =>
      world.player.position + Vector2(distance, 0);

  Enemy addGuardian(double distance) {
    final guardian = Enemy(
      type: EnemyType.guardian,
      position: ahead(distance),
    );
    world.enemies.add(guardian);
    return guardian;
  }

  List<Billboard> inSight() => sprites.inSight(
    world,
    CameraView()..update(
      size: const Size(120, 80),
      fovDegrees: 70,
      player: world.player,
    ),
    0,
  );

  testWidgets('things behind the player or past the fog add no sprite', (
    tester,
  ) async {
    await openLevel(tester);
    for (final distance in [-2.0, 24.5]) {
      addGuardian(distance);
      world.pickups.add(
        Pickup(type: PickupType.health, position: ahead(distance)),
      );
    }
    expect(inSight(), isEmpty);

    addGuardian(2);
    expect(inSight(), isNotEmpty);
  });

  testWidgets('a wreck does not glow', (tester) async {
    await openLevel(tester);
    final guardian = addGuardian(2);
    bool isGlow(Billboard sprite) => !sprite.hasBody;
    expect(inSight().where(isGlow), hasLength(1));

    guardian
      ..enter(EnemyState.destroyed)
      ..advance(5);
    expect(inSight().where(isGlow), isEmpty);
  });

  testWidgets('a hit whitens a robot, but the killing shot hardly does', (
    tester,
  ) async {
    await openLevel(tester);
    final guardian = addGuardian(1);
    double bodyHeat() => inSight()
        .singleWhere((sprite) => sprite.hasBody && !sprite.isFlat)
        .heat;
    expect(bodyHeat(), 0);

    guardian.takeDamage(1);
    expect(bodyHeat(), greaterThan(0.5));

    guardian.takeDamage(guardian.health);
    expect(guardian.state, EnemyState.destroyed);
    expect(bodyHeat(), lessThan(0.2));
  });

  testWidgets('sprites are reused from one frame to the next', (tester) async {
    await openLevel(tester);
    addGuardian(2);
    addGuardian(5);
    final before = inSight().toSet();
    expect(inSight().toSet(), before);
  });

  testWidgets('far sprites come first, under nearer ones', (tester) async {
    await openLevel(tester);
    addGuardian(2);
    addGuardian(5);
    final standing = inSight().where((sprite) => !sprite.isFlat);
    final depths = [for (final sprite in standing) sprite.depth];
    expect(depths, [5, 5, 2, 2]);
  });
}
