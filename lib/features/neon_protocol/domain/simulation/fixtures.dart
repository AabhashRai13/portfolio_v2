import 'dart:math' as math;

import 'package:my_portfolio/features/neon_protocol/domain/entities/tile_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/collision.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/door.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/hunter.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/level_grid.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/ray_caster.dart';
import 'package:vector_math/vector_math.dart';

enum Interaction { openDoor, hide, leaveHiding }

/// A shut door that began to open, by its centre.
typedef DoorOpening = ({Vector2 position, bool isByPlayer});

/// The doors and hiding places that the player can use.
class Fixtures {
  Fixtures(this._grid);

  static const double _reach = 1.4;

  final LevelGrid _grid;
  final RayHit _faced = RayHit();
  Door? _openedByPlayer;

  Interaction? availableTo(Player player) {
    if (player.isHiding) return Interaction.leaveHiding;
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
    if (_faced.tile.isHidingPlace) return Interaction.hide;
    final isShutDoor = _faced.tile == TileType.door && !_facedDoor.isOpening;
    return isShutDoor ? Interaction.openDoor : null;
  }

  Interaction? operate(Player player) {
    final interaction = availableTo(player);
    switch (interaction) {
      case Interaction.openDoor:
        _openedByPlayer = _facedDoor..open();
      case Interaction.hide:
        player.hideIn(
          _faced.cellX,
          _faced.cellY,
          outwards: _outOfFacedSide(player),
        );
      case Interaction.leaveHiding:
        player.leaveHiding();
      case null:
        break;
    }
    return interaction;
  }

  List<DoorOpening> updateDoors(
    double dt,
    Player player,
    List<Hunter> hunters,
  ) {
    final openings = <DoorOpening>[];
    for (final door in _grid.doors) {
      if (door.isOpening && door.openness == 0) {
        openings.add((
          position: Vector2(door.x + 0.5, door.y + 0.5),
          isByPlayer: identical(door, _openedByPlayer),
        ));
      }
      final isOccupied =
          door.openness > 0 && _isOccupied(door, player, hunters);
      door.update(dt, occupied: isOccupied);
    }
    _openedByPlayer = null;
    return openings;
  }

  Vector2 _outOfFacedSide(Player player) => _faced.crossedVertical
      ? Vector2(-math.cos(player.angle).sign, 0)
      : Vector2(0, -math.sin(player.angle).sign);

  Door get _facedDoor => _grid.doorAt(_faced.cellX, _faced.cellY)!;

  static bool _isOccupied(Door door, Player player, List<Hunter> hunters) =>
      overlapsCell(player.position, Player.radius, door.x, door.y) ||
      hunters.any(
        (hunter) =>
            overlapsCell(hunter.position, Hunter.radius, door.x, door.y),
      );
}
