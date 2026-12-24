import 'package:flutter/widgets.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/game_palette.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/game_text.dart';

class StoryText extends StatelessWidget {
  const StoryText(this.words, {super.key});

  final String words;

  @override
  Widget build(BuildContext context) => Text(
    words,
    style: GameText.pixel(GamePalette.chalkDim, height: 1.4),
  );
}
