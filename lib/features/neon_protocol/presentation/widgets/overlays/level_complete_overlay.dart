import 'package:flutter/widgets.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/report_card.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/controllers/neon_protocol_controller.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/game_palette.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/game_text.dart';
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
        if (controller.world?.report case final card?) ...[
          const SizedBox(height: 20),
          _Report(card, bestBefore: controller.bestBefore),
        ],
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

/// How the level went, and how that compares with the best time before it.
class _Report extends StatelessWidget {
  const _Report(this.card, {required this.bestBefore});

  final ReportCard card;
  final ReportCard? bestBefore;

  String get _comparison => switch (bestBefore) {
    null => 'Your first time out.',
    final best when card.isBetterThan(best) =>
      'A new best. It was ${best.grade.mark} in ${best.time}.',
    final best => 'Your best is still ${best.grade.mark} in ${best.time}.',
  };

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 8,
    children: [
      Wrap(
        spacing: 24,
        runSpacing: 8,
        children: [
          _mark('Time', card.time),
          _mark('Caught', '${card.timesCaught}'),
          _mark('Grade', card.grade.mark),
        ],
      ),
      Text(_comparison, style: GameText.pixel(GamePalette.chalkDim)),
    ],
  );

  static Widget _mark(String subject, String mark) => MergeSemantics(
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [
        Text(subject, style: GameText.pixel(GamePalette.chalkDim)),
        Text(mark, style: GameText.pixel(GamePalette.pencil)),
      ],
    ),
  );
}
