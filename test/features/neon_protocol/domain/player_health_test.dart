import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/pickup_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/weapon_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player.dart';
import 'package:vector_math/vector_math.dart';

void main() {
  Player newPlayer() => Player(position: Vector2.zero());

  test('shield absorbs damage first', () {
    final player = newPlayer()..takeDamage(60);
    expect((player.shield, player.health), (0, 90));
  });

  test('the player is destroyed when health runs out', () {
    final almost = newPlayer()..takeDamage(149);
    expect(almost.isAlive, isTrue);
    final destroyed = newPlayer()..takeDamage(170);
    expect((destroyed.isAlive, destroyed.health), (false, 0));
  });

  test('shield recovers after 4 s without damage, at 8 per second', () {
    final player = newPlayer()
      ..takeDamage(50)
      ..recover(4);
    expect(player.shield, 0);
    player.recover(1);
    expect(player.shield, closeTo(8, 1e-6));
    player.recover(60);
    expect(player.shield, 50);
  });

  test('fresh damage restarts the wait', () {
    final player = newPlayer()
      ..takeDamage(20)
      ..recover(3)
      ..takeDamage(10)
      ..recover(3);
    expect(player.shield, 20);
    player.recover(1.5);
    expect(player.shield, closeTo(24, 1e-6));
  });

  test('a health pack is left alone at full health', () {
    final player = newPlayer();
    expect(player.collect(PickupType.health), isFalse);
    player.takeDamage(80);
    expect(player.collect(PickupType.health), isTrue);
    expect(player.health, 95);
    expect(player.collect(PickupType.health), isTrue);
    expect(player.health, 100);
  });

  test('energy cells are always taken', () {
    expect(newPlayer().collect(PickupType.energyCell), isTrue);
  });

  test('ammo is left alone without a limited weapon that has room', () {
    final player = newPlayer();
    expect(player.collect(PickupType.ammo), isFalse);
    player.weapons.collect(WeaponType.railLance);
    expect(player.collect(PickupType.ammo), isTrue);
    expect(player.collect(PickupType.ammo), isTrue);
    expect(player.collect(PickupType.ammo), isTrue);
    expect(player.collect(PickupType.ammo), isFalse);
  });

  test('a weapon already owned gives a clip until its ammo is full', () {
    final player = newPlayer();
    expect(player.collect(PickupType.railLance), isTrue);
    expect(player.weapons.owns(WeaponType.railLance), isTrue);
    player.weapons.select(WeaponType.railLance);
    expect(player.weapons.reserve, 8);
    expect(player.collect(PickupType.railLance), isTrue);
    expect(player.weapons.reserve, 12);
    expect(player.collect(PickupType.railLance), isTrue);
    expect(player.collect(PickupType.railLance), isTrue);
    expect(player.weapons.reserve, 20);
    expect(player.collect(PickupType.railLance), isFalse);
  });

  test('the Arc Repeater pickup grants the Arc Repeater', () {
    final player = newPlayer()..collect(PickupType.arcRepeater);
    expect(player.weapons.owns(WeaponType.arcRepeater), isTrue);
  });
}
