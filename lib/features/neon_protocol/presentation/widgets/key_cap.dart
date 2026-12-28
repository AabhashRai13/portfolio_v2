import 'package:flutter/material.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/game_palette.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/game_text.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/widgets/hud/pixel_icon.dart';

/// A key or button of the player's, as it is named in prompts and help.
class KeyCap extends StatelessWidget {
  const KeyCap(this.label, {super.key}) : icon = null, picture = null;

  const KeyCap.icon(IconData this.icon, {required this.label, super.key})
    : picture = null;

  const KeyCap.picture(PixelArt this.picture, {required this.label, super.key})
    : icon = null;

  static const double _size = 26;

  final String label;
  final IconData? icon;
  final PixelArt? picture;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: GamePalette.slate,
      border: Border(
        top: BorderSide(color: GamePalette.slateLight, width: 2),
        left: BorderSide(color: GamePalette.slateLight, width: 2),
        right: BorderSide(color: GamePalette.slateLight, width: 2),
        bottom: BorderSide(color: GamePalette.chalkDim, width: 4),
      ),
    ),
    child: ConstrainedBox(
      constraints: const BoxConstraints(minWidth: _size, minHeight: _size),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        child: Center(
          widthFactor: 1,
          heightFactor: 1,
          child: _face(),
        ),
      ),
    ),
  );

  Widget _face() {
    if (picture case final picture?) {
      return PixelIcon(
        picture,
        scale: 1,
        tint: GamePalette.chalkDim,
        semanticLabel: label,
      );
    }
    if (icon == null) {
      return Text(label, style: GameText.pixel(GamePalette.chalkDim));
    }
    return Icon(
      icon,
      size: 16,
      color: GamePalette.chalkDim,
      semanticLabel: label,
    );
  }
}
