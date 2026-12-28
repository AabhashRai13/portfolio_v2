import 'dart:math' as math;

import 'package:my_portfolio/features/neon_protocol/domain/entities/level_definition.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/tile_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/collision.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/door.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/hunter.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/level_grid.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/ray_caster.dart';
import 'package:vector_math/vector_math.dart';

enum Interaction {
  openDoor,
  hide,
  leaveHiding,
  soundAlarm,
  useExtinguisher,
  drink,
  readRota,
}

/// The doors, hiding places, fire points and rotas that the player can use.
class Fixtures {
  Fixtures(this._grid, {Set<Cell> rotas = const {}}) : _rotas = rotas;

  static const double _reach = 1.4;

  final LevelGrid _grid;
  final Set<Cell> _rotas;
  final RayHit _faced = RayHit();

  Interaction? availableTo(Player player) {
    if (player.isHiding) return Interaction.leaveHiding;
    if (!_reachesWhatHeFaces(player)) return null;
    return switch (_faced.tile) {
      TileType(isHidingPlace: true) => Interaction.hide,
      TileType.fireAlarm => Interaction.soundAlarm,
      TileType.fireExtinguisher => Interaction.useExtinguisher,
      TileType.waterFountain when player.health < Player.fullHealth =>
        Interaction.drink,
      TileType.door when !_facedDoor.isOpening => Interaction.openDoor,
      _ when _rotas.contains(_facedCell) => Interaction.readRota,
      _ => null,
    };
  }

  Cell get _facedCell => (x: _faced.cellX, y: _faced.cellY);

  bool _reachesWhatHeFaces(Player player) => castRay(
    _grid,
    player.position.x,
    player.position.y,
    math.cos(player.angle),
    math.sin(player.angle),
    _faced,
    maxDistance: _reach,
    movingDoorsAreShut: true,
  );

  /// The middle of the door or hiding place that was last looked at.
  Vector2 get facedCentre => Vector2(_faced.cellX + 0.5, _faced.cellY + 0.5);

  Interaction? operate(Player player) {
    final interaction = availableTo(player);
    switch (interaction) {
      case Interaction.openDoor:
        _facedDoor.open();
      case Interaction.hide:
        player.hideIn(
          _faced.cellX,
          _faced.cellY,
          outwards: _outOfFacedSide(player),
        );
      case Interaction.leaveHiding:
        player.leaveHiding();
      case Interaction.soundAlarm:
        _replaceFaced(TileType.soundedFireAlarm);
      case Interaction.useExtinguisher:
        _replaceFaced(TileType.emptyBracket);
      case Interaction.drink:
        player.recover();
      case Interaction.readRota || null:
        break;
    }
    return interaction;
  }

  /// The centres of the doors that began to open.
  List<Vector2> updateDoors(double dt, Player player, List<Hunter> hunters) {
    final opened = <Vector2>[];
    for (final door in _grid.doors) {
      if (door.isOpening && door.openness == 0) {
        opened.add(Vector2(door.x + 0.5, door.y + 0.5));
      }
      final isOccupied =
          door.openness > 0 && _isOccupied(door, player, hunters);
      door.update(dt, occupied: isOccupied);
    }
    return opened;
  }

  void _replaceFaced(TileType tile) =>
      _grid.replace(_faced.cellX, _faced.cellY, tile);

  Door get _facedDoor => _grid.doorAt(_faced.cellX, _faced.cellY)!;

  Vector2 _outOfFacedSide(Player player) => _faced.crossedVertical
      ? Vector2(-math.cos(player.angle).sign, 0)
      : Vector2(0, -math.sin(player.angle).sign);

  static bool _isOccupied(Door door, Player player, List<Hunter> hunters) =>
      overlapsCell(player.position, Player.radius, door.x, door.y) ||
      hunters.any(
        (hunter) =>
            overlapsCell(hunter.position, Hunter.radius, door.x, door.y),
      );
}
