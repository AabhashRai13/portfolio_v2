import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:my_portfolio/app/navigation/site_text_link.dart';
import 'package:my_portfolio/app/router/app_routes.dart';
import 'package:my_portfolio/core/resources/styles/home_palette.dart';
import 'package:my_portfolio/core/resources/styles/site_text.dart';
import 'package:my_portfolio/features/marriage/domain/entities/table_view.dart';
import 'package:my_portfolio/features/marriage/presentation/controllers/marriage_table_controller.dart';
import 'package:my_portfolio/features/marriage/presentation/marriage_colors.dart';
import 'package:my_portfolio/features/marriage/presentation/widgets/felt_button.dart';
import 'package:my_portfolio/features/marriage/presentation/widgets/felt_table.dart';
import 'package:my_portfolio/features/marriage/presentation/widgets/name_form.dart';
import 'package:my_portfolio/features/marriage/presentation/widgets/play_view.dart';
import 'package:my_portfolio/features/marriage/presentation/widgets/round_result_view.dart';
import 'package:my_portfolio/features/marriage/presentation/widgets/rules_dialog.dart';
import 'package:my_portfolio/features/marriage/presentation/widgets/waiting_room.dart';
import 'package:my_portfolio/features/marriage/presentation/widgets/watch_view.dart';

/// One Marriage table, reached by its link. A guest who has no seat yet is
/// asked for a name; after that the page follows the table.
class MarriageTablePage extends StatefulWidget {
  const MarriageTablePage({
    required this.tableId,
    required this.controllerFor,
    super.key,
  });

  final String tableId;

  /// Called once, when the page goes up. The router builds this widget again
  /// whenever its routes change, so the page makes the controller it will
  /// also dispose, instead of being handed a new one each time.
  final MarriageTableController Function(String tableId) controllerFor;

  @override
  State<MarriageTablePage> createState() => _MarriageTablePageState();
}

class _MarriageTablePageState extends State<MarriageTablePage> {
  static const double _maxWidth = 1080;

  late final MarriageTableController _controller = widget.controllerFor(
    widget.tableId,
  );

  String get _link => Uri.base
      .replace(path: AppRoutes.marriageTable(_controller.tableId), query: '')
      .toString()
      .replaceAll('?', '');

  @override
  void initState() {
    super.initState();
    unawaited(_controller.enter());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _copyLink() async {
    await Clipboard.setData(ClipboardData(text: _link));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Link copied. Send it to who you play with.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Theme.of(context).homePalette.sectionBackground,
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _maxWidth),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            child: ListenableBuilder(
              listenable: _controller,
              builder: (context, _) => Column(
                children: [
                  _header(context),
                  Expanded(child: FeltTable(builder: _table)),
                  if (_controller.notice case final String notice)
                    _Notice(text: notice, onDismiss: _controller.dismissNotice),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _header(BuildContext context) => Row(
    children: [
      SiteTextLink(label: 'Games', onTap: () => context.go(AppRoutes.game)),
      const SizedBox(width: 8),
      Expanded(
        child: Semantics(
          header: true,
          child: Text(
            'MARRIAGE',
            overflow: TextOverflow.ellipsis,
            style: SiteText.display(
              Theme.of(context).homePalette.textStrong,
              size: 30,
            ),
          ),
        ),
      ),
      SiteTextLink(label: 'Rules', onTap: () => showMarriageRules(context)),
      if (_controller.isSeated) SiteTextLink(label: 'Share', onTap: _copyLink),
    ],
  );

  Widget _table(BuildContext context, double width) {
    final table = _controller.table;
    if (_controller.isGone) return _gone(context);
    if (table == null || !_controller.hasLookedForSeat) return _waiting();
    final hand = _controller.hand;
    if (hand == null) return _sitDown(table);
    return switch (table.status) {
      TableStatus.lobby => WaitingRoom(
        table: table,
        mySeat: hand.seat,
        link: _link,
        onCopyLink: _copyLink,
        onResize: _controller.isBusy ? null : _controller.resize,
        onFreeSeat: _controller.isBusy ? null : _controller.freeSeat,
        onDeal: _whenFree(_controller.startRound),
      ),
      TableStatus.roundOver when table.result != null => RoundResultView(
        table: table,
        result: table.result!,
        onDeal: _whenFree(_controller.startRound),
      ),
      TableStatus.playing
          when table.round != null && table.seats[hand.seat].isJoining =>
        WatchView(table: table, round: table.round!, seat: hand.seat),
      TableStatus.playing when table.round != null && hand.cards.count > 0 =>
        PlayView(
          controller: _controller,
          table: table,
          round: table.round!,
          hand: hand,
          width: width,
        ),
      _ => _waiting(),
    };
  }

  VoidCallback? _whenFree(VoidCallback move) =>
      _controller.isBusy ? null : move;

  Widget _waiting() => const Center(
    child: CircularProgressIndicator(color: MarriageColors.gold),
  );

  Widget _sitDown(TableView table) {
    final hosts = table.seats.where((seat) => !seat.isBot).map((s) => s.name);
    final isFull = table.seats.every((seat) => !seat.isBot && !seat.isAway);
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          hosts.isEmpty ? 'An empty table' : "${hosts.join(' and ')}'s table",
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: MarriageColors.onFelt,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          _invitation(table, isFull: isFull),
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 16,
            color: MarriageColors.onFeltMuted,
          ),
        ),
        const SizedBox(height: 20),
        if (!isFull)
          NameForm(
            initialName: _controller.guestName,
            action: 'Sit down',
            isBusy: _controller.isBusy,
            onSubmit: _controller.sit,
          ),
      ],
    );
  }

  String _invitation(TableView table, {required bool isFull}) {
    if (isFull) {
      return table.status == TableStatus.lobby
          ? 'Every seat here is taken. Anyone at the table can free one '
                'for you.'
          : 'Every seat here is taken.';
    }
    if (table.isPlaying) {
      return 'A round is being played. Take a seat now and you are dealt in '
          'at the next deal.';
    }
    return 'Tell the table your name and take a seat.';
  }

  Widget _gone(BuildContext context) => Column(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      const Text(
        'This table is not here any more.',
        style: TextStyle(fontSize: 20, color: MarriageColors.onFelt),
      ),
      const SizedBox(height: 16),
      FeltButton(
        label: 'Open a new table',
        isPrimary: true,
        onPressed: () => context.go(AppRoutes.marriage),
      ),
    ],
  );
}

class _Notice extends StatelessWidget {
  const _Notice({required this.text, required this.onDismiss});

  final String text;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final palette = Theme.of(context).homePalette;
    return Semantics(
      liveRegion: true,
      child: Container(
        margin: const EdgeInsets.only(top: 8),
        padding: const EdgeInsets.only(left: 16),
        decoration: BoxDecoration(
          color: palette.surfaceCard,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                text,
                style: SiteText.body(palette.textStrong, size: 15),
              ),
            ),
            IconButton(
              tooltip: 'Dismiss',
              onPressed: onDismiss,
              icon: Icon(Icons.close_rounded, color: palette.textStrong),
            ),
          ],
        ),
      ),
    );
  }
}
