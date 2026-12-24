import 'package:flutter/widgets.dart';
import 'package:my_portfolio/features/neon_protocol/domain/entities/hunter_profile.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/controllers/neon_protocol_controller.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/widgets/overlays/menu_button.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/widgets/overlays/overlay_frame.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/widgets/overlays/story_text.dart';

class CaughtOverlay extends StatelessWidget {
  const CaughtOverlay({required this.controller, super.key});

  static const String _advice =
      'Stay behind things and watch which way they face. Running is loud. '
      'A thrown ball makes them look the other way.';

  final NeonProtocolController controller;

  @override
  Widget build(BuildContext context) {
    final catcher = controller.world?.caughtBy;
    return OverlayFrame(
      controller: controller,
      title: _titleFor(catcher),
      width: 380,
      ignoresFirstPresses: true,
      children: [
        StoryText('${_endingFor(catcher)}\n\n$_advice'),
        const SizedBox(height: 24),
        MenuButtons({
          'Try again': controller.restartLevel,
          'Quit to menu': controller.quitToMenu,
        }),
      ],
    );
  }

  static String _titleFor(HunterProfile? catcher) => switch (catcher) {
    HunterProfile(isStaff: true) => 'Detention',
    _ => 'They got you',
  };

  static String _endingFor(HunterProfile? catcher) => switch (catcher) {
    null => 'Somebody saw you.',
    HunterProfile(isStaff: true, :final fullName) =>
      '$fullName has you by the collar, and your name is already on the '
          'list.',
    HunterProfile(:final fullName) =>
      '$fullName saw you first. The other two were not far behind.',
  };
}
