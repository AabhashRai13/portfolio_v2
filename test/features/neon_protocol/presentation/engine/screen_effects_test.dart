import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/game_world.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/screen_effects.dart';

import '../../helpers/rendered_pixels.dart';
import '../../helpers/test_levels.dart';

const _size = Size(400, 400);
const double _frame = 1 / 60;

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

  testWidgets('strokes on the side that steps come from, while he is not in '
      'view', (tester) async {
    final world = watched(suspicion: 0, cellsOff: 3);
    final walker = world.hunters.single..walkedBefore = 0;
    Future<int> alphaTowards(double bearing) async {
      final pixels = await view(tester, world);
      return pixels.alphaAt(
        (200 + 108 * math.sin(bearing)).round(),
        (200 - 108 * math.cos(bearing)).round(),
      );
    }

    world.player.angle = math.pi / 2;
    expect(await alphaTowards(-math.pi / 2), lessThan(20));
    walker.walked = 1;
    expect(await alphaTowards(-math.pi / 2), greaterThan(90));
    expect(await alphaTowards(math.pi / 2), lessThan(20));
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

  group('the edges, with somebody near who has not found the player', () {
    /// The darkness of the corner in each of the views that [effects] draws
    /// of the [world], one after another.
    Future<List<int>> edgesOver(
      WidgetTester tester,
      GameWorld world, {
      required int frames,
      ScreenEffects? effects,
      bool isStill = false,
      void Function()? betweenFrames,
    }) async {
      final drawing = effects ?? ScreenEffects();
      final edges = <int>[];
      for (var frame = 0; frame < frames; frame++) {
        final pixels = await drawn(
          tester,
          _size,
          (canvas) => drawing.render(canvas, _size, world, isStill: isStill),
        );
        edges.add(pixels.alphaAt(2, 2));
        world.elapsed += _frame;
        betweenFrames?.call();
      }
      return edges;
    }

    Future<int> edgeWith(WidgetTester tester, {required int cellsOff}) async =>
        (await edgesOver(
          tester,
          watched(suspicion: 0, cellsOff: cellsOff),
          frames: 1,
        )).single;

    testWidgets('close in as he comes nearer', (tester) async {
      expect(await edgeWith(tester, cellsOff: 6), 0);
      final near = await edgeWith(tester, cellsOff: 3);
      expect(near, greaterThan(0));
      expect(await edgeWith(tester, cellsOff: 1), greaterThan(near));
    });

    testWidgets('throb, unless the view is kept still', (tester) async {
      GameWorld world() => watched(suspicion: 0, cellsOff: 3);
      final throbbing = await edgesOver(tester, world(), frames: 12);
      expect(throbbing.toSet().length, greaterThan(1));
      final still = await edgesOver(tester, world(), frames: 12, isStill: true);
      expect(still.toSet(), hasLength(1));
    });

    testWidgets('throb no more wildly late in a level, as he walks up', (
      tester,
    ) async {
      final world = watched(suspicion: 0, cellsOff: 4)..elapsed = 100;
      final hunter = world.hunters.single;
      final edges = await edgesOver(
        tester,
        world,
        frames: 40,
        betweenFrames: () => hunter.position.x -= 1.5 * _frame,
      );
      final jumps = [
        for (var frame = 1; frame < edges.length; frame++)
          (edges[frame] - edges[frame - 1]).abs(),
      ];
      expect(jumps.reduce(math.max), lessThan(6));
    });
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
