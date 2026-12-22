import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_portfolio/app/di/service_locator.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/controllers/neon_protocol_controller.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/views/neon_protocol_game_view.dart';

import '../../../helpers/site_test_harness.dart';
import '../helpers/test_session.dart';

void main() {
  testWidgets('the game is playable as soon as it is shown', (tester) async {
    await registerSiteFakes();
    final controller = sessionOf([quickLevel]);
    getIt
      ..unregister<NeonProtocolController>()
      ..registerFactory<NeonProtocolController>(() => controller);
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: NeonProtocolGameView(),
      ),
    );
    expect(controller.screen, GameScreen.playing);

    await tester.pumpWidget(const SizedBox());
    expect(tester.takeException(), isNull);
    expect(() => controller.addListener(() {}), throwsFlutterError);
  });
}
