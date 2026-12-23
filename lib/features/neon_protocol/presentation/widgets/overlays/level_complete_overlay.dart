import 'package:flutter/widgets.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/controllers/neon_protocol_controller.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/widgets/overlays/menu_button.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/widgets/overlays/overlay_frame.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/widgets/overlays/story_text.dart';

/// Shown after each level, with the end of the story after the last one.
class LevelCompleteOverlay extends StatelessWidget {
  const LevelCompleteOverlay({required this.controller, super.key});

  final NeonProtocolController controller;

  @override
  Widget build(BuildContext context) {
    final hasEscaped = controller.screen == GameScreen.campaignComplete;
    return OverlayFrame(
      controller: controller,
      title: hasEscaped ? 'You got out' : 'Not seen',
      width: 460,
      ignoresFirstPresses: true,
      children: [
        StoryText(controller.world?.level.debriefing ?? ''),
        const SizedBox(height: 24),
        MenuButtons(
          hasEscaped
              ? {
                  'Play again': controller.startNewGame,
                  'Quit to menu': controller.quitToMenu,
                }
              : {'Keep going': controller.nextLevel},
        ),
      ],
    );
  }
}
