import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/weapon_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/weapon_inventory.dart';

void main() {
  WeaponInventory holding(WeaponType type) => WeaponInventory()
    ..collect(type)
    ..select(type);

  void fire(WeaponInventory weapons, int shots) {
    for (var i = 0; i < shots; i++) {
      expect(weapons.tryFire(), FireOutcome.fired);
      weapons.update(1);
    }
  }

  void reload(WeaponInventory weapons) {
    expect(weapons.startReload(), isTrue);
    weapons.update(weapons.current.reloadSeconds);
  }

  test('starts with a full Pulse Blaster only', () {
    final weapons = WeaponInventory();
    expect(weapons.current, WeaponType.pulseBlaster);
    expect(weapons.clip, 12);
    expect(WeaponType.values.where(weapons.owns), [WeaponType.pulseBlaster]);
  });

  test('fires, empties, then reloads from reserve', () {
    final weapons = holding(WeaponType.railLance);
    for (var i = 0; i < 4; i++) {
      expect(weapons.tryFire(), FireOutcome.fired);
      expect(weapons.tryFire(), FireOutcome.notReady);
      weapons.update(1);
    }
    expect(weapons.tryFire(), FireOutcome.empty);
    expect(weapons.startReload(), isTrue);
    weapons.update(2);
    expect((weapons.clip, weapons.reserve), (4, 4));
  });

  test('the Pulse Blaster never runs dry', () {
    final weapons = WeaponInventory();
    expect(weapons.reserve, isNull);
    fire(weapons, 12);
    reload(weapons);
    expect((weapons.clip, weapons.reserve), (12, null));
  });

  test('a weapon is not ready while reloading, and progress is shown', () {
    final weapons = WeaponInventory();
    fire(weapons, 1);
    expect((weapons.isReloading, weapons.reloadProgress), (false, 0));
    expect(weapons.startReload(), isTrue);
    expect(weapons.startReload(), isFalse);
    weapons.update(0.55);
    expect(weapons.isReloading, isTrue);
    expect(weapons.reloadProgress, closeTo(0.5, 1e-6));
    expect(weapons.tryFire(), FireOutcome.notReady);
    weapons.update(0.55);
    expect((weapons.isReloading, weapons.clip), (false, 12));
  });

  test('there is nothing to reload with a full clip or an empty reserve', () {
    expect(WeaponInventory().startReload(), isFalse);
    final weapons = holding(WeaponType.railLance);
    fire(weapons, 4);
    reload(weapons);
    fire(weapons, 4);
    reload(weapons);
    fire(weapons, 4);
    expect((weapons.clip, weapons.reserve), (0, 0));
    expect(weapons.startReload(), isFalse);
  });

  test('switching cancels a reload', () {
    final weapons = holding(WeaponType.railLance);
    fire(weapons, 1);
    weapons.startReload();
    expect(weapons.select(WeaponType.pulseBlaster), isTrue);
    expect(weapons.isReloading, isFalse);
    weapons
      ..update(5)
      ..select(WeaponType.railLance);
    expect((weapons.clip, weapons.reserve), (3, 8));
  });

  test('switching away and back does not skip the firing interval', () {
    final weapons = holding(WeaponType.railLance)
      ..tryFire()
      ..select(WeaponType.pulseBlaster)
      ..select(WeaponType.railLance);
    expect(weapons.tryFire(), FireOutcome.notReady);
  });

  test('only another owned weapon can be selected', () {
    final weapons = WeaponInventory();
    expect(weapons.select(WeaponType.arcRepeater), isFalse);
    expect(weapons.select(WeaponType.pulseBlaster), isFalse);
    expect(weapons.current, WeaponType.pulseBlaster);
  });

  test('ammo adds a clip to each owned limited weapon, up to its limit', () {
    final weapons = holding(WeaponType.arcRepeater)
      ..collect(WeaponType.railLance)
      ..addAmmo();
    expect(weapons.reserve, 160);
    weapons.select(WeaponType.railLance);
    expect(weapons.reserve, 12);
    for (var i = 0; i < 5; i++) {
      weapons.addAmmo();
    }
    expect(weapons.reserve, 20);
  });

  test('a copy does not share ammunition with the original', () {
    final original = holding(WeaponType.railLance);
    final copy = original.copy();
    fire(original, 1);
    original.addAmmo();
    expect(copy.current, WeaponType.railLance);
    expect((copy.clip, copy.reserve), (4, 8));
  });
}
