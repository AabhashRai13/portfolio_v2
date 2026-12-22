import 'package:flutter/widgets.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/controllers/neon_protocol_controller.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/neon_palette.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/widgets/overlays/menu_button.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/widgets/overlays/overlay_frame.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/widgets/overlays/run_result.dart';

class GameOverOverlay extends StatelessWidget {
  const GameOverOverlay({required this.controller, super.key});

  final NeonProtocolController controller;

  @override
  Widget build(BuildContext context) => OverlayFrame(
    controller: controller,
    title: 'Unit lost',
    titleColor: NeonPalette.red,
    width: 320,
    ignoresFirstPresses: true,
    children: [
      if (controller.world case final world?) RunResult(world),
      const SizedBox(height: 16),
      MenuButtons({
        'Try again': controller.restartLevel,
        'High scores': () => controller.open(GameScreen.highScores),
        'Quit to menu': controller.quitToMenu,
      }),
    ],
  );
}
