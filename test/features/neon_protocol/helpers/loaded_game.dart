import 'package:flame/game.dart' hide Matrix4;
import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/neon_protocol_game.dart';

/// Waits for the game's art, which is painted outside the test's fake time.
/// Only then does pumping frames move the game on.
Future<void> letGameLoad(WidgetTester tester) async {
  final game = tester
      .widget<GameWidget<NeonProtocolGame>>(
        find.byType(GameWidget<NeonProtocolGame>),
      )
      .game!;
  for (var i = 0; i < 200 && !game.isMounted; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump();
  }
  expect(game.isMounted, isTrue, reason: 'the game never loaded');
  // The first frame only starts the clock.
  await tester.pump(const Duration(milliseconds: 16));
}
