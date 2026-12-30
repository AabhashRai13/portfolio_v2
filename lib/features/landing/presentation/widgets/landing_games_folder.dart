import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:my_portfolio/core/resources/styles/home_palette.dart';
import 'package:my_portfolio/core/resources/styles/site_text.dart';
import 'package:my_portfolio/features/landing/domain/models/phone_game.dart';
import 'package:my_portfolio/features/landing/presentation/widgets/landing_game_link.dart';

/// The open Games folder: its games over the dimmed screen, as a phone shows
/// one. A tap beside them, or Escape, closes it.
class LandingGamesFolder extends StatelessWidget {
  const LandingGamesFolder({
    required this.opened,
    required this.onClose,
    required this.onFollowByKey,
    super.key,
  });

  /// From 0, shut, to 1, open.
  final double opened;
  final VoidCallback onClose;

  /// Opens a game for a key press.
  final ValueChanged<String> onFollowByKey;

  static const int _gamesInARow = 3;
  static const double _gapBetweenGames = 12;
  static const double _roomAroundGames = 18;

  /// Where the Games tile lies on the screen, which the folder grows out of.
  static const Alignment _towardsItsTile = Alignment(0, 0.9);

  static const double _widthOfGames =
      _gamesInARow * LandingGameLink.iconSize +
      (_gamesInARow - 1) * _gapBetweenGames;

  @override
  Widget build(BuildContext context) {
    final palette = Theme.of(context).homePalette;
    final light = palette.mediaForeground;

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): onClose,
      },
      // A scope of its own, so Tab goes round the games, not on to the tiles.
      child: FocusScope(
        child: BlockSemantics(
          child: Stack(
            fit: StackFit.expand,
            children: [
              Semantics(
                button: true,
                label: 'Close Games',
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onClose,
                  child: ColoredBox(
                    color: palette.shadowColor.withValues(alpha: 0.5 * opened),
                  ),
                ),
              ),
              Center(
                child: Opacity(
                  opacity: opened,
                  child: Transform.scale(
                    scale: lerpDouble(0.6, 1, opened),
                    alignment: _towardsItsTile,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 14,
                      children: [
                        ExcludeSemantics(
                          child: Text(
                            'GAMES',
                            style: SiteText.label(light, size: 15),
                          ),
                        ),
                        Container(
                          width: _widthOfGames + 2 * _roomAroundGames,
                          padding: const EdgeInsets.all(_roomAroundGames),
                          decoration: BoxDecoration(
                            color: light.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(26),
                          ),
                          child: Wrap(
                            spacing: _gapBetweenGames,
                            runSpacing: 14,
                            children: [
                              for (final game in PhoneGame.values)
                                LandingGameLink(
                                  game: game,
                                  autofocus: game == PhoneGame.values.first,
                                  onFollowByKey: onFollowByKey,
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
