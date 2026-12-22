import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/weapon_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/game_art.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/weapon_renderer.dart';
import 'package:vector_math/vector_math.dart';

import '../../helpers/rendered_pixels.dart';

const _size = Size(300, 200);

void main() {
  Future<List<int>> view(
    WidgetTester tester, {
    WeaponType weapon = WeaponType.pulseBlaster,
    WeaponType? firedWeapon,
    double bobPhase = 0,
    double recoil = 0,
    bool reducedMotion = false,
  }) async {
    final art = (await tester.runAsync(GameArt.paint))!;
    addTearDown(art.dispose);
    final player = Player(position: Vector2.zero())..bobPhase = bobPhase;
    player.weapons
      ..collect(weapon)
      ..select(weapon);
    final pixels = await drawn(
      tester,
      _size,
      (canvas) => WeaponRenderer(art).render(
        canvas,
        _size,
        player,
        recoil: recoil,
        firedWeapon: firedWeapon ?? weapon,
        reducedMotion: reducedMotion,
      ),
    );
    return pixels.bytes;
  }

  testWidgets('each weapon looks different', (tester) async {
    final views = [
      for (final weapon in WeaponType.values)
        await view(tester, weapon: weapon),
    ];
    expect(views[0], isNot(views[1]));
    expect(views[1], isNot(views[2]));
    expect(views[2], isNot(views[0]));
  });

  testWidgets('walking sways the weapon unless motion is reduced', (
    tester,
  ) async {
    expect(await view(tester, bobPhase: 0.5), isNot(await view(tester)));
    expect(
      await view(tester, bobPhase: 0.5, reducedMotion: true),
      await view(tester, reducedMotion: true),
    );
  });

  testWidgets('a shot lights the muzzle', (tester) async {
    int brightness(List<int> bytes) => bytes.fold(0, (sum, byte) => sum + byte);
    final resting = brightness(await view(tester));
    final firing = brightness(await view(tester, recoil: 1));
    expect(firing, greaterThan(resting * 1.2));
  });

  testWidgets('a beam keeps the look of the weapon that fired it', (
    tester,
  ) async {
    Future<List<int>> blasterAfter(WeaponType fired) =>
        view(tester, recoil: 0.9, firedWeapon: fired);
    final own = await blasterAfter(WeaponType.pulseBlaster);
    final fromLance = await blasterAfter(WeaponType.railLance);
    expect(fromLance, isNot(own));
    expect(_redness(fromLance), greaterThan(_redness(own)));
  });
}

int _redness(List<int> rgba) {
  var total = 0;
  for (var pixel = 0; pixel < rgba.length; pixel += 4) {
    total += rgba[pixel] - rgba[pixel + 2];
  }
  return total;
}
