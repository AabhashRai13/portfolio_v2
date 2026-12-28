import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:my_portfolio/app/navigation/site_page.dart';
import 'package:my_portfolio/app/navigation/site_text_link.dart';
import 'package:my_portfolio/app/router/app_routes.dart';
import 'package:my_portfolio/core/resources/styles/home_palette.dart';
import 'package:my_portfolio/core/resources/styles/site_text.dart';
import 'package:my_portfolio/features/marriage/data/guest_store.dart';
import 'package:my_portfolio/features/marriage/domain/repositories/marriage_table_repository.dart';
import 'package:my_portfolio/features/marriage/presentation/marriage_colors.dart';
import 'package:my_portfolio/features/marriage/presentation/widgets/name_form.dart';
import 'package:my_portfolio/features/marriage/presentation/widgets/rules_dialog.dart';

/// Where a table begins: a name, a number of seats, and a link to share.
class MarriageLobbyPage extends StatefulWidget {
  const MarriageLobbyPage({
    required this.repository,
    required this.guest,
    super.key,
  });

  final MarriageTableRepository repository;
  final GuestStore guest;

  @override
  State<MarriageLobbyPage> createState() => _MarriageLobbyPageState();
}

class _MarriageLobbyPageState extends State<MarriageLobbyPage> {
  static const List<int> _sizes = [2, 3, 4, 5];

  int _seats = 4;
  bool _isOpening = false;
  String? _problem;

  Future<void> _open(String name) async {
    setState(() {
      _isOpening = true;
      _problem = null;
    });
    widget.guest.name = name;
    try {
      final id = await widget.repository.open(name: name, seats: _seats);
      if (mounted) context.go(AppRoutes.marriageTable(id));
    } on TableRefusal catch (refusal) {
      _fail(refusal.message);
    } on TableUnreachable {
      _fail('A table could not be opened. Check your connection.');
    }
  }

  void _fail(String problem) {
    if (!mounted) return;
    setState(() {
      _isOpening = false;
      _problem = problem;
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = Theme.of(context).homePalette;
    return SitePage(
      title: 'Marriage',
      intro:
          'The Nepali game of 21 cards, tiplu and maal. Open a table, send '
          'the link to who you play with, and let bots fill the empty seats.',
      contentMaxWidth: 560,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: MarriageColors.felt,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              children: [
                Text(
                  'SEATS AT THE TABLE',
                  style: SiteText.label(MarriageColors.onFeltMuted),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final size in _sizes)
                      ChoiceChip(
                        label: Text('$size'),
                        selected: _seats == size,
                        onSelected: (_) => setState(() => _seats = size),
                      ),
                  ],
                ),
                const SizedBox(height: 20),
                NameForm(
                  initialName: widget.guest.name,
                  action: 'Open a table',
                  isBusy: _isOpening,
                  onSubmit: _open,
                ),
              ],
            ),
          ),
          if (_problem case final String problem) ...[
            const SizedBox(height: 12),
            Semantics(
              liveRegion: true,
              child: Text(
                problem,
                style: SiteText.body(palette.textStrong, size: 16),
              ),
            ),
          ],
          const SizedBox(height: 12),
          SiteTextLink(
            label: 'How this table plays',
            onTap: () => showMarriageRules(context),
          ),
        ],
      ),
    );
  }
}
