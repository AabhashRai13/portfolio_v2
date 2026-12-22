import 'package:flutter/widgets.dart';
import 'package:my_portfolio/core/resources/styles/site_text.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/controllers/neon_protocol_controller.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/neon_palette.dart';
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
    'Fire': [KeyCap('Left click')],
    'Reload': [KeyCap('R')],
    'Use doors and chargers': [KeyCap('E')],
    'Sprint': [KeyCap('Shift')],
    'Choose weapon': [KeyCap('1'), KeyCap('2'), KeyCap('3')],
    'Show or hide map': [KeyCap('M')],
    'Pause': [KeyCap('Esc')],
  };

  static const Map<String, List<Widget>> _byTouch = {
    'Move': [KeyCap('Left stick')],
    'Look': [KeyCap('Drag the view')],
    'Fire': [KeyCap.icon(TouchIcons.fire, label: 'Fire')],
    'Reload': [KeyCap.icon(TouchIcons.reload, label: 'Reload')],
    'Use doors and chargers': [KeyCap.icon(TouchIcons.use, label: 'Use')],
    'Sprint': [KeyCap.icon(TouchIcons.sprint, label: 'Sprint')],
    'Change weapon': [KeyCap.icon(TouchIcons.swap, label: 'Swap')],
    'Pause': [KeyCap.icon(TouchIcons.pause, label: 'Pause')],
  };

  final NeonProtocolController controller;

  /// Whether to explain the touch controls rather than keyboard and mouse.
  final bool isTouched;

  @override
  Widget build(BuildContext context) => OverlayFrame(
    controller: controller,
    title: 'Controls',
    children: [
      for (final MapEntry(key: action, value: caps)
          in (isTouched ? _byTouch : _byKeyboard).entries)
        _line(action, caps),
    ],
  );

  static Widget _line(String action, List<Widget> caps) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: MergeSemantics(
      child: Row(
        children: [
          Expanded(
            child: Text(
              action,
              style: SiteText.tagline(NeonPalette.white, size: 18),
            ),
          ),
          Row(spacing: 4, children: caps),
        ],
      ),
    ),
  );
}
