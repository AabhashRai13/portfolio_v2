import 'dart:math' as math;

import 'package:my_portfolio/features/neon_protocol/domain/entities/hunter_profile.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/weapon.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/hunter.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/level_grid.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/ray_caster.dart';
import 'package:vector_math/vector_math.dart';

/// Something that hurt the player, and whose it was.
typedef Blow = ({HunterProfile by, double damage});

/// A shot from a slingshot, which flies straight until it meets something.
class Stone {
  Stone({
    required this.position,
    required Vector2 towards,
    required this.by,
    required this.damage,
  }) : _velocity = (towards - position).normalized() * speed;

  /// In cells per second.
  static const double speed = 11;
  static const double _furthest = 10;
  static const double _reach = Player.radius + 0.1;

  final Vector2 position;
  final HunterProfile by;
  final double damage;
  final Vector2 _velocity;
  double _flown = 0;

  bool get isSpent => _flown >= _furthest;

  /// Goes over the furniture, unless the player has got [behindFurniture].
  void fly(double dt, LevelGrid grid, {required bool behindFurniture}) {
    position.add(_velocity * dt);
    _flown += speed * dt;
    final (x, y) = (position.x.floor(), position.y.floor());
    final isStopped = behindFurniture
        ? grid.blocks(x, y)
        : grid.blocksFlight(x, y);
    if (isStopped) _flown = _furthest;
  }

  bool strikes(Player player) =>
      !player.isHiding && position.distanceTo(player.position) < _reach;
}

/// How the armed hunters set about a player whom they are chasing.
class Attacks {
  Attacks(this._grid);

  /// How much further than a weapon reaches a blow still lands, once begun.
  static const double _followThrough = 0.15;

  final LevelGrid _grid;
  final List<Stone> stones = [];

  /// Tells [onStrike] of every swing and shot, and [onBlow] of each one
  /// that finds the player.
  void update(
    List<Hunter> hunters,
    Player player,
    double dt, {
    required void Function(Hunter hunter) onStrike,
    required void Function(Blow blow) onBlow,
  }) {
    for (final hunter in hunters) {
      final weapon = hunter.profile.weapon;
      if (weapon == null) continue;
      final hasStruck = _goOnWith(weapon, hunter, player, dt);
      if (!hasStruck) continue;
      onStrike(hunter);
      if (weapon.shoots && !_isPointBlank(hunter, player)) {
        _shoot(weapon, hunter, player);
      } else if (_hasInReach(hunter, player, weapon.reach + _followThrough)) {
        onBlow((by: hunter.profile, damage: weapon.damage));
      }
    }
    _flyStones(player, dt, onBlow);
  }

  /// Whether his blow falls on this step. A stun or a shove breaks one off.
  bool _goOnWith(Weapon weapon, Hunter hunter, Player player, double dt) {
    if (hunter.isHelpless) {
      hunter.windUp = null;
      return false;
    }
    hunter.restLeft = math.max(0, hunter.restLeft - dt);
    final windUp = hunter.windUp;
    if (windUp == null) {
      final canBegin =
          hunter.restLeft == 0 &&
          !hunter.isStartled &&
          _hasInReach(hunter, player, weapon.reach);
      if (canBegin) hunter.windUp = weapon.windUp;
      return false;
    }
    if (windUp > dt) {
      hunter.windUp = windUp - dt;
      return false;
    }
    hunter
      ..windUp = null
      ..restLeft = weapon.rest;
    return true;
  }

  bool _hasInReach(Hunter hunter, Player player, double reach) =>
      hunter.isChasing &&
      hunter.seesPlayer &&
      !player.isHiding &&
      hunter.position.distanceTo(player.position) <= reach &&
      hasLineOfSight(_grid, hunter.position, player.position);

  /// Too near for a stone to fly.
  static bool _isPointBlank(Hunter hunter, Player player) =>
      hunter.position.distanceTo(player.position) < Stone._reach;

  void _shoot(Weapon weapon, Hunter hunter, Player player) {
    stones.add(
      Stone(
        position: hunter.position.clone(),
        towards: player.position,
        by: hunter.profile,
        damage: weapon.damage,
      ),
    );
  }

  void _flyStones(
    Player player,
    double dt,
    void Function(Blow blow) onBlow,
  ) {
    for (final stone in stones) {
      stone.fly(dt, _grid, behindFurniture: player.isLow);
    }
    stones.removeWhere((stone) {
      if (stone.isSpent) return true;
      if (!stone.strikes(player)) return false;
      onBlow((by: stone.by, damage: stone.damage));
      return true;
    });
  }
}
