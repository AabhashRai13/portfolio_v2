import 'package:flutter/material.dart';
import 'package:my_portfolio/features/landing/domain/models/phone_game.dart';
import 'package:my_portfolio/features/landing/presentation/widgets/landing_game_icon.dart';

/// Games tile: the folder's games as small icons, with room for more.
class GamesTilePreview extends StatelessWidget {
  const GamesTilePreview({required this.color, super.key});

  final Color color;

  static const int _places = 4;
  static const double _iconSize = 46;

  @override
  Widget build(BuildContext context) {
    const games = PhoneGame.values;
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 36, 14, 14),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          for (var place = 0; place < _places; place++)
            SizedBox.square(
              dimension: _iconSize,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(11),
                child: place < games.length
                    ? LandingGameIcon(game: games[place])
                    : ColoredBox(color: color.withValues(alpha: 0.1)),
              ),
            ),
        ],
      ),
    );
  }
}
