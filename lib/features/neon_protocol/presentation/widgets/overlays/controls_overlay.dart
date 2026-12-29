import 'package:flutter/widgets.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/controllers/neon_protocol_controller.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/game_palette.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/game_text.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/widgets/key_cap.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/widgets/overlays/overlay_frame.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/widgets/touch_controls.dart';

class ControlsOverlay extends StatelessWidget {
  const ControlsOverlay({
    required this.controller,
    this.isTouched = false,
    super.key,
  });

  static const Map<String, List<Widget>> _byKeyboard = {
    'Move': [KeyCap('W'), KeyCap('A'), KeyCap('S'), KeyCap('D')],
    'Look': [KeyCap('Mouse'), KeyCap('←'), KeyCap('→')],
    'Crouch silently, in cover': [KeyCap('Space'), KeyCap('C')],
    'Lie down and crawl': [KeyCap('X')],
    'Back to a wall, look round it': [KeyCap('Q')],
    'Run, loudly': [KeyCap('Shift')],
    'Open doors and hide': [KeyCap('E')],
    'Set off alarms and extinguishers': [KeyCap('E')],
    'Drink, and read the duty rota': [KeyCap('E')],
    'Aim a ball, or put it away': [
      KeyCap('Hold click'),
      KeyCap('Z'),
    ],
    'Spill marbles, throw a chalk duster': [KeyCap('R'), KeyCap('G')],
    'Shove off whoever is upon you': [KeyCap('F')],
    'Show or hide map': [KeyCap('M')],
    'Pause': [KeyCap('Esc')],
  };

  static const Map<String, List<Widget>> _byTouch = {
    'Move': [KeyCap('Left stick')],
    'Look': [KeyCap('Drag the view')],
    'Crouch silently, in cover': [
      KeyCap.picture(TouchIcons.creep, label: 'Creep'),
    ],
    'Lie down and crawl': [KeyCap.icon(TouchIcons.crawl, label: 'Crawl')],
    'Back to a wall, look round it': [
      KeyCap.icon(TouchIcons.lean, label: 'Lean'),
    ],
    'Run, loudly': [KeyCap.icon(TouchIcons.run, label: 'Run')],
    'Open doors and hide': [KeyCap.icon(TouchIcons.use, label: 'Use')],
    'Set off alarms and extinguishers': [
      KeyCap.icon(TouchIcons.use, label: 'Use'),
    ],
    'Drink, and read the duty rota': [
      KeyCap.icon(TouchIcons.use, label: 'Use'),
    ],
    'Aim a ball, or put it away': [
      KeyCap.icon(TouchIcons.throwBall, label: 'Throw'),
      KeyCap.icon(TouchIcons.putAway, label: 'Put it away'),
    ],
    'Spill marbles, throw a chalk duster': [
      KeyCap.icon(TouchIcons.marbles, label: 'Marbles'),
      KeyCap.icon(TouchIcons.duster, label: 'Duster'),
    ],
    'Shove off whoever is upon you': [
      KeyCap.icon(TouchIcons.shove, label: 'Shove'),
    ],
    'Pause': [KeyCap.icon(TouchIcons.pause, label: 'Pause')],
  };

  final NeonProtocolController controller;

  /// Whether to explain the touch controls rather than keyboard and mouse.
  final bool isTouched;

  @override
  Widget build(BuildContext context) => OverlayFrame(
    controller: controller,
    title: 'Controls',
    width: 480,
    children: [
      for (final MapEntry(key: action, value: caps)
          in (isTouched ? _byTouch : _byKeyboard).entries)
        _line(action, caps),
    ],
  );

  static Widget _line(String action, List<Widget> caps) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: MergeSemantics(
      child: Row(
        children: [
          Expanded(
            child: Text(
              action,
              style: GameText.pixel(GamePalette.chalk),
            ),
          ),
          Row(spacing: 4, children: caps),
        ],
      ),
    ),
  );
}
