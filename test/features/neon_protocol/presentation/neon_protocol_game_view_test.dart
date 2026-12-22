import 'package:flame/game.dart' hide Matrix4;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/controllers/neon_protocol_controller.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/neon_protocol_game.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/views/neon_protocol_game_view.dart';

import '../../../helpers/site_test_harness.dart';
import '../helpers/test_session.dart';

void main() {
  Future<NeonProtocolController> show(
    WidgetTester tester, {
    NeonProtocolController? controller,
  }) async {
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: NeonProtocolGameView(controller: controller),
      ),
    );
    final host = tester.widget<GameWidget<NeonProtocolGame>>(
      find.byType(GameWidget<NeonProtocolGame>),
    );
    return host.game!.controller;
  }

  void listenBriefly(NeonProtocolController controller) {
    void ignore() {}
    controller
      ..addListener(ignore)
      ..removeListener(ignore);
  }

  testWidgets('the game is playable as soon as it is shown', (tester) async {
    await registerSiteFakes();
    final controller = await show(tester);
    expect(controller.screen, GameScreen.playing);

    await tester.pumpWidget(const SizedBox());
    expect(() => listenBriefly(controller), throwsFlutterError);
  });

  testWidgets('a controller from outside is left for its owner', (
    tester,
  ) async {
    final controller = sessionOf([quickLevel]);
    addTearDown(controller.dispose);
    expect(await show(tester, controller: controller), same(controller));

    await tester.pumpWidget(const SizedBox());
    listenBriefly(controller);
  });
}
