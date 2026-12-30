import 'package:flutter/widgets.dart';
import 'package:my_portfolio/features/bunk/presentation/controllers/bunk_controller.dart';
import 'package:my_portfolio/features/bunk/presentation/widgets/overlays/menu_button.dart';
import 'package:my_portfolio/features/bunk/presentation/widgets/overlays/overlay_frame.dart';
import 'package:my_portfolio/features/bunk/presentation/widgets/overlays/story_text.dart';

class BriefingOverlay extends StatelessWidget {
  const BriefingOverlay({required this.controller, super.key});

  final BunkController controller;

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
