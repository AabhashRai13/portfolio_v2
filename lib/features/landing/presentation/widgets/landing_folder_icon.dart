import 'package:flutter/material.dart';
import 'package:my_portfolio/core/resources/styles/home_palette.dart';
import 'package:my_portfolio/core/resources/styles/site_text.dart';
import 'package:my_portfolio/features/landing/domain/models/home_tile.dart';
import 'package:my_portfolio/features/landing/domain/models/phone_game.dart';
import 'package:my_portfolio/features/landing/presentation/widgets/landing_folder_glass.dart';
import 'package:my_portfolio/features/landing/presentation/widgets/landing_game_icon.dart';

/// The shut Games folder, as an iPhone shows one: its games as tiny icons on
/// glass, over its name.
class LandingFolderIcon extends StatelessWidget {
  const LandingFolderIcon({
    required this.focused,
    required this.focusNode,
    required this.onHover,
    required this.onFocusChange,
    required this.onTap,
    super.key,
  });

  final bool focused;
  final FocusNode focusNode;
  final ValueChanged<bool> onHover;
  final ValueChanged<bool> onFocusChange;
  final VoidCallback onTap;

  static const double size = 54;

  /// Three of these stand side by side.
  static const double _gameSize = 11.5;
  static const double _gapBetweenGames = 3;
  static const double _roomAroundGames = 6.5;

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: Semantics(
      // Or it would become one with the phone around it.
      container: true,
      button: true,
      label: 'Open ${HomeTile.games.label}',
      child: InkWell(
        focusNode: focusNode,
        onTap: onTap,
        onHover: onHover,
        onFocusChange: onFocusChange,
        splashFactory: NoSplash.splashFactory,
        overlayColor: const WidgetStatePropertyAll(Colors.transparent),
        child: ExcludeSemantics(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 6,
            children: [
              LandingFolderGlass(
                width: size,
                height: size,
                radius: 12.5,
                padding: _roomAroundGames,
                focused: focused,
                child: _games(),
              ),
              Text(
                HomeTile.games.label,
                style: SiteText.iconName(
                  Theme.of(context).homePalette.mediaForeground,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _games() => Wrap(
    spacing: _gapBetweenGames,
    runSpacing: _gapBetweenGames,
    children: [
      for (final game in PhoneGame.values)
        SizedBox.square(
          dimension: _gameSize,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(2.6),
            child: LandingGameIcon(game: game),
          ),
        ),
    ],
  );
}
