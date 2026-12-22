import 'dart:math' as math;

import 'package:my_portfolio/features/neon_protocol/domain/entities/enemy_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/pickup_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/enemy.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/level_grid.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/pickup.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/ray_caster.dart';
import 'package:vector_math/vector_math.dart';

/// Everyone and everything a map's spawns put into the world.
class LevelPopulation {
  LevelPopulation(LevelGrid grid, {required double difficulty}) {
    for (final spawn in grid.spawns) {
      _place(spawn, grid, difficulty);
    }
  }

  late final Player player;
  final List<Enemy> enemies = [];
  final List<Pickup> pickups = [];

  void _place(Spawn spawn, LevelGrid grid, double difficulty) {
    void addEnemy(EnemyType type) => enemies.add(
      Enemy(type: type, position: spawn.centre, difficulty: difficulty),
    );
    void addPickup(PickupType type) =>
        pickups.add(Pickup(type: type, position: spawn.centre));

    switch (spawn.type) {
      case SpawnType.player:
        player = Player(
          position: spawn.centre,
          angle: _mostOpenAngle(grid, spawn.centre),
        );
      case SpawnType.scout:
        addEnemy(EnemyType.scout);
      case SpawnType.guardian:
        addEnemy(EnemyType.guardian);
      case SpawnType.sentinel:
        addEnemy(EnemyType.sentinel);
      case SpawnType.energyCell:
        addPickup(PickupType.energyCell);
      case SpawnType.health:
        addPickup(PickupType.health);
      case SpawnType.ammo:
        addPickup(PickupType.ammo);
      case SpawnType.arcRepeater:
        addPickup(PickupType.arcRepeater);
      case SpawnType.railLance:
        addPickup(PickupType.railLance);
    }
  }
}

double _mostOpenAngle(LevelGrid grid, Vector2 from) {
  final hit = RayHit();
  var openAngle = 0.0;
  var openDistance = 0.0;
  for (var quarter = 0; quarter < 4; quarter++) {
    final angle = quarter * math.pi / 2;
    castRay(
      grid,
      from.x,
      from.y,
      math.cos(angle),
      math.sin(angle),
      hit,
      maxDistance: double.maxFinite,
    );
    if (hit.distance <= openDistance) continue;
    openAngle = angle;
    openDistance = hit.distance;
  }
  return openAngle;
}
