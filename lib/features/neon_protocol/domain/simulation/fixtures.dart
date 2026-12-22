import 'dart:math' as math;

import 'package:my_portfolio/features/neon_protocol/domain/entities/tile_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/collision.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/door.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/enemy.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/level_grid.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/ray_caster.dart';
import 'package:vector_math/vector_math.dart';

enum Interaction { door, charger }

/// The doors and shield chargers that the player can operate.
class Fixtures {
  Fixtures(this._grid);

  static const double _reach = 1.4;

  final LevelGrid _grid;
  final Set<(int, int)> _spentChargers = {};
  final RayHit _faced = RayHit();

  bool isChargerSpent(int x, int y) => _spentChargers.contains((x, y));

  Interaction? availableTo(Player player) {
    final reachesFixture = castRay(
      _grid,
      player.position.x,
      player.position.y,
      math.cos(player.angle),
      math.sin(player.angle),
      _faced,
      maxDistance: _reach,
      movingDoorsAreShut: true,
    );
    if (!reachesFixture) return null;
    return switch (_faced.tile) {
      TileType.door when !_facedDoor.isOpening => Interaction.door,
      TileType.shieldCharger when _canCharge(player) => Interaction.charger,
      _ => null,
    };
  }

  Interaction? operate(Player player) {
    final interaction = availableTo(player);
    switch (interaction) {
      case Interaction.door:
        _facedDoor.open();
      case Interaction.charger:
        _spentChargers.add((_faced.cellX, _faced.cellY));
        player.shield = Player.maxShield;
      case null:
        break;
    }
    return interaction;
  }

  Vector2 get facedCentre => Vector2(_faced.cellX + 0.5, _faced.cellY + 0.5);

  /// Whether any doorway opened up or closed off.
  bool updateDoors(double dt, Player player, List<Enemy> enemies) {
    var changed = false;
    for (final door in _grid.doors) {
      final wasPassable = door.isPassable;
      final occupied = door.openness > 0 && _isOccupied(door, player, enemies);
      door.update(dt, occupied: occupied);
      if (door.isPassable != wasPassable) changed = true;
    }
    return changed;
  }

  Door get _facedDoor => _grid.doorAt(_faced.cellX, _faced.cellY)!;

  bool _canCharge(Player player) =>
      player.shield < Player.maxShield &&
      !isChargerSpent(_faced.cellX, _faced.cellY);

  bool _isOccupied(Door door, Player player, List<Enemy> enemies) =>
      overlapsCell(player.position, Player.radius, door.x, door.y) ||
      enemies.any(
        (enemy) =>
            enemy.canBeHit &&
            overlapsCell(enemy.position, enemy.radius, door.x, door.y),
      );
}
