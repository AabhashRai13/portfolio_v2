import 'package:flutter/material.dart';
import 'package:my_portfolio/core/resources/styles/site_text.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/game_palette.dart';

/// A key or button of the player's, as it is named in prompts and help.
class KeyCap extends StatelessWidget {
  const KeyCap(this.label, {super.key}) : icon = null;

  const KeyCap.icon(IconData this.icon, {required this.label, super.key});

  static const double _size = 26;

  final String label;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: ShapeDecoration(
      color: GamePalette.slate,
      shape: BeveledRectangleBorder(
        side: BorderSide(color: GamePalette.chalkDim.withValues(alpha: 0.6)),
        borderRadius: const BorderRadius.all(Radius.circular(4)),
      ),
    ),
    child: ConstrainedBox(
      constraints: const BoxConstraints(minWidth: _size, minHeight: _size),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Center(
          widthFactor: 1,
          heightFactor: 1,
          child: icon == null
              ? Text(
                  label,
                  style: SiteText.tagline(GamePalette.chalkDim, size: 15),
                )
              : Icon(
                  icon,
                  size: 16,
                  color: GamePalette.chalkDim,
                  semanticLabel: label,
                ),
        ),
      ),
    ),
  );
}
