import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/level_area.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/level_definition.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/level_grid.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/shoulder_eye.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/game_art.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/game_palette.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/camera_view.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/render_detail.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/scene_dressing.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/scene_renderer.dart';
import 'package:vector_math/vector_math.dart';

import '../../helpers/rendered_pixels.dart';
import '../../helpers/test_levels.dart';

const _size = Size(240, 160);

const _room = ['#####', '#P..#', '#...#', '#...#', '#####'];

final List<String> _corridor = [
  '#' * 40,
  '#P${'.' * 37}#',
  '#' * 40,
];

void main() {
  Future<SceneRenderer> createRenderer(WidgetTester tester) async {
    final art = (await tester.runAsync(GameArt.paint))!;
    addTearDown(art.dispose);
    return SceneRenderer(art);
  }

  Picture draw(
    SceneRenderer renderer,
    List<String> level,
    Player player, {
    double fovDegrees = 20,
    LevelTheme theme = LevelTheme.corridors,
  }) {
    final recorder = PictureRecorder();
    final camera = CameraView()
      ..update(size: _size, fovDegrees: fovDegrees, player: player);
    renderer.render(
      Canvas(recorder),
      _size,
      LevelGrid.parse(level, isIndoors: !theme.isOutdoors),
      camera,
      RenderDetail.low,
      theme,
    );
    return recorder.endRecording();
  }

  testWidgets('fills the depth buffer with a flat wall', (tester) async {
    final renderer = await createRenderer(tester);
    draw(renderer, _room, Player(position: Vector2(1.5, 2.5))).dispose();
    for (final d in renderer.depth.take(RenderDetail.low.rayCount)) {
      expect(d, closeTo(2.5, 1e-4));
    }
  });

  testWidgets('a column that meets no wall leaves the depth open', (
    tester,
  ) async {
    final renderer = await createRenderer(tester);
    draw(
      renderer,
      _corridor,
      Player(position: Vector2(1.5, 1.5)),
      fovDegrees: 1,
    ).dispose();
    expect(
      renderer.depth[RenderDetail.low.rayCount ~/ 2],
      double.infinity,
    );
  });

  testWidgets('what lies past the view distance is plain haze', (tester) async {
    final renderer = await createRenderer(tester);
    final pixels = await pixelsOf(
      tester,
      draw(
        renderer,
        _corridor,
        Player(position: Vector2(1.5, 1.5)),
        fovDegrees: 1,
      ),
      _size,
    );
    final haze = GamePalette.haze(LevelTheme.corridors);
    final rgba = (haze.toARGB32() << 8 | 0xFF) & 0xFFFFFFFF;
    expect(pixels.at(_size.width ~/ 2, _size.height ~/ 2), rgba);
  });

  testWidgets('there is sky over the playground and a ceiling indoors', (
    tester,
  ) async {
    final renderer = await createRenderer(tester);
    Future<int> bluenessOverhead(LevelTheme theme) async {
      final pixels = await pixelsOf(
        tester,
        draw(
          renderer,
          _room,
          Player(position: Vector2(1.5, 2.5))..pitch = Player.maxPitch,
          fovDegrees: 70,
          theme: theme,
        ),
        _size,
      );
      return pixels.blueAt(5, 5) - pixels.redAt(5, 5);
    }

    final sky = await bluenessOverhead(LevelTheme.playground);
    final ceiling = await bluenessOverhead(LevelTheme.corridors);
    printOnFailure('sky $sky, ceiling $ceiling');
    expect(sky, greaterThan(ceiling + 20));
  });

  testWidgets('a roof ends where the open air begins', (tester) async {
    final renderer = await createRenderer(tester);
    Future<RenderedPixels> lookingAlong(String floor) => pixelsOf(
      tester,
      draw(
        renderer,
        ['#' * 12, '#P$floor#', '#' * 12],
        Player(position: Vector2(1.5, 1.5)),
        fovDegrees: 60,
        theme: LevelTheme.playground,
      ),
      _size,
    );
    final centre = _size.width ~/ 2;
    const overhead = 4;
    final beyondTheRoof = _size.height ~/ 2 - 12;

    final open = await lookingAlong('.' * 9);
    final porch = await lookingAlong(',,,......');
    expect(porch.at(centre, overhead), isNot(open.at(centre, overhead)));
    expect(porch.at(centre, beyondTheRoof), open.at(centre, beyondTheRoof));
  });

  testWidgets('the sky has no seam where the angle wraps around', (
    tester,
  ) async {
    final renderer = await createRenderer(tester);
    Future<RenderedPixels> skyTowards(double angle) => pixelsOf(
      tester,
      draw(
        renderer,
        _room,
        Player(position: Vector2(2.5, 2.5), angle: angle)
          ..pitch = Player.maxPitch,
        fovDegrees: 70,
        theme: LevelTheme.playground,
      ),
      _size,
    );

    final before = await skyTowards(math.pi - 1e-4);
    final after = await skyTowards(math.pi + 1e-4);
    final changed = [
      for (var x = 0; x < _size.width; x++)
        if (before.at(x, 10) != after.at(x, 10)) x,
    ];
    expect(changed.length, lessThan(_size.width * 0.05));
  });

  testWidgets('a front door stands behind the way out, not beside it', (
    tester,
  ) async {
    const hall = ['WWWW', 'WWWW', 'WPXW', 'WWWW', 'WWWW'];
    final renderer = await createRenderer(tester);
    Future<int> greennessTowards(double angle) async {
      final pixels = await pixelsOf(
        tester,
        draw(
          renderer,
          hall,
          Player(position: Vector2(2.5, 2.5), angle: angle),
          fovDegrees: 60,
        ),
        _size,
      );
      const x = 108;
      const y = 80;
      return pixels.greenAt(x, y) - pixels.redAt(x, y);
    }

    expect(await greennessTowards(0), greaterThan(40));
    expect(await greennessTowards(math.pi / 2), lessThan(25));
  });

  testWidgets('wall art reads the same way round from every side', (
    tester,
  ) async {
    const playhouse = [
      '#######',
      '#P....#',
      '#.....#',
      '#..T..#',
      '#.....#',
      '#.....#',
      '#######',
    ];
    final renderer = await createRenderer(tester);

    Future<List<bool>> doorwaySeenFrom(double turn) async {
      const distance = 1.5;
      final position =
          Vector2(3.5, 3.5) -
          Vector2(math.cos(turn), math.sin(turn)) * distance;
      final pixels = await pixelsOf(
        tester,
        draw(
          renderer,
          playhouse,
          Player(position: position, angle: turn),
          fovDegrees: 40,
          theme: LevelTheme.playground,
        ),
        _size,
      );
      return [
        // Darker than any paint, even on the side away from the sun.
        for (var x = 24; x < 216; x += 6) pixels.redAt(x, 90) < 23,
      ];
    }

    final fromWest = await doorwaySeenFrom(0);
    expect(fromWest.toSet(), {true, false});
    for (final turn in [math.pi / 2, math.pi, -math.pi / 2]) {
      expect(await doorwaySeenFrom(turn), fromWest);
    }
  });

  group('with a wall between the eye and the player', () {
    const besideACorridor = [
      '##########',
      '#P.......#',
      '#........#',
      '##########',
      '#........#',
      '##########',
    ];
    const hall = LevelArea(
      'Hall',
      AreaKind.hall,
      left: 0,
      top: 0,
      right: 9,
      bottom: 2,
    );
    const hallWithItsWall = LevelArea(
      'Hall',
      AreaKind.hall,
      left: 0,
      top: 0,
      right: 9,
      bottom: 3,
    );

    /// The player has his back to the wall that the hall and the corridor
    /// share.
    Future<(SceneRenderer, RenderedPixels, CameraView)> look(
      WidgetTester tester, {
      required LevelArea area,
      required double angle,
    }) async {
      final renderer = await createRenderer(tester);
      addTearDown(renderer.dispose);
      final level = levelOf(
        besideACorridor,
        theme: LevelTheme.corridors,
        areas: [area],
      );
      final grid = LevelGrid.parse(besideACorridor, isIndoors: true);
      final player = Player(position: Vector2(5.5, 2.7))..angle = angle;
      final camera = CameraView()
        ..follow(
          size: _size,
          fovDegrees: 70,
          player: player,
          eye: ShoulderEye()..settle(player, grid),
        );
      final pixels = await drawn(
        tester,
        _size,
        (canvas) => renderer.render(
          canvas,
          _size,
          grid,
          camera,
          RenderDetail.low,
          LevelTheme.corridors,
          dressing: SceneDressing.of(level, grid),
        ),
      );
      return (renderer, pixels, camera);
    }

    testWidgets('it is cut away, and the far side of his room shows', (
      tester,
    ) async {
      final (renderer, _, camera) = await look(
        tester,
        area: hall,
        angle: -math.pi / 2,
      );
      expect(camera.cut, greaterThan(0));
      expect(
        renderer.depth.take(RenderDetail.low.rayCount),
        everyElement(closeTo(camera.playerDepth + 1.7, 1e-3)),
      );
    });

    testWidgets('his own floor goes on where it stood', (tester) async {
      const obliquely = -math.pi / 2 + 1;
      final (renderer, bare, camera) = await look(
        tester,
        area: hall,
        angle: obliquely,
      );
      expect(camera.cut, greaterThan(0));
      final (_, withItsWall, _) = await look(
        tester,
        area: hallWithItsWall,
        angle: obliquely,
      );
      bool isOpen(int x) {
        final column = x * RenderDetail.low.rayCount ~/ _size.width;
        return renderer.depth[column] > camera.cut + 0.01;
      }

      final open = [
        for (var x = 0; x < _size.width; x++)
          if (isOpen(x)) x,
      ];
      expect(open.length, inExclusiveRange(20, _size.width));
      for (var y = camera.horizon.ceil() + 8; y < _size.height; y++) {
        for (final x in open) {
          expect(withItsWall.at(x, y), bare.at(x, y), reason: '$x, $y');
        }
      }
    });
  });
}
