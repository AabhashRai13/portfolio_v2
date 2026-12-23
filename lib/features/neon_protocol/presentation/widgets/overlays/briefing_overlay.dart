import 'package:flutter/widgets.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/controllers/neon_protocol_controller.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/widgets/overlays/menu_button.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/widgets/overlays/overlay_frame.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/widgets/overlays/story_text.dart';

class BriefingOverlay extends StatelessWidget {
  const BriefingOverlay({required this.controller, super.key});

  final NeonProtocolController controller;

  @override
  Widget build(BuildContext context) => OverlayFrame(
    controller: controller,
    title: controller.world?.level.name ?? '',
    width: 460,
    children: [
      StoryText(controller.world?.level.briefing ?? ''),
      const SizedBox(height: 24),
      MenuButtons({
        'Begin': controller.beginLevel,
        'Controls': () => controller.open(GameScreen.controls),
      }),
    ],
  );
}
