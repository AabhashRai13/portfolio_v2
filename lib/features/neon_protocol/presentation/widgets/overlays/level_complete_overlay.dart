import 'package:flutter/widgets.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/report_card.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/controllers/neon_protocol_controller.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/game_palette.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/game_text.dart';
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
      actions: hasEscaped
          ? {
              'Play again': controller.startNewGame,
              'Quit to menu': controller.quitToMenu,
            }
          : {'Keep going': controller.nextLevel},
      children: [
        StoryText(controller.world?.level.debriefing ?? ''),
        if (controller.world?.report case final card?) ...[
          const SizedBox(height: 20),
          _Report(
            card,
            bestBefore: controller.bestBefore,
            creditBefore: controller.creditBefore,
          ),
        ],
      ],
    );
  }
}

/// How the level went, and how that compares with the best time before it.
class _Report extends StatelessWidget {
  const _Report(
    this.card, {
    required this.bestBefore,
    required this.creditBefore,
  });

  final ReportCard card;
  final ReportCard? bestBefore;

  /// What had been earned before this attempt.
  final Set<ExtraCredit> creditBefore;

  Set<ExtraCredit> get _creditInAll => {...creditBefore, ...card.extraCredit};

  /// Something to come back for.
  ExtraCredit? get _stillToEarn => ExtraCredit.values
      .where((credit) => !_creditInAll.contains(credit))
      .firstOrNull;

  String get _comparison => switch (bestBefore) {
    null => 'Your first time out.',
    final best when card.isBetterThan(best) =>
      'A new best. It was ${best.grade.mark} in ${best.time}.',
    final best => 'Your best is still ${best.grade.mark} in ${best.time}.',
  };

  Map<String, String> get _marks => switch (card) {
    ReportCard(:final punctuality?, :final conduct?, :final stealth?) => {
      'Punctuality': punctuality.mark,
      'Conduct': conduct.mark,
      'Stealth': stealth.mark,
      'Grade': card.grade.mark,
      'Time': card.time,
    },
    _ => {
      'Time': card.time,
      'Caught': '${card.timesCaught}',
      'Grade': card.grade.mark,
    },
  };

  String? get _counts => switch (card) {
    ReportCard(:final timesCaught, :final chases?, :final blowsTaken?) => [
      'Caught $timesCaught',
      'Chased $chases',
      'Blows $blowsTaken',
      if (card.closeShaves case final shaves?) 'Close shaves $shaves',
    ].join(' · '),
    _ => null,
  };

  String? get _triumphs => switch (card) {
    ReportCard(feats: final feats?, mostFeatsInARow: final most?)
        when feats > 0 =>
      [
        'Outsmarted them $feats ${feats == 1 ? 'time' : 'times'}',
        if (most > 1) '$most in a row unseen',
      ].join(', '),
    _ => null,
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
          for (final MapEntry(key: subject, value: mark) in _marks.entries)
            _mark(subject, mark),
        ],
      ),
      if (_counts case final counts?)
        Text(counts, style: GameText.pixel(GamePalette.chalkDim)),
      if (_triumphs case final triumphs?)
        Text(triumphs, style: GameText.pixel(GamePalette.pencil)),
      if (card.nickname case final nickname?)
        Text(
          'Around school you are now known as $nickname.',
          style: GameText.pixel(GamePalette.chalk, height: 1.4),
        ),
      if (card.comment case final comment?)
        Text(comment, style: GameText.pixel(GamePalette.chalk, height: 1.4)),
      Text(_comparison, style: GameText.pixel(GamePalette.chalkDim)),
      const SizedBox(height: 4),
      Text(
        'Extra credit ${_creditInAll.length} of ${ExtraCredit.values.length}',
        style: GameText.pixel(GamePalette.chalkDim),
      ),
      Wrap(
        spacing: 16,
        runSpacing: 6,
        children: ExtraCredit.values.map(_credit).toList(),
      ),
      if (_stillToEarn case final credit?)
        Text(
          'Next time: ${credit.task}.',
          style: GameText.pixel(GamePalette.chalk, height: 1.4),
        ),
    ],
  );

  /// Bright for what this attempt earned, plain for what an earlier one did
  /// and faint for what is still to earn.
  Widget _credit(ExtraCredit credit) {
    final isNew = card.extraCredit.contains(credit);
    final isEarned = isNew || creditBefore.contains(credit);
    return Semantics(
      label: '${credit.title}: ${isEarned ? 'earned' : 'not yet'}',
      excludeSemantics: true,
      child: Text(
        credit.title,
        style: GameText.pixel(
          isNew
              ? GamePalette.pencil
              : (isEarned ? GamePalette.chalk : GamePalette.slateLight),
        ),
      ),
    );
  }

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
