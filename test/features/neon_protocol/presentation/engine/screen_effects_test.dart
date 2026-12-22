import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/weapon_type.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_event.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/screen_effects.dart';
import 'package:vector_math/vector_math.dart';

import '../../helpers/rendered_pixels.dart';

const _size = Size(400, 400);

void main() {
  GameEvent event(GameEventType type, {double bearing = 0}) => GameEvent(
    type,
    Vector2.zero(),
    weapon: WeaponType.pulseBlaster,
    bearing: bearing,
  );

  Future<RenderedPixels> view(WidgetTester tester, ScreenEffects effects) =>
      drawn(tester, _size, (canvas) => effects.render(canvas, _size));

  test('a shot kicks, and the kick wears off', () {
    final effects = ScreenEffects()..onEvent(event(GameEventType.shotFired));
    expect(effects.recoil, 1);
    effects.update(0.05);
    expect(effects.recoil, inExclusiveRange(0, 1));
    effects.update(1);
    expect(effects.recoil, 0);
  });

  test('the kick remembers which weapon it came from', () {
    final effects = ScreenEffects()
      ..onEvent(
        GameEvent(
          GameEventType.shotFired,
          Vector2.zero(),
          weapon: WeaponType.railLance,
        ),
      );
    expect(effects.firedWeapon, WeaponType.railLance);
  });

  test('damage shakes the view, except with reduced motion', () {
    final effects = ScreenEffects()..onEvent(event(GameEventType.playerHurt));
    expect(effects.shake, greaterThan(0));
    effects.reducedMotion = true;
    expect(effects.shake, 0);
  });

  testWidgets('the hit marker is white, and red for a kill', (tester) async {
    Future<(int, int)> markerAfter(GameEventType type) async {
      final pixels = await view(tester, ScreenEffects()..onEvent(event(type)));
      return (pixels.redAt(210, 210), pixels.greenAt(210, 210));
    }

    final (hitRed, hitGreen) = await markerAfter(GameEventType.enemyHit);
    expect(hitRed, greaterThan(200));
    expect(hitGreen, greaterThan(200));
    final (killRed, killGreen) = await markerAfter(
      GameEventType.enemyDestroyed,
    );
    expect(killRed, greaterThan(200));
    expect(killGreen, lessThan(100));
  });

  testWidgets('the arc points at the attacker', (tester) async {
    for (final bearing in [0.0, math.pi / 2, math.pi, -math.pi / 2]) {
      final pixels = await view(
        tester,
        ScreenEffects(reducedMotion: true)
          ..onEvent(event(GameEventType.playerHurt, bearing: bearing)),
      );
      int redTowards(double direction) => pixels.redAt(
        (200 + 92 * math.sin(direction)).round(),
        (200 - 92 * math.cos(direction)).round(),
      );
      expect(redTowards(bearing), greaterThan(200));
      expect(redTowards(bearing + math.pi), lessThan(100));
    }
  });

  testWidgets('damage turns the edges red, half as much in reduced motion', (
    tester,
  ) async {
    Future<int> edgeStrength({required bool reducedMotion}) async {
      final effects = ScreenEffects(reducedMotion: reducedMotion)
        ..onEvent(event(GameEventType.playerHurt));
      return (await view(tester, effects)).alphaAt(2, 2);
    }

    final full = await edgeStrength(reducedMotion: false);
    expect(full, greaterThan(100));
    expect(await edgeStrength(reducedMotion: true), closeTo(full / 2, 3));
  });

  testWidgets('the damage edge is released on resize and on disposal', (
    tester,
  ) async {
    final effects = ScreenEffects()..onEvent(event(GameEventType.playerHurt));
    Future<Shader> edgeAt(Size size) async {
      await drawn(tester, size, (canvas) => effects.render(canvas, size));
      return effects.edgeGradient!;
    }

    final first = await edgeAt(const Size(400, 400));
    expect(await edgeAt(const Size(400, 400)), same(first));
    final second = await edgeAt(const Size(300, 200));
    expect(first.debugDisposed, isTrue);
    expect(second.debugDisposed, isFalse);

    effects.dispose();
    expect(second.debugDisposed, isTrue);
  });
}
