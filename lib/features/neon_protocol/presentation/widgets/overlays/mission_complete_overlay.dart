import 'package:flutter/widgets.dart';
import 'package:my_portfolio/core/resources/styles/site_text.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/controllers/neon_protocol_controller.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/neon_palette.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/widgets/overlays/menu_button.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/widgets/overlays/overlay_frame.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/widgets/overlays/run_result.dart';

/// Shown after each level, with a different ending after the last one.
class MissionCompleteOverlay extends StatelessWidget {
  const MissionCompleteOverlay({required this.controller, super.key});

  final NeonProtocolController controller;

  @override
  Widget build(BuildContext context) {
    final hasEscaped = controller.screen == GameScreen.campaignComplete;
    return OverlayFrame(
      controller: controller,
      title: hasEscaped ? 'You made it out' : 'Mission completed',
      ignoresFirstPresses: true,
      children: [
        if (controller.world case final world?) ...[
          Text(
            world.level.name,
            style: SiteText.body(NeonPalette.ceramic),
          ),
          const SizedBox(height: 12),
          RunResult(world, showsTime: true),
        ],
        const SizedBox(height: 16),
        MenuButtons(
          hasEscaped
              ? {
                  'Play again': controller.startNewGame,
                  'High scores': () => controller.open(GameScreen.highScores),
                  'Quit to menu': controller.quitToMenu,
                }
              : {'Next level': controller.nextLevel},
        ),
      ],
    );
  }
}
