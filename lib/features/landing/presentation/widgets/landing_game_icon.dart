import 'package:flutter/widgets.dart';
import 'package:my_portfolio/features/landing/domain/models/phone_game.dart';

/// A game's picture, square and as large as its box. The HTML phone shows the
/// same in `site/src/features/home/GameIcon.astro`.
class LandingGameIcon extends StatelessWidget {
  const LandingGameIcon({required this.game, super.key});

  final PhoneGame game;

  static ImageProvider pictureOf(PhoneGame game) => AssetImage(switch (game) {
    PhoneGame.bunk => 'assets/images/bunk_icon.webp',
  });

  @override
  Widget build(BuildContext context) =>
      Image(image: pictureOf(game), fit: BoxFit.cover);
}
