import 'package:flutter/widgets.dart';
import 'package:my_portfolio/core/resources/styles/site_text.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/engine/art/game_palette.dart';

class StoryText extends StatelessWidget {
  const StoryText(this.words, {super.key});

  final String words;

  @override
  Widget build(BuildContext context) => Text(
    words,
    style: SiteText.body(GamePalette.chalkDim, size: 16),
  );
}
