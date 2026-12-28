import 'package:flutter/widgets.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/hunter_profile.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/weapon.dart';
import 'package:my_portfolio/features/neon_protocol/domain/simulation/giveaway.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/controllers/neon_protocol_controller.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/widgets/overlays/overlay_frame.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/widgets/overlays/story_text.dart';

class CaughtOverlay extends StatelessWidget {
  const CaughtOverlay({required this.controller, super.key});

  static const String _advice =
      'Stay behind things and watch which way they face. Running is loud, '
      'but nobody keeps up with you for long. A ball in the face stops '
      'anyone for a few seconds.';

  /// What to know about each of them next time.
  static String _adviceOn(HunterProfile? catcher) => switch (catcher) {
    HunterProfile.grimsby =>
      'The Head is slow, hears everything and will not bend down. Walk '
          'away from him, never run near him, and a desk will hide you.',
    HunterProfile.stroud =>
      'Mr Stroud is quick but soon gives up, and he cannot pass a St '
          'Aldric’s boy without stopping to send him off.',
    HunterProfile.moose =>
      'Moose sees badly, turns slowly and never looks in a locker. Keep '
          'low at a distance, or step round him.',
    HunterProfile.slink =>
      'Slink sees a long way and shoots from where he stands. Keep a wall '
          'or a desk between you, and he will not come and look.',
    HunterProfile.stub =>
      'Stub is no match for a shove, but he comes back with the others. '
          'Better that he never sees you.',
    null => _advice,
  };
  static const String _secondChance =
      'You still have what you took, and you go on from where you took it.';

  final NeonProtocolController controller;

  @override
  Widget build(BuildContext context) {
    final catcher = controller.world?.caughtBy;
    final detentions = controller.world?.detentions ?? 0;
    final undoing = controller.world?.undoing;
    return OverlayFrame(
      controller: controller,
      title: _titleFor(catcher, detentions),
      width: 380,
      ignoresFirstPresses: true,
      actions: {
        'Try again': controller.retry,
        if (controller.hasCheckpoint) 'Start over': controller.restartLevel,
        'Quit to menu': controller.quitToMenu,
      },
      children: [
        StoryText(
          [
            _endingFor(catcher, detentions),
            if (undoing != null) 'How it began: ${tellOf(undoing)}',
            if (controller.hasCheckpoint) _secondChance,
            _adviceOn(catcher),
          ].join('\n\n'),
        ),
      ],
    );
  }

  /// A teacher who has given no detention yet ends a level that has no room
  /// to keep the player in.
  static String _titleFor(HunterProfile? catcher, int detentions) =>
      switch (catcher?.punishment) {
        Punishment.expulsion => 'Expelled',
        Punishment.detention => detentions > 0 ? 'Expelled' : 'Detention',
        Punishment.beating || null => 'They got you',
      };

  static String _endingFor(HunterProfile? catcher, int detentions) =>
      switch (catcher) {
        null => 'Somebody saw you.',
        HunterProfile(punishment: Punishment.expulsion, :final fullName) =>
          '$fullName does not raise his voice. He holds his office door '
              'open, and your parents are already on their way.',
        HunterProfile(punishment: Punishment.detention, :final fullName)
            when detentions > 0 =>
          'That makes three in one afternoon. $fullName walks you to the '
              'Head’s office himself.',
        HunterProfile(punishment: Punishment.detention, :final fullName) =>
          '$fullName has you by the collar, and your name is already on '
              'the list.',
        HunterProfile(:final fullName, weapon: Weapon.cricketBat) =>
          '$fullName and his cricket bat have settled the score.',
        HunterProfile(:final fullName, weapon: Weapon.slingshot) =>
          '$fullName never came near you. He did not have to.',
        HunterProfile(:final fullName) =>
          '$fullName has settled the score, and the other two came to '
              'watch.',
      };
}
