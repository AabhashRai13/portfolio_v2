import 'package:flutter/material.dart';
import 'package:my_portfolio/core/resources/styles/site_text.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/controllers/neon_protocol_controller.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/neon_palette.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/widgets/overlays/menu_button.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/widgets/overlays/overlay_frame.dart';

class MainMenuOverlay extends StatelessWidget {
  const MainMenuOverlay({required this.controller, super.key});

  final NeonProtocolController controller;

  @override
  Widget build(BuildContext context) => OverlayFrame(
    controller: controller,
    title: 'Neon Protocol',
    titleSize: 72,
    children: [
      Text(
        'Something woke the machines. Collect the energy cells and get out.',
        style: SiteText.body(NeonPalette.ceramic, size: 16),
      ),
      const SizedBox(height: 24),
      MenuButtons({
        'Play': controller.startNewGame,
        'Controls': () => controller.open(GameScreen.controls),
        'Settings': () => controller.open(GameScreen.settings),
        'High scores': () => controller.open(GameScreen.highScores),
      }),
    ],
  );
}
