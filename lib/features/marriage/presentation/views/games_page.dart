import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:my_portfolio/app/navigation/site_page.dart';
import 'package:my_portfolio/app/router/app_routes.dart';
import 'package:my_portfolio/core/resources/styles/home_palette.dart';
import 'package:my_portfolio/core/resources/styles/site_text.dart';
import 'package:my_portfolio/features/neon_protocol/presentation/game_title.dart';

/// The shelf of games on the site.
class GamesPage extends StatelessWidget {
  const GamesPage({super.key});

  @override
  Widget build(BuildContext context) => SitePage(
    title: 'Games',
    intro: 'Small games built into this site. Pick one.',
    contentMaxWidth: 720,
    child: Column(
      children: [
        _GameTile(
          title: gameTitle,
          blurb: 'Slip out of school without a teacher catching you.',
          onOpen: () => context.go(AppRoutes.bunk),
        ),
        const SizedBox(height: 16),
        _GameTile(
          title: 'Marriage',
          blurb:
              'The Nepali card game, online. Share a link and play '
              'together, with bots in the empty seats.',
          onOpen: () => context.go(AppRoutes.marriage),
        ),
      ],
    ),
  );
}

class _GameTile extends StatelessWidget {
  const _GameTile({
    required this.title,
    required this.blurb,
    required this.onOpen,
  });

  final String title;
  final String blurb;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final palette = Theme.of(context).homePalette;
    return Semantics(
      link: true,
      child: Material(
        color: palette.surfaceCard,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onOpen,
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title.toUpperCase(),
                        style: SiteText.display(palette.textStrong, size: 40),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        blurb,
                        style: SiteText.body(palette.textSecondary, size: 16),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Icon(Icons.arrow_forward_rounded, color: palette.textStrong),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
