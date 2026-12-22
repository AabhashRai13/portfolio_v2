import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/level_definition.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/level_grid.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/game_art.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/neon_palette.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/camera_view.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/render_detail.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/scene_renderer.dart';
import 'package:vector_math/vector_math.dart';

import '../../helpers/test_levels.dart';

const _size = Size(240, 160);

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
  }) {
    final recorder = PictureRecorder();
    final camera = CameraView()
      ..update(size: _size, fovDegrees: fovDegrees, player: player);
    renderer.render(
      Canvas(recorder),
      _size,
      LevelGrid.parse(level),
      camera,
      RenderDetail.low,
      LevelTheme.facility,
      0,
    );
    return recorder.endRecording();
  }

  Future<ByteData> pixelsOf(WidgetTester tester, Picture picture) async {
    final bytes = await tester.runAsync(() async {
      final image = await picture.toImage(
        _size.width.toInt(),
        _size.height.toInt(),
      );
      final data = await image.toByteData();
      image.dispose();
      return data;
    });
    picture.dispose();
    return bytes!;
  }

  int pixelAt(ByteData pixels, int x, int y) =>
      pixels.getUint32((y * _size.width.toInt() + x) * 4);

  testWidgets('fills the depth buffer with a flat wall', (tester) async {
    final renderer = await createRenderer(tester);
    draw(renderer, room, Player(position: Vector2(1.5, 2.5))).dispose();
    for (final d in renderer.depth.take(RenderDetail.low.rayCount)) {
      expect(d, closeTo(2.5, 1e-4));
    }
  });

  testWidgets('a column that meets no wall leaves the depth open', (
    tester,
  ) async {
    final corridor = [
      '#' * 40,
      '#P${'.' * 37}#',
      '#' * 40,
    ];
    final renderer = await createRenderer(tester);
    draw(
      renderer,
      corridor,
      Player(position: Vector2(1.5, 1.5)),
      fovDegrees: 1,
    ).dispose();
    expect(
      renderer.depth[RenderDetail.low.rayCount ~/ 2],
      double.infinity,
    );
  });

  testWidgets('what lies past the view distance is plain fog', (tester) async {
    final hall = [
      '#' * 40,
      '#P${'.' * 37}#',
      '#' * 40,
    ];
    final renderer = await createRenderer(tester);
    final pixels = await pixelsOf(
      tester,
      draw(
        renderer,
        hall,
        Player(position: Vector2(1.5, 1.5)),
        fovDegrees: 1,
      ),
    );
    final fog = NeonPalette.fog(LevelTheme.facility);
    final rgba = (fog.toARGB32() << 8 | 0xFF) & 0xFFFFFFFF;
    expect(
      pixelAt(pixels, _size.width ~/ 2, _size.height ~/ 2),
      rgba,
    );
  });

  testWidgets('wall art reads the same way round from every side', (
    tester,
  ) async {
    const pillar = [
      '#######',
      '#P....#',
      '#.....#',
      '#..R..#',
      '#.....#',
      '#.....#',
      '#######',
    ];
    final renderer = await createRenderer(tester);

    Future<List<bool>> stripesSeenFrom(double turn) async {
      const distance = 1.5;
      final position =
          Vector2(3.5, 3.5) -
          Vector2(math.cos(turn), math.sin(turn)) * distance;
      final pixels = await pixelsOf(
        tester,
        draw(
          renderer,
          pillar,
          Player(position: position, angle: turn),
          fovDegrees: 40,
        ),
      );
      // Red over black survives the per-side shading; the exact colours do not.
      return [
        for (var y = 72; y < 90; y += 3)
          for (var x = 60; x < 180; x += 6) (pixelAt(pixels, x, y) >> 24) > 60,
      ];
    }

    final fromWest = await stripesSeenFrom(0);
    expect(fromWest.toSet(), {true, false});
    for (final turn in [math.pi / 2, math.pi, -math.pi / 2]) {
      expect(await stripesSeenFrom(turn), fromWest);
    }
  });
}
