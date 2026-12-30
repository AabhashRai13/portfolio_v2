import 'package:flutter/material.dart';
import 'package:my_portfolio/core/resources/styles/home_palette.dart';
import 'package:my_portfolio/core/resources/styles/site_text.dart';
import 'package:my_portfolio/features/landing/domain/models/home_tile.dart';
import 'package:my_portfolio/features/landing/presentation/widgets/landing_tile_preview.dart';

class LandingTile extends StatelessWidget {
  const LandingTile({
    required this.tile,
    required this.active,
    required this.focused,
    required this.onHover,
    required this.onFocusChange,
    required this.onTap,
    this.isLink = false,
    this.focusNode,
    super.key,
  });

  final HomeTile tile;
  final bool active;
  final bool focused;
  final ValueChanged<bool> onHover;
  final ValueChanged<bool> onFocusChange;
  final VoidCallback onTap;
  final bool isLink;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    final (background, foreground, words) = _colors(context);

    return RepaintBoundary(
      child: Semantics(
        // Or it would become one with the phone around it.
        container: true,
        button: !isLink,
        label: 'Open ${tile.label}',
        child: AnimatedContainer(
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 160),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: focused
                  ? foreground.withValues(alpha: 0.85)
                  : Colors.transparent,
              width: 3,
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(15),
            child: Material(
              color: background,
              child: InkWell(
                focusNode: focusNode,
                onTap: onTap,
                onHover: onHover,
                onFocusChange: onFocusChange,
                hoverColor: Colors.transparent,
                focusColor: Colors.transparent,
                child: ExcludeSemantics(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      LandingTilePreview(
                        tile: tile,
                        foreground: foreground,
                      ),
                      Positioned(
                        left: 12,
                        top: 10,
                        child: Text(
                          tile.label.toUpperCase(),
                          style: SiteText.label(words, size: 11),
                        ),
                      ),
                      if (active)
                        Positioned(
                          right: 10,
                          bottom: 8,
                          child: Text(
                            'OPEN →',
                            style: SiteText.label(words, size: 10),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// The tile, what is drawn on it, and its small words.
  (Color, Color, Color) _colors(BuildContext context) {
    final palette = Theme.of(context).homePalette;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final onPink = isDark ? palette.sectionBackground : palette.textStrong;
    final onTan = isDark ? palette.sectionBackground : palette.shadowColor;
    return switch (tile) {
      HomeTile.work => (palette.secondaryAccent, onPink, onPink),
      // The words lie on the light part of the photo.
      HomeTile.about => (
        palette.textStrong,
        palette.mediaForeground,
        palette.shadowColor,
      ),
      HomeTile.writing => (
        palette.textStrong,
        palette.sectionBackground,
        palette.sectionBackground,
      ),
      HomeTile.contact => (palette.primaryAccent, onTan, onTan),
      // A folder is see-through on a phone: a little lighter than the screen.
      HomeTile.games => (
        Color.lerp(palette.shadowColor, palette.mediaForeground, 0.2)!,
        palette.mediaForeground,
        palette.mediaForeground,
      ),
    };
  }
}
