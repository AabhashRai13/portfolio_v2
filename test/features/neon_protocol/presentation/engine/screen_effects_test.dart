import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_world.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/screen_effects.dart';

import '../../helpers/rendered_pixels.dart';
import '../../helpers/test_levels.dart';

const _size = Size(400, 400);

void main() {
  GameWorld watched({required double suspicion, int cellsOff = 6}) => GameWorld(
    levelOf(
      ['#P${'.' * (cellsOff - 1)}1#'.padRight(3)].expand(_walled).toList(),
    ),
  )..hunters.single.suspicion = suspicion;

  Future<RenderedPixels> view(WidgetTester tester, GameWorld world) => drawn(
    tester,
    _size,
    (canvas) => ScreenEffects().render(canvas, _size, world),
  );

  testWidgets('an arc points at the hunter who suspects something', (
    tester,
  ) async {
    for (final bearing in [0.0, math.pi / 2, math.pi, -math.pi / 2]) {
      final world = watched(suspicion: 0.9)..player.angle = -bearing;
      final pixels = await view(tester, world);
      int redTowards(double direction) => pixels.redAt(
        (200 + 92 * math.sin(direction)).round(),
        (200 - 92 * math.cos(direction)).round(),
      );
      expect(redTowards(bearing), greaterThan(180));
      expect(redTowards(bearing + math.pi), lessThan(100));
    }
  });

  testWidgets('the edges darken as he grows sure, and stay clear if nobody '
      'suspects', (tester) async {
    Future<int> edgeAt(double suspicion) async =>
        (await view(tester, watched(suspicion: suspicion))).alphaAt(2, 2);

    expect(await edgeAt(0), 0);
    final slight = await edgeAt(0.3);
    expect(slight, greaterThan(0));
    expect(await edgeAt(0.9), greaterThan(slight));
  });

  testWidgets('the edges close in on a player with somebody near who has '
      'not found him, and throb unless the view is kept still', (tester) async {
    Future<int> edgeWith({
      required int cellsOff,
      double elapsed = 0,
      bool isStill = false,
    }) async {
      final world = watched(suspicion: 0, cellsOff: cellsOff)
        ..elapsed = elapsed;
      final pixels = await drawn(
        tester,
        _size,
        (canvas) =>
            ScreenEffects().render(canvas, _size, world, isStill: isStill),
      );
      return pixels.alphaAt(2, 2);
    }

    expect(await edgeWith(cellsOff: 6), 0);
    final near = await edgeWith(cellsOff: 3);
    expect(near, greaterThan(0));
    expect(await edgeWith(cellsOff: 1), greaterThan(near));
    expect(await edgeWith(cellsOff: 3, elapsed: 0.2), isNot(near));
    expect(
      await edgeWith(cellsOff: 3, isStill: true),
      await edgeWith(cellsOff: 3, elapsed: 0.2, isStill: true),
    );
  });

  testWidgets('water comes down only under a roof with the sprinklers on', (
    tester,
  ) async {
    Future<int> litPixels(String floor, {required bool sprinklersOn}) async {
      final world = GameWorld(levelOf(['#####', '#P$floor$floor#', '#####']));
      if (sprinklersOn) world.haze.startSprinklers();
      final pixels = await view(tester, world);
      var lit = 0;
      for (var y = 0; y < 400; y += 2) {
        for (var x = 0; x < 400; x += 2) {
          final isOffTheAim = (x - 200).abs() > 12 || (y - 200).abs() > 12;
          if (isOffTheAim && pixels.alphaAt(x, y) > 0) lit++;
        }
      }
      return lit;
    }

    expect(await litPixels(',', sprinklersOn: false), 0);
    expect(await litPixels('.', sprinklersOn: true), 0);
    expect(await litPixels(',', sprinklersOn: true), greaterThan(50));
  });

  testWidgets('a blow reddens the view for a moment', (tester) async {
    final world = watched(suspicion: 0);
    expect((await view(tester, world)).alphaAt(40, 40), 0);
    world.player.hurt(20);
    final hurt = await view(tester, world);
    expect(hurt.alphaAt(40, 40), greaterThan(0));
    expect(hurt.redAt(40, 40), greaterThan(hurt.blueAt(40, 40)));
    world.player.secondsSinceHurt = 1;
    expect((await view(tester, world)).alphaAt(40, 40), 0);
  });

  testWidgets('the view comes back out of the dark after a detention', (
    tester,
  ) async {
    final world = watched(suspicion: 0)..secondsSinceDetention = 0;
    expect((await view(tester, world)).alphaAt(40, 40), 255);
    world.secondsSinceDetention = 0.8;
    expect(
      (await view(tester, world)).alphaAt(40, 40),
      inExclusiveRange(0, 255),
    );
    world.secondsSinceDetention = 5;
    expect((await view(tester, world)).alphaAt(40, 40), 0);
  });
}

Iterable<String> _walled(String row) => [
  '#' * row.length,
  row,
  '#' * row.length,
];
