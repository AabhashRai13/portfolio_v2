import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:my_portfolio/core/resources/styles/home_palette.dart';
import 'package:my_portfolio/core/resources/styles/site_text.dart';
import 'package:my_portfolio/features/landing/domain/models/home_tile.dart';
import 'package:my_portfolio/features/landing/domain/models/phone_game.dart';
import 'package:my_portfolio/features/landing/presentation/widgets/landing_folder_glass.dart';
import 'package:my_portfolio/features/landing/presentation/widgets/landing_game_link.dart';

/// The open Games folder: its games over the blurred screen, as an iPhone
/// shows one. A tap beside them, or Escape, closes it.
class LandingGamesFolder extends StatelessWidget {
  const LandingGamesFolder({
    required this.opened,
    required this.onClose,
    required this.onCloseByKey,
    required this.onFollowByKey,
    required this.firstGameFocus,
    super.key,
  });

  /// From 0, shut, to 1, open.
  final double opened;
  final VoidCallback onClose;
  final VoidCallback onCloseByKey;

  /// Opens a game for a key press.
  final ValueChanged<String> onFollowByKey;
  final FocusNode firstGameFocus;

  static const int _gamesInARow = 3;
  static const double _gapBetweenGames = 16;
  static const double _roomAroundGames = 20;

  /// The middle of the shut folder on the screen.
  static const Alignment _outOfItsIcon = Alignment(-0.76, 0.79);

  static const double _widthOfGames =
      _gamesInARow * LandingGameLink.iconSize +
      (_gamesInARow - 1) * _gapBetweenGames;

  @override
  Widget build(BuildContext context) {
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): onCloseByKey,
      },
      child: Stack(
        fit: StackFit.expand,
        children: [
          Semantics(
            // Or the games would lie inside this button, where a screen reader
            // may not look for them.
            container: true,
            button: true,
            label: 'Close Games',
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onClose,
              child: ColoredBox(color: _veil(context)),
            ),
          ),
          Opacity(
            opacity: opened,
            child: Transform.scale(
              scale: lerpDouble(0.3, 1, opened),
              alignment: _outOfItsIcon,
              child: Center(child: _nameAndGames(context)),
            ),
          ),
        ],
      ),
    );
  }

  /// The tiles are lighter in the dark theme, and white words lie over them.
  Color _veil(BuildContext context) {
    final theme = Theme.of(context);
    final darkness = theme.brightness == Brightness.dark ? 0.65 : 0.52;
    return theme.homePalette.shadowColor.withValues(alpha: darkness * opened);
  }

  Widget _nameAndGames(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    spacing: 12,
    children: [
      ExcludeSemantics(
        child: Text(
          HomeTile.games.label,
          style: SiteText.folderName(
            Theme.of(context).homePalette.mediaForeground,
          ),
        ),
      ),
      LandingFolderGlass(
        width: _widthOfGames + 2 * _roomAroundGames,
        radius: 32,
        padding: _roomAroundGames,
        child: Wrap(
          spacing: _gapBetweenGames,
          runSpacing: 14,
          children: [
            for (final game in PhoneGame.values)
              LandingGameLink(
                game: game,
                focusNode: game == PhoneGame.values.first
                    ? firstGameFocus
                    : null,
                onFollowByKey: onFollowByKey,
              ),
          ],
        ),
      ),
    ],
  );
}
