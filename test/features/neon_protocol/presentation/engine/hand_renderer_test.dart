import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/player.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/game_art.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/rendering/hand_renderer.dart';
import 'package:vector_math/vector_math.dart';

import '../../helpers/rendered_pixels.dart';

const _size = Size(300, 200);

void main() {
  Future<RenderedPixels> view(
    WidgetTester tester, {
    int balls = 1,
    bool isHiding = false,
    double bobPhase = 0,
    bool reducedMotion = false,
  }) async {
    final art = (await tester.runAsync(GameArt.paint))!;
    addTearDown(art.dispose);
    final player = Player(position: Vector2(1.5, 1.5))
      ..balls = balls
      ..bobPhase = bobPhase;
    if (isHiding) player.hideIn(2, 1, outwards: Vector2(-1, 0));
    return drawn(
      tester,
      _size,
      (canvas) => HandRenderer(
        art,
      ).render(canvas, _size, player, reducedMotion: reducedMotion),
    );
  }

  testWidgets('the hand is empty without a ball and out of sight in hiding', (
    tester,
  ) async {
    final carrying = (await view(tester)).bytes;
    final empty = (await view(tester, balls: 0)).bytes;
    expect(carrying, contains(isNot(0)));
    expect(empty, contains(isNot(0)));
    expect(empty, isNot(carrying));
    expect((await view(tester, isHiding: true)).bytes, everyElement(0));
  });

  testWidgets('it keeps clear of the left half and the centre', (tester) async {
    final pixels = await view(tester);
    for (var y = 0; y < _size.height; y++) {
      for (var x = 0; x <= _size.width / 2 + 10; x++) {
        expect(pixels.alphaAt(x, y), 0);
      }
    }
  });

  testWidgets('walking sways the hand unless motion is reduced', (
    tester,
  ) async {
    final still = await view(tester);
    expect((await view(tester, bobPhase: 0.5)).bytes, isNot(still.bytes));
    expect(
      (await view(tester, bobPhase: 0.5, reducedMotion: true)).bytes,
      still.bytes,
    );
  });
}
