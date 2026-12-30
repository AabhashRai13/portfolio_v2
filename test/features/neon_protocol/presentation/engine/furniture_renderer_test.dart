import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/level_definition.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/level_grid.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/game_art.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/camera_view.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/render_detail.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/scene_renderer.dart';
import 'package:vector_math/vector_math.dart';

import '../../helpers/rendered_pixels.dart';

const _size = Size(240, 160);

void main() {
  /// Only the furniture, drawn in two goes: what lies beyond [depth] and then
  /// the rest.
  Future<(RenderedPixels, RenderedPixels)> drawAround(
    WidgetTester tester,
    double depth,
    List<String> rows, {
    double playerDepth = 0,
  }) async {
    final art = (await tester.runAsync(GameArt.paint))!;
    addTearDown(art.dispose);
    final scene = SceneRenderer(art);
    addTearDown(scene.dispose);
    final camera = CameraView()
      ..update(
        size: _size,
        fovDegrees: 70,
        player: Player(position: Vector2(1.5, 1.5)),
      )
      ..eyeHeight = 0.7
      ..veil = playerDepth > 0 ? 1 : 0
      ..playerDepth = playerDepth;
    await drawn(
      tester,
      _size,
      (canvas) => scene.render(
        canvas,
        _size,
        LevelGrid.parse(rows, isIndoors: true),
        camera,
        RenderDetail.low,
        LevelTheme.corridors,
      ),
    );
    final beyond = await drawn(
      tester,
      _size,
      (canvas) => scene.furniture.drawBeyond(canvas, depth),
    );
    final rest = await drawn(
      tester,
      _size,
      (canvas) => scene.furniture.drawBeyond(canvas, 0),
    );
    return (beyond, rest);
  }

  bool showsAnything(RenderedPixels pixels) =>
      pixels.bytes.any((byte) => byte != 0);

  testWidgets('waits for whoever stands behind it to be drawn', (
    tester,
  ) async {
    const rows = ['########', '#P..m..#', '########'];
    final (behindIt, _) = await drawAround(tester, 4, rows);
    expect(showsAnything(behindIt), isFalse);
    final (inFrontOfIt, rest) = await drawAround(tester, 2, rows);
    expect(showsAnything(inFrontOfIt), isTrue);
    expect(showsAnything(rest), isFalse, reason: 'each is drawn once');
  });

  testWidgets('reaches half as high as the walls', (tester) async {
    const rows = ['########', '#P..m..#', '########'];
    final (_, cupboard) = await drawAround(tester, 9, rows);
    const middle = 120;
    const eyeLevel = 80;
    expect(cupboard.alphaAt(middle, eyeLevel - 4), 0);
    expect(cupboard.alphaAt(middle, eyeLevel + 40), 255);
  });

  testWidgets('a table is see-through between its legs, a cupboard is not', (
    tester,
  ) async {
    Future<int> alphaOfTheFront(String tile) async {
      final (_, pixels) = await drawAround(tester, 9, [
        '######',
        '#P.$tile.#',
        '######',
      ]);
      return pixels.alphaAt(110, 132);
    }

    expect(await alphaOfTheFront('t'), 0);
    expect(await alphaOfTheFront('m'), 255);
  });

  testWidgets('lets the player through whom it stands in front of, and nobody '
      'else', (tester) async {
    Future<int> alphaWithHimAt(double playerDepth) async {
      final (_, pixels) = await drawAround(tester, 9, const [
        '########',
        '#P..m..#',
        '########',
      ], playerDepth: playerDepth);
      return pixels.alphaAt(120, 120);
    }

    expect(await alphaWithHimAt(5), inInclusiveRange(1, 150));
    expect(await alphaWithHimAt(1), 255);
  });

  testWidgets('a wall hides what stands behind it', (tester) async {
    final (_, pixels) = await drawAround(tester, 9, [
      '########',
      '#P.#m..#',
      '########',
    ]);
    expect(showsAnything(pixels), isFalse);
  });
}
