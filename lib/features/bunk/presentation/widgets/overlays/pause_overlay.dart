import 'package:flutter/widgets.dart';
import 'package:my_portfolio/features/bunk/presentation/controllers/bunk_controller.dart';
import 'package:my_portfolio/features/bunk/presentation/widgets/overlays/menu_button.dart';
import 'package:my_portfolio/features/bunk/presentation/widgets/overlays/overlay_frame.dart';

class PauseOverlay extends StatelessWidget {
  const PauseOverlay({required this.controller, super.key});

  final BunkController controller;

  @override
  Widget build(BuildContext context) => OverlayFrame(
    controller: controller,
    title: 'Paused',
    width: 320,
    children: [
      MenuButtons({
        'Resume': controller.resume,
        'Restart level': controller.restartLevel,
        'Controls': () => controller.open(GameScreen.controls),
        'Settings': () => controller.open(GameScreen.settings),
        'Quit to menu': controller.quitToMenu,
      }),
    ],
  );
}
