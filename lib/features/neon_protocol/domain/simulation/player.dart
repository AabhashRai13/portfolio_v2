import 'dart:math' as math;

import 'package:my_portfolio/features/neon_protocol/domain/entities/pickup_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/weapon_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/collision.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/level_grid.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player_intent.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/weapon_inventory.dart';
import 'package:vector_math/vector_math.dart';

class Player {
  Player({required this.position, this.angle = 0});

  static const double radius = 0.25;
  static const double walkSpeed = 3;
  static const double sprintSpeed = 4.8;

  /// Cells walked per step.
  static const double stride = 1.4;
  static const double maxHealth = 100;
  static const double maxShield = 50;
  static const double _healthPerPack = 25;
  static const double _secondsBeforeRecovery = 4;
  static const double _shieldPerSecond = 8;

  Vector2 position;
  double angle;
  double bobPhase = 0;
  double speed = 0;
  double health = maxHealth;
  double shield = maxShield;
  WeaponInventory weapons = WeaponInventory();
  double _secondsUnhurt = 0;

  bool get isAlive => health > 0;

  void move(PlayerIntent intent, LevelGrid grid, double dt) {
    angle += intent.turn;
    final end = moveCircle(
      grid,
      position,
      _velocity(intent) * dt,
      radius: Player.radius,
    );
    final walked = end.distanceTo(position);
    position = end;
    bobPhase += walked;
    speed = dt > 0 ? walked / dt : 0;
  }

  void takeDamage(double amount) {
    final absorbed = math.min(shield, amount);
    shield -= absorbed;
    health = math.max(0, health - (amount - absorbed));
    _secondsUnhurt = 0;
  }

  void recover(double dt) {
    final waiting = math.max(0, _secondsBeforeRecovery - _secondsUnhurt);
    final recovering = math.max(0, dt - waiting);
    _secondsUnhurt += dt;
    shield = math.min(maxShield, shield + recovering * _shieldPerSecond);
  }

  bool collect(PickupType type) => switch (type) {
    PickupType.energyCell => true,
    PickupType.health => _heal(),
    PickupType.ammo => _restock(),
    PickupType.arcRepeater => _arm(WeaponType.arcRepeater),
    PickupType.railLance => _arm(WeaponType.railLance),
  };

  bool _heal() {
    if (health >= maxHealth) return false;
    health = math.min(maxHealth, health + _healthPerPack);
    return true;
  }

  bool _restock() {
    if (!weapons.hasRoomForAmmo) return false;
    weapons.addAmmo();
    return true;
  }

  bool _arm(WeaponType type) {
    if (!weapons.canCollect(type)) return false;
    final isNew = !weapons.owns(type);
    weapons.collect(type);
    if (isNew) weapons.select(type);
    return true;
  }

  /// Radians clockwise from the view, from -π to π.
  double bearingOf(Vector2 direction) =>
      math.atan2(direction.dot(_right), direction.dot(_forward));

  Vector2 get _forward => Vector2(math.cos(angle), math.sin(angle));

  Vector2 get _right => Vector2(-math.sin(angle), math.cos(angle));

  Vector2 _velocity(PlayerIntent intent) {
    final heading = _forward * intent.forward + _right * intent.strafe;
    if (heading.length > 1) heading.normalize();
    final isSprinting = intent.sprint && intent.forward > 0;
    return heading * (isSprinting ? sprintSpeed : walkSpeed);
  }
}
