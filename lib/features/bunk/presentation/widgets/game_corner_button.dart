import 'package:flutter/material.dart';
import 'package:my_portfolio/core/resources/styles/home_palette.dart';

/// The page's own button over the game, in the corner that the HUD and the
/// menus leave free.
class GameCornerButton extends StatelessWidget {
  const GameCornerButton({
    required this.label,
    required this.icon,
    required this.onPressed,
    this.takesFocus = true,
    super.key,
  });

  static const double margin = 12;
  static const double size = 52;

  /// How far the button reaches from the top and the left of the game.
  static const double reach = margin + size;

  final String label;
  final IconData icon;
  final VoidCallback onPressed;

  /// The game pauses when it loses the focus.
  final bool takesFocus;

  @override
  Widget build(BuildContext context) => ExcludeFocus(
    excluding: !takesFocus,
    child: IconButton(
      tooltip: label,
      onPressed: onPressed,
      icon: Icon(icon, size: 26),
      style: IconButton.styleFrom(
        fixedSize: const Size.square(size),
        visualDensity: VisualDensity.standard,
        foregroundColor: HomePalette.dark.textStrong,
        backgroundColor: HomePalette.dark.surfaceCard.withValues(alpha: 0.85),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
  );
}
