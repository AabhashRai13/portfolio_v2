import 'package:flutter/material.dart';
import 'package:my_portfolio/core/resources/styles/home_palette.dart';
import 'package:my_portfolio/core/resources/styles/site_text.dart';
import 'package:universal_html/html.dart' as html;

/// Shown while the game's code or its art is on the way.
class GameLoadProgress extends StatelessWidget {
  const GameLoadProgress({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = Theme.of(context).homePalette;
    return ColoredBox(
      color: palette.sectionBackground,
      child: Center(
        child: CircularProgressIndicator(
          color: palette.textStrong,
          semanticsLabel: 'Loading the game',
        ),
      ),
    );
  }
}

/// Shown when the game's code or its art did not arrive.
class GameLoadFailure extends StatelessWidget {
  const GameLoadFailure({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = Theme.of(context).homePalette;
    return ColoredBox(
      color: palette.sectionBackground,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'The game could not load.',
              textAlign: TextAlign.center,
              style: SiteText.body(palette.textStrong),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => html.window.location.reload(),
              style: FilledButton.styleFrom(
                backgroundColor: palette.textStrong,
                foregroundColor: palette.sectionBackground,
                minimumSize: const Size(0, 48),
                padding: const EdgeInsets.symmetric(horizontal: 24),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text('Reload page'),
            ),
          ],
        ),
      ),
    );
  }
}
