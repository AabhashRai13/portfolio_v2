import 'package:flutter/material.dart';
import 'package:my_portfolio/features/bunk/domain/entities/report_card.dart';
import 'package:my_portfolio/features/bunk/presentation/controllers/bunk_controller.dart';
import 'package:my_portfolio/features/bunk/presentation/game_title.dart';
import 'package:my_portfolio/features/bunk/presentation/widgets/overlays/menu_button.dart';
import 'package:my_portfolio/features/bunk/presentation/widgets/overlays/overlay_frame.dart';
import 'package:my_portfolio/features/bunk/presentation/widgets/overlays/story_text.dart';

class MainMenuOverlay extends StatelessWidget {
  const MainMenuOverlay({required this.controller, super.key});

  final BunkController controller;

  @override
  Widget build(BuildContext context) => OverlayFrame(
    controller: controller,
    title: gameTitle,
    titleScale: 8,
    children: [
      const StoryText(
        'Three boys with a score to settle and two teachers with a list. '
        'Get out of school before any of them sees you.',
      ),
      if (controller.bestOfFirstLevel case final best?) ...[
        const SizedBox(height: 12),
        StoryText(
          'Your best: ${best.grade.mark} in ${best.time}. Extra credit: '
          '${controller.creditOfFirstLevel.length} of '
          '${ExtraCredit.values.length}.',
        ),
      ],
      const SizedBox(height: 24),
      MenuButtons({
        'Play': controller.startNewGame,
        'Controls': () => controller.open(GameScreen.controls),
        'Settings': () => controller.open(GameScreen.settings),
      }),
    ],
  );
}
